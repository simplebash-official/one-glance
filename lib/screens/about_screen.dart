// About: the app, who made it, how to reach them, and how the counting works.
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../motion.dart';
import '../score.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Shown on this screen; a test keeps it equal to the version in pubspec.yaml.
const String appVersion = '1.0.0';

const String phoneText = '076 666 5142';
final Uri phoneUri = Uri.parse('tel:+94766665142');

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.store});

  final SettingsStore store;

  Future<void> _call() async {
    if (!await launchUrl(phoneUri)) {
      throw StateError('No app opened $phoneUri');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rules = store.rules;
    final scoring = [
      for (final rank in ranks)
        if (rules.points[rank]! > 0) rank,
    ]..sort((a, b) => rules.points[b]!.compareTo(rules.points[a]!));
    final pointsText = scoring.isEmpty
        ? 'Every card counts 0.'
        : '${[for (final rank in scoring) '$rank ${rules.points[rank]}'].join(', ')}.';
    return Scaffold(
      body: Stack(
        children: [
          PinnedPage(
            header: const Reveal(index: 0, child: PageHeader(title: 'About')),
            list: ListView(
              padding: EdgeInsets.only(
                bottom: 72 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Reveal(
                  index: 1,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(Radii.hero),
                      child: HeroCard(
                        padding: const EdgeInsets.fromLTRB(18, 22, 18, 34),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Positioned(
                              right: -58,
                              top: -62,
                              child: _HatchDisc(color: Accent.lime, size: 140),
                            ),
                            const Positioned(
                              left: -62,
                              bottom: -86,
                              child: _HatchDisc(
                                color: Accent.lavender,
                                size: 110,
                              ),
                            ),
                            Center(
                              child: Column(
                                children: [
                                  const AppLogo(size: 80),
                                  const SizedBox(height: 14),
                                  Text(
                                    'One Glance',
                                    style: AppText.style(
                                      26,
                                      800,
                                      letterSpacingEm: -0.02,
                                    ).copyWith(color: Accent.heroInk),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Version $appVersion',
                                    style: AppText.meta.copyWith(
                                      color: Accent.heroSub,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Photograph a 304 hand and get the points. Every card is found on '
                                    'your phone, with no internet after the first download.',
                                    textAlign: TextAlign.center,
                                    style: AppText.body.copyWith(
                                      color: const Color(0xFF3E3E43),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Reveal(
                  index: 2,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                    child: Text('Made by', style: AppText.sectionTitle),
                  ),
                ),
                Reveal(
                  index: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Panel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          const _Row(
                            avatar: _Avatar(
                              color: Accent.lime,
                              child: _Initials('MS', Accent.onAccent, 14),
                            ),
                            title: 'Mayura Sandakalum',
                            subtitle: 'Developer',
                            trailing: null,
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: c.line.withValues(alpha: 0.4),
                          ),
                          const _Row(
                            avatar: _Avatar(
                              color: Accent.dark,
                              child: _Initials('S', Color(0xFFFFFFFF), 15),
                            ),
                            title: 'Simplebash',
                            subtitle: 'Company',
                            trailing: null,
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: c.line.withValues(alpha: 0.4),
                          ),
                          Pressable(
                            onTap: _call,
                            semanticLabel: 'Call Mayura on $phoneText',
                            child: _Row(
                              avatar: const _Avatar(
                                color: Accent.lavender,
                                child: Icon24(
                                  AppIcon.phone,
                                  size: 18,
                                  color: Accent.onAccent,
                                ),
                              ),
                              title: phoneText,
                              subtitle: 'Phone · tap to call',
                              trailing: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Accent.lime,
                                  borderRadius: BorderRadius.circular(17),
                                ),
                                child: Text(
                                  'Call',
                                  style: AppText.style(
                                    13,
                                    700,
                                  ).copyWith(color: Accent.onAccent),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Reveal(
                  index: 4,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                    child: Text('How it works', style: AppText.sectionTitle),
                  ),
                ),
                Reveal(
                  index: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Panel(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'A YOLO11 card model (lgd-gen4, AGPL-3.0) runs on the phone\'s GPU and '
                        'reads each card\'s corner. Your points: $pointsText',
                        style: AppText.style(
                          14,
                          400,
                          height: 1.45,
                        ).copyWith(color: c.sub),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 28 + MediaQuery.paddingOf(context).bottom,
            child: IgnorePointer(
              child: Text(
                '© 2026 Simplebash',
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: c.sub),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.avatar,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final Widget avatar;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final end = trailing;
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.rowTitle),
                Text(
                  subtitle,
                  style: AppText.small.copyWith(color: context.colors.sub),
                ),
              ],
            ),
          ),
          ?end,
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: child,
  );
}

class _Initials extends StatelessWidget {
  const _Initials(this.text, this.color, this.size);

  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.style(size, 800).copyWith(color: color));
}

/// A striped disc that decorates the About hero.
class _HatchDisc extends StatelessWidget {
  const _HatchDisc({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Container(
      width: size,
      height: size,
      color: color,
      child: const CustomPaint(
        painter: HatchPainter(color: Color(0x241F1F1F), gap: 11),
      ),
    ),
  );
}
