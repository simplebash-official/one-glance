// Runs the app's detector on the downloaded photos and expects what ../make_expected.py found
// (../photos/extra/expected.json). Needs a real phone: the emulator's GPU gives wrong results.
// The photos are personal test data, never app assets. Build this test as a debug APK
// (`flutter build apk --debug --target integration_test/extra_parity_test.dart`), install it with
// `adb install -r`, copy the photos into the app's own storage, launch the app and read
// `adb logcat | grep EXTRA`; delete the copies afterwards (`run-as com.simplebash.card304 rm -r files/extra`).
//   for f in ../photos/extra/*; do adb shell "run-as com.simplebash.card304 sh -c 'mkdir -p files/extra && cat > files/extra/$(basename $f)'" < $f; done
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:card304/detector.dart';
import 'package:card304/model_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const String photoDir = '/data/user/0/com.simplebash.card304/files/extra';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'detector finds what the Python reference found on every pushed photo',
    (tester) async {
      final expected = jsonDecode(
        File('$photoDir/expected.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final photos =
          Directory(photoDir)
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.jpg'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      expect(photos, isNotEmpty);
      final models = await ModelStore.open();
      await models.download((_) {});
      final detector = await Detector.load(models);
      final problems = <String>[];
      for (final photo in photos) {
        final name = photo.uri.pathSegments.last;
        final want = expected[name] as Map<String, dynamic>;
        final wantWidth = want['width'] as int;
        final wantHeight = want['height'] as int;
        final wantCards = (want['cards'] as Map<String, dynamic>)
            .cast<String, List<dynamic>>();
        final decoded = await DecodedPhoto.decode(photo.readAsBytesSync());
        final hand = await detector
            .detect(decoded.rgba, decoded.width, decoded.height)
            .last;
        expect(
          (hand.width, hand.height),
          (wantWidth, wantHeight),
          reason: name,
        );
        // 4 px at the largest model input, in pixels of the photo.
        final tolerance =
            4 *
            math.max(
              1.0,
              1 / letterboxScale(wantWidth, wantHeight, inputSizes.last),
            );
        if (!hand.cards.containsAll(wantCards.keys) ||
            !wantCards.keys.toSet().containsAll(hand.cards)) {
          problems.add(
            '$name: missing ${wantCards.keys.toSet().difference(hand.cards)}, '
            'extra ${hand.cards.difference(wantCards.keys.toSet())}',
          );
          continue;
        }
        for (final entry in wantCards.entries) {
          final box = hand.boxes[entry.key]!;
          final got = [box.left, box.top, box.right, box.bottom];
          for (var i = 0; i < 4; i++) {
            final error = (got[i] - (entry.value[i] as num)).abs();
            if (error > tolerance) {
              problems.add(
                '$name ${entry.key} edge $i off by ${error.toStringAsFixed(1)} px',
              );
            }
          }
        }
        // ignore: avoid_print
        print(
          'EXTRA $name ${hand.width}x${hand.height}: ${hand.cards.length} cards',
        );
      }
      // ignore: avoid_print
      print(
        'EXTRA problems: ${problems.isEmpty ? 'none' : problems.join('; ')}',
      );
      expect(problems, isEmpty);
    },
  );
}
