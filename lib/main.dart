import 'package:material_ui/material_ui.dart';

import 'detector.dart';
import 'home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final detector = await Detector.load();
  runApp(CardApp(detector: detector));
}

class CardApp extends StatelessWidget {
  const CardApp({super.key, required this.detector});

  final Detector detector;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Card 304',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: HomeScreen(detector: detector),
    );
  }
}
