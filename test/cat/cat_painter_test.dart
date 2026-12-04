import 'dart:io';

import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/cat_painter.dart';
import 'package:desktop_cat/cat/mouse_painter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _density = 6;

int _alphaAt(CatAnim anim, double x, double y) {
  final sheet = img.decodePng(File('assets/sprites/cat/${anim.file}').readAsBytesSync())!;
  return sheet
      .getPixel(
        ((x - catArtBox.left) * _density).round() + _density ~/ 2,
        ((y - catArtBox.top) * _density).round() + _density ~/ 2,
      )
      .a
      .toInt();
}

void main() {
  test('cat and mouse are drawn smoothly', () {
    expect(CatPainter.filter, FilterQuality.medium);
    expect(MousePainter.filter, FilterQuality.medium);
  });

  for (final anim in [CatAnim.sleep, CatAnim.idle]) {
    test('the head top is where ${anim.name} has it', () {
      expect(_alphaAt(anim, CatPainter.headX, CatPainter.headTopY + 3), greaterThanOrEqualTo(128));
      expect(_alphaAt(anim, CatPainter.headX, CatPainter.headTopY - 3), lessThan(128));
    });
  }

  test('hearts rise from above the head on either side', () {
    const size = Size(240, 192);
    final origin = CatPainter.heartsOrigin(size, mirrored: false);
    expect(origin.dx, CatPainter.headX * 3);
    expect(origin.dy, lessThan(CatPainter.headTopY * 3));
    expect(CatPainter.heartsOrigin(size, mirrored: true).dx, (80 - CatPainter.headX) * 3);
  });
}
