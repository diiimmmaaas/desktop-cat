import 'dart:io';

import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _density = 6;
const _slack = 3;

typedef _Box = ({double left, double top, double right, int lowestRow});

List<_Box> _boxes(CatAnim anim, CatTheme theme) {
  final sheet = img.decodePng(File('assets/sprites/${theme.spriteFolder}/${anim.file}').readAsBytesSync())!;
  final width = sheet.width ~/ anim.frames;
  return [for (var f = 0; f < anim.frames; f++) _box(sheet, f * width, width)];
}

_Box _box(img.Image sheet, int x0, int width) {
  var left = width, top = sheet.height, right = -1, bottom = -1;
  for (var y = 0; y < sheet.height; y++) {
    for (var x = 0; x < width; x++) {
      if (sheet.getPixel(x0 + x, y).a < 128) continue;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }
  return (
    left: catArtBox.left + left / _density,
    top: catArtBox.top + top / _density,
    right: catArtBox.left + (right + 1) / _density,
    lowestRow: (catArtBox.top * _density + bottom) ~/ _density,
  );
}

void main() {
  for (final theme in CatTheme.values) {
    group(theme.name, () {
      test('idle, walk and sleep start with their front edge in one place', () {
        final edges = [
          for (final anim in [CatAnim.idle, CatAnim.walk, CatAnim.sleep]) _boxes(anim, theme).first.left,
        ];
        final spread = edges.reduce((a, b) => a > b ? a : b) - edges.reduce((a, b) => a < b ? a : b);
        expect(spread, lessThanOrEqualTo(3), reason: 'front edges $edges');
      });

      for (final anim in [CatAnim.idle, CatAnim.walk, CatAnim.sleep]) {
        test('${anim.name} stays inside the grab box', () {
          for (final (i, box) in _boxes(anim, theme).indexed) {
            expect(box.left, greaterThanOrEqualTo(catHitBoxLeft.left - _slack), reason: 'frame $i');
            expect(box.right, lessThanOrEqualTo(catHitBoxLeft.right + _slack), reason: 'frame $i');
            expect(box.top, greaterThanOrEqualTo(catHitBoxLeft.top - _slack), reason: 'frame $i');
            expect(box.lowestRow, lessThanOrEqualTo(catHitBoxLeft.bottom), reason: 'frame $i');
          }
        });
      }

      for (final anim in [CatAnim.idle, CatAnim.walk, CatAnim.sleep, CatAnim.attack, CatAnim.hurt]) {
        test('${anim.name} stands on the floor', () {
          for (final (i, box) in _boxes(anim, theme).indexed) {
            expect(box.lowestRow, inInclusiveRange(catFloorRow - 2, catFloorRow), reason: 'frame $i');
          }
        });
      }
    });
  }
}
