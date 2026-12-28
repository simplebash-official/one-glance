// Runs the real model on the four reference photos and expects exactly what ../reference_onnx.py found.
import 'package:card304/detector.dart';
import 'package:card304/model_store.dart';
import 'package:card304/score.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Boxes of 1.png from ../reference_onnx.py (left, top, right, bottom in photo pixels).
const referenceBoxes1 = <String, List<double>>{
  '2C': [124.6, 82.1, 157.2, 151.1],
  '3H': [292.2, 44.0, 346.6, 107.5],
  '7H': [253.6, 34.6, 300.3, 102.7],
  '7S': [328.2, 436.0, 397.5, 490.8],
  '8S': [411.7, 137.4, 477.9, 189.4],
  '9C': [92.3, 103.9, 129.5, 170.8],
  '9S': [382.8, 107.5, 448.4, 163.9],
  'AH': [176.1, 55.1, 208.9, 122.1],
  'AS': [324.7, 64.9, 383.9, 124.2],
  'KC': [5.2, 164.4, 57.2, 231.3],
  'KH': [211.0, 44.7, 252.0, 113.7],
  'QC': [53.3, 136.1, 96.1, 197.0],
  'QS': [367.7, 78.9, 431.2, 134.2],
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const expected = <String, ({Set<String> cards, int total})>{
    '1.png': (
      cards: {
        '2C',
        '3H',
        '7H',
        '7S',
        '8S',
        '9C',
        '9S',
        'AH',
        'AS',
        'KC',
        'KH',
        'QC',
        'QS',
      },
      total: 72,
    ),
    '2.webp': (cards: {'10D', '2D', '3D', '5D', '5H', '6D', 'JH'}, total: 40),
    '3.webp': (
      cards: {'2C', '2D', '2S', '6C', 'JC', 'JD', 'JH', 'JS', 'KS'},
      total: 123,
    ),
    '4.webp': (
      cards: {
        '10C',
        '10S',
        '2D',
        '2H',
        '3D',
        '4D',
        '4H',
        '9C',
        '9S',
        'AH',
        'KD',
        'KS',
      },
      total: 77,
    ),
  };

  // Three rounds: a Pixel 9a once returned blank images intermittently, which a single pass can miss.
  testWidgets(
    'detector reproduces the Python reference on the four photos, every time',
    (tester) async {
      final models = await ModelStore.open();
      await models.download((_) {});
      final detector = await Detector.load(models);
      for (var round = 1; round <= 3; round++) {
        for (final entry in expected.entries) {
          final data = await rootBundle.load('test_assets/${entry.key}');
          final bytes = data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
          final stopwatch = Stopwatch()..start();
          final hands = <DetectedHand>[];
          var firstMs = 0;
          final photo = await DecodedPhoto.decode(bytes);
          await for (final hand in detector.detect(
            photo.rgba,
            photo.width,
            photo.height,
          )) {
            if (hands.isEmpty) firstMs = stopwatch.elapsedMilliseconds;
            hands.add(hand);
          }
          expect(hands.length, inputSizes.length, reason: entry.key);
          final hand = hands.last;
          final cards = hand.cards;
          expect(
            hands.first.cards.difference(cards),
            isEmpty,
            reason: '${entry.key} first result is part of the final one',
          );
          // ignore: avoid_print
          print(
            'PARITY round $round ${entry.key}: first $firstMs ms, all ${stopwatch.elapsedMilliseconds} ms, total ${PointRules.standard.totalOf(cards)}',
          );
          expect(cards, entry.value.cards, reason: '${entry.key} round $round');
          for (final box in hand.boxes.values) {
            expect(box.width, greaterThan(0), reason: entry.key);
            expect(box.height, greaterThan(0), reason: entry.key);
            expect(
              Rect.fromLTWH(
                0,
                0,
                hand.width.toDouble(),
                hand.height.toDouble(),
              ).contains(box.center),
              isTrue,
              reason: '${entry.key} box centre inside the photo',
            );
          }
          if (entry.key == '1.png') {
            for (final reference in referenceBoxes1.entries) {
              final box = hand.boxes[reference.key]!;
              final got = [box.left, box.top, box.right, box.bottom];
              for (var i = 0; i < 4; i++) {
                expect(
                  got[i],
                  closeTo(reference.value[i], 4),
                  reason: '1.png ${reference.key} box edge $i',
                );
              }
            }
          }
          expect(
            PointRules.standard.totalOf(cards),
            entry.value.total,
            reason: '${entry.key} round $round',
          );
        }
      }
    },
  );
}
