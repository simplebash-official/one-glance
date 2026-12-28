// On the phone: cleaning dark photos (lib/clean.dart) gives the card counts the Mac measured, and
// how long it takes. Runs on every darkened Pinterest copy (180 hands at 0.2x, 0.1x, 0.05x light)
// and checks each against the cards the model found on the clean original
// (../photos/pinterest/expected.json). The photos are personal test data, never app assets.
// Build this test as a debug APK (`flutter build apk --debug --target
// integration_test/clean_device_test.dart`), install it with `adb install -r`, copy the photos into
// the app's own storage, launch the app and read `files/clean/results.txt` (`run-as
// com.simplebash.card304 cat files/clean/results.txt`); delete the copies afterwards
// (`run-as com.simplebash.card304 rm -r files/clean`).
//   for f in ../photos/pinterest/expected.json ../photos/pinterest/dark/*.jpg; do adb shell "run-as com.simplebash.card304 sh -c 'mkdir -p files/clean && cat > files/clean/$(basename $f)'" < $f; done
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:card304/clean.dart';
import 'package:card304/detector.dart';
import 'package:card304/model_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const String photoDir = '/data/user/0/com.simplebash.card304/files/clean';

/// What the Mac found on the same copies (clean_reference.py against the plain photo), per light
/// level: (found without cleaning, wrong without, found cleaned, wrong cleaned), out of 1902 cards.
const Map<String, (int, int, int, int)> mac = {
  'x0.2': (1637, 92, 1669, 93),
  'x0.1': (1357, 115, 1518, 111),
  'x0.05': (870, 85, 1154, 131),
};

class Tally {
  int want = 0, rawFound = 0, rawWrong = 0, cleanFound = 0, cleanWrong = 0;
  final List<int> cleanTimes = [];

  (int, int, int, int) get counts =>
      (rawFound, rawWrong, cleanFound, cleanWrong);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cleaning on the phone counts what the Mac measured', (
    tester,
  ) async {
    final results = File('$photoDir/results.txt');
    void log(String line) {
      results.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
      // ignore: avoid_print
      print('CLEAN $line');
    }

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
    expect(photos, hasLength(540));
    final models = await ModelStore.open();
    await models.download((_) {});
    final detector = await Detector.load(models);
    final tallies = {for (final level in mac.keys) level: Tally()};
    for (final photo in photos) {
      final name = photo.uri.pathSegments.last;
      final [stem, levelJpg] = name.split('__');
      final tally = tallies[levelJpg.replaceAll('.jpg', '')]!;
      final truth =
          ((expected['$stem.jpg'] as Map<String, dynamic>)['cards']
                  as Map<String, dynamic>)
              .keys
              .toSet();

      final codec = await ui.instantiateImageCodec(photo.readAsBytesSync());
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final rgba = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final (width, height) = (image.width, image.height);
      image.dispose();

      final raw = (await detector.detect(rgba, width, height).last).cards;
      final watch = Stopwatch()..start();
      final clean = cleanForCounting(rgba, width, height);
      tally.cleanTimes.add(watch.elapsedMilliseconds);
      final cleaned =
          (await detector.detect(clean.rgba, clean.width, clean.height).last)
              .cards;

      tally
        ..want += truth.length
        ..rawFound += raw.intersection(truth).length
        ..rawWrong += raw.difference(truth).length
        ..cleanFound += cleaned.intersection(truth).length
        ..cleanWrong += cleaned.difference(truth).length;
      log(
        '$name ${width}x$height clean ${tally.cleanTimes.last} ms '
        'raw ${raw.intersection(truth).length}/${truth.length} '
        'w${raw.difference(truth).length} '
        'cleaned ${cleaned.intersection(truth).length}/${truth.length} '
        'w${cleaned.difference(truth).length}',
      );
    }
    for (final MapEntry(key: level, value: t) in tallies.entries) {
      t.cleanTimes.sort();
      log(
        'total $level raw ${t.rawFound}/${t.want} wrong ${t.rawWrong}, '
        'cleaned ${t.cleanFound}/${t.want} wrong ${t.cleanWrong}, '
        'clean median ${t.cleanTimes[t.cleanTimes.length ~/ 2]} ms '
        'max ${t.cleanTimes.last} ms',
      );
    }
    for (final MapEntry(key: level, value: t) in tallies.entries) {
      expect(t.counts, mac[level], reason: level);
    }
  });
}
