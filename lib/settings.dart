// What the player chose, kept on the phone: card points and the app's look.
//
// Nothing stored means the player has not chosen yet: the standard 304 table and the phone's own
// light or dark setting. Anything stored that is not a complete, valid value throws.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'score.dart';

enum ThemeChoice { system, light, dark }

class SettingsStore extends ChangeNotifier {
  SettingsStore._(this._prefs, this._rules, this._theme);

  static const String _pointsKey = 'points';
  static const String _themeKey = 'theme';

  final SharedPreferencesWithCache _prefs;
  PointRules _rules;
  ThemeChoice _theme;

  PointRules get rules => _rules;
  ThemeChoice get theme => _theme;

  static Future<SettingsStore> load() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_pointsKey, _themeKey},
      ),
    );
    final points = prefs.getString(_pointsKey);
    final theme = prefs.getString(_themeKey);
    return SettingsStore._(
      prefs,
      points == null ? PointRules.standard : decodeRules(points),
      theme == null ? ThemeChoice.system : decodeTheme(theme),
    );
  }

  /// A JSON object of all 13 ranks to whole numbers 0 to [maxPoints].
  static PointRules decodeRules(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Saved points are not a map', json);
    }
    return PointRules({
      for (final entry in decoded.entries)
        entry.key: switch (entry.value) {
          final int points => points,
          _ => throw FormatException(
            'Saved points for ${entry.key} are not a whole number',
            json,
          ),
        },
    });
  }

  static ThemeChoice decodeTheme(String name) {
    for (final choice in ThemeChoice.values) {
      if (choice.name == name) return choice;
    }
    throw FormatException('Unknown theme', name);
  }

  Future<void> savePoints(PointRules rules) async {
    await _prefs.setString(_pointsKey, jsonEncode(rules.points));
    _rules = rules;
    notifyListeners();
  }

  Future<void> saveTheme(ThemeChoice theme) async {
    await _prefs.setString(_themeKey, theme.name);
    _theme = theme;
    notifyListeners();
  }
}
