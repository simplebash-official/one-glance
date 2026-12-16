// Design tokens, after pos/accountant-mobile: colours for light and dark, Figtree type, continuous
// corners and the spring timing every animation uses.
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// Colours that change with light and dark. Read them with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.s1,
    required this.s2,
    required this.ink,
    required this.sub,
    required this.line,
    required this.hero,
    required this.pos,
    required this.red,
    required this.field,
    required this.sheet,
    required this.grab,
    required this.lavenderBar,
    required this.shadow,
  });

  /// Page background, and the first two raised surfaces.
  final Color bg;
  final Color s1;
  final Color s2;

  /// Main and secondary text.
  final Color ink;
  final Color sub;

  /// Hairlines and dashed outlines.
  final Color line;

  /// The light hero card; its text is always [Accent.heroInk].
  final Color hero;

  /// Positive numbers (points).
  final Color pos;

  /// Hearts and diamonds, and error text.
  final Color red;

  final Color field;
  final Color sheet;
  final Color grab;

  /// The progress bar on the hero card while counting.
  final Color lavenderBar;

  /// Shadow under floating cards.
  final Color shadow;

  static const AppColors light = AppColors(
    bg: Color(0xFFF7F7F5),
    s1: Color(0xFFECECEA),
    s2: Color(0xFFE2E2DF),
    ink: Color(0xFF18181A),
    sub: Color(0xFF5F5F64),
    line: Color(0x2E000000),
    hero: Color(0xFFFFFFFF),
    pos: Color(0xFF4D6B12),
    red: Color(0xFFB8432F),
    field: Color(0xFFFFFFFF),
    sheet: Color(0xFFFFFFFF),
    grab: Color(0xFFD5D5D0),
    lavenderBar: Color(0xFF6F63C9),
    shadow: Color(0x29141416),
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF121212),
    s1: Color(0xFF1F1F1F),
    s2: Color(0xFF2A2A2A),
    ink: Color(0xFFF4F4F2),
    sub: Color(0xFFA1A1A7),
    line: Color(0x33FFFFFF),
    hero: Color(0xFFDCDCD8),
    pos: Color(0xFFCFDB85),
    red: Color(0xFFF0937E),
    field: Color(0xFF2A2A2A),
    sheet: Color(0xFF1F1F1F),
    grab: Color(0xFF4A4A4A),
    lavenderBar: Color(0xFF5F54B8),
    shadow: Color(0x8C000000),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: mix(bg, other.bg),
      s1: mix(s1, other.s1),
      s2: mix(s2, other.s2),
      ink: mix(ink, other.ink),
      sub: mix(sub, other.sub),
      line: mix(line, other.line),
      hero: mix(hero, other.hero),
      pos: mix(pos, other.pos),
      red: mix(red, other.red),
      field: mix(field, other.field),
      sheet: mix(sheet, other.sheet),
      grab: mix(grab, other.grab),
      lavenderBar: mix(lavenderBar, other.lavenderBar),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension AppColorsOf on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

/// Colours that stay the same in light and dark.
abstract final class Accent {
  static const Color lime = Color(0xFFCFDB85);
  static const Color lavender = Color(0xFFAAA0DD);
  static const Color sky = Color(0xFF8FB0E6);
  static const Color paleLilac = Color(0xFFD9D4F3);
  static const Color coral = Color(0xFFF0937E);
  static const Color olive = Color(0xFFB8C66A);
  static const Color liveDot = Color(0xFF9FBF2A);

  /// Dark surfaces: the floating bar, the logo tile, the toast.
  static const Color dark = Color(0xFF262626);
  static const Color barButton = Color(0xFF333333);
  static const Color barDisabled = Color(0xFF3A3A3A);
  static const Color barDisabledInk = Color(0xFFC9C9C6);
  static const Color barIcon = Color(0xFFD8D8D5);
  static const Color photoBack = Color(0xFF232323);

  /// Text on lime and the other light accents.
  static const Color onAccent = Color(0xFF18181A);

  /// Text on the hero card, in light and dark.
  static const Color heroInk = Color(0xFF141416);
  static const Color heroSub = Color(0xFF5E5E63);
  static const Color heroTrack = Color(0xFFEDEDEA);

  /// Hearts and diamonds on a white card face.
  static const Color faceRed = Color(0xFFC0392B);

  /// The input border when a value is not valid.
  static const Color fieldError = Color(0xFFE0614F);

  /// Hand total bar colours, dark enough to read on the hero card.
  static const List<Color> bar = [
    Color(0xFF6F63C9),
    Color(0xFF6F8A12),
    Color(0xFF4F7CC4),
    Color(0xFFC4553F),
    Color(0xFF8A6A1F),
    Color(0xFF3F8A7A),
  ];

  /// Tile colours for scoring ranks, in order of points.
  static const List<Color> tiles = [
    lime,
    lavender,
    sky,
    paleLilac,
    coral,
    olive,
  ];
}

/// Figtree, with tabular figures so numbers do not jump while they count.
abstract final class AppText {
  static const String family = 'Figtree';

  static TextStyle style(
    double size,
    double weight, {
    double letterSpacingEm = 0,
    double? height,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
      fontVariations: [FontVariation('wght', weight)],
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: size * letterSpacingEm,
      height: height,
    );
  }

  static final TextStyle giant = style(
    64,
    700,
    letterSpacingEm: -0.035,
    height: 1,
  );
  static final TextStyle pageTitle = style(28, 600, letterSpacingEm: -0.02);
  static final TextStyle heroTitle = style(
    30,
    700,
    letterSpacingEm: -0.02,
    height: 1.1,
  );
  static final TextStyle cardTitle = style(19, 600, height: 1.1);
  static final TextStyle sectionTitle = style(17, 600);
  static final TextStyle appName = style(16, 700);
  static final TextStyle rowTitle = style(15, 600);
  static final TextStyle body = style(15, 400, height: 1.5);
  static final TextStyle label = style(14, 600);
  static final TextStyle labelStrong = style(14, 700);
  static final TextStyle meta = style(13, 400);
  static final TextStyle metaStrong = style(13, 600);
  static final TextStyle small = style(12, 400);
  static final TextStyle smallStrong = style(12, 600);
  static final TextStyle tiny = style(11, 600);
  static final TextStyle button = style(16, 700);
  static final TextStyle overline = style(11, 700, letterSpacingEm: 0.06);
}

/// iOS style continuous corners. Small radii look square with this curve, so it is only used for
/// the larger rounded shapes; pills and circles stay plain.
abstract final class Radii {
  static const double sheet = 34;
  static const double hero = 26;
  static const double card = 24;
  static const double tile = 18;
  static const double chip = 14;
  static const double field = 12;

  static ShapeBorder shape(
    double radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );
}

/// A spring drawn as a [Curve]: fast at first, then settling, with an optional overshoot. It is
/// tuned to settle at the end of the duration, so the last frame never jumps.
class Spring extends Curve {
  const Spring({required this.bounce});

  /// 0 is critically damped; 0.2 overshoots by 1.5%.
  final double bounce;

  @override
  double transformInternal(double t) {
    final zeta = 1 - bounce;
    // e^(-9.2) is about 0.0001: the motion has died out by t = 1.
    final omega = 9.2 / zeta;
    final spring = SpringDescription(
      mass: 1,
      stiffness: omega * omega,
      damping: 2 * zeta * omega,
    );
    return SpringSimulation(spring, 0, 1, 0).x(t);
  }
}

abstract final class Motion {
  static const Duration press = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 250);
  static const Duration base = Duration(milliseconds: 300);
  static const Duration enter = Duration(milliseconds: 400);
  static const Duration sheet = Duration(milliseconds: 450);
  static const Duration count = Duration(milliseconds: 600);
  static const Duration shimmer = Duration(milliseconds: 1200);
  static const Duration spin = Duration(milliseconds: 800);
  static const Duration toast = Duration(milliseconds: 2200);

  /// Delay between items that enter one after another.
  static const Duration stagger = Duration(milliseconds: 55);

  /// Screens, sheets and cards: no overshoot.
  static const Curve out = Spring(bounce: 0);

  /// Presses, toggles and pops: a small overshoot.
  static const Curve spring = Spring(bounce: 0.2);

  /// How far an entering card rises, in logical pixels.
  static const double rise = 14;
}

/// iOS scrolling everywhere: a flick glides, and pulling past an edge springs back.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

ThemeData appTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? AppColors.light : AppColors.dark;
  final base = ThemeData(brightness: brightness);
  return ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: Accent.lime,
      onPrimary: Accent.onAccent,
      secondary: Accent.lavender,
      onSecondary: Accent.onAccent,
      error: c.red,
      onError: Accent.onAccent,
      surface: c.bg,
      onSurface: c.ink,
    ),
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    textTheme: base.textTheme.apply(
      fontFamily: AppText.family,
      bodyColor: c.ink,
      displayColor: c.ink,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x00000000),
    hoverColor: const Color(0x00000000),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.ink,
      selectionColor: Accent.lime.withValues(alpha: 0.45),
      selectionHandleColor: Accent.lime,
    ),
    extensions: [c],
  );
}
