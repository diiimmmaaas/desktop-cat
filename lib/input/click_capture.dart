import 'dart:ui';

bool shouldCaptureClicks({required Offset? cursor, required Iterable<Rect> hitRects, required bool dragging}) {
  if (dragging) return true;
  if (cursor == null) return false;
  return hitRects.any((rect) => rect.contains(cursor));
}
