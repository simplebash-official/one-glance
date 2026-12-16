// Settings: what each card is worth (some places count K and Q as 0, or use other numbers), and
// whether the app is light, dark or follows the phone.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../score.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});

  final SettingsStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Map<String, TextEditingController> _fields = {
    for (final rank in ranks)
      rank: TextEditingController(text: '${widget.store.rules.points[rank]}')
        ..addListener(_changed),
  };
  bool _toast = false;
  Timer? _toastTimer;

  void _changed() => setState(() {});

  @override
  void dispose() {
    _toastTimer?.cancel();
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  /// Rank -> typed points, or null where the field is not 0 to 999.
  Map<String, int?> get _typed => {
    for (final rank in ranks) rank: _parse(_fields[rank]!.text),
  };

  static int? _parse(String text) {
    try {
      return PointRules.parse(text);
    } on FormatException {
      return null;
    }
  }

  void _useStandard() {
    HapticFeedback.selectionClick();
    for (final rank in ranks) {
      _fields[rank]!.text = '${PointRules.standard.points[rank]}';
    }
  }

  Future<void> _save(PointRules rules) async {
    FocusScope.of(context).unfocus();
    await widget.store.savePoints(rules);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    _toastTimer?.cancel();
    setState(() => _toast = true);
    _toastTimer = Timer(Motion.toast, () {
      if (mounted) setState(() => _toast = false);
    });
  }

  Future<void> _pickTheme(ThemeChoice choice) async {
    HapticFeedback.selectionClick();
    await widget.store.saveTheme(choice);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final typed = _typed;
    final bad = [
      for (final rank in ranks)
        if (typed[rank] == null) rank,
    ];
    final rules = bad.isEmpty
        ? PointRules({for (final rank in ranks) rank: typed[rank]!})
        : null;
    final changed = rules?.changedRanks;
    final dirty = rules != null && rules != widget.store.rules;
    final String saveText;
    if (bad.isNotEmpty) {
      saveText = bad.length == 1
          ? 'Fix 1 card first'
          : 'Fix ${bad.length} cards first';
    } else {
      saveText = dirty ? 'Save points' : 'Saved';
    }
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            PinnedPage(
              header: const Reveal(
                index: 0,
                child: PageHeader(title: 'Settings'),
              ),
              list: ListView(
                padding: EdgeInsets.only(bottom: barClearance(context)),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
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
                            Row(
                              children: [
                                const HeroDisc(
                                  child: Icon24(
                                    AppIcon.sliders,
                                    size: 17,
                                    color: Color(0xFFFFFFFF),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Your points',
                                        style: AppText.cardTitle.copyWith(
                                          color: Accent.heroInk,
                                        ),
                                      ),
                                      Text(
                                        changed == null
                                            ? 'A card needs a number'
                                            : (changed.isEmpty
                                                  ? 'Standard rules'
                                                  : '${changed.join(', ')} changed'),
                                        style: AppText.small.copyWith(
                                          color: Accent.heroSub,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Pressable(
                                  onTap: _useStandard,
                                  child: Container(
                                    height: 34,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: c.bg,
                                      borderRadius: BorderRadius.circular(17),
                                    ),
                                    child: Text(
                                      'Use standard',
                                      style: AppText.metaStrong.copyWith(
                                        color: c.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  rules == null ? '—' : '${rules.deckTotal}',
                                  style: AppText.style(
                                    48,
                                    800,
                                    letterSpacingEm: -0.04,
                                    height: 1,
                                  ).copyWith(color: Accent.heroInk),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'points in a full deck',
                                  style: AppText.label.copyWith(
                                    color: Accent.heroSub,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Reveal(
                    index: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                      child: Text(
                        'A card is worth the same in every suit. Enter 0 for a card that scores '
                        'nothing.',
                        style: AppText.meta.copyWith(
                          color: c.sub,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ),
                  Reveal(
                    index: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final cell = (box.maxWidth - 8) / 2;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final rank in ranks)
                                SizedBox(
                                  width: cell,
                                  child: _PointField(
                                    rank: rank,
                                    controller: _fields[rank]!,
                                    typed: typed[rank],
                                  ),
                                ),
                              SizedBox(
                                width: cell,
                                height: 56,
                                child: CustomPaint(
                                  painter: _DashedOutline(color: c.line),
                                  child: Center(
                                    child: Text(
                                      '13 ranks × 4 suits',
                                      style: AppText.smallStrong.copyWith(
                                        color: c.sub,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  Reveal(
                    index: 4,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                      child: Text('Appearance', style: AppText.sectionTitle),
                    ),
                  ),
                  Reveal(
                    index: 5,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ListenableBuilder(
                        listenable: widget.store,
                        builder: (context, _) => _ThemePicker(
                          value: widget.store.theme,
                          onPick: _pickTheme,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Toast(text: 'Points saved', icon: AppIcon.check, visible: _toast),
            FloatingBar(
              children: [
                BarButton(
                  label: saveText,
                  icon: null,
                  spinning: false,
                  minWidth: 220,
                  onTap: dirty ? () => _save(rules) : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One rank's points: its name, a hint, and a three digit field.
class _PointField extends StatelessWidget {
  const _PointField({
    required this.rank,
    required this.controller,
    required this.typed,
  });

  final String rank;
  final TextEditingController controller;

  /// The typed points, or null when the field is not 0 to 999.
  final int? typed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final standard = PointRules.standard.points[rank]!;
    final points = typed;
    final changed = points != null && points != standard;
    final String hint;
    if (points == null) {
      hint = 'Enter 0 to $maxPoints';
    } else {
      hint = changed ? 'Standard is $standard' : 'Standard';
    }
    final border = points == null
        ? Accent.fieldError
        : (changed ? Accent.lime : const Color(0x00000000));
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: ShapeDecoration(color: c.s1, shape: Radii.shape(Radii.tile)),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(6),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x24000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              rank,
              style: AppText.style(14, 800).copyWith(color: Accent.onAccent),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rankNames[rank]!, style: AppText.label),
                Text(
                  hint,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: AppText.tiny.copyWith(
                    color: points == null ? c.red : c.sub,
                  ),
                ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.out,
            width: 54,
            height: 40,
            decoration: BoxDecoration(
              color: c.field,
              borderRadius: BorderRadius.circular(Radii.field),
              border: Border.all(color: border, width: 2),
            ),
            child: Center(
              child: Semantics(
                label: 'Points for ${rankNames[rank]}',
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  textAlign: TextAlign.center,
                  style: AppText.style(17, 700).copyWith(color: c.ink),
                  decoration: const InputDecoration.collapsed(hintText: null),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          const Radius.circular(Radii.tile),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => old.color != color;
}

/// System, Light or Dark, with a lime thumb that slides to the one picked.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.value, required this.onPick});

  final ThemeChoice value;
  final void Function(ThemeChoice choice) onPick;

  static const Map<ThemeChoice, String> _labels = {
    ThemeChoice.system: 'System',
    ThemeChoice.light: 'Light',
    ThemeChoice.dark: 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final index = ThemeChoice.values.indexOf(value);
    final count = ThemeChoice.values.length;
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.s1,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : Motion.base,
            curve: Motion.spring,
            alignment: Alignment(-1 + 2 * index / (count - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: Accent.lime,
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final choice in ThemeChoice.values)
                Expanded(
                  child: Pressable(
                    onTap: () => onPick(choice),
                    selected: choice == value,
                    child: Center(
                      child: Text(
                        _labels[choice]!,
                        style: AppText.label.copyWith(
                          color: choice == value ? Accent.onAccent : c.ink,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
