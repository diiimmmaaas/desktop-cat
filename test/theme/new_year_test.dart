import 'package:desktop_cat/theme/new_year.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('season covers 15 Dec to 14 Jan', () {
    expect(inNewYearSeason(DateTime(2026, 12, 14, 23, 59)), isFalse);
    expect(inNewYearSeason(DateTime(2026, 12, 15)), isTrue);
    expect(inNewYearSeason(DateTime(2026, 12, 31, 23)), isTrue);
    expect(inNewYearSeason(DateTime(2027, 1, 1)), isTrue);
    expect(inNewYearSeason(DateTime(2027, 1, 14, 23, 59)), isTrue);
    expect(inNewYearSeason(DateTime(2027, 1, 15)), isFalse);
  });

  test('next season change', () {
    expect(nextSeasonChange(DateTime(2026, 12, 20)), DateTime(2027, 1, 15));
    expect(nextSeasonChange(DateTime(2026, 8, 3)), DateTime(2026, 12, 15));
    expect(nextSeasonChange(DateTime(2027, 1, 15, 10)), DateTime(2027, 12, 15));
    expect(nextSeasonChange(DateTime(2026, 12, 15)), DateTime(2027, 1, 15));
    expect(nextSeasonChange(DateTime(2027, 1, 3)), DateTime(2027, 1, 15));
  });

  test('override wins until it expires', () {
    final off = ThemeOverride(on: false, until: DateTime(2027, 1, 15));
    expect(newYearOn(now: DateTime(2026, 12, 20), override: off), isFalse);
    expect(newYearOn(now: DateTime(2027, 1, 15), override: off), isFalse);
    expect(newYearOn(now: DateTime(2027, 12, 16), override: off), isTrue);
    final summer = ThemeOverride(on: true, until: DateTime(2026, 12, 15));
    expect(newYearOn(now: DateTime(2026, 8, 3), override: summer), isTrue);
    expect(newYearOn(now: DateTime(2026, 12, 20), override: summer), isTrue);
    expect(newYearOn(now: DateTime(2027, 1, 20), override: summer), isFalse);
  });

  test('a stale override is ignored', () {
    final stale = ThemeOverride(on: true, until: DateTime(2026, 1, 15));
    expect(newYearOn(now: DateTime(2026, 7, 1), override: stale), isFalse);
  });

  test('no override follows the season', () {
    expect(newYearOn(now: DateTime(2026, 12, 20)), isTrue);
    expect(newYearOn(now: DateTime(2026, 8, 3)), isFalse);
  });
}
