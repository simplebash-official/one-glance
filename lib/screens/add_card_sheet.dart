// The sheet for a card the model missed: pick a rank and a suit. Nothing is picked at first, and a
// card already in the hand cannot be added twice.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../score.dart';
import '../theme.dart';
import '../widgets.dart';

/// The card picked, or null when the sheet is closed without adding one.
Future<String?> showAddCardSheet(
  BuildContext context, {
  required PointRules rules,
  required Set<String> hand,
}) {
  final still = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.sheet,
    barrierColor: const Color(0x6B000000),
    shape: const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
    ),
    clipBehavior: Clip.antiAlias,
    sheetAnimationStyle: still
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Motion.sheet,
            curve: Cubic(0.34, 1.2, 0.64, 1),
            reverseDuration: Motion.base,
            reverseCurve: Curves.easeInCubic,
          ),
    builder: (_) => _AddCardSheet(rules: rules, hand: hand),
  );
}

class _AddCardSheet extends StatefulWidget {
  const _AddCardSheet({required this.rules, required this.hand});

  final PointRules rules;
  final Set<String> hand;

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  String? _rank;
  String? _suit;

  void _pickRank(String rank) {
    HapticFeedback.selectionClick();
    setState(() => _rank = rank);
  }

  void _pickSuit(String suit) {
    HapticFeedback.selectionClick();
    setState(() => _suit = suit);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tile = dark ? c.s2 : c.s1;
    final rank = _rank;
    final suit = _suit;
    final card = rank == null || suit == null ? null : '$rank$suit';
    final points = card == null ? null : widget.rules.pointsOf(card);
    final already = card != null && widget.hand.contains(card);
    final enabled = card != null && !already;
    final actionStyle = AppText.button.copyWith(
      color: enabled ? Accent.onAccent : c.sub,
    );
    final String actionLabel;
    final List<InlineSpan> action;
    if (card == null) {
      actionLabel = rank == null && suit == null
          ? 'Pick a rank and a suit'
          : (rank == null ? 'Pick a rank' : 'Pick a suit');
      action = [TextSpan(text: actionLabel, style: actionStyle)];
    } else if (already) {
      actionLabel = '${cardName(card)} is already in the hand';
      action = [
        ...cardSpans(card, actionStyle, actionStyle.color!),
        TextSpan(text: ' is already in the hand', style: actionStyle),
      ];
    } else {
      actionLabel = points == 0
          ? 'Add ${cardName(card)}'
          : 'Add ${cardName(card)}, $points points';
      action = [
        TextSpan(text: 'Add ', style: actionStyle),
        ...cardSpans(card, actionStyle, actionStyle.color!),
        if (points != 0) TextSpan(text: '  ·  +$points', style: actionStyle),
      ];
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: c.grab,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Add a missed card', style: AppText.cardTitle),
              const Spacer(),
              CircleButton(
                icon: AppIcon.close,
                label: 'Close',
                onTap: () => Navigator.of(context).pop(),
                size: 36,
                background: tile,
                color: c.ink,
              ),
            ],
          ),
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: tile,
              shape: Radii.shape(Radii.card),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: Motion.fast,
                    switchInCurve: Motion.spring,
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: card == null
                        ? Container(
                            key: const ValueKey('empty'),
                            width: 52,
                            height: 74,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: c.line, width: 1.5),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '?',
                              style: AppText.style(
                                22,
                                700,
                              ).copyWith(color: c.sub),
                            ),
                          )
                        : CardFace(
                            key: ValueKey(card),
                            card: card,
                            width: 52,
                            height: 74,
                            rankSize: 22,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card == null
                              ? 'Which card was missed?'
                              : cardName(card),
                          style: AppText.style(16, 600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          points == null
                              ? 'Pick its rank and suit below'
                              : (points == 0
                                    ? 'Worth 0 points'
                                    : '+$points points'),
                          style: AppText.labelStrong.copyWith(
                            color: points == null ? c.sub : c.pos,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('RANK', style: AppText.overline.copyWith(color: c.sub)),
          const SizedBox(height: 8),
          _Cells(
            columns: 7,
            gap: 6,
            children: [
              for (final r in ranks)
                _Choice(
                  height: 48,
                  radius: Radii.chip,
                  color: tile,
                  selected: r == rank,
                  label: '${rankNames[r]}, ${widget.rules.points[r]} points',
                  onTap: () => _pickRank(r),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(r, style: AppText.style(17, 700, height: 1)),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.rules.points[r]}',
                        style: AppText.style(
                          10,
                          600,
                          height: 1,
                        ).copyWith(color: c.sub),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('SUIT', style: AppText.overline.copyWith(color: c.sub)),
          const SizedBox(height: 8),
          _Cells(
            columns: 4,
            gap: 8,
            children: [
              for (final s in suits)
                _Choice(
                  height: 56,
                  radius: Radii.tile,
                  color: tile,
                  selected: s == suit,
                  label: suitNames[s]!,
                  onTap: () => _pickSuit(s),
                  child: SuitMark(
                    suit: s,
                    size: 24,
                    color: isRedSuit(s) ? c.red : c.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Pressable(
            onTap: enabled ? () => Navigator.of(context).pop(card) : null,
            semanticLabel: actionLabel,
            child: AnimatedContainer(
              duration: Motion.fast,
              curve: Motion.out,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: enabled ? Accent.lime : tile,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Text.rich(TextSpan(children: action)),
            ),
          ),
        ],
      ),
    );
  }
}

/// [children] in rows of [columns] equal cells.
class _Cells extends StatelessWidget {
  const _Cells({
    required this.columns,
    required this.gap,
    required this.children,
  });

  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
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

/// A pickable cell; the picked one gets a lime ring with a thin dark line inside it.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.height,
    required this.radius,
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final double height;
  final double radius;
  final Color color;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.out,
        height: height,
        decoration: ShapeDecoration(
          color: color,
          shape: Radii.shape(
            radius,
            side: BorderSide(color: selected ? Accent.lime : color, width: 2),
          ),
        ),
        child: AnimatedContainer(
          duration: Motion.fast,
          margin: const EdgeInsets.all(2),
          decoration: ShapeDecoration(
            shape: Radii.shape(
              radius - 2,
              side: BorderSide(
                color: selected
                    ? const Color(0x59000000)
                    : const Color(0x00000000),
              ),
            ),
          ),
          alignment: Alignment.center,
          child: ExcludeSemantics(child: child),
        ),
      ),
    );
  }
}
