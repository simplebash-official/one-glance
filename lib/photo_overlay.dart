import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'card_style.dart';
import 'detector.dart';
import 'score.dart';

/// The photo with a rounded box and a "K♣ 3" label drawn over each card in [cards].
class PhotoOverlay extends StatelessWidget {
  const PhotoOverlay({
    super.key,
    required this.photo,
    required this.hand,
    required this.cards,
  });

  final Uint8List photo;
  final DetectedHand hand;

  /// Only these cards get a box, so a card the user deleted loses its box too.
  final Set<String> cards;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: hand.width / hand.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(photo, fit: BoxFit.fill),
          CustomPaint(
            painter: _BoxPainter(
              boxes: {
                for (final entry in hand.boxes.entries)
                  if (cards.contains(entry.key)) entry.key: entry.value,
              },
              photoSize: Size(hand.width.toDouble(), hand.height.toDouble()),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full screen photo that can be pinched and dragged, so overlapping labels can be read.
class PhotoViewer extends StatelessWidget {
  const PhotoViewer({
    super.key,
    required this.photo,
    required this.hand,
    required this.cards,
  });

  final Uint8List photo;
  final DetectedHand hand;
  final Set<String> cards;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: InteractiveViewer(
        maxScale: 8,
        child: Center(
          child: PhotoOverlay(photo: photo, hand: hand, cards: cards),
        ),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter({required this.boxes, required this.photoSize});

  final Map<String, Rect> boxes;
  final Size photoSize;

  static const Color _scoring = Color(0xFF00A844);
  static const Color _plain = Color(0xFF607D8B);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / photoSize.width;
    final stroke = (size.width * 0.004).clamp(1.5, 3.0).toDouble();
    final fontSize = (size.width * 0.03).clamp(9.0, 15.0).toDouble();
    canvas.clipRect(Offset.zero & size);

    // Cards worth points are drawn last so they sit on top, and their labels are placed first.
    final cards = boxes.keys.toList()
      ..sort((a, b) {
        final byPoints = pointsOf(a).compareTo(pointsOf(b));
        return byPoints != 0
            ? byPoints
            : boxes[a]!.left.compareTo(boxes[b]!.left);
      });
    final rects = {
      for (final card in cards)
        card: Rect.fromLTRB(
          boxes[card]!.left * scale,
          boxes[card]!.top * scale,
          boxes[card]!.right * scale,
          boxes[card]!.bottom * scale,
        ),
    };
    for (final card in cards) {
      final outline = RRect.fromRectAndRadius(
        rects[card]!,
        Radius.circular(stroke * 3),
      );
      // A white halo keeps the box visible on dark photos, the colour on light ones.
      canvas.drawRRect(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 2
          ..color = Colors.white70,
      );
      canvas.drawRRect(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = _colorOf(card),
      );
    }
    final placed = <Rect>[];
    for (final card in cards.reversed) {
      _paintLabel(canvas, size, rects[card]!, card, fontSize, placed);
    }
  }

  Color _colorOf(String card) => pointsOf(card) > 0 ? _scoring : _plain;

  /// Draws the "K♣ 3" pill above the box, moving it up, then below the box, to avoid earlier labels.
  void _paintLabel(
    Canvas canvas,
    Size size,
    Rect rect,
    String card,
    double fontSize,
    List<Rect> placed,
  ) {
    final text = TextPainter(
      text: TextSpan(
        text: '${cardText(card)} ${pointsOf(card)}',
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final padX = fontSize * 0.5;
    final padY = fontSize * 0.2;
    final width = text.width + 2 * padX;
    final height = text.height + 2 * padY;
    final left = math.min(math.max(rect.left, 0.0), size.width - width);
    final tops = [
      rect.top - height,
      rect.top - 2 * height - 2,
      rect.top - 3 * height - 4,
      rect.bottom + 2,
    ];
    Rect? label;
    for (final top in tops) {
      final candidate = Rect.fromLTWH(left, top, width, height);
      final inside = top >= 0 && top + height <= size.height;
      if (inside && !placed.any(candidate.overlaps)) {
        label = candidate;
        break;
      }
    }
    // No free spot: sit inside the top edge of the box.
    label ??= Rect.fromLTWH(left, math.max(rect.top, 0.0), width, height);
    placed.add(label);
    canvas.drawRRect(
      RRect.fromRectAndRadius(label, Radius.circular(height / 2)),
      Paint()..color = _colorOf(card),
    );
    text.paint(canvas, Offset(label.left + padX, label.top + padY));
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.photoSize != photoSize || !mapEquals(old.boxes, boxes);
}
