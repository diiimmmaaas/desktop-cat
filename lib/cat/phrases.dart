import 'dart:math';

const catLines = ['мяу', 'мрр', 'погладь меня', 'мне скучно'];
const caughtLine = 'поймал!';
const purrLine = 'мрр…';
const morningLine = 'доброе утро';
const lunchLine = 'обед?';
const lateLine = 'уже поздно, иди спать';
const careLine = 'ты давно сидишь, разомнись';

const _careAfter = Duration(hours: 2);
const _careEvery = Duration(hours: 1);

String pickPhrase({
  required DateTime now,
  required Duration uptime,
  required Duration? sinceCareLine,
  required Random random,
}) {
  if (uptime >= _careAfter && (sinceCareLine == null || sinceCareLine >= _careEvery)) return careLine;
  final timeLine = _timeLine(now.hour);
  if (timeLine != null && random.nextDouble() < 0.5) return timeLine;
  return catLines[random.nextInt(catLines.length)];
}

String? _timeLine(int hour) {
  if (hour >= 6 && hour <= 11) return morningLine;
  if (hour >= 12 && hour <= 14) return lunchLine;
  if (hour <= 5) return lateLine;
  return null;
}
