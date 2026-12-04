class ThemeOverride {
  const ThemeOverride({required this.on, required this.until});

  final bool on;
  final DateTime until;
}

bool inNewYearSeason(DateTime now) =>
    (now.month == 12 && now.day >= 15) || (now.month == 1 && now.day <= 14);

DateTime nextSeasonChange(DateTime now) {
  final day = DateTime(now.year, now.month, now.day);
  final candidates = [
    DateTime(now.year, 1, 15),
    DateTime(now.year, 12, 15),
    DateTime(now.year + 1, 1, 15),
  ];
  return candidates.firstWhere((change) => change.isAfter(day));
}

bool newYearOn({required DateTime now, ThemeOverride? override}) {
  if (override != null && now.isBefore(override.until)) return override.on;
  return inNewYearSeason(now);
}
