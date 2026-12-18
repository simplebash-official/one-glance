// Pieces shared by the screens: card names, icons, the logo, the header, the floating bar.
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'score.dart';
import 'theme.dart';

const Map<String, String> suitNames = {
  'S': 'spades',
  'H': 'hearts',
  'D': 'diamonds',
  'C': 'clubs',
};

const Map<String, String> rankNames = {
  'J': 'Jack',
  '9': 'Nine',
  'A': 'Ace',
  '10': 'Ten',
  'K': 'King',
  'Q': 'Queen',
  '8': 'Eight',
  '7': 'Seven',
  '6': 'Six',
  '5': 'Five',
  '4': 'Four',
  '3': 'Three',
  '2': 'Two',
};

String cardName(String card) =>
    '${rankNames[rankOf(card)]} of ${suitNames[suitOf(card)]}';

bool isRedSuit(String suit) => suit == 'H' || suit == 'D';

/// A suit as a shape in a 24 x 24 box. Suits are drawn, not typed: fonts without them fall back to
/// the colour emoji font on Android.
Path suitPath(String suit) => switch (suit) {
  'S' =>
    Path()
      ..moveTo(12, 2)
      ..cubicTo(12, 2, 3, 9, 3, 14)
      ..cubicTo(3, 16.8, 5.2, 19, 8, 19)
      ..cubicTo(9.6, 19, 11, 18.2, 11.6, 17)
      ..lineTo(10.4, 22)
      ..lineTo(13.6, 22)
      ..lineTo(12.4, 17)
      ..cubicTo(13, 18.2, 14.4, 19, 16, 19)
      ..cubicTo(18.8, 19, 21, 16.8, 21, 14)
      ..cubicTo(21, 9, 12, 2, 12, 2)
      ..close(),
  'H' =>
    Path()
      ..moveTo(12, 21)
      ..cubicTo(12, 21, 2, 14.5, 2, 8.5)
      ..cubicTo(2, 5.4, 4.4, 3, 7.4, 3)
      ..cubicTo(9.3, 3, 11, 4, 12, 5.6)
      ..cubicTo(13, 4, 14.7, 3, 16.6, 3)
      ..cubicTo(19.6, 3, 22, 5.4, 22, 8.5)
      ..cubicTo(22, 14.5, 12, 21, 12, 21)
      ..close(),
  'D' =>
    Path()
      ..moveTo(12, 2)
      ..lineTo(20.5, 12)
      ..lineTo(12, 22)
      ..lineTo(3.5, 12)
      ..close(),
  'C' =>
    Path()
      ..addOval(Rect.fromCircle(center: const Offset(12, 7.2), radius: 4.4))
      ..addOval(Rect.fromCircle(center: const Offset(6.8, 13.6), radius: 4.4))
      ..addOval(Rect.fromCircle(center: const Offset(17.2, 13.6), radius: 4.4))
      ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3))
      ..moveTo(11.2, 13)
      ..lineTo(10, 22)
      ..lineTo(14, 22)
      ..lineTo(12.8, 13)
      ..close(),
  _ => throw ArgumentError.value(suit, 'suit'),
};

/// Paints [suit] filling a [size] x [size] square at [origin].
void paintSuit(
  Canvas canvas,
  String suit,
  Offset origin,
  double size,
  Color color,
) {
  canvas
    ..save()
    ..translate(origin.dx, origin.dy)
    ..scale(size / 24);
  canvas.drawPath(suitPath(suit), Paint()..color = color);
  canvas.restore();
}

class SuitMark extends StatelessWidget {
  const SuitMark({
    super.key,
    required this.suit,
    required this.size,
    required this.color,
  });

  final String suit;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _SuitPainter(suit, color)),
  );
}

class _SuitPainter extends CustomPainter {
  const _SuitPainter(this.suit, this.color);

  final String suit;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSuit(canvas, suit, Offset.zero, size.width, color);

  @override
  bool shouldRepaint(_SuitPainter old) =>
      old.suit != suit || old.color != color;
}

/// A card as text with its suit drawn inline, such as "K" and a club; [suitColor] colours the suit.
List<InlineSpan> cardSpans(String card, TextStyle style, Color suitColor) => [
  TextSpan(text: rankOf(card), style: style),
  WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: Padding(
      padding: EdgeInsets.only(left: style.fontSize! * 0.08),
      child: SuitMark(
        suit: suitOf(card),
        size: style.fontSize! * 0.9,
        color: suitColor,
      ),
    ),
  ),
];

/// Accent colour for a rank's tile: the scoring ranks in points order take the accents in turn.
Color rankAccent(PointRules rules, String rank) {
  final scoring = [
    for (final r in ranks)
      if (rules.points[r]! > 0) r,
  ]..sort((a, b) => rules.points[b]!.compareTo(rules.points[a]!));
  final index = scoring.indexOf(rank);
  return Accent.tiles[index % Accent.tiles.length];
}

/// Line icons drawn as in the design, in the colour of the surrounding text.
enum AppIcon {
  camera(
    '<path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>',
    2.1,
  ),
  gallery(
    '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="10" r="2"/>'
    '<path d="M21 16l-5-5-9 9"/>',
    1.9,
  ),
  sliders(
    '<path d="M4 7h10M18 7h2M4 17h4M12 17h8"/><circle cx="16" cy="7" r="2"/>'
    '<circle cx="10" cy="17" r="2"/>',
    2,
  ),
  back('<path d="M15 5l-7 7 7 7"/>', 2.3),
  close('<path d="M6 6l12 12M18 6L6 18"/>', 2.4),
  plus('<path d="M12 5v14M5 12h14"/>', 2.4),
  check('<path d="M5 12l5 5L20 7"/>', 2.4),
  open('<path d="M7 17L17 7M8 7h9v9"/>', 2.4),
  arc('<path d="M12 3a9 9 0 1 0 9 9"/>', 2.4),
  flash('<path d="M13 3L5 14h6l-1 7 8-11h-6z"/>', 2.1),
  flashOff('<path d="M13 3L5 14h6l-1 7 8-11h-6z"/><path d="M3 3l18 18"/>', 2.1),
  sun(
    '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4'
    'M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    2.1,
  ),
  phone(
    '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2"/>',
    2.1,
  );

  const AppIcon(this.paths, this.stroke);

  final String paths;
  final double stroke;

  String get svg =>
      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="$stroke" '
      'stroke-linecap="round" stroke-linejoin="round">$paths</svg>';
}

class Icon24 extends StatelessWidget {
  const Icon24(this.icon, {super.key, required this.size, required this.color});

  final AppIcon icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    icon.svg,
    width: size,
    height: size,
    theme: SvgTheme(currentColor: color),
  );
}

const String logoAsset = 'assets/logo.svg';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    logoAsset,
    width: size,
    height: size,
    semanticsLabel: 'One Glance logo',
  );
}

/// A small white card face showing the rank over the suit.
class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.card,
    required this.width,
    required this.height,
    required this.rankSize,
  });

  final String card;
  final double width;
  final double height;
  final double rankSize;

  @override
  Widget build(BuildContext context) {
    final ink = isRedSuit(suitOf(card)) ? Accent.faceRed : Accent.onAccent;
    final style = AppText.style(rankSize, 700, height: 1).copyWith(color: ink);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(width * 0.18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(rankOf(card), style: style),
          SizedBox(height: rankSize * 0.12),
          SuitMark(suit: suitOf(card), size: rankSize * 0.85, color: ink),
        ],
      ),
    );
  }
}

/// A round button with an icon.
class CircleButton extends StatelessWidget {
  const CircleButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    required this.size,
    required this.background,
    required this.color,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon24(icon, size: size * 0.45, color: color),
    ),
  );
}

/// A page whose [header] stays under the status bar on the page colour while [list] scrolls below
/// it, so nothing slides under the clock and battery. While the list is scrolled its top edge fades
/// into the page, so content melts away under the header with no visible edge. [list] must not pad
/// for the status bar.
class PinnedPage extends StatefulWidget {
  const PinnedPage({super.key, required this.header, required this.list});

  final Widget header;
  final Widget list;

  @override
  State<PinnedPage> createState() => _PinnedPageState();
}

class _PinnedPageState extends State<PinnedPage> {
  /// How far down the list the fade reaches.
  static const double _fadeHeight = 28;

  bool _scrolled = false;

  bool _onScroll(Notification notification) {
    final metrics = switch (notification) {
      ScrollNotification(:final metrics, depth: 0) => metrics,
      ScrollMetricsNotification(:final metrics, depth: 0) => metrics,
      _ => null,
    };
    if (metrics != null && metrics.axis == Axis.vertical) {
      final scrolled = metrics.pixels > 0;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        ColoredBox(
          color: c.bg,
          child: Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: 10,
            ),
            child: widget.header,
          ),
        ),
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _scrolled ? 1 : 0),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : Motion.fast,
            curve: Motion.out,
            // Always masked, at rest fully opaque: swapping the mask in and out would rebuild the
            // list and lose its scroll position.
            builder: (context, fade, list) => ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.fromRGBO(0, 0, 0, 1 - fade),
                  const Color(0xFF000000),
                ],
                stops: [0, math.min(1, _fadeHeight / bounds.height)],
              ).createShader(bounds),
              child: list,
            ),
            child: NotificationListener<Notification>(
              onNotification: _onScroll,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.list,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The logo and name, which open About, with an optional button on the right.
class HeaderBar extends StatelessWidget {
  const HeaderBar({
    super.key,
    required this.subtitle,
    required this.onAbout,
    required this.onSettings,
  });

  final String subtitle;
  final VoidCallback onAbout;

  /// Null hides the settings button.
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = onSettings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Pressable(
              onTap: onAbout,
              semanticLabel: 'About One Glance',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(size: 40),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('One Glance', style: AppText.appName),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.small.copyWith(color: c.sub),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (settings != null) ...[
            const SizedBox(width: 12),
            CircleButton(
              icon: AppIcon.sliders,
              label: 'Settings',
              onTap: settings,
              size: 44,
              background: c.s1,
              color: c.ink,
            ),
          ],
        ],
      ),
    );
  }
}

/// A back button and a page title.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          CircleButton(
            icon: AppIcon.back,
            label: 'Back',
            onTap: () => Navigator.of(context).pop(),
            size: 44,
            background: c.s2,
            color: c.ink,
          ),
          const SizedBox(width: 12),
          Text(title, style: AppText.pageTitle),
        ],
      ),
    );
  }
}

/// The light card at the top of a screen. Its text is dark in both themes.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: context.colors.hero,
      shape: Radii.shape(Radii.hero),
    ),
    child: Padding(
      padding: padding,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Accent.heroInk),
        child: child,
      ),
    ),
  );
}

/// The dark disc with a white icon that leads a hero card's title.
class HeroDisc extends StatelessWidget {
  const HeroDisc({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: const BoxDecoration(color: Accent.dark, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: child,
  );
}

/// A rounded panel in the first surface colour.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, required this.padding});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: context.colors.s1,
      shape: Radii.shape(Radii.card),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// The dark pill that floats at the bottom of a screen.
class FloatingBar extends StatelessWidget {
  const FloatingBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 28 + MediaQuery.paddingOf(context).bottom,
    child: Center(
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Accent.dark,
          borderRadius: BorderRadius.circular(34),
          boxShadow: const [
            BoxShadow(
              color: Color(0x99000000),
              blurRadius: 36,
              spreadRadius: -14,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              child,
            ],
          ],
        ),
      ),
    ),
  );
}

/// Room under a screen's content so its end can scroll clear of the floating bar.
double barClearance(BuildContext context) =>
    116 + MediaQuery.paddingOf(context).bottom;

/// The lime button in the floating bar; grey and still while [onTap] is null.
class BarButton extends StatelessWidget {
  const BarButton({
    super.key,
    required this.label,
    required this.icon,
    required this.spinning,
    required this.onTap,
    this.minWidth = 0,
  });

  final String label;

  /// Null shows the text alone.
  final AppIcon? icon;

  /// Turns the icon, while something is busy.
  final bool spinning;
  final VoidCallback? onTap;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final ink = enabled ? Accent.onAccent : Accent.barDisabledInk;
    final glyph = icon;
    final drawn = glyph == null ? null : Icon24(glyph, size: 19, color: ink);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.out,
        height: 52,
        constraints: BoxConstraints(minWidth: minWidth),
        padding: const EdgeInsets.symmetric(horizontal: 26),
        decoration: BoxDecoration(
          color: enabled ? Accent.lime : Accent.barDisabled,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (drawn != null) ...[
              spinning ? Spin(child: drawn) : drawn,
              const SizedBox(width: 9),
            ],
            Text(label, style: AppText.button.copyWith(color: ink)),
          ],
        ),
      ),
    );
  }
}

/// The round gallery button in the floating bar.
class BarGalleryButton extends StatelessWidget {
  const BarGalleryButton({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => CircleButton(
    icon: AppIcon.gallery,
    label: 'Choose from gallery',
    onTap: onTap,
    size: 52,
    background: Accent.barButton,
    color: onTap == null ? const Color(0xFF8E8E8B) : Accent.barIcon,
  );
}

/// Diagonal stripes, as on the card backs and the left-out tiles.
class HatchPainter extends CustomPainter {
  const HatchPainter({required this.color, required this.gap});

  final Color color;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(HatchPainter old) => old.color != color || old.gap != gap;
}

/// A short message that drops in at the top of the screen.
class Toast extends StatelessWidget {
  const Toast({
    super.key,
    required this.text,
    required this.icon,
    required this.visible,
  });

  final String text;
  final AppIcon icon;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Positioned(
      left: 0,
      right: 0,
      top: MediaQuery.paddingOf(context).top + 12,
      child: IgnorePointer(
        child: Center(
          child: AnimatedSlide(
            offset: visible ? Offset.zero : const Offset(0, -0.6),
            duration: still ? Duration.zero : Motion.sheet,
            curve: Motion.spring,
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: still ? Duration.zero : Motion.fast,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: Accent.dark,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x80000000),
                        blurRadius: 30,
                        spreadRadius: -10,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon24(icon, size: 16, color: Accent.lime),
                      const SizedBox(width: 8),
                      Text(
                        text,
                        style: AppText.label.copyWith(
                          color: const Color(0xFFF4F4F2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
