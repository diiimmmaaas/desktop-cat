import 'dart:ui';

class DesktopWindow {
  const DesktopWindow(this.id, this.rect);

  final int id;
  final Rect rect;

  @override
  bool operator ==(Object other) => other is DesktopWindow && other.id == id && other.rect == rect;

  @override
  int get hashCode => Object.hash(id, rect);
}
