// The clean-up a dim or dark photo gets before counting: a port of ../clean_reference.py.
//
// Shrink so the long side is at most the model's largest input, remove noise (non-local means),
// then lift local contrast (CLAHE on Lab lightness). On 540 darkened Pinterest hands this found
// more cards at 0.1x light with no more wrong ones. Uses OpenCV through dartcv4; every native
// object is freed before returning, so this can run on any isolate.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dartcv4/dartcv.dart' as cv;

import 'detector.dart';

/// Non-local means: strength for lightness, strength for colour, and the patch and search
/// window sizes (OpenCV's recommended windows).
const double _denoiseStrength = 7;
const double _colorStrength = 7;
const int _templateWindow = 7;
const int _searchWindow = 21;

/// CLAHE: contrast limit and the tiles per side.
const double _claheClip = 2.0;
const int _claheTiles = 8;

typedef CleanPhoto = ({Uint8List rgba, int width, int height});

/// [rgba] cleaned for counting, at most [inputSizes].last pixels on its long side.
CleanPhoto cleanForCounting(Uint8List rgba, int width, int height) {
  final mats = <cv.Mat>[];
  cv.Mat track(cv.Mat mat) {
    mats.add(mat);
    return mat;
  }

  final pixels = cv.VecU8.fromList(rgba);
  final clahe = cv.createCLAHE(
    clipLimit: _claheClip,
    tileGridSize: (_claheTiles, _claheTiles),
  );
  cv.VecMat? channels;
  cv.VecMat? relit;
  try {
    final source = track(
      cv.Mat.fromVec(
        pixels,
        rows: height,
        cols: width,
        type: cv.MatType.CV_8UC4,
        copyData: false,
      ),
    );
    var bgr = track(cv.cvtColor(source, cv.COLOR_RGBA2BGR));
    final longSide = inputSizes.last;
    if (math.max(width, height) > longSide) {
      final scale = longSide / math.max(width, height);
      bgr = track(
        cv.resize(bgr, (
          (width * scale).round(),
          (height * scale).round(),
        ), interpolation: cv.INTER_AREA),
      );
    }
    final denoised = track(
      cv.fastNlMeansDenoisingColored(
        bgr,
        h: _denoiseStrength,
        hColor: _colorStrength,
        templateWindowSize: _templateWindow,
        searchWindowSize: _searchWindow,
      ),
    );
    final lab = track(cv.cvtColor(denoised, cv.COLOR_BGR2Lab));
    channels = cv.split(lab);
    final lightness = track(channels[0]);
    final a = track(channels[1]);
    final b = track(channels[2]);
    final lifted = track(clahe.apply(lightness));
    relit = cv.VecMat.fromList([lifted, a, b]);
    final merged = track(cv.merge(relit));
    final out = track(
      cv.cvtColor(
        track(cv.cvtColor(merged, cv.COLOR_Lab2BGR)),
        cv.COLOR_BGR2RGBA,
      ),
    );
    return (
      rgba: Uint8List.fromList(out.data),
      width: out.cols,
      height: out.rows,
    );
  } finally {
    for (final mat in mats) {
      mat.dispose();
    }
    channels?.dispose();
    relit?.dispose();
    clahe.dispose();
    pixels.dispose();
  }
}
