import 'package:flutter/foundation.dart';

import 'cat_theme.dart';
import 'new_year.dart';
import 'theme_store.dart';

class ThemeController {
  ThemeController({required this.store, required this.clock});

  final ThemeStore store;
  final DateTime Function() clock;
  final ValueNotifier<CatTheme> _theme = ValueNotifier(CatTheme.normal);
  ThemeOverride? _override;

  ValueListenable<CatTheme> get theme => _theme;

  Future<void> load() async {
    try {
      _override = await store.load();
    } catch (_) {
      _override = null;
    }
    refresh();
  }

  Future<void> toggle() async {
    final now = clock();
    final value = ThemeOverride(on: _theme.value != CatTheme.newYear, until: nextSeasonChange(now));
    _override = value;
    refresh();
    try {
      await store.save(value);
    } catch (_) {}
  }

  void refresh() {
    _theme.value = newYearOn(now: clock(), override: _override) ? CatTheme.newYear : CatTheme.normal;
  }
}
