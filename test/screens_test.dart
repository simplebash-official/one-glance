import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';

import 'package:card304/detector.dart';
import 'package:card304/screens/about_screen.dart';
import 'package:card304/screens/home_screen.dart';
import 'package:card304/screens/settings_screen.dart';
import 'package:card304/score.dart';
import 'package:card304/settings.dart';
import 'package:card304/theme.dart';
import 'package:card304/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The cards of test_assets/1.png, from the reference run.
const photo1 = [
  '2C',
  '3H',
  '7H',
  '7S',
  '8S',
  '9C',
  '9S',
  'AH',
  'AS',
  'KC',
  'KH',
  'QC',
  'QS',
];

/// A hand of [cards] with made-up boxes inside a 200 x 100 photo.
DetectedHand handOf(List<String> cards) => DetectedHand(
  width: 200,
  height: 100,
  boxes: {
    for (final (i, card) in cards.indexed)
      card: Rect.fromLTWH(10.0 + i * 13, 20, 12, 30),
  },
);

/// A real 200 x 100 PNG of one [colour], so the photo decodes as on the phone.
Future<Uint8List> pngPhoto(Color colour) async {
  final recorder = PictureRecorder();
  Canvas(recorder)
      .drawRect(const Rect.fromLTWH(0, 0, 200, 100), Paint()..color = colour);
  final image = await recorder.endRecording().toImage(200, 100);
  final data = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

Future<SettingsStore> storeWith(Map<String, Object> stored) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(stored);
  return SettingsStore.load();
}

Widget app(SettingsStore store, Widget home) =>
    MaterialApp(theme: appTheme(Brightness.light), home: home);

/// Home with a detector that hands back whatever the test adds to [passes].
class FakeHome {
  FakeHome(this.store, this.photo);

  final SettingsStore store;
  final Uint8List photo;
  StreamController<DetectedHand> passes = StreamController();

  /// Where each photo was asked for, in order.
  final List<ImageSource> sources = [];

  Widget get widget => app(
    store,
    HomeScreen(
      store: store,
      detect: (rgba, width, height) {
        expect((width, height), (200, 100));
        expect(rgba.length, 200 * 100 * 4);
        return passes.stream;
      },
      pickPhoto: (BuildContext context, ImageSource source) async {
        sources.add(source);
        return photo;
      },
    ),
  );

  /// Takes a photo and lets the real decode finish.
  Future<void> takePhoto(WidgetTester tester) async {
    await tester.tap(find.text('Take photo'));
    await untilCounting(tester);
  }

  /// Lets the real decode (and, for a dim photo, the OpenCV clean-up) finish.
  Future<void> untilCounting(WidgetTester tester) async {
    for (var i = 0; i < 100 && find.text('Counting').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text('Counting'), findsOneWidget);
  }

  /// Sends the two passes of [cards] and lets the result settle.
  Future<void> count(WidgetTester tester, List<String> cards) async {
    passes.add(handOf(cards.sublist(0, cards.length - 2)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Counting the cards'), findsOneWidget);
    passes.add(handOf(cards));
    await passes.close();
    await tester.pump();
    await tester.pumpAndSettle();
  }
}

Text textOf(WidgetTester tester, String text) => tester.widget(find.text(text));

/// A Pixel 9a sized screen.
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  // Card faces (luma) at 232, 112 and 48: good light, dim and dark.
  late Uint8List photo;
  late Uint8List dimPhoto;
  late Uint8List darkPhoto;
  final village = PointRules({...PointRules.standard.points, 'K': 0, 'Q': 0});

  setUpAll(() async {
    photo = await pngPhoto(const Color(0xFFE8E8E8));
    dimPhoto = await pngPhoto(const Color(0xFF707070));
    darkPhoto = await pngPhoto(const Color(0xFF303030));
    // The app's own font, so text takes the room it takes on the phone.
    final font = FontLoader(AppText.family)
      ..addFont(
        File('assets/fonts/Figtree.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await font.load();
  });

  testWidgets('Start shows a tile for each scoring rank of the rules', (
    tester,
  ) async {
    phone(tester);
    final store = await tester.runAsync(
      () => storeWith({
        'points':
            '{"J":30,"9":20,"A":11,"10":10,"K":0,"Q":0,'
            '"8":0,"7":0,"6":0,"5":0,"4":0,"3":0,"2":0}',
      }),
    );
    await tester.pumpWidget(FakeHome(store!, photo).widget);
    await tester.pumpAndSettle();
    expect(find.text('Photograph your hand'), findsOneWidget);
    for (final rank in ['J', '9', 'A', '10']) {
      expect(find.text(rank), findsWidgets, reason: rank);
    }
    expect(find.text('K'), findsNothing);
    expect(find.text('Q'), findsNothing);
    expect(find.text('K, Q and every other card count 0.'), findsOneWidget);
  });

  testWidgets('a photo in good light shows no light note', (tester) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    final home = FakeHome(store!, photo);
    await tester.pumpWidget(home.widget);
    await tester.pumpAndSettle();
    await home.takePhoto(tester);
    await home.count(tester, photo1);
    expect(find.text('Low light · photo cleaned up'), findsNothing);
    expect(find.text('Too dark to read every card'), findsNothing);
  });

  testWidgets('a dim photo says it was cleaned up', (tester) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    final home = FakeHome(store!, dimPhoto);
    await tester.pumpWidget(home.widget);
    await tester.pumpAndSettle();
    await home.takePhoto(tester);
    await home.count(tester, photo1);
    expect(find.text('Low light · photo cleaned up'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Low light. The photo was cleaned up before counting.',
      ),
      findsOneWidget,
    );
    expect(find.text('Too dark to read every card'), findsNothing);
  });

  testWidgets('a dark photo warns, and Retake opens the camera again', (
    tester,
  ) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    final home = FakeHome(store!, darkPhoto);
    await tester.pumpWidget(home.widget);
    await tester.pumpAndSettle();
    await home.takePhoto(tester);
    await home.count(tester, photo1);
    expect(find.text('Too dark to read every card'), findsOneWidget);
    expect(find.text('Low light · photo cleaned up'), findsNothing);
    // The cards found still count.
    expect(find.text('72'), findsNWidgets(2));

    home.passes = StreamController();
    await tester.ensureVisible(find.text('Retake'));
    await tester.tap(find.text('Retake'));
    await home.untilCounting(tester);
    expect(home.sources, [ImageSource.camera, ImageSource.camera]);
  });

  testWidgets('a photo is counted, then cards can be left out and added', (
    tester,
  ) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    final home = FakeHome(store!, photo);
    await tester.pumpWidget(home.widget);
    await tester.pumpAndSettle();
    await home.takePhoto(tester);
    expect(find.text('Counting'), findsOneWidget);
    await home.count(tester, photo1);

    expect(find.text('This team'), findsNWidgets(2));
    expect(find.text('72'), findsNWidgets(2));
    expect(find.text('232'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'This team 72 points, other team 232 points, of 304',
      ),
      findsOneWidget,
    );
    expect(find.text('304 − 72'), findsOneWidget);
    expect(find.text('of 304'), findsOneWidget);
    expect(find.text('New photo'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Leave out Nine of spades'));
    await tester.pumpAndSettle();
    expect(find.text('52'), findsNWidgets(2));
    expect(
      find.bySemanticsLabel(
        'This team 52 points, other team 252 points, of 304',
      ),
      findsOneWidget,
    );
    expect(find.text('304 − 52'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Count Nine of spades'));
    await tester.pumpAndSettle();
    expect(find.text('72'), findsNWidgets(2));

    await tester.tap(find.text('Add card'));
    await tester.pumpAndSettle();
    expect(find.text('Pick a rank and a suit'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Nine, 20 points'));
    await tester.tap(find.bySemanticsLabel('spades'));
    await tester.pumpAndSettle();
    final duplicate = find.bySemanticsLabel(
      'Nine of spades is already in the hand',
    );
    expect(duplicate, findsOneWidget);
    await tester.tap(duplicate);
    await tester.pumpAndSettle();
    expect(find.text('Add a missed card'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('hearts'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add Nine of hearts, 20 points'));
    await tester.pumpAndSettle();
    expect(find.text('Add a missed card'), findsNothing);
    expect(find.text('92'), findsNWidgets(2));
    expect(
      find.bySemanticsLabel(
        'This team 92 points, other team 212 points, of 304',
      ),
      findsOneWidget,
    );
    expect(find.text('304 − 92'), findsOneWidget);
    expect(find.bySemanticsLabel('Leave out Nine of hearts'), findsOneWidget);
  });

  testWidgets('the village rules count K and Q as 0', (tester) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    await tester.runAsync(() => store!.savePoints(village));
    final home = FakeHome(store!, photo);
    await tester.pumpWidget(home.widget);
    await tester.pumpAndSettle();
    await home.takePhoto(tester);
    await home.count(tester, photo1);
    expect(find.text('62'), findsNWidgets(2));
    expect(
      find.bySemanticsLabel(
        'This team 62 points, other team 222 points, of 284',
      ),
      findsOneWidget,
    );
    expect(find.text('284 − 62'), findsOneWidget);
    expect(find.text('of 284'), findsOneWidget);
  });

  testWidgets(
    'settings: a blank field blocks saving, 0 saves, standard resets',
    (tester) async {
      phone(tester);
      final store = await tester.runAsync(() => storeWith({}));
      await tester.pumpWidget(app(store!, SettingsScreen(store: store)));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('304'), findsOneWidget);

      final king = find.bySemanticsLabel('Points for King');
      await tester.enterText(
        find.descendant(of: king, matching: find.byType(EditableText)),
        '',
      );
      await tester.pumpAndSettle();
      expect(find.text('Fix 1 card first'), findsOneWidget);
      expect(find.text('Enter 0 to 999'), findsOneWidget);
      expect(find.text('A card needs a number'), findsOneWidget);
      await tester.tap(find.text('Fix 1 card first'));
      await tester.pumpAndSettle();
      expect(store.rules, PointRules.standard);

      await tester.enterText(
        find.descendant(of: king, matching: find.byType(EditableText)),
        '0',
      );
      await tester.pumpAndSettle();
      expect(find.text('Standard is 3'), findsOneWidget);
      expect(find.text('K changed'), findsOneWidget);
      expect(find.text('292'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('Save points'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(store.rules.pointsOf('KH'), 0);
      expect(find.text('Points saved'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await tester.tap(find.text('Use standard'));
      await tester.pumpAndSettle();
      expect(find.text('Standard rules'), findsOneWidget);
      expect(find.text('Save points'), findsOneWidget);
      expect(store.rules.pointsOf('KH'), 0);

      final again = await tester.runAsync(SettingsStore.load);
      expect(again!.rules.pointsOf('KH'), 0);
    },
  );

  testWidgets('the header stays below the status bar while the page scrolls', (
    tester,
  ) async {
    phone(tester);
    tester.view.padding = const FakeViewPadding(top: 40);
    final store = await tester.runAsync(() => storeWith({}));
    await tester.pumpWidget(app(store!, SettingsScreen(store: store)));
    await tester.pumpAndSettle();
    final title = tester.getRect(find.text('Settings'));
    expect(title.top, greaterThanOrEqualTo(40));
    final list = find.byType(ListView);
    expect(tester.getRect(list).top, greaterThan(title.bottom));

    await tester.drag(list, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Settings')), title);
    expect(find.text('Your points').hitTestable(), findsNothing);
  });

  testWidgets('Back on Home closes the app only when pressed twice', (
    tester,
  ) async {
    phone(tester);
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final store = await tester.runAsync(() => storeWith({}));
    await tester.pumpWidget(FakeHome(store!, photo).widget);
    await tester.pumpAndSettle();
    bool hinted() => tester.widget<Toast>(find.byType(Toast)).visible;
    expect(hinted(), isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(exits, 0);
    expect(find.text('Photograph your hand'), findsOneWidget);
    expect(hinted(), isTrue);
    expect(find.text('Tap back again to exit'), findsOneWidget);

    // Too late: the hint has gone, so Back only shows it again.
    await tester.pump(Motion.toast);
    expect(hinted(), isFalse);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exits, 1);
    await tester.pumpAndSettle(Motion.toast);
  });

  testWidgets('the theme choice is saved', (tester) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    await tester.pumpWidget(app(store!, SettingsScreen(store: store)));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Dark'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(store.theme, ThemeChoice.dark);
    final again = await tester.runAsync(SettingsStore.load);
    expect(again!.theme, ThemeChoice.dark);
  });

  testWidgets('About names the maker and calls the number', (tester) async {
    phone(tester);
    final store = await tester.runAsync(() => storeWith({}));
    await tester.pumpWidget(app(store!, AboutScreen(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('Mayura Sandakalum'), findsOneWidget);
    expect(find.text('Simplebash'), findsOneWidget);
    expect(find.text('076 666 5142'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Call Mayura on 076 666 5142'),
      findsOneWidget,
    );
    expect(phoneUri, Uri.parse('tel:+94766665142'));
    expect(find.text('Version $appVersion'), findsOneWidget);
  });

  test('the version shown in About is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .singleWhere((line) => line.startsWith('version: '));
    expect(line, startsWith('version: $appVersion+'));
  });

  test('the spring settles at the end of its time', () {
    for (final curve in [Motion.out, Motion.spring]) {
      expect(curve.transform(0.98), closeTo(1, 0.003));
      expect(curve.transform(0), 0);
      expect(curve.transform(1), 1);
    }
    expect(Motion.out.transform(0.5), greaterThan(0.9));
  });

  test('the zero note reads well for any number of zero ranks', () {
    expect(zeroNote(['K']), 'K counts 0.');
    expect(zeroNote(['K', 'Q']), 'K and Q count 0.');
    expect(
      zeroNote(['8', '7', '6', '5', '4', '3', '2']),
      '8, 7 and every other card count 0.',
    );
    expect(zeroNote(ranks), 'Every card counts 0.');
  });
}
