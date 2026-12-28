// The opening: five scoring cards fly in and turn over, the "Why 304" sum counts up, and the logo
// rises. It plays while the GPU models compile, and moves on once both are done. If the models are
// not on the phone yet, it moves on to the download screen instead.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../detector.dart';
import '../model_store.dart';
import '../motion.dart';
import '../score.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'download_screen.dart';
import 'home_screen.dart';

/// The whole opening, in milliseconds; every step below is placed on this timeline.
const int _total = 2000;

/// The five cards dealt, with the colour of their backs and point pills.
const List<(String, Color)> _deal = [
  ('JS', Accent.lime),
  ('9H', Accent.lavender),
  ('AD', Accent.sky),
  ('10C', Accent.paleLilac),
  ('KH', Accent.coral),
];

/// The "Why 304" chips: the scoring ranks of the standard game, which is where the name comes from.
const List<Color> _chipColors = Accent.tiles;

const Curve _fly = Cubic(0.34, 1.3, 0.64, 1);
const Curve _popIn = Cubic(0.34, 1.6, 0.64, 1);
const Curve _riseIn = Cubic(0.22, 1, 0.36, 1);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.store});

  final SettingsStore store;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  final Future<(ModelStore, Detector?)> _models = _loadModels();

  /// The detector is null while the models still have to be downloaded.
  static Future<(ModelStore, Detector?)> _loadModels() async {
    final models = await ModelStore.open();
    return (models, models.ready ? await Detector.load(models) : null);
  }

  Object? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final still = MediaQuery.disableAnimationsOf(context);
    final played = Completer<void>();
    _play.addStatusListener((status) {
      if (status == AnimationStatus.completed && !played.isCompleted) {
        played.complete();
      }
    });
    if (still) {
      _play.value = 1;
    } else {
      _play.forward();
      _glow.repeat(reverse: true);
    }
    // The logo is drawn from SVG: parse it now so it is ready when it pops in.
    final logo = SvgAssetLoader(logoAsset);
    svg.cache.putIfAbsent(logo.cacheKey(null), () => logo.loadBytes(null));
    _open(played.future);
  }

  Future<void> _open(Future<void> played) async {
    final ModelStore models;
    final Detector? detector;
    try {
      (models, detector) = await _models;
    } catch (error) {
      if (mounted) setState(() => _error = error);
      return;
    }
    await played;
    if (!mounted) return;
    if (detector != null) {
      _openHome(context, widget.store, detector);
      return;
    }
    final store = widget.store;
    Navigator.of(context).pushReplacement(
      RisePageRoute<void>(
        builder: (_) => DownloadScreen(
          models: models,
          onReady: (context, detector) => _openHome(context, store, detector),
        ),
      ),
    );
  }

  static void _openHome(
    BuildContext context,
    SettingsStore store,
    Detector detector,
  ) {
    Navigator.of(context).pushReplacement(
      RisePageRoute<void>(
        builder: (_) => HomeScreen(
          store: store,
          detect: detector.detect,
          pickPhoto: pickPhotoFor,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _play.dispose();
    _glow.dispose();
    super.dispose();
  }

  /// Progress of a step that starts at [start] ms and lasts [length] ms, through [curve].
  double _at(int start, int length, Curve curve) {
    final t = ((_play.value * _total - start) / length).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pad = MediaQuery.paddingOf(context);
    final shadow = BoxShadow(
      color: dark ? const Color(0x8C000000) : const Color(0x29141416),
      blurRadius: dark ? 28 : 24,
      offset: Offset(0, dark ? 12 : 10),
    );
    return Scaffold(
      body: AnimatedBuilder(
        animation: _play,
        builder: (context, _) {
          final top = pad.top;
          return LayoutBuilder(
            builder: (context, box) {
              final mid = box.maxWidth / 2;
              return Stack(
                children: [
                  Positioned(
                    left: mid - 140,
                    top: top + 72,
                    child: RepaintBoundary(
                      child: ScaleTransition(
                        scale: Tween(begin: 0.82, end: 1.0).animate(
                          CurvedAnimation(
                            parent: _glow,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: FadeTransition(
                          opacity: Tween(begin: 0.45, end: 1.0).animate(_glow),
                          child: Container(
                            width: 280,
                            height: 280,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Accent.lime.withValues(
                                    alpha: dark ? 0.30 : 0.75,
                                  ),
                                  Accent.lime.withValues(alpha: 0),
                                ],
                                stops: const [0, 0.68],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (final (i, (card, color)) in _deal.indexed)
                    Positioned(
                      left: mid - 42,
                      top: top + 120,
                      child: _FlyingCard(
                        card: card,
                        color: color,
                        shadow: shadow,
                        angle: (i - 2) * 12,
                        fly: _at(i * 72, 760, _fly),
                        back: 1 - _at(i * 88 + 942, 578, Curves.easeOut),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    top: top + 332,
                    child: _WhyCard(at: _at),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: pad.bottom + 48,
                    child: _Brand(at: _at, shadow: shadow, error: _error),
                  ),
                ],
              );
            },
          );
        },
      ),
      backgroundColor: c.bg,
    );
  }
}

class _FlyingCard extends StatelessWidget {
  const _FlyingCard({
    required this.card,
    required this.color,
    required this.shadow,
    required this.angle,
    required this.fly,
    required this.back,
  });

  final String card;
  final Color color;
  final BoxShadow shadow;
  final double angle;

  /// 0 below the screen, 1 in its place in the fan (it may overshoot).
  final double fly;

  /// Opacity of the striped back over the face.
  final double back;

  static const double width = 84;
  static const double height = 120;

  @override
  Widget build(BuildContext context) {
    final ink = isRedSuit(suitOf(card)) ? Accent.faceRed : Accent.onAccent;
    final points = PointRules.standard.pointsOf(card);
    final face = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [shadow],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 9,
            top: 7,
            child: Text(
              rankOf(card),
              style: AppText.style(20, 800, height: 1).copyWith(color: ink),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 36,
            child: Center(
              child: SuitMark(suit: suitOf(card), size: 32, color: ink),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 9,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '+$points',
                  style: AppText.style(
                    11,
                    800,
                  ).copyWith(color: Accent.onAccent),
                ),
              ),
            ),
          ),
          if (back > 0)
            Positioned.fill(
              child: Opacity(
                opacity: back,
                child: CardBack(color: color, radius: 14),
              ),
            ),
        ],
      ),
    );
    // Turns about a point far below the card, so the five fan out like a hand.
    const pivot = Offset(width / 2, height * 2.3);
    final scale = 0.86 + 0.14 * fly;
    final matrix = Matrix4.identity()
      ..translateByDouble(0, 430 * (1 - fly), 0, 1)
      ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
      ..rotateZ(angle * fly * math.pi / 180)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
    return Transform(transform: matrix, child: face);
  }
}

/// A striped card back with a white edge.
class CardBack extends StatelessWidget {
  const CardBack({super.key, required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFFFFFFF), width: 4),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius - 4),
      child: const CustomPaint(
        painter: HatchPainter(color: Color(0x2E1F1F1F), gap: 11),
        child: SizedBox.expand(),
      ),
    ),
  );
}

/// "Why 304": four suits of the six scoring ranks add up to 304.
class _WhyCard extends StatelessWidget {
  const _WhyCard({required this.at});

  final double Function(int start, int length, Curve curve) at;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final standard = PointRules.standard;
    final scoring = [
      for (final rank in ranks)
        if (standard.points[rank]! > 0) rank,
    ];
    final count = (standard.deckTotal * at(520, 800, _quartOut)).round();
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _Rise(
            t: at(720, 440, _riseIn),
            child: Text(
              'WHY 304',
              style: AppText.overline.copyWith(color: c.sub),
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                _Rise(
                  t: at(760, 440, _riseIn),
                  child: Text('4 ×', style: AppText.style(15, 700)),
                ),
                const SizedBox(width: 7),
                for (final (i, rank) in scoring.indexed) ...[
                  if (i > 0) const SizedBox(width: 5),
                  _Pop(
                    t: at(800 + i * 56, 400, _popIn),
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: _chipColors[i % _chipColors.length],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Text(
                            rank,
                            style: AppText.style(
                              13,
                              800,
                            ).copyWith(color: Accent.onAccent),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${standard.points[rank]}',
                            style: AppText.style(
                              12,
                              600,
                            ).copyWith(color: const Color(0xBF18181A)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('=', style: AppText.style(28, 700).copyWith(color: c.sub)),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: AppText.style(
                  60,
                  800,
                  letterSpacingEm: -0.045,
                  height: 1,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'points in a deck',
                style: AppText.style(14, 600).copyWith(color: c.sub),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const Curve _quartOut = Cubic(0.25, 1, 0.5, 1);

/// The logo, name, question and three promises.
class _Brand extends StatelessWidget {
  const _Brand({required this.at, required this.shadow, required this.error});

  final double Function(int start, int length, Curve curve) at;
  final BoxShadow shadow;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final failed = error;
    return Column(
      children: [
        _Pop(
          t: at(1360, 400, _popIn),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [shadow],
            ),
            child: const AppLogo(size: 76),
          ),
        ),
        const SizedBox(height: 16),
        _Rise(
          t: at(1440, 440, _riseIn),
          child: Text(
            'One Glance',
            style: AppText.style(30, 800, letterSpacingEm: -0.025),
          ),
        ),
        const SizedBox(height: 4),
        _Rise(
          t: at(1480, 440, _riseIn),
          child: Text(
            'How many points are in your hand?',
            style: AppText.style(15, 400).copyWith(color: c.sub),
          ),
        ),
        const SizedBox(height: 14),
        if (failed != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'The card model could not start on this phone: $failed',
              textAlign: TextAlign.center,
              style: AppText.smallStrong.copyWith(color: c.red),
            ),
          )
        else
          _Rise(
            t: at(1560, 440, _riseIn),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  for (final (i, note) in const [
                    'On your phone',
                    'No internet',
                    'Under a second',
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: 14),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Accent.liveDot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      note,
                      style: AppText.smallStrong.copyWith(color: c.sub),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Fades in while rising 16 px.
class _Rise extends StatelessWidget {
  const _Rise({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: t.clamp(0.0, 1.0),
    child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
  );
}

/// Fades in while growing from 40% with an overshoot.
class _Pop extends StatelessWidget {
  const _Pop({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: t.clamp(0.0, 1.0),
    child: Transform.scale(scale: 0.4 + 0.6 * t, child: child),
  );
}
