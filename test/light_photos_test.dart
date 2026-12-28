// The light thresholds on real photos: every test photo is good light, and its darkened copies
// (../make_dark.py, run first) are dim at 0.2x light and dark at 0.05x and 0.02x. 0.1x straddles
// the two, as its card faces do (64..99). The photos are personal test data, never app assets.
import 'dart:io';

import 'package:card304/detector.dart';
import 'package:card304/light.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Light> lightOfFile(File file) async {
  final photo = await DecodedPhoto.decode(file.readAsBytesSync());
  final light = photo.light;
  photo.image.dispose();
  return light;
}

Iterable<File> filesIn(String dir) =>
    Directory(dir)
        .listSync()
        .whereType<File>()
        .where((f) => !f.path.endsWith('.json'));

void main() {
  testWidgets('the test photos are good light; their dark copies are not', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final originals = [
        ...filesIn('../photos'),
        ...filesIn('../photos/extra'),
      ];
      expect(originals, hasLength(27));
      for (final file in originals) {
        expect(await lightOfFile(file), Light.good, reason: file.path);
      }
      final copies = filesIn('../photos/dark').toList();
      expect(copies, hasLength(27 * 4));
      for (final file in copies) {
        final want = switch (file.path.split('__x').last) {
          '0.2.jpg' => {Light.dim},
          '0.1.jpg' => {Light.dim, Light.dark},
          '0.05.jpg' || '0.02.jpg' => {Light.dark},
          final other => throw StateError('Unknown darkening $other'),
        };
        expect(want, contains(await lightOfFile(file)), reason: file.path);
      }
    });
  }, tags: 'photos');
}
