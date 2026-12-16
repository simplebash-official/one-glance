// On-device card detector: the lgd-gen4 YOLO11s model on the phone's GPU (LiteRT, fp32), one model
// per input size (../export_tflite.py). A port of ../reference_onnx.py.
//
// There is no NMS: a card is present exactly when some anchor's best class is that class with a
// confidence of at least [confidenceThreshold], and its box is the best scoring such anchor
// (NMS would keep that same box).
//
// The letterbox resize runs on the CPU. Drawing it with a dart:ui canvas and reading the result back
// returned blank images intermittently on a Pixel 9a, so the GPU is only used to decode the photo.
import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';

/// The photo is run through the model at each of these square input sizes; the results are merged.
const List<int> inputSizes = [960, 1280];
const double confidenceThreshold = 0.25;

const int _greyFill = 114;
const int _boxValues = 4; // cx, cy, w, h before the class scores

typedef Letterbox = ({int width, int height, int padX, int padY});

double letterboxScale(int width, int height, int size) =>
    math.min(size / width, size / height);

/// Size and padding of the photo scaled to fit a [size] x [size] square, centred.
Letterbox letterboxGeometry(int width, int height, int size) {
  final scale = letterboxScale(width, height, size);
  final scaledWidth = (width * scale).round();
  final scaledHeight = (height * scale).round();
  return (
    width: scaledWidth,
    height: scaledHeight,
    padX: (size - scaledWidth) ~/ 2,
    padY: (size - scaledHeight) ~/ 2,
  );
}

/// First source pixel, second source pixel and weight of the second, for each destination index.
/// Pixel centres are aligned (OpenCV INTER_LINEAR / PIL bilinear when enlarging) and edges are clamped.
({Int32List first, Int32List second, Float32List weight}) _bilinearAxis(
  int sourceLength,
  int destLength,
) {
  final first = Int32List(destLength);
  final second = Int32List(destLength);
  final weight = Float32List(destLength);
  final ratio = sourceLength / destLength;
  for (var i = 0; i < destLength; i++) {
    final position = ((i + 0.5) * ratio - 0.5).clamp(0.0, sourceLength - 1.0);
    final low = position.floor();
    first[i] = low;
    second[i] = math.min(low + 1, sourceLength - 1);
    weight[i] = position - low;
  }
  return (first: first, second: second, weight: weight);
}

/// Photo RGBA bytes -> planar RGB floats in 0..1 of the photo letterboxed into [size] x [size],
/// resized with bilinear interpolation and padded with grey.
Float32List letterboxToChw(Uint8List rgba, int width, int height, int size) {
  final box = letterboxGeometry(width, height, size);
  final plane = size * size;
  final chw = Float32List(3 * plane)..fillRange(0, 3 * plane, _greyFill / 255);
  final xs = _bilinearAxis(width, box.width);
  final ys = _bilinearAxis(height, box.height);
  for (var y = 0; y < box.height; y++) {
    final row0 = ys.first[y] * width;
    final row1 = ys.second[y] * width;
    final wy = ys.weight[y];
    final outRow = (box.padY + y) * size + box.padX;
    for (var x = 0; x < box.width; x++) {
      final p00 = 4 * (row0 + xs.first[x]);
      final p01 = 4 * (row0 + xs.second[x]);
      final p10 = 4 * (row1 + xs.first[x]);
      final p11 = 4 * (row1 + xs.second[x]);
      final wx = xs.weight[x];
      for (var c = 0; c < 3; c++) {
        final top = rgba[p00 + c] + (rgba[p01 + c] - rgba[p00 + c]) * wx;
        final bottom = rgba[p10 + c] + (rgba[p11 + c] - rgba[p10 + c]) * wx;
        chw[c * plane + outRow + x] = (top + (bottom - top) * wy) / 255;
      }
    }
  }
  return chw;
}

/// A detection: confidence and box (left, top, right, bottom).
typedef Candidate = ({double score, ui.Rect box});

/// Best candidate per class in a model output laid out as [boxValues + classCount][anchors], with
/// boxes given as fractions of the [size] x [size] input. Boxes are returned in model input pixels.
/// An anchor counts only for its best class; ties keep the first class and the first anchor.
Map<int, Candidate> decodeBest(
  Float32List output,
  int anchors,
  int classCount,
  int size,
) {
  final best = <int, Candidate>{};
  for (var anchor = 0; anchor < anchors; anchor++) {
    var bestClass = 0;
    var bestScore = output[_boxValues * anchors + anchor];
    for (var c = 1; c < classCount; c++) {
      final score = output[(_boxValues + c) * anchors + anchor];
      if (score > bestScore) {
        bestClass = c;
        bestScore = score;
      }
    }
    if (bestScore < confidenceThreshold) continue;
    final current = best[bestClass];
    if (current != null && current.score >= bestScore) continue;
    final cx = output[anchor] * size;
    final cy = output[anchors + anchor] * size;
    final w = output[2 * anchors + anchor] * size;
    final h = output[3 * anchors + anchor] * size;
    best[bestClass] = (
      score: bestScore,
      box: ui.Rect.fromLTRB(cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2),
    );
  }
  return best;
}

/// A box in model input pixels -> the same box in pixels of the original photo.
ui.Rect toPhotoBox(ui.Rect box, int width, int height, int size) {
  final lb = letterboxGeometry(width, height, size);
  final scale = letterboxScale(width, height, size);
  return ui.Rect.fromLTRB(
    (box.left - lb.padX) / scale,
    (box.top - lb.padY) / scale,
    (box.right - lb.padX) / scale,
    (box.bottom - lb.padY) / scale,
  );
}

/// What was found in one photo.
class DetectedHand {
  const DetectedHand({
    required this.width,
    required this.height,
    required this.boxes,
  });

  /// Size of the decoded photo in pixels.
  final int width;
  final int height;

  /// Card label (e.g. "10H") -> its box in photo pixels.
  final Map<String, ui.Rect> boxes;

  Set<String> get cards => boxes.keys.toSet();
}

class Detector {
  Detector._(this._models, this._classes);

  /// Input size -> its model, compiled for the GPU.
  final Map<int, CompiledModel> _models;
  final List<String> _classes;

  static Future<Detector> load() async {
    final classes = (jsonDecode(
      await rootBundle.loadString('assets/classes.json'),
    ) as List).cast<String>();
    final models = <int, CompiledModel>{};
    for (final size in inputSizes) {
      final data = await rootBundle.load('assets/model_$size.tflite');
      final model = CompiledModel.fromBuffer(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        accelerators: {Accelerator.gpu},
        precision: Precision.fp32,
      );
      // LiteRT narrows the requested accelerators to what the phone has; never run on anything else.
      if (!model.accelerators.contains(Accelerator.gpu)) {
        throw StateError(
          'No GPU for the $size px model: ${model.accelerators}',
        );
      }
      models[size] = model;
    }
    return Detector._(models, classes);
  }

  /// Cards (e.g. "10H") and their boxes found in the encoded photo: one hand after each input
  /// size, each with everything found so far, so the first can be shown while the next runs.
  Stream<DetectedHand> detect(Uint8List photoBytes) async* {
    final codec = await ui.instantiateImageCodec(photoBytes);
    final Uint8List rgba;
    final int width;
    final int height;
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        width = image.width;
        height = image.height;
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
    final best = <int, Candidate>{};
    for (final size in inputSizes) {
      final found = await _detectAt(rgba, width, height, size);
      for (final entry in found.entries) {
        final current = best[entry.key];
        if (current == null || entry.value.score > current.score) {
          best[entry.key] = entry.value;
        }
      }
      yield DetectedHand(
        width: width,
        height: height,
        boxes: {for (final e in best.entries) _classes[e.key]: e.value.box},
      );
    }
  }

  /// Candidates per class with boxes in pixels of the original photo.
  Future<Map<int, Candidate>> _detectAt(
    Uint8List rgba,
    int width,
    int height,
    int size,
  ) async {
    final chw = await Isolate.run(
      () => letterboxToChw(rgba, width, height, size),
    );
    final output = _models[size]!.run([chw]).single;
    final values = _boxValues + _classes.length;
    if (output.length % values != 0) {
      throw StateError(
        'Model output of ${output.length} floats does not hold $values values per anchor',
      );
    }
    final found = decodeBest(
      output,
      output.length ~/ values,
      _classes.length,
      size,
    );
    return {
      for (final e in found.entries)
        e.key: (
          score: e.value.score,
          box: toPhotoBox(e.value.box, width, height, size),
        ),
    };
  }
}
