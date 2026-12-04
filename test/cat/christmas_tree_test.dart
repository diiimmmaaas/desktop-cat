import 'dart:io';

import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/christmas_tree.dart';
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
}
