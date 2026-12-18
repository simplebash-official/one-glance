// One screen for a hand: Start (how to photograph), Counting (the photo while the model looks) and
// Result (the total, the photo with boxes, and the cards, which can be left out or added).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../detector.dart';
import '../light.dart';
import '../motion.dart';
import '../photo_overlay.dart';
import '../score.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'about_screen.dart';
import 'add_card_sheet.dart';
import 'camera_screen.dart';
import 'settings_screen.dart';
import 'splash_screen.dart' show CardBack;

typedef Detect = Stream<DetectedHand> Function(
  Uint8List rgba,
  int width,
  int height,
);

/// A photo being counted or counted.
class _Count {
  _Count(this.photo);

  final DecodedPhoto photo;

  /// Everything found so far; null until the first pass ends.
  DetectedHand? hand;
  int passes = 0;
  Duration? firstPass;

  /// Set when the last pass ends.
  Duration? elapsed;

  bool get done => elapsed != null;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.detect,
    required this.pickPhoto,
  });

  final SettingsStore store;
  final Detect detect;

  /// Opens the camera or the gallery; null when the player backs out.
  final Future<Uint8List?> Function(BuildContext context, ImageSource source)
  pickPhoto;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// The app's own camera, or the phone's gallery.
Future<Uint8List?> pickPhotoFor(
  BuildContext context,
  ImageSource source,
) async {
  switch (source) {
    case ImageSource.camera:
      return Navigator.of(context)
          .push(RisePageRoute<Uint8List>(builder: (_) => const CameraScreen()));
    case ImageSource.gallery:
      final file = await ImagePicker().pickImage(source: source);
      return file?.readAsBytes();
  }
}

class _HomeScreenState extends State<HomeScreen> {
  _Count? _count;
  Set<String> _added = {};
  Set<String> _out = {};
  Object? _error;

  /// True for a moment after the first Back, when a second Back closes the app.
  bool _exitArmed = false;
  Timer? _exitTimer;

  bool get _busy => _count != null && !_count!.done;

  @override
  void dispose() {
    _exitTimer?.cancel();
    _count?.photo.image.dispose();
    super.dispose();
  }

  /// Back on Home closes the app only when pressed twice within [Motion.toast].
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    if (_exitArmed) {
      SystemNavigator.pop();
      return;
    }
    _exitTimer?.cancel();
    setState(() => _exitArmed = true);
    _exitTimer = Timer(Motion.toast, () {
      if (mounted) setState(() => _exitArmed = false);
    });
  }

  Future<void> _pick(ImageSource source) async {
    final bytes = await widget.pickPhoto(context, source);
    if (bytes == null || !mounted) return;
    final DecodedPhoto photo;
    try {
      photo = await DecodedPhoto.decode(bytes);
    } catch (error) {
      if (mounted) setState(() => _error = error);
      return;
    }
    if (!mounted) {
      photo.image.dispose();
      return;
    }
    final count = _Count(photo);
    final old = _count;
    setState(() {
      _count = count;
      _added = {};
      _out = {};
      _error = null;
    });
    old?.photo.image.dispose();
    final clock = Stopwatch()..start();
    try {
      await for (final hand in widget.detect(
        photo.rgba,
        photo.width,
        photo.height,
      )) {
        if (!mounted) return;
        setState(() {
          count.hand = hand;
          count.passes++;
          count.firstPass ??= clock.elapsed;
        });
      }
      if (!mounted) return;
      setState(() => count.elapsed = clock.elapsed);
      HapticFeedback.lightImpact();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _count = null;
        _error = error;
      });
      photo.image.dispose();
    }
  }

  /// Every card in the hand: found on the photo, or added by hand.
  Set<String> get _cards => {...?_count?.hand?.cards, ..._added};

  void _toggle(String card) {
    HapticFeedback.selectionClick();
    setState(() {
      _out = _out.contains(card)
          ? (_out.toSet()..remove(card))
          : {..._out, card};
    });
  }

  Future<void> _addCard() async {
    final card = await showAddCardSheet(
      context,
      rules: widget.store.rules,
      hand: _cards,
    );
    if (card == null || !mounted) return;
    setState(() => _added = {..._added, card});
  }

  void _openAbout() => Navigator.of(
    context,
  ).push(RisePageRoute<void>(builder: (_) => AboutScreen(store: widget.store)));

  void _openSettings() => Navigator.of(context).push(
    RisePageRoute<void>(builder: (_) => SettingsScreen(store: widget.store)),
  );

  void _openPhoto(_Count count, PointRules rules) => Navigator.of(context).push(
    RisePageRoute<void>(
      builder: (_) => PhotoViewer(
        image: count.photo.image,
        hand: count.hand!,
        cards: _cards.difference(_out),
        rules: rules,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final rules = widget.store.rules;
        final count = _count;
        final Widget body;
        final List<Widget> bar;
        if (count == null) {
          body = _Start(rules: rules, error: _error, onSettings: _openSettings);
          bar = [
            BarButton(
              label: 'Take photo',
              icon: AppIcon.camera,
              spinning: false,
              onTap: () => _pick(ImageSource.camera),
            ),
            BarGalleryButton(onTap: () => _pick(ImageSource.gallery)),
          ];
        } else {
          body = _Hand(
            key: ValueKey(count),
            count: count,
            rules: rules,
            cards: _cards,
            out: _out,
            onToggle: _busy ? null : _toggle,
            onAdd: _busy ? null : _addCard,
            onOpenPhoto: count.hand == null
                ? null
                : () => _openPhoto(count, rules),
            onRetake: _busy ? null : () => _pick(ImageSource.camera),
          );
          bar = [
            BarButton(
              label: _busy ? 'Counting' : 'New photo',
              icon: _busy ? AppIcon.arc : AppIcon.camera,
              spinning: _busy,
              onTap: _busy ? null : () => _pick(ImageSource.camera),
            ),
            BarGalleryButton(
              onTap: _busy ? null : () => _pick(ImageSource.gallery),
            ),
          ];
        }
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: _onBack,
          child: Scaffold(
            body: Stack(
              children: [
                PinnedPage(
                  header: Reveal(
                    index: 0,
                    child: HeaderBar(
                      subtitle: count == null
                          ? 'Count a 304 hand from one photo'
                          : 'Photo · just now',
                      onAbout: _openAbout,
                      onSettings: _busy ? null : _openSettings,
                    ),
                  ),
                  list: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : Motion.base,
                    switchInCurve: Motion.out,
                    child: body,
                  ),
                ),
                FloatingBar(children: bar),
                Toast(
                  text: 'Tap back again to exit',
                  icon: AppIcon.back,
                  visible: _exitArmed,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// How to photograph a hand, and what each card is worth.
class _Start extends StatelessWidget {
  const _Start({
    required this.rules,
    required this.error,
    required this.onSettings,
  });

  final PointRules rules;
  final Object? error;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final failed = error;
    final scoring = [
      for (final rank in ranks)
        if (rules.points[rank]! > 0) rank,
    ]..sort((a, b) => rules.points[b]!.compareTo(rules.points[a]!));
    final zero = [
      for (final rank in ranks)
        if (rules.points[rank] == 0) rank,
    ];
    return ListView(
      padding: EdgeInsets.only(bottom: barClearance(context)),
      children: [
        Reveal(
          index: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 3, 16, 0),
            child: HeroCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 118, child: _Fan()),
                  const SizedBox(height: 4),
                  Text(
                    'Photograph your hand',
                    style: AppText.heroTitle.copyWith(color: Accent.heroInk),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Fan your cards so each top-left corner shows. One Glance finds every card on '
                    'the phone and adds up the points.',
                    style: AppText.body.copyWith(color: Accent.heroSub),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (failed != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Panel(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Could not count that photo: $failed',
                style: AppText.label.copyWith(color: c.red),
              ),
            ),
          ),
        Reveal(
          index: 2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('What each card is worth', style: AppText.sectionTitle),
                const Spacer(),
                Pressable(
                  onTap: onSettings,
                  child: Text(
                    'Change points',
                    style: AppText.metaStrong.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: c.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Reveal(
          index: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Grid(
                  columns: 3,
                  gap: 8,
                  children: [
                    for (final rank in scoring)
                      Container(
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: ShapeDecoration(
                          color: rankAccent(rules, rank),
                          shape: Radii.shape(Radii.tile),
                        ),
                        child: Row(
                          children: [
                            Text(
                              rank,
                              style: AppText.style(
                                24,
                                700,
                                letterSpacingEm: -0.02,
                              ).copyWith(color: Accent.onAccent),
                            ),
                            const Spacer(),
                            Text(
                              '${rules.points[rank]}',
                              style: AppText.labelStrong.copyWith(
                                color: Accent.onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (zero.isNotEmpty) ...[
                  SizedBox(height: scoring.isEmpty ? 0 : 10),
                  Text(
                    zeroNote(zero),
                    style: AppText.meta.copyWith(color: c.sub),
                  ),
                ],
              ],
            ),
          ),
        ),
        Reveal(
          index: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final (i, (tip, disc)) in const [
                    ('Fan the cards, corners showing', Accent.lime),
                    ('Good light, no glare on the cards', Accent.lavender),
                  ].indexed)
                    SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: disc,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: AppText.metaStrong.copyWith(
                                color: Accent.onAccent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(tip, style: AppText.label),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "8, 7 and every other card count 0." for the ranks that score nothing, in [ranks] order.
String zeroNote(List<String> zero) {
  if (zero.length == ranks.length) return 'Every card counts 0.';
  return switch (zero) {
    [final one] => '$one counts 0.',
    [final a, final b] => '$a and $b count 0.',
    [final a, final b, ...] => '$a, $b and every other card count 0.',
    _ => throw ArgumentError.value(zero, 'zero', 'No rank counts 0'),
  };
}

/// Five striped card backs fanned out, on the Start hero.
class _Fan extends StatelessWidget {
  const _Fan();

  static const List<Color> _colors = [
    Accent.lavender,
    Accent.sky,
    Accent.lime,
    Accent.coral,
    Accent.paleLilac,
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        for (final (i, color) in _colors.indexed)
          Positioned(
            top: 6,
            child: Transform.rotate(
              angle: (i - 2) * 13 * math.pi / 180,
              // Turns about a point far below the card, like a hand of cards.
              origin: const Offset(0, 74 * 2.1 - 37),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2E141416),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: 50,
                  height: 74,
                  child: CardBack(color: color, radius: 9),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// [children] in rows of [columns] equal cells.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.columns,
    required this.gap,
    required this.children,
  });

  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cell = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: cell, child: child),
          ],
        );
      },
    );
  }
}

/// A photo being counted, then its result.
class _Hand extends StatelessWidget {
  const _Hand({
    super.key,
    required this.count,
    required this.rules,
    required this.cards,
    required this.out,
    required this.onToggle,
    required this.onAdd,
    required this.onOpenPhoto,
    required this.onRetake,
  });

  final _Count count;
  final PointRules rules;
  final Set<String> cards;
  final Set<String> out;
  final void Function(String card)? onToggle;
  final VoidCallback? onAdd;
  final VoidCallback? onOpenPhoto;
  final VoidCallback? onRetake;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final counted = cards.difference(out);
    final sorted = rules.sortedCards(cards);
    final scoring = [
      for (final card in sorted)
        if (rules.pointsOf(card) > 0) card,
    ];
    final zero = [
      for (final card in sorted)
        if (rules.pointsOf(card) == 0) card,
    ];
    return ListView(
      padding: EdgeInsets.only(bottom: barClearance(context)),
      children: [
        Reveal(
          index: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 3, 16, 0),
            child: count.done
                ? _TotalHero(
                    rules: rules,
                    counted: counted,
                    cards: cards,
                    elapsed: count.elapsed!,
                    onOpenPhoto: onOpenPhoto,
                  )
                : _CountingHero(count: count, total: rules.totalOf(counted)),
          ),
        ),
        Reveal(
          index: 2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _PhotoCard(
              count: count,
              cards: counted,
              rules: rules,
              onOpen: onOpenPhoto,
            ),
          ),
        ),
        if (count.photo.light != Light.good)
          Reveal(
            index: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: _LightNote(light: count.photo.light, onRetake: onRetake),
            ),
          ),
        Reveal(
          index: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
            child: SizedBox(
              height: 36,
              child: Row(
                children: [
                  Text('Cards', style: AppText.sectionTitle),
                  const Spacer(),
                  if (count.done)
                    Pressable(
                      onTap: onAdd,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: c.s1,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon24(AppIcon.plus, size: 14, color: c.ink),
                            const SizedBox(width: 6),
                            Text('Add card', style: AppText.metaStrong),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(
                      'Edit when counting ends',
                      style: AppText.small.copyWith(color: c.sub),
                    ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: count.done
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Reveal(
                      index: 4,
                      child: _Grid(
                        columns: 4,
                        gap: 8,
                        children: [
                          for (final card in scoring)
                            _ScoringTile(
                              card: card,
                              points: rules.pointsOf(card),
                              out: out.contains(card),
                              onTap: onToggle == null
                                  ? null
                                  : () => onToggle!(card),
                            ),
                        ],
                      ),
                    ),
                    if (zero.isNotEmpty)
                      Reveal(
                        index: 5,
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: scoring.isEmpty ? 0 : 8,
                          ),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final card in zero)
                                _ZeroChip(
                                  card: card,
                                  out: out.contains(card),
                                  onTap: onToggle == null
                                      ? null
                                      : () => onToggle!(card),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(left: 2),
                                child: Text(
                                  '0 each',
                                  style: AppText.small.copyWith(color: c.sub),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (cards.isEmpty)
                      Text(
                        'No cards found. Add them by hand, or take a new photo.',
                        style: AppText.meta.copyWith(color: c.sub),
                      ),
                  ],
                )
              : _Grid(
                  columns: 4,
                  gap: 8,
                  children: [
                    for (var i = 0; i < 8; i++)
                      Shimmer(
                        color: c.s1,
                        highlight: c.s2,
                        child: Container(
                          height: 64,
                          decoration: ShapeDecoration(
                            color: c.s1,
                            shape: Radii.shape(Radii.tile),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Under the photo of a dim hand: it was cleaned up before counting. Of a dark one: a warning,
/// with a button to take it again.
class _LightNote extends StatelessWidget {
  const _LightNote({required this.light, required this.onRetake});

  final Light light;
  final VoidCallback? onRetake;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (light == Light.dim) {
      return Semantics(
        container: true,
        label: 'Low light. The photo was cleaned up before counting.',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: ShapeDecoration(
            color: c.s1,
            shape: Radii.shape(Radii.chip),
          ),
          child: Row(
            children: [
              Icon24(AppIcon.sun, size: 16, color: c.sub),
              const SizedBox(width: 8),
              Text(
                'Low light · photo cleaned up',
                style: AppText.metaStrong.copyWith(color: c.sub),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: ShapeDecoration(
        color: Accent.coral,
        shape: Radii.shape(Radii.tile),
      ),
      child: Row(
        children: [
          const Icon24(AppIcon.flash, size: 22, color: Accent.onAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Too dark to read every card',
                    style: AppText.rowTitle.copyWith(color: Accent.onAccent),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Turn the light on and take it again.',
                    style: AppText.meta.copyWith(color: Accent.onAccent),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Pressable(
            onTap: onRetake,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Accent.dark,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Retake',
                style: AppText.metaStrong.copyWith(
                  color: const Color(0xFFF4F4F2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountingHero extends StatelessWidget {
  const _CountingHero({required this.count, required this.total});

  final _Count count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final firstPass = count.firstPass;
    final passes = inputSizes.length;
    final found = count.hand?.cards.length;
    return HeroCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HeroDisc(
                child: Spin(
                  child: Icon24(
                    AppIcon.arc,
                    size: 17,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Counting the cards',
                      style: AppText.cardTitle.copyWith(color: Accent.heroInk),
                    ),
                    Text(
                      firstPass == null
                          ? 'Looking at the photo'
                          : 'First look done · checking the small ones',
                      style: AppText.small.copyWith(color: Accent.heroSub),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CountUp(
                value: total,
                builder: (context, value) => Text(
                  '$value',
                  style: AppText.giant.copyWith(color: Accent.heroInk),
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'points so far',
                  style: AppText.rowTitle.copyWith(color: Accent.heroSub),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Container(
              height: 10,
              color: Accent.heroTrack,
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : Motion.count,
                curve: Motion.out,
                widthFactor: (count.passes + 1) / (passes + 1),
                child: Shimmer(
                  color: c.lavenderBar,
                  highlight: Color.lerp(
                    c.lavenderBar,
                    const Color(0xFFFFFFFF),
                    0.35,
                  )!,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: c.lavenderBar,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                firstPass == null
                    ? 'Pass 1 of $passes'
                    : 'Pass 1 of $passes · ${seconds(firstPass)}',
                style: AppText.small.copyWith(color: Accent.heroSub),
              ),
              const Spacer(),
              if (found != null)
                Text(
                  '$found cards so far',
                  style: AppText.small.copyWith(color: Accent.heroSub),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String seconds(Duration time) =>
    '${(time.inMicroseconds / 1e6).toStringAsFixed(2)} s';

/// Plural names for the total's legend.
const Map<String, String> _rankGroups = {
  'J': 'Jacks',
  '9': '9s',
  'A': 'Aces',
  '10': '10s',
  'K': 'Kings',
  'Q': 'Queens',
  '8': '8s',
  '7': '7s',
  '6': '6s',
  '5': '5s',
  '4': '4s',
  '3': '3s',
  '2': '2s',
};

class _TotalHero extends StatelessWidget {
  const _TotalHero({
    required this.rules,
    required this.counted,
    required this.cards,
    required this.elapsed,
    required this.onOpenPhoto,
  });

  final PointRules rules;
  final Set<String> counted;
  final Set<String> cards;
  final Duration elapsed;
  final VoidCallback? onOpenPhoto;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = rules.totalOf(counted);
    // One bar segment per scoring rank in the hand, in points order; a rank left out shrinks to 0.
    final groupRanks = [
      for (final rank in ranks)
        if (rules.points[rank]! > 0 &&
            cards.any((card) => rankOf(card) == rank))
          rank,
    ]..sort((a, b) => rules.points[b]!.compareTo(rules.points[a]!));
    final scoringRanks = [
      for (final rank in ranks)
        if (rules.points[rank]! > 0) rank,
    ]..sort((a, b) => rules.points[b]!.compareTo(rules.points[a]!));
    Color colorOf(String rank) =>
        Accent.bar[scoringRanks.indexOf(rank) % Accent.bar.length];
    int pointsOf(String rank) =>
        rules.totalOf(counted.where((card) => rankOf(card) == rank));
    final still = MediaQuery.disableAnimationsOf(context);
    return HeroCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HeroDisc(
                child: Icon24(
                  AppIcon.check,
                  size: 16,
                  color: Color(0xFFFFFFFF),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This team',
                      style: AppText.cardTitle.copyWith(color: Accent.heroInk),
                    ),
                    Text(
                      '${counted.length} cards counted · found in ${seconds(elapsed)}',
                      style: AppText.small.copyWith(color: Accent.heroSub),
                    ),
                  ],
                ),
              ),
              CircleButton(
                icon: AppIcon.open,
                label: 'Open the photo',
                onTap: onOpenPhoto,
                size: 34,
                background: c.bg,
                color: c.ink,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CountUp(
                value: total,
                builder: (context, value) => Text(
                  '$value',
                  style: AppText.giant.copyWith(color: Accent.heroInk),
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'points',
                  style: AppText.rowTitle.copyWith(color: Accent.heroSub),
                ),
              ),
              const Spacer(),
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x0F000000),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'of ${rules.deckTotal}',
                  style: AppText.style(12, 700).copyWith(color: Accent.heroInk),
                ),
              ),
            ],
          ),
          if (groupRanks.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Container(
                height: 10,
                color: Accent.heroTrack,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final shown = [
                      for (final rank in groupRanks)
                        if (pointsOf(rank) > 0) rank,
                    ];
                    final room = box.maxWidth - 2 * (shown.length - 1);
                    return Row(
                      children: [
                        for (final rank in groupRanks)
                          AnimatedContainer(
                            key: ValueKey(rank),
                            duration: still ? Duration.zero : Motion.count,
                            curve: Motion.out,
                            width: total == 0
                                ? 0
                                : room * pointsOf(rank) / total,
                            margin: EdgeInsets.only(
                              right: pointsOf(rank) > 0 && rank != shown.last
                                  ? 2
                                  : 0,
                            ),
                            color: colorOf(rank),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                for (final rank in groupRanks)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colorOf(rank),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _rankGroups[rank]!,
                        style: AppText.style(
                          12,
                          700,
                        ).copyWith(color: Accent.heroInk),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${pointsOf(rank)}',
                        style: AppText.small.copyWith(color: Accent.heroSub),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: Accent.heroTrack),
          const SizedBox(height: 12),
          _Teams(rules: rules, counted: counted),
        ],
      ),
    );
  }
}

/// This team's score next to the other team's, which holds the rest of the deck.
class _Teams extends StatelessWidget {
  const _Teams({required this.rules, required this.counted});

  final PointRules rules;
  final Set<String> counted;

  @override
  Widget build(BuildContext context) {
    final total = rules.totalOf(counted);
    final other = rules.otherTeamOf(counted);
    return Semantics(
      container: true,
      label:
          'This team $total points, other team $other points, of ${rules.deckTotal}',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: _Team(
              name: 'This team',
              dot: Accent.lime,
              points: total,
              note: 'in the photo',
            ),
          ),
          Container(width: 1, height: 52, color: Accent.heroTrack),
          const SizedBox(width: 16),
          Expanded(
            child: _Team(
              name: 'Other team',
              dot: Accent.lavender,
              points: other,
              note: '${rules.deckTotal} − $total',
            ),
          ),
        ],
      ),
    );
  }
}

class _Team extends StatelessWidget {
  const _Team({
    required this.name,
    required this.dot,
    required this.points,
    required this.note,
  });

  final String name;
  final Color dot;
  final int points;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              name,
              style: AppText.style(12, 700).copyWith(color: Accent.heroSub),
            ),
          ],
        ),
        const SizedBox(height: 2),
        CountUp(
          value: points,
          builder: (context, value) => Text(
            '$value',
            style: AppText.style(
              26,
              800,
              letterSpacingEm: -0.02,
            ).copyWith(color: Accent.heroInk),
          ),
        ),
        Text(note, style: AppText.small.copyWith(color: Accent.heroSub)),
      ],
    );
  }
}

/// The photo on a dark card: a scan line runs over it while counting, boxes pop on as cards are
/// found, and a tap opens it full screen.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.count,
    required this.cards,
    required this.rules,
    required this.onOpen,
  });

  final _Count count;
  final Set<String> cards;
  final PointRules rules;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final hand = count.hand;
    final photo = count.photo;
    return Pressable(
      onTap: onOpen,
      semanticLabel: 'Open the photo',
      child: Container(
        height: 220,
        decoration: ShapeDecoration(
          color: Accent.photoBack,
          shape: Radii.shape(Radii.card),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: hand == null
                  ? AspectRatio(
                      aspectRatio: photo.width / photo.height,
                      child: RawImage(image: photo.image, fit: BoxFit.fill),
                    )
                  : PhotoOverlay(
                      image: photo.image,
                      hand: hand,
                      cards: cards,
                      rules: rules,
                      zoom: null,
                    ),
            ),
            if (!count.done) const _ScanLine(),
            if (count.done && hand != null && hand.cards.isNotEmpty)
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xB8121212),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Lime boxes score',
                    style: AppText.smallStrong.copyWith(
                      color: const Color(0xFFF4F4F2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScanLine extends StatefulWidget {
  const _ScanLine();

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _sweep = CurvedAnimation(
    parent: _controller,
    curve: const Cubic(0.45, 0, 0.55, 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AlignTransition(
          alignment: Tween(
            begin: const Alignment(0, -0.85),
            end: const Alignment(0, 0.85),
          ).animate(_sweep),
          child: Container(
            height: 2,
            decoration: const BoxDecoration(
              color: Accent.lime,
              boxShadow: [
                BoxShadow(
                  color: Color(0x8CCFDB85),
                  blurRadius: 14,
                  spreadRadius: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A card worth points: tap to leave it out of the total, or count it again.
class _ScoringTile extends StatelessWidget {
  const _ScoringTile({
    required this.card,
    required this.points,
    required this.out,
    required this.onTap,
  });

  final String card;
  final int points;
  final bool out;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    return Pressable(
      onTap: onTap,
      selected: !out,
      semanticLabel: '${out ? 'Count' : 'Leave out'} ${cardName(card)}',
      child: AnimatedOpacity(
        duration: still ? Duration.zero : Motion.fast,
        opacity: out ? 0.5 : 1,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: ShapeDecoration(
            color: c.s1,
            shape: Radii.shape(Radii.tile),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              if (out)
                Positioned.fill(
                  child: CustomPaint(
                    painter: HatchPainter(
                      color: const Color(0x40808080),
                      gap: 9,
                    ),
                  ),
                ),
              Row(
                children: [
                  CardFace(card: card, width: 30, height: 42, rankSize: 13),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '+$points',
                          maxLines: 1,
                          style: AppText.labelStrong.copyWith(
                            color: c.pos,
                            decoration: out ? TextDecoration.lineThrough : null,
                            decorationColor: c.pos,
                          ),
                        ),
                        Text(
                          rankNames[rankOf(card)]!,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: AppText.tiny.copyWith(color: c.sub),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card worth nothing, as a small chip; tap to leave it out or count it again.
class _ZeroChip extends StatelessWidget {
  const _ZeroChip({required this.card, required this.out, required this.onTap});

  final String card;
  final bool out;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = isRedSuit(suitOf(card)) ? c.red : c.ink;
    return Pressable(
      onTap: onTap,
      selected: !out,
      semanticLabel: '${out ? 'Count' : 'Leave out'} ${cardName(card)}',
      child: AnimatedOpacity(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : Motion.fast,
        opacity: out ? 0.5 : 1,
        child: Container(
          height: 36,
          constraints: const BoxConstraints(minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: c.s1,
            shape: Radii.shape(Radii.chip),
          ),
          child: Text.rich(
            TextSpan(
              children: cardSpans(
                card,
                AppText.labelStrong.copyWith(
                  color: ink,
                  decoration: out ? TextDecoration.lineThrough : null,
                  decorationColor: ink,
                ),
                ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
