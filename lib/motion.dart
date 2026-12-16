// Small motion pieces, after pos/accountant-mobile. Each one honours the phone's "remove
// animations" setting by showing the end state at once.
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Makes any widget tappable with a small press-scale response.
///
/// The press shows the moment the finger lands, and lifts once the finger moves far enough to be a
/// scroll. When pressables nest, only the innermost one under the finger presses.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.semanticLabel,
    this.selected,
  });

  /// Null disables the press and the tap.
  final VoidCallback? onTap;
  final Widget child;

  /// For a child with no readable text of its own.
  final String? semanticLabel;

  /// For toggles: whether it is on.
  final bool? selected;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  /// The pointer an inner pressable already took. Hit testing visits the innermost listener first,
  /// so outer pressables see it claimed and skip it.
  static int? _claimedPointer;

  bool _pressed = false;
  int? _pointer;
  Offset _origin = Offset.zero;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _down(PointerDownEvent event) {
    if (widget.onTap == null || _claimedPointer == event.pointer) return;
    _claimedPointer = event.pointer;
    _pointer = event.pointer;
    _origin = event.position;
    _set(true);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer == _pointer &&
        (event.position - _origin).distance > kTouchSlop) {
      _release();
    }
  }

  void _end(PointerEvent event) {
    if (event.pointer == _pointer) _release();
  }

  void _release() {
    _pointer = null;
    _set(false);
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _end,
        onPointerCancel: _end,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed && !still ? 0.97 : 1,
            duration: _pressed ? Motion.press : Motion.fast,
            curve: _pressed ? Motion.out : Motion.spring,
            // A label of its own describes the whole button, so its parts are not read out too.
            child: widget.semanticLabel == null
                ? widget.child
                : ExcludeSemantics(child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Fades and lifts [child] into place once, [index] stagger steps after it is first built.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final delay = Motion.stagger * widget.index;
    final total = Motion.enter + delay;
    _controller = AnimationController(vsync: this, duration: total);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: Motion.out,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _progress,
      child: AnimatedBuilder(
        animation: _progress,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, Motion.rise * (1 - _progress.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Counts up from zero when first shown, then glides from the old value to each new one.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.builder});

  final int value;
  final Widget Function(BuildContext context, int value) builder;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return builder(context, value);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: Motion.count,
        curve: Motion.out,
        builder: (context, current, _) => builder(context, current.round()),
      ),
    );
  }
}

/// A block with a highlight sliding across it, for things still loading.
class Shimmer extends StatefulWidget {
  const Shimmer({
    super.key,
    required this.color,
    required this.highlight,
    required this.child,
  });

  final Color color;
  final Color highlight;

  /// Gives the size and shape; it is painted over by the shimmer.
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => LinearGradient(
              colors: [widget.color, widget.highlight, widget.color],
              stops: const [0, 0.5, 1],
              transform: _Slide(_controller.value),
            ).createShader(bounds),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.progress);

  final double progress;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (progress * 2 - 1), 0, 0);
}

/// Turns [child] round and round, for busy indicators.
class Spin extends StatefulWidget {
  const Spin({super.key, required this.child});

  final Widget child;

  @override
  State<Spin> createState() => _SpinState();
}

class _SpinState extends State<Spin> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.spin,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: RotationTransition(turns: _controller, child: widget.child),
  );
}

/// A page that fades and rises in on the spring, for every push in the app.
class RisePageRoute<T> extends PageRouteBuilder<T> {
  RisePageRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: Motion.enter,
        reverseTransitionDuration: Motion.base,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Motion.out,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}
