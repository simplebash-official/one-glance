// The OpenCV clean-up against its Python reference (../clean_reference.py), which was measured on
// darkened Pinterest hands. The reference PNGs come from
//   .venv/bin/python clean_reference.py photos/clean_reference <the darkened copies named below>
// The photos are personal test data, never app assets.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:card304/clean.dart';
import 'package:card304/detector.dart';
import 'package:flutter_test/flutter_test.dart';

/// RGBA bytes and size of an image file, decoded as the app decodes photos.
Future<({Uint8List rgba, int width, int height})> pixelsOf(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final size = (width: image.width, height: image.height);
  image.dispose();
  return (
    rgba: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    width: size.width,
    height: size.height,
  );
}

/// A [width] x [height] RGBA photo of noisy grey.
Uint8List noisy(int width, int height) {
  final rgba = Uint8List(width * height * 4);
  for (var p = 0; p < rgba.length; p += 4) {
    final v = 20 + (p * 7919) % 40;
    rgba
      ..[p] = v
      ..[p + 1] = v
      ..[p + 2] = v
      ..[p + 3] = 255;
  }
  return rgba;
}

void main() {
  test(
    'a large photo is shrunk to the model input; a small one keeps its size',
    () {
      final large = cleanForCounting(noisy(2560, 1440), 2560, 1440);
      expect((large.width, large.height), (inputSizes.last, 720));
      expect(large.rgba.length, inputSizes.last * 720 * 4);
      final small = cleanForCounting(noisy(900, 600), 900, 600);
      expect((small.width, small.height), (900, 600));
    },
  );

  test('the cleaned photo is opaque RGBA', () {
    final clean = cleanForCounting(noisy(300, 200), 300, 200);
    for (var p = 3; p < clean.rgba.length; p += 4) {
      expect(clean.rgba[p], 255);
    }
  });

  testWidgets('the clean-up matches the measured Python reference', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const copies = {
        '../photos/dark/px_40335556__jpg__x0.1.jpg':
            '../photos/clean_reference/px_40335556__jpg__x0.1.png',
        '../photos/pinterest/dark/pin_01344fd4a5ecc02d2cc80ca1032baef3__x0.1.jpg': '../photos/clean_reference/pin_01344fd4a5ecc02d2cc80ca1032baef3__x0.1.png',
        '../photos/pinterest/dark/pin_01344fd4a5ecc02d2cc80ca1032baef3__x0.05.jpg': '../photos/clean_reference/pin_01344fd4a5ecc02d2cc80ca1032baef3__x0.05.png',
      };
      for (final MapEntry(key: copy, value: reference) in copies.entries) {
        final photo = await pixelsOf(copy);
        final clean = cleanForCounting(photo.rgba, photo.width, photo.height);
        final want = await pixelsOf(reference);
        expect((clean.width, clean.height), (want.width, want.height));
        var difference = 0;
        for (var p = 0; p < want.rgba.length; p++) {
          difference += (clean.rgba[p] - want.rgba[p]).abs();
        }
        final mean = difference / want.rgba.length;
        // ignore: avoid_print
        print('$copy: mean difference ${mean.toStringAsFixed(2)}');
        expect(mean, lessThanOrEqualTo(1.5), reason: copy);
      }
    });
  }, tags: 'photos');
}
