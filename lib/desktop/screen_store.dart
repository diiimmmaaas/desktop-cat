import 'dart:convert';
import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

import 'screens.dart';

abstract interface class ScreenStore {
  Future<SavedScreen?> load();

  Future<void> save(SavedScreen value);
}

class PrefsScreenStore implements ScreenStore {
  static const _key = 'homeScreen';

  final _prefs = SharedPreferencesAsync();

  @override
  Future<SavedScreen?> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return SavedScreen(
        name: json['name'] as String,
        bounds: Rect.fromLTWH(
          (json['left'] as num).toDouble(),
          (json['top'] as num).toDouble(),
          (json['width'] as num).toDouble(),
          (json['height'] as num).toDouble(),
        ),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(SavedScreen value) => _prefs.setString(
    _key,
    jsonEncode({
      'name': value.name,
      'left': value.bounds.left,
      'top': value.bounds.top,
      'width': value.bounds.width,
      'height': value.bounds.height,
    }),
  );
}
