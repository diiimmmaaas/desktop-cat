import 'package:desktop_cat/theme/new_year.dart';
import 'package:desktop_cat/theme/theme_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  test('nothing saved loads as null', () async {
    expect(await PrefsThemeStore().load(), isNull);
  });

  test('a saved choice loads back', () async {
    await PrefsThemeStore().save(ThemeOverride(on: false, until: DateTime(2027, 1, 15)));
    final loaded = await PrefsThemeStore().load();
    expect(loaded!.on, isFalse);
    expect(loaded.until, DateTime(2027, 1, 15));
  });

  test('an unreadable date loads as null', () async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.withData({
      'newYearOn': true,
      'newYearUntil': 'soon',
    });
    expect(await PrefsThemeStore().load(), isNull);
  });
}
