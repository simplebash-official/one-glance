import 'dart:ui' as ui;

import 'package:card304/detector.dart';
import 'package:card304/photo_overlay.dart';
import 'package:card304/score.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Zooms by [scale] about [focus], as a pinch there does.
Matrix4 zoomAbout(Offset focus, double scale) => Matrix4.identity()
  ..translateByDouble(focus.dx, focus.dy, 0, 1)
  ..scaleByDouble(scale, scale, 1, 1)
  ..translateByDouble(-focus.dx, -focus.dy, 0, 1);

void main() {
  const photoSize = Size(400, 200);
  const canvas = Size(400, 800);
  const label = Size(40, 16);
  // Two card corners 12 px apart, like a tight fan; a label is 40 px wide.
  const left = Rect.fromLTWH(100, 90, 20, 30);
  const right = Rect.fromLTWH(112, 92, 20, 30);

  test('the photo fits the canvas, centred', () {
    expect(
      fittedPhoto(photoSize, canvas),
      const Rect.fromLTWH(0, 300, 400, 200),
    );
  });

  test('a box grows with the zoom in place while its label keeps its size', () {
    final photo = fittedPhoto(photoSize, canvas);
    final still = boxOnScreen(left, photoSize, photo, Matrix4.identity());
    expect(still, const Rect.fromLTWH(100, 390, 20, 30));
    final zoomed = boxOnScreen(
      left,
      photoSize,
      photo,
      zoomAbout(still.center, 4),
    );
    expect(zoomed.center, still.center);
    expect(zoomed.size, const Size(80, 120));

    final bounds = Offset.zero & canvas;
    final before = placeLabels([('JS', still, label)], bounds);
    final after = placeLabels([('JS', zoomed, label)], bounds);
    expect(before['JS']!.size, label);
    expect(after['JS']!.size, label);
    expect(after['JS']!.bottom, zoomed.top);
  });

  test('labels that crowd each other get their own spot when zoomed', () {
    final photo = fittedPhoto(photoSize, canvas);
    // Labels may only sit inside the photo, as in the viewer.
    List<Rect> spots(Matrix4 zoom) {
      final bounds = MatrixUtils.transformRect(zoom, photo);
      final a = boxOnScreen(left, photoSize, photo, zoom);
      final b = boxOnScreen(right, photoSize, photo, zoom);
      final placed = placeLabels([('JS', a, label), ('9H', b, label)], bounds);
      return [a, b, placed['JS']!, placed['9H']!];
    }

    final [_, b1, _, nineStill] = spots(Matrix4.identity());
    // At 1x the second label is pushed far from its own box.
    expect(nineStill.bottom, isNot(b1.top));

    final [a4, b4, jackZoomed, nineZoomed] = spots(
      zoomAbout(const Offset(112, 405), 4),
    );
    expect(jackZoomed.bottom, a4.top);
    expect(nineZoomed.bottom, b4.top);
    expect(jackZoomed.overlaps(nineZoomed), isFalse);
  });

  testWidgets('pinching zooms the photo, not the box layer', (tester) async {
    tester.view.physicalSize = canvas;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final image = await tester.runAsync(() {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        Offset.zero & photoSize,
        Paint()..color = const Color(0xFF336633),
      );
      return recorder.endRecording().toImage(400, 200);
    });
    final zoom = TransformationController();
    addTearDown(zoom.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PhotoOverlay(
          image: image!,
          hand: const DetectedHand(
            width: 400,
            height: 200,
            boxes: {'JS': left, '9H': right},
          ),
          cards: const {'JS', '9H'},
          rules: PointRules.standard,
          zoom: zoom,
        ),
      ),
    );
    await tester.pumpAndSettle();
    zoom.value = zoomAbout(const Offset(112, 405), 4);
    await tester.pump();

    final photo = tester.getRect(find.byType(RawImage));
    expect(photo.width, 1600);
    final layer = find.descendant(
      of: find.byType(IgnorePointer),
      matching: find.byType(CustomPaint),
    );
    expect(tester.getRect(layer.first), Offset.zero & canvas);
    image.dispose();
  });
}
