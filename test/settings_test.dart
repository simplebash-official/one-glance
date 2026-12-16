import 'dart:convert';

import 'package:card304/score.dart';
import 'package:card304/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void useStored(Map<String, Object> data) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

void main() {
  final village = PointRules({...PointRules.standard.points, 'K': 0, 'Q': 0});

  test('nothing stored: the standard table and the phone theme', () async {
    useStored({});
    final store = await SettingsStore.load();
    expect(store.rules, PointRules.standard);
    expect(store.theme, ThemeChoice.system);
  });

  test('saved points and theme come back on the next launch', () async {
    useStored({});
    final store = await SettingsStore.load();
    var notified = 0;
    store.addListener(() => notified++);
    await store.savePoints(village);
    await store.saveTheme(ThemeChoice.dark);
    expect(notified, 2);
    expect(store.rules, village);

    final again = await SettingsStore.load();
    expect(again.rules, village);
    expect(again.rules.pointsOf('KH'), 0);
    expect(again.theme, ThemeChoice.dark);
  });

  test('stored points missing a rank throw', () async {
    final points = Map.of(PointRules.standard.points)..remove('2');
    useStored({'points': jsonEncode(points)});
    expect(SettingsStore.load(), throwsFormatException);
  });

  test('stored points out of range or not whole numbers throw', () {
    for (final bad in [1000, -1, 2.5, '3', null]) {
      final json = jsonEncode({...PointRules.standard.points, 'K': bad});
      expect(
        () => SettingsStore.decodeRules(json),
        throwsFormatException,
        reason: '$bad',
      );
    }
    expect(() => SettingsStore.decodeRules('[]'), throwsFormatException);
  });

  test('an unknown stored theme throws', () async {
    useStored({'theme': 'blue'});
    expect(SettingsStore.load(), throwsFormatException);
  });
}
