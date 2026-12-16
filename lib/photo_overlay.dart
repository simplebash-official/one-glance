import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'detector.dart';
import 'score.dart';
import 'theme.dart';
import 'widgets.dart';

/// How a new box pops onto the photo: from 1.4x its size down to its place.
const Curve _pop = Cubic(0.34, 1.45, 0.64, 1);
const Duration _popTime = Duration(milliseconds: 450);

/// The photo with a box and a "K♣ 3" label over each card in [cards]: lime for cards that score,
/// white for the rest. Boxes that were not there before pop in.
class PhotoOverlay extends StatefulWidget {
  const PhotoOverlay({
    super.key,
    required this.image,
    required this.hand,
    required this.cards,
    required this.rules,
  });

  final ui.Image image;
  final DetectedHand hand;

  /// Only these cards get a box, so a card left out loses its box too.
  final Set<String> cards;
  final PointRules rules;

  @override
  State<PhotoOverlay> createState() => _PhotoOverlayState();
}

class _PhotoOverlayState extends State<PhotoOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _popTime,
  );
  late final CurvedAnimation _popping = CurvedAnimation(
    parent: _controller,
    curve: _pop,
  );
  Set<String> _shown = {};
  Set<String> _fresh = {};

  Set<String> get _boxed =>
      widget.cards.where(widget.hand.boxes.containsKey).toSet();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown.isEmpty) _show(_boxed);
  }

  @override
  void didUpdateWidget(PhotoOverlay old) {
    super.didUpdateWidget(old);
    final boxed = _boxed;
    if (!setEquals(boxed, _shown)) _show(boxed);
  }

  void _show(Set<String> boxed) {
    _fresh = boxed.difference(_shown);
    _shown = boxed;
    if (_fresh.isEmpty) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _popping.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hand = widget.hand;
    return AspectRatio(
      aspectRatio: hand.width / hand.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RawImage(image: widget.image, fit: BoxFit.fill),
          RepaintBoundary(
            child: CustomPaint(
              painter: _BoxPainter(
                boxes: {for (final card in _shown) card: hand.boxes[card]!},
                fresh: _fresh,
                pop: _popping,
                photoSize: Size(hand.width.toDouble(), hand.height.toDouble()),
                rules: widget.rules,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The photo full screen, to pinch and drag, so overlapping labels can be read.
class PhotoViewer extends StatelessWidget {
  const PhotoViewer({
    super.key,
    required this.image,
    required this.hand,
    required this.cards,
    required this.rules,
  });

  final ui.Image image;
  final DetectedHand hand;
  final Set<String> cards;
  final PointRules rules;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Stack(
        children: [
          InteractiveViewer(
            maxScale: 8,
            child: Center(
              child: PhotoOverlay(
                image: image,
                hand: hand,
                cards: cards,
                rules: rules,
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: MediaQuery.paddingOf(context).top + 12,
            child: CircleButton(
              icon: AppIcon.back,
              label: 'Back',
              onTap: () => Navigator.of(context).pop(),
              size: 44,
              background: const Color(0xCC262626),
              color: const Color(0xFFF4F4F2),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter({
    required this.boxes,
    required this.fresh,
    required this.pop,
    required this.photoSize,
    required this.rules,
  }) : super(repaint: pop);

  final Map<String, Rect> boxes;
  final Set<String> fresh;
  final Animation<double> pop;
  final Size photoSize;
  final PointRules rules;

  static const Color _plain = Color(0xE6FFFFFF);
  static const Color _halo = Color(0x8C000000);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / photoSize.width;
    final stroke = (size.width * 0.005).clamp(1.5, 3.0).toDouble();
    final fontSize = (size.width * 0.03).clamp(9.0, 15.0).toDouble();
    canvas.clipRect(Offset.zero & size);

    // Cards worth points are drawn last so they sit on top, and their labels are placed first.
    final cards = boxes.keys.toList()
      ..sort((a, b) {
        final byPoints = rules.pointsOf(a).compareTo(rules.pointsOf(b));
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
    final t = pop.value;
    for (final card in cards) {
      final isFresh = fresh.contains(card);
      final grow = isFresh ? 1.4 - 0.4 * t : 1.0;
      final alpha = isFresh ? t.clamp(0.0, 1.0) : 1.0;
      final rect = rects[card]!;
      final shown = Rect.fromCenter(
        center: rect.center,
        width: rect.width * grow,
        height: rect.height * grow,
      );
      final outline = RRect.fromRectAndRadius(
        shown,
        Radius.circular(stroke * 3),
      );
      // A dark halo keeps lime and white boxes visible on light photos.
      canvas.drawRRect(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 2
          ..color = _halo.withValues(alpha: _halo.a * alpha),
      );
      final color = _colorOf(card);
      canvas.drawRRect(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = color.withValues(alpha: color.a * alpha),
      );
    }
    final placed = <Rect>[];
    for (final card in cards.reversed) {
      final alpha = fresh.contains(card) ? t.clamp(0.0, 1.0) : 1.0;
      _paintLabel(canvas, size, rects[card]!, card, fontSize, placed, alpha);
    }
  }

  Color _colorOf(String card) =>
      rules.pointsOf(card) > 0 ? Accent.lime : _plain;

  /// Draws the "K, club, 3" pill above the box, moving it up, then below the box, to avoid earlier labels.
  void _paintLabel(
    Canvas canvas,
    Size size,
    Rect rect,
    String card,
    double fontSize,
    List<Rect> placed,
    double alpha,
  ) {
    final ink = Accent.onAccent.withValues(alpha: alpha);
    final style = AppText.style(fontSize, 700).copyWith(color: ink);
    TextPainter painter(String text) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final rank = painter(rankOf(card));
    final points = painter(' ${rules.pointsOf(card)}');
    final suitSize = fontSize * 0.85;
    final suitGap = fontSize * 0.08;
    final padX = fontSize * 0.5;
    final padY = fontSize * 0.2;
    final width = rank.width + suitGap + suitSize + points.width + 2 * padX;
    final height = rank.height + 2 * padY;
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
    final color = _colorOf(card);
    canvas.drawRRect(
      RRect.fromRectAndRadius(label, Radius.circular(height / 2)),
      Paint()..color = color.withValues(alpha: color.a * alpha),
    );
    final top = label.top + padY;
    var x = label.left + padX;
    rank.paint(canvas, Offset(x, top));
    x += rank.width + suitGap;
    paintSuit(
      canvas,
      suitOf(card),
      Offset(x, top + (rank.height - suitSize) / 2),
      suitSize,
      ink,
    );
    x += suitSize;
    points.paint(canvas, Offset(x, top));
    rank.dispose();
    points.dispose();
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.photoSize != photoSize ||
      old.rules != rules ||
      !setEquals(old.fresh, fresh) ||
      !mapEquals(old.boxes, boxes);
}
