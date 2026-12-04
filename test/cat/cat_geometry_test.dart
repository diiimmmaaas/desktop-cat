import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const area = Size(1000, 800);

  test('frame rect is centered on x with the floor row on the screen bottom', () {
    expect(catFrameRect(x: 200, height: 0, area: area), Rect.fromLTWH(80, 800 - 144, 240, 192));
  });

  test('height lifts the frame', () {
    expect(catFrameRect(x: 200, height: 100, area: area).top, 800 - 144 - 100);
  });

  test('frame rect snaps to physical pixels so the art stays sharp', () {
    final rect = catFrameRect(x: 200.3, height: 10.2, area: area, pixelRatio: 2);
    expect(rect.left * 2, (rect.left * 2).roundToDouble());
    expect(rect.top * 2, (rect.top * 2).roundToDouble());
    expect(rect.size, const Size(240, 192));
  });

  test('hit box faces left by default', () {
    final rect = catHitRect(x: 200, height: 0, facing: -1, area: area);
    expect(rect.left, 80 + 20 * 3);
    expect(rect.right, 80 + 58 * 3);
    expect(rect.top, 800 - 144 + 16 * 3);
    expect(rect.bottom, 800);
  });

  test('hit box mirrors when facing right', () {
    final rect = catHitRect(x: 200, height: 0, facing: 1, area: area);
    expect(rect.left, 80 + (80 - 58) * 3);
    expect(rect.right, 80 + (80 - 20) * 3);
  });
}
