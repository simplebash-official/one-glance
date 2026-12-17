import 'dart:typed_data';

import 'package:card304/light.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [width] x [height] RGBA photo whose pixel at x has grey level [levelAt] (x).
Uint8List columns(int width, int height, int Function(int x) levelAt) {
  final rgba = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final p = 4 * (y * width + x);
      final v = levelAt(x);
      rgba
        ..[p] = v
        ..[p + 1] = v
        ..[p + 2] = v
        ..[p + 3] = 255;
    }
  }
  return rgba;
}

void main() {
  test('light is judged by the thresholds', () {
    expect(lightOf(255), Light.good);
    expect(lightOf(dimBelow), Light.good);
    expect(lightOf(dimBelow - 1), Light.dim);
    expect(lightOf(darkBelow), Light.dim);
    expect(lightOf(darkBelow - 1), Light.dark);
    expect(lightOf(0), Light.dark);
  });

  test('card faces are the brightest 1%, however dark the table', () {
    // 2% white cards on a black table: dark on average, but the faces are white.
    expect(faceLuma(columns(100, 10, (x) => x < 98 ? 0 : 255), 100, 10), 255);
    // Only 0.5% white: too little to be card faces.
    expect(faceLuma(columns(200, 10, (x) => x < 199 ? 40 : 255), 200, 10), 40);
  });

  test('luma weighs the channels as Rec.601', () {
    final red = Uint8List.fromList([255, 0, 0, 255]);
    expect(faceLuma(red, 1, 1), 76);
  });

  test('a large photo, read every 3rd pixel, still finds its card faces', () {
    // 2% bright columns are card faces; 0.5% are not.
    final faces = columns(2000, 1500, (x) => x < 1960 ? 60 : 200);
    expect(faceLuma(faces, 2000, 1500), 200);
    final glint = columns(2000, 1500, (x) => x < 1990 ? 60 : 200);
    expect(faceLuma(glint, 2000, 1500), 60);
  });

  test('a camera plane skips the padding at the end of each row', () {
    // 4 x 2 frame with rows 6 bytes apart; the padding bytes are bright and must not count.
    final y = Uint8List.fromList([10, 10, 10, 90, 255, 255, 10, 10, 10, 90]);
    expect(faceLumaOfPlane(y, 4, 2, 6), 90);
  });
}
