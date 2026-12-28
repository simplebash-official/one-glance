// The wavy progress bar of Android's media player, in the style of Material 3 Expressive (Flutter
// has none): a wave that travels, a gap, a round thumb where the progress is, a gap, the flat rest
// of the track and a dot at its end. Wave sizes and timing are the Compose defaults.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const double _height = 10;
const double _stroke = 4;
const double _wavelength = 40;
const double _gap = 4;
const double _dot = 4;
const double _thumb = 10;

class WavyBar extends StatefulWidget {
  const WavyBar({
    super.key,
    required this.value,
    required this.color,
    required this.track,
  });

  /// 0 to 1.
  final double value;
  final Color color;
  final Color track;

  @override
  State<WavyBar> createState() => _WavyBarState();
}

class _WavyBarState extends State<WavyBar> with SingleTickerProviderStateMixin {
  /// One turn moves the wave by one wavelength.
  late final AnimationController _travel = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _travel.stop();
    } else if (!_travel.isAnimating) {
      _travel.repeat();
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value.clamp(0.0, 1.0);
    // Flat at the very start and near the end, as on Android.
    final wavy = value > 0.1 && value < 0.95;
    return Semantics(
      label: 'Download progress',
      value: '${(value * 100).floor()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: wavy ? 1 : 0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        builder: (context, amplitude, _) => CustomPaint(
          size: const Size(double.infinity, _height),
          painter: _WavyPainter(
            travel: _travel,
            value: value,
            amplitude: amplitude,
            color: widget.color,
            track: widget.track,
          ),
        ),
      ),
    );
  }
}

class _WavyPainter extends CustomPainter {
  _WavyPainter({
    required this.travel,
    required this.value,
    required this.amplitude,
    required this.color,
    required this.track,
  }) : super(repaint: travel);

  final Animation<double> travel;
  final double value;
  final double amplitude;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    const cap = _stroke / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;

    // The thumb stays inside the bar, and its centre marks the progress.
    final at = _thumb / 2 + (size.width - _thumb) * value;
    // From the thumb's centre to where a line's centre may start, so the gap shows past its cap.
    const clear = _thumb / 2 + _gap + cap;

    final end = at - clear;
    if (end > cap) {
      final swing = (size.height - _stroke) / 2 * amplitude;
      double y(double x) =>
          mid +
          swing * math.sin(2 * math.pi * (x / _wavelength - travel.value));
      final wave = Path()..moveTo(cap, y(cap));
      for (var x = cap + 1; x < end; x += 1) {
        wave.lineTo(x, y(x));
      }
      wave.lineTo(end, y(end));
      canvas.drawPath(wave, line..color = color);
    }

    final from = at + clear;
    if (from < size.width - cap) {
      canvas.drawLine(
        Offset(from, mid),
        Offset(size.width - cap, mid),
        line..color = track,
      );
    }
    if (value < 1) {
      canvas.drawCircle(
        Offset(size.width - _dot / 2, mid),
        _dot / 2,
        Paint()..color = color,
      );
    }
    canvas.drawCircle(Offset(at, mid), _thumb / 2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavyPainter old) =>
      old.value != value ||
      old.amplitude != amplitude ||
      old.color != color ||
      old.track != track;
}
