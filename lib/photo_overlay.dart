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

/// The photo with a box and a "K, club, 3" label over each card in [cards]: lime for cards that
/// score, white for the rest. Boxes that were not there before pop in.
///
/// With [zoom] the photo fills the space and can be pinched and dragged. Only the photo zooms: each
/// box follows its card, but box lines and labels keep their size and stay sharp, so cards that
/// sit close together pull apart and their labels get room. Without [zoom] it is a still photo.
class PhotoOverlay extends StatefulWidget {
  const PhotoOverlay({
    super.key,
    required this.image,
    required this.hand,
    required this.cards,
    required this.rules,
    required this.zoom,
  });

  final ui.Image image;
  final DetectedHand hand;

  /// Only these cards get a box, so a card left out loses its box too.
  final Set<String> cards;
  final PointRules rules;
  final TransformationController? zoom;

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

  _BoxPainter _painter(Listenable repaint, Matrix4 Function() zoom) {
    final hand = widget.hand;
    return _BoxPainter(
      boxes: {for (final card in _shown) card: hand.boxes[card]!},
      fresh: _fresh,
      pop: _popping,
      repaint: repaint,
      zoom: zoom,
      photoSize: Size(hand.width.toDouble(), hand.height.toDouble()),
      rules: widget.rules,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hand = widget.hand;
    final photo = AspectRatio(
      aspectRatio: hand.width / hand.height,
      child: RawImage(image: widget.image, fit: BoxFit.fill),
    );
    final zoom = widget.zoom;
    if (zoom == null) {
      return AspectRatio(
        aspectRatio: hand.width / hand.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            photo,
            RepaintBoundary(
              child: CustomPaint(painter: _painter(_popping, Matrix4.identity)),
            ),
          ],
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        InteractiveViewer(
          transformationController: zoom,
          maxScale: 8,
          child: Center(child: photo),
        ),
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _painter(
                Listenable.merge([_popping, zoom]),
                () => zoom.value,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The photo full screen, to pinch and drag, so close cards and their labels can be read.
class PhotoViewer extends StatefulWidget {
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
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  final TransformationController _zoom = TransformationController();

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Stack(
        children: [
          Positioned.fill(
            child: PhotoOverlay(
              image: widget.image,
              hand: widget.hand,
              cards: widget.cards,
              rules: widget.rules,
              zoom: _zoom,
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

/// Where a photo of [photoSize] sits, whole and centred, in a canvas of [canvas] before zooming.
Rect fittedPhoto(Size photoSize, Size canvas) => Alignment.center.inscribe(
  applyBoxFit(BoxFit.contain, photoSize, canvas).destination,
  Offset.zero & canvas,
);

/// [box] (photo pixels) on the canvas: placed into [photo], then moved and scaled by [zoom].
Rect boxOnScreen(Rect box, Size photoSize, Rect photo, Matrix4 zoom) {
  final scale = photo.width / photoSize.width;
  return MatrixUtils.transformRect(
    zoom,
    Rect.fromLTRB(
      photo.left + box.left * scale,
      photo.top + box.top * scale,
      photo.left + box.right * scale,
      photo.top + box.bottom * scale,
    ),
  );
}

/// Places a label of the given size for each box, most important first: above the box, then
/// higher, then below it, never over a label placed earlier and never outside [bounds]. With no
/// free spot a label sits inside the top edge of its box.
Map<String, Rect> placeLabels(
  List<(String card, Rect box, Size label)> ordered,
  Rect bounds,
) {
  final placed = <String, Rect>{};
  for (final (card, box, label) in ordered) {
    final width = label.width;
    final height = label.height;
    final left = math.min(
      math.max(box.left, bounds.left),
      bounds.right - width,
    );
    final tops = [
      box.top - height,
      box.top - 2 * height - 2,
      box.top - 3 * height - 4,
      box.bottom + 2,
    ];
    Rect? spot;
    for (final top in tops) {
      final candidate = Rect.fromLTWH(left, top, width, height);
      final inside = top >= bounds.top && top + height <= bounds.bottom;
      if (inside && !placed.values.any(candidate.overlaps)) {
        spot = candidate;
        break;
      }
    }
    placed[card] =
        spot ??
        Rect.fromLTWH(left, math.max(box.top, bounds.top), width, height);
  }
  return placed;
}

class _BoxPainter extends CustomPainter {
  _BoxPainter({
    required this.boxes,
    required this.fresh,
    required this.pop,
    required Listenable repaint,
    required this.zoom,
    required this.photoSize,
    required this.rules,
  }) : super(repaint: repaint);

  final Map<String, Rect> boxes;
  final Set<String> fresh;
  final Animation<double> pop;

  /// The viewer's pinch and drag; the still photo passes [Matrix4.identity].
  final Matrix4 Function() zoom;
  final Size photoSize;
  final PointRules rules;

  static const Color _plain = Color(0xE6FFFFFF);
  static const Color _halo = Color(0x8C000000);

  @override
  void paint(Canvas canvas, Size size) {
    final photo = fittedPhoto(photoSize, size);
    final matrix = zoom();
    // Sized from the photo before zooming, so lines and labels keep their size while zooming.
    final stroke = (photo.width * 0.005).clamp(1.5, 3.0).toDouble();
    final fontSize = (photo.width * 0.03).clamp(9.0, 15.0).toDouble();
    final visible = MatrixUtils.transformRect(
      matrix,
      photo,
    ).intersect(Offset.zero & size);
    if (visible.isEmpty) return;
    canvas.clipRect(visible);

    final rects = {
      for (final entry in boxes.entries)
        entry.key: boxOnScreen(entry.value, photoSize, photo, matrix),
    }..removeWhere((_, rect) => !rect.overlaps(visible));
    // Cards worth points are drawn last so they sit on top, and their labels are placed first.
    final cards = rects.keys.toList()
      ..sort((a, b) {
        final byPoints = rules.pointsOf(a).compareTo(rules.pointsOf(b));
        return byPoints != 0
            ? byPoints
            : boxes[a]!.left.compareTo(boxes[b]!.left);
      });
    final t = pop.value;
    double alphaOf(String card) =>
        fresh.contains(card) ? t.clamp(0.0, 1.0) : 1.0;
    for (final card in cards) {
      final grow = fresh.contains(card) ? 1.4 - 0.4 * t : 1.0;
      final alpha = alphaOf(card);
      final rect = rects[card]!;
      final outline = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: rect.center,
          width: rect.width * grow,
          height: rect.height * grow,
        ),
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
    final pills = {
      for (final card in cards.reversed)
        card: _Pill(card, rules.pointsOf(card), fontSize),
    };
    final spots = placeLabels([
      for (final MapEntry(key: card, value: pill) in pills.entries)
        (card, rects[card]!, pill.size),
    ], visible);
    for (final MapEntry(key: card, value: pill) in pills.entries) {
      pill.paint(canvas, spots[card]!, _colorOf(card), alphaOf(card));
      pill.dispose();
    }
  }

  Color _colorOf(String card) =>
      rules.pointsOf(card) > 0 ? Accent.lime : _plain;

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.photoSize != photoSize ||
      old.rules != rules ||
      !setEquals(old.fresh, fresh) ||
      !mapEquals(old.boxes, boxes);
}

/// The "K, club, 3" pill of one card, laid out at one font size.
class _Pill {
  _Pill(this.card, int points, this.fontSize)
    : _rank = _layout(rankOf(card), fontSize),
      _points = _layout(' $points', fontSize);

  final String card;
  final double fontSize;
  final TextPainter _rank;
  final TextPainter _points;

  static TextPainter _layout(String text, double fontSize) => TextPainter(
    text: TextSpan(
      text: text,
      style: AppText.style(fontSize, 700).copyWith(color: Accent.onAccent),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  double get _suitSize => fontSize * 0.85;
  double get _suitGap => fontSize * 0.08;
  double get _padX => fontSize * 0.5;
  double get _padY => fontSize * 0.2;

  Size get size => Size(
    _rank.width + _suitGap + _suitSize + _points.width + 2 * _padX,
    _rank.height + 2 * _padY,
  );

  void paint(Canvas canvas, Rect spot, Color color, double alpha) {
    if (alpha < 1) {
      canvas.saveLayer(spot, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(spot, Radius.circular(spot.height / 2)),
      Paint()..color = color,
    );
    final top = spot.top + _padY;
    var x = spot.left + _padX;
    _rank.paint(canvas, Offset(x, top));
    x += _rank.width + _suitGap;
    paintSuit(
      canvas,
      suitOf(card),
      Offset(x, top + (_rank.height - _suitSize) / 2),
      _suitSize,
      Accent.onAccent,
    );
    x += _suitSize;
    _points.paint(canvas, Offset(x, top));
    if (alpha < 1) canvas.restore();
  }

  void dispose() {
    _rank.dispose();
    _points.dispose();
  }
}
