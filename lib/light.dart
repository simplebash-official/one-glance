// How much light a photo of a hand had, judged by its white card faces: the brightest 1% of the
// photo (the 99th luma percentile). The mean would not do: a hand on a dark table is dark on
// average yet reads perfectly.
//
// Measured with ../make_dark.py and test/light_photos_test.dart: the 27 test photos have card faces
// at 175 or brighter; darkened to 0.2x light they sit at 87..133 and the model finds 84% of their
// cards, at 0.1x 64..99 (70%), at 0.05x 47..74 (50%). Brightening a dark photo before detection was
// tried and found fewer cards, so the light is only reported, never changed.
import 'dart:math' as math;
import 'dart:typed_data';

/// Card faces darker than this: low light, some cards may be missed.
const int dimBelow = 150;

/// Card faces darker than this: too dark, take the photo again with more light.
const int darkBelow = 80;

enum Light { good, dim, dark }

Light lightOf(int faceLuma) => faceLuma < darkBelow
    ? Light.dark
    : faceLuma < dimBelow
    ? Light.dim
    : Light.good;

const int _samples = 250000;

/// Pixels between samples along each axis, so about [_samples] pixels are read.
int _step(int width, int height) =>
    math.max(1, math.sqrt(width * height / _samples).floor());

/// The 99th percentile of a luma histogram.
int _face(Int32List histogram) {
  var count = 0;
  for (final n in histogram) {
    count += n;
  }
  var seen = 0;
  for (var v = 0; v < 256; v++) {
    seen += histogram[v];
    if (seen >= 0.99 * count) return v;
  }
  throw StateError('Empty luma histogram');
}

/// Brightness (0..255) of the card faces in an RGBA photo: Rec.601 luma, sampled.
int faceLuma(Uint8List rgba, int width, int height) {
  final histogram = Int32List(256);
  final step = _step(width, height);
  for (var y = 0; y < height; y += step) {
    for (var x = y * width; x < (y + 1) * width; x += step) {
      final p = 4 * x;
      histogram[(0.299 * rgba[p] + 0.587 * rgba[p + 1] + 0.114 * rgba[p + 2])
          .round()]++;
    }
  }
  return _face(histogram);
}

/// Brightness (0..255) of the card faces in a camera frame's luma (Y) plane, whose rows are
/// [bytesPerRow] apart.
int faceLumaOfPlane(Uint8List y, int width, int height, int bytesPerRow) {
  final histogram = Int32List(256);
  final step = _step(width, height);
  for (var row = 0; row < height; row += step) {
    for (var i = row * bytesPerRow; i < row * bytesPerRow + width; i += step) {
      histogram[y[i]]++;
    }
  }
  return _face(histogram);
}
