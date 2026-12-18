import 'package:material_ui/material_ui.dart';

import 'screens/splash_screen.dart';
import 'settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SettingsStore.load();
  runApp(CardApp(store: store));
}

class CardApp extends StatelessWidget {
  const CardApp({super.key, required this.store});

  final SettingsStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'One Glance',
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: switch (store.theme) {
          ThemeChoice.system => ThemeMode.system,
          ThemeChoice.light => ThemeMode.light,
          ThemeChoice.dark => ThemeMode.dark,
        },
        themeAnimationDuration: Motion.base,
        themeAnimationCurve: Motion.out,
        scrollBehavior: const AppScrollBehavior(),
        home: SplashScreen(store: store),
      ),
    );
  }
}
