import 'dart:ui';

import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/ledges.dart';
import 'package:desktop_cat/desktop/desktop_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const area = Size(1600, 1000);

  List<Ledge> ledges(List<Rect> frontToBack) =>
      visibleLedges([for (var i = 0; i < frontToBack.length; i++) DesktopWindow(i + 1, frontToBack[i])], area);

  test('a single window gives one ledge along its top edge', () {
    expect(ledges([const Rect.fromLTWH(200, 400, 600, 300)]), [
      const Ledge(windowId: 1, y: 400, left: 200, right: 800),
    ]);
  });

  test('a front window covering the middle of the edge splits it in two', () {
    expect(ledges([const Rect.fromLTWH(400, 300, 200, 400), const Rect.fromLTWH(200, 400, 600, 300)]), [
      const Ledge(windowId: 1, y: 300, left: 400, right: 600),
      const Ledge(windowId: 2, y: 400, left: 200, right: 400),
      const Ledge(windowId: 2, y: 400, left: 600, right: 800),
    ]);
  });

  test('a front window whose bottom is above the edge does not cut it', () {
    expect(ledges([const Rect.fromLTWH(400, 100, 200, 250), const Rect.fromLTWH(200, 400, 600, 300)]), [
      const Ledge(windowId: 2, y: 400, left: 200, right: 800),
    ]);
  });

  test('ledges are clipped to the screen', () {
    expect(ledges([const Rect.fromLTWH(-100, 400, 500, 300)]), [const Ledge(windowId: 1, y: 400, left: 0, right: 400)]);
    expect(ledges([const Rect.fromLTWH(1400, 400, 600, 300)]), [
      const Ledge(windowId: 1, y: 400, left: 1400, right: 1600),
    ]);
  });

  test('too short, too high and too low ledges are dropped', () {
    expect(ledges([const Rect.fromLTWH(200, 400, 149, 300)]), isEmpty);
    expect(ledges([const Rect.fromLTWH(0, 116, 1600, 800)]), isEmpty);
    expect(ledges([const Rect.fromLTWH(200, 941, 600, 300)]), isEmpty);
  });

  test('boundary ledges are kept', () {
    expect(ledges([const Rect.fromLTWH(200, 117, 600, 300)]), hasLength(1));
    expect(ledges([const Rect.fromLTWH(200, 940, 600, 300)]), hasLength(1));
    expect(ledges([const Rect.fromLTWH(200, 400, 150, 300)]), hasLength(1));
  });

  test('contains includes both ends and excludes just outside', () {
    const ledge = Ledge(windowId: 1, y: 400, left: 200, right: 800);
    expect(ledge.contains(200), isTrue);
    expect(ledge.contains(800), isTrue);
    expect(ledge.contains(199.9), isFalse);
    expect(ledge.contains(800.1), isFalse);
  });

  test('the headroom above a ledge is exactly the art above her paws', () {
    expect(ledgeHeadroom, (catFloorRow - catArtTop) * catScale);
  });
}
