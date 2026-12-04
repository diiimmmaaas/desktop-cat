import 'package:desktop_cat/cat/phrases.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

String pick({
  required int hour,
  Duration uptime = const Duration(minutes: 10),
  Duration? sinceCare,
  double roll = 0.5,
  List<String> themeLines = const [],
  bool snowing = false,
  List<double>? rolls,
}) => pickPhrase(
  now: DateTime(2026, 12, 3, hour),
  uptime: uptime,
  sinceCareLine: sinceCare,
  random: ScriptedRandom(doubles: rolls ?? [roll, 0.0]),
  themeLines: themeLines,
  snowing: snowing,
);

void main() {
  test('care line after two hours when never said', () {
    expect(pick(hour: 16, uptime: const Duration(hours: 3)), careLine);
  });

  test('care line again only after an hour', () {
    expect(pick(hour: 16, uptime: const Duration(hours: 3), sinceCare: const Duration(minutes: 30)), isNot(careLine));
    expect(pick(hour: 16, uptime: const Duration(hours: 3), sinceCare: const Duration(minutes: 61)), careLine);
  });

  test('morning line half the time in the morning', () {
    expect(pick(hour: 8, roll: 0.2), morningLine);
    expect(catLines, contains(pick(hour: 8, roll: 0.8)));
  });

  test('lunch and late lines', () {
    expect(pick(hour: 13, roll: 0.2), lunchLine);
    expect(pick(hour: 2, roll: 0.2), lateLine);
  });

  test('afternoon is cat talk only', () {
    expect(catLines, contains(pick(hour: 16, roll: 0.2)));
  });

  test('a theme line about half the time', () {
    expect(newYearLines, contains(pick(hour: 16, themeLines: newYearLines, rolls: [0.2, 0.0])));
    expect(catLines, contains(pick(hour: 16, themeLines: newYearLines, rolls: [0.8, 0.0])));
  });

  test('snow line only while it snows', () {
    final calm = {
      for (var i = 0; i < 5; i++) pick(hour: 16, themeLines: newYearLines, rolls: [0.2, i / 5 + 0.01]),
    };
    expect(calm, isNot(contains(snowLine)));
    expect(calm, unorderedEquals(newYearLines));
    final snowy = {
      for (var i = 0; i < 5; i++)
        pick(hour: 16, themeLines: newYearLines, snowing: true, rolls: [0.2, i / 5 + 0.01]),
    };
    expect(snowy, unorderedEquals([...newYearLines, snowLine]));
  });

  test('care line still wins in a theme', () {
    expect(
      pick(hour: 16, uptime: const Duration(hours: 3), themeLines: newYearLines, rolls: [0.2, 0.0]),
      careLine,
    );
  });
}
