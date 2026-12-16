import 'dart:typed_data';
import 'dart:ui';

import 'package:card304/detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('letterboxGeometry matches reference_onnx.py for the four photos', () {
    // (photo width, height, size) -> (scaled width, scaled height, padX, padY), computed by the Python reference.
    final cases = <(int, int, int, Letterbox)>[
      (574, 535, 960, (width: 960, height: 895, padX: 0, padY: 32)),
      (574, 535, 1280, (width: 1280, height: 1193, padX: 0, padY: 43)),
      (736, 736, 960, (width: 960, height: 960, padX: 0, padY: 0)),
      (736, 736, 1280, (width: 1280, height: 1280, padX: 0, padY: 0)),
      (736, 981, 960, (width: 720, height: 960, padX: 120, padY: 0)),
      (736, 981, 1280, (width: 960, height: 1280, padX: 160, padY: 0)),
      (900, 1200, 960, (width: 720, height: 960, padX: 120, padY: 0)),
      (900, 1200, 1280, (width: 960, height: 1280, padX: 160, padY: 0)),
    ];
    for (final (width, height, size, expected) in cases) {
      test('${width}x$height at $size', () {
        expect(letterboxGeometry(width, height, size), expected);
      });
    }
  });

  group('letterboxToChw', () {
    const grey = 114 / 255;

    test(
      'pads with grey and bilinearly enlarges a 2x1 photo into a 4x4 square',
      () {
        // red, blue; enlarged to 4x2 and centred with one grey row above and below
        final rgba = Uint8List.fromList([255, 0, 0, 255, 0, 0, 255, 255]);
        final chw = letterboxToChw(rgba, 2, 1, 4);
        const plane = 16;
        expect(chw.length, 3 * plane);
        for (var c = 0; c < 3; c++) {
          for (final x in [0, 1, 2, 3]) {
            expect(chw[c * plane + x], closeTo(grey, 1e-6)); // top pad row
            expect(
              chw[c * plane + 12 + x],
              closeTo(grey, 1e-6),
            ); // bottom pad row
          }
        }
        // photo rows 1 and 2: red fades to blue, edges clamped
        for (final row in [1, 2]) {
          expect(chw.sublist(row * 4, row * 4 + 4), [
            1.0,
            0.75,
            0.25,
            0.0,
          ]); // red plane
          expect(chw.sublist(plane + row * 4, plane + row * 4 + 4), [
            0.0,
            0.0,
            0.0,
            0.0,
          ]); // green
          expect(chw.sublist(2 * plane + row * 4, 2 * plane + row * 4 + 4), [
            0.0,
            0.25,
            0.75,
            1.0,
          ]); // blue
        }
      },
    );

    test('a uniform photo stays uniform and fills the whole square', () {
      final rgba = Uint8List(4 * 3 * 3);
      for (var i = 0; i < 9; i++) {
        rgba.setRange(4 * i, 4 * i + 4, [51, 102, 153, 255]);
      }
      final chw = letterboxToChw(rgba, 3, 3, 6);
      expect(chw.sublist(0, 36).every((v) => (v - 0.2).abs() < 1e-6), isTrue);
      expect(chw.sublist(36, 72).every((v) => (v - 0.4).abs() < 1e-6), isTrue);
      expect(chw.sublist(72, 108).every((v) => (v - 0.6).abs() < 1e-6), isTrue);
    });
  });

  group('decodeBest on a [4 box values + 4 classes][4 anchors] output', () {
    const anchors = 4;
    const classCount = 4;
    const size = 100; // boxes are fractions of a 100 x 100 input
    Float32List emptyOutput() => Float32List((4 + classCount) * anchors);

    void setScore(Float32List out, int classIndex, int anchor, double score) {
      out[(4 + classIndex) * anchors + anchor] = score;
    }

    void setBox(
      Float32List out,
      int anchor,
      double cx,
      double cy,
      double w,
      double h,
    ) {
      out[anchor] = cx / size;
      out[anchors + anchor] = cy / size;
      out[2 * anchors + anchor] = w / size;
      out[3 * anchors + anchor] = h / size;
    }

    void expectRect(Rect got, Rect want) {
      expect(got.left, closeTo(want.left, 1e-4));
      expect(got.top, closeTo(want.top, 1e-4));
      expect(got.right, closeTo(want.right, 1e-4));
      expect(got.bottom, closeTo(want.bottom, 1e-4));
    }

    test(
      'finds classes at or above the threshold, with boxes in input pixels',
      () {
        final out = emptyOutput();
        setBox(out, 0, 80, 50, 20, 10);
        setScore(out, 1, 0, 0.9);
        setBox(out, 1, 10, 10, 4, 4);
        setScore(out, 2, 1, 0.25); // exactly the threshold counts
        final best = decodeBest(out, anchors, classCount, size);
        expect(best.keys, {1, 2});
        expect(best[1]!.score, closeTo(0.9, 1e-6));
        expectRect(best[1]!.box, const Rect.fromLTRB(70, 45, 90, 55));
        expectRect(best[2]!.box, const Rect.fromLTRB(8, 8, 12, 12));
      },
    );

    test('ignores a class below the threshold', () {
      final out = emptyOutput();
      setScore(out, 3, 2, 0.24);
      setScore(out, 0, 2, 0.1);
      expect(decodeBest(out, anchors, classCount, size), isEmpty);
    });

    test('only the best class of an anchor counts', () {
      final out = emptyOutput();
      setScore(out, 0, 3, 0.5);
      setScore(out, 1, 3, 0.9);
      expect(decodeBest(out, anchors, classCount, size).keys, {1});
    });

    test('keeps the box of the highest scoring anchor of a class', () {
      final out = emptyOutput();
      setBox(out, 0, 20, 20, 10, 10);
      setScore(out, 2, 0, 0.4);
      setBox(out, 1, 60, 60, 10, 10);
      setScore(out, 2, 1, 0.8);
      setBox(out, 2, 90, 90, 10, 10);
      setScore(out, 2, 2, 0.5);
      final best = decodeBest(out, anchors, classCount, size);
      expect(best[2]!.score, closeTo(0.8, 1e-6));
      expectRect(best[2]!.box, const Rect.fromLTRB(55, 55, 65, 65));
    });
  });

  group('toPhotoBox undoes the letterbox', () {
    test('a portrait photo with side padding', () {
      // 736x981 at 960: scale 0.9786, padX 120, so the padded content spans x 120..840
      final box = toPhotoBox(
        const Rect.fromLTRB(120, 0, 840, 960),
        736,
        981,
        960,
      );
      expect(box.left, closeTo(0, 1e-6));
      expect(box.top, closeTo(0, 1e-6));
      expect(box.right, closeTo(736, 0.5));
      expect(box.bottom, closeTo(981, 1e-6));
    });

    test('a landscape photo with top padding', () {
      // 574x535 at 960: scale 1.6725, padY 32
      final box = toPhotoBox(
        const Rect.fromLTRB(0, 32, 960, 927),
        574,
        535,
        960,
      );
      expect(box.left, closeTo(0, 1e-6));
      expect(box.top, closeTo(0, 1e-6));
      expect(box.right, closeTo(574, 1e-6));
      expect(box.bottom, closeTo(535, 0.5));
    });
  });
}
