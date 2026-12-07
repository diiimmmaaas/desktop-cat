import 'dart:ui';

class Screen {
  const Screen({
    required this.name,
    required this.bounds,
    required this.workArea,
    required this.scale,
    required this.isPrimary,
  });

  final String name;
  final Rect bounds;
  final Rect workArea;
  final double scale;
  final bool isPrimary;

  @override
  bool operator ==(Object other) =>
      other is Screen &&
      other.name == name &&
      other.bounds == bounds &&
      other.workArea == workArea &&
      other.scale == scale &&
      other.isPrimary == isPrimary;

  @override
  int get hashCode => Object.hash(name, bounds, workArea, scale, isPrimary);
}

class SavedScreen {
  const SavedScreen({required this.name, required this.bounds});

  final String name;
  final Rect bounds;

  @override
  bool operator ==(Object other) => other is SavedScreen && other.name == name && other.bounds == bounds;

  @override
  int get hashCode => Object.hash(name, bounds);
}

Screen? screenAt(List<Screen> screens, Offset point) {
  for (final screen in screens) {
    if (screen.bounds.contains(point)) return screen;
  }
  return null;
}

Screen pickHome(List<Screen> screens, SavedScreen? saved) {
  if (saved != null) {
    for (final match in [
      (Screen s) => s.name == saved.name && s.bounds == saved.bounds,
      (Screen s) => s.bounds == saved.bounds,
      (Screen s) => s.name == saved.name,
    ]) {
      for (final screen in screens) {
        if (match(screen)) return screen;
      }
    }
  }
  return screens.firstWhere((s) => s.isPrimary, orElse: () => screens.first);
}
