import 'package:shared_preferences/shared_preferences.dart';

import 'new_year.dart';

abstract interface class ThemeStore {
  Future<ThemeOverride?> load();

  Future<void> save(ThemeOverride value);
}

class PrefsThemeStore implements ThemeStore {
  static const _onKey = 'newYearOn';
  static const _untilKey = 'newYearUntil';

  final _prefs = SharedPreferencesAsync();

  @override
  Future<ThemeOverride?> load() async {
    final on = await _prefs.getBool(_onKey);
    final until = DateTime.tryParse(await _prefs.getString(_untilKey) ?? '');
    if (on == null || until == null) return null;
    return ThemeOverride(on: on, until: until);
  }

  @override
  Future<void> save(ThemeOverride value) async {
    await _prefs.setBool(_onKey, value.on);
    await _prefs.setString(_untilKey, value.until.toIso8601String());
  }
}
