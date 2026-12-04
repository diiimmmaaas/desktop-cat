import 'dart:io';

import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/christmas_tree.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _pointPixels = catArtDensity / catScale;

int _alpha(String path, double x, double y) =>
    img.decodePng(File(path).readAsBytesSync())!.getPixel(x.round(), y.round()).a.toInt();

void main() {
  final baubleHeight = -ChristmasTree.hook.dy - Bauble.thread - Bauble.diameter / 2;

  test('the bauble hangs at the height of her raised paw', () {
    expect(baubleHeight, closeTo(24, 2));
  });

  test('attack frame 2 puts her raised front paw on the bauble', () {
    final frameLeft = 2.0 * (catArtRight - catArtLeft) * catArtDensity;
    final centre = (catFrame.width / 2 - catArtLeft) * catArtDensity;
    final floor = (catFloorRow - catArtTop) * catArtDensity;
    final x = frameLeft + centre + ChristmasTree.standOffset * _pointPixels;
    final y = floor - baubleHeight * _pointPixels;
    expect(_alpha('assets/sprites/cat/${CatAnim.attack.file}', x, y), greaterThanOrEqualTo(128));
  });

  test('the thread starts under a branch of the tree', () {
    final x = (ChristmasTree.size.width / 2 + ChristmasTree.hook.dx) * _pointPixels;
    final y = (ChristmasTree.size.height + ChristmasTree.hook.dy) * _pointPixels;
    expect(_alpha('assets/sprites/tree.png', x, y), greaterThanOrEqualTo(128));
  });

  test('a pushed bauble swings to the pushed side first, then hangs still', () {
    final bauble = Bauble()..push(1);
    expect(bauble.still, isFalse);
    bauble.update(0.1);
    expect(bauble.angle, greaterThan(0));
    var peak = 0.0;
    for (var t = 0.0; t < 6; t += 1 / 30) {
      bauble.update(1 / 30);
      peak = peak < bauble.angle.abs() ? bauble.angle.abs() : peak;
    }
    expect(peak, closeTo(0.35, 0.12));
    expect(bauble.still, isTrue);
    final left = Bauble()..push(-1);
    left.update(0.1);
    expect(left.angle, lessThan(0));
  });

  test('the tree fades in over half a second and out after leaveNow', () {
    final tree = ChristmasTree(x: 500);
    expect(tree.opacity, 0);
    expect(tree.fading, isTrue);
    tree.update(0.25);
    expect(tree.opacity, closeTo(0.5, 0.01));
    tree.update(0.25);
    expect(tree.opacity, 1);
    expect(tree.fading, isFalse);
    tree.leaveNow();
    tree.update(0.25);
    expect(tree.opacity, closeTo(0.5, 0.01));
    expect(tree.isGone, isFalse);
    tree.update(0.25);
    expect(tree.isGone, isTrue);
  });

  test('the tree leaves when its timer runs out, and a later timer does not delay it', () {
    final tree = ChristmasTree(x: 500)..update(1);
    tree.leaveIn(2);
    tree.leaveIn(40);
    tree.update(2.1);
    tree.update(0.5);
    expect(tree.isGone, isTrue);
  });

  test('the tree stands on the floor and the bauble hangs from its hook', () {
    const area = Size(1000, 800);
    final tree = ChristmasTree(x: 500);
    final rect = tree.rect(area);
    expect(rect.bottom, area.height);
    expect(rect.center.dx, 500);
    expect(rect.size, ChristmasTree.size);
    final centre = tree.baubleCentre(area);
    expect(centre.dx, 500 + ChristmasTree.hook.dx);
    expect(centre.dy, closeTo(area.height - baubleHeight, 0.01));
    expect(tree.playX, 500 + ChristmasTree.hook.dx + ChristmasTree.standOffset);
    tree.bauble.angle = 0.3;
    expect(tree.baubleCentre(area).dx, greaterThan(centre.dx));
  });
}
