import 'dart:ui';

import '../desktop/desktop_window.dart';
import 'cat_geometry.dart';

const double minLedgeLength = 150.0;
const double ledgeHeadroom = (catFloorRow - catArtTop) * catScale;
const double minLedgeLift = 60.0;

class Ledge {
  const Ledge({required this.windowId, required this.y, required this.left, required this.right});

  final int windowId;
  final double y;
  final double left;
  final double right;

  bool contains(double x) => left <= x && x <= right;

  @override
  bool operator ==(Object other) =>
      other is Ledge && other.windowId == windowId && other.y == y && other.left == left && other.right == right;

  @override
  int get hashCode => Object.hash(windowId, y, left, right);
}

List<Ledge> visibleLedges(List<DesktopWindow> frontToBack, Size area) {
  final result = <Ledge>[];
  for (var i = 0; i < frontToBack.length; i++) {
    final window = frontToBack[i];
    final y = window.rect.top;
    if (y < ledgeHeadroom || y > area.height - minLedgeLift) continue;
    var pieces = [(window.rect.left.clamp(0.0, area.width), window.rect.right.clamp(0.0, area.width))];
    for (var j = 0; j < i; j++) {
      final cover = frontToBack[j].rect;
      if (cover.top > y || y > cover.bottom) continue;
      pieces = [
        for (final (left, right) in pieces) ...[
          if (left < cover.left) (left, right < cover.left ? right : cover.left),
          if (right > cover.right) (left > cover.right ? left : cover.right, right),
        ],
      ];
    }
    for (final (left, right) in pieces) {
      if (right - left >= minLedgeLength) {
        result.add(Ledge(windowId: window.id, y: y, left: left, right: right));
      }
    }
  }
  return result;
}
