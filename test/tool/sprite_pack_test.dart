import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../tool/sprite_pack.dart';

img.Image _solid(int width, int height, int red) =>
    img.Image(width: width, height: height, numChannels: 4)..clear(img.ColorRgba8(red, 0, 0, 255));

void main() {
  test('packSheet lays frames left to right', () {
    final sheet = packSheet([_solid(4, 3, 10), _solid(4, 3, 20), _solid(4, 3, 30)]);
    expect(sheet.width, 12);
    expect(sheet.height, 3);
    expect(sheet.getPixel(3, 1).r, 10);
    for (var x = 4; x < 8; x++) {
      expect(sheet.getPixel(x, 1).r, 20);
    }
    expect(sheet.getPixel(8, 1).r, 30);
  });

  test('packSheet refuses frames of different sizes', () {
    expect(() => packSheet([_solid(4, 3, 10), _solid(5, 3, 10)]), throwsArgumentError);
  });

  test('whiteFlash keeps alpha and whitens every visible pixel', () {
    final frame = img.Image(width: 2, height: 1, numChannels: 4)
      ..setPixelRgba(0, 0, 40, 80, 120, 200)
      ..setPixelRgba(1, 0, 0, 0, 0, 0);
    final flash = whiteFlash(frame);
    final p = flash.getPixel(0, 0);
    expect([p.r, p.g, p.b, p.a], [255, 255, 255, 200]);
    expect(flash.getPixel(1, 0).a, 0);
  });

  test('cropFrame keeps the box', () {
    final frame = img.Image(width: 6, height: 4, numChannels: 4)..setPixelRgba(3, 2, 9, 0, 0, 255);
    final crop = cropFrame(frame, x: 2, y: 1, width: 3, height: 2);
    expect([crop.width, crop.height], [3, 2]);
    expect(crop.getPixel(1, 1).r, 9);
  });

  test('cropFrame refuses to cut off visible pixels', () {
    final frame = img.Image(width: 6, height: 4, numChannels: 4)..setPixelRgba(0, 0, 9, 0, 0, 1);
    expect(() => cropFrame(frame, x: 2, y: 1, width: 3, height: 2), throwsStateError);
  });

  test('loadFrames reads NN.png in index order', () {
    final dir = Directory.systemTemp.createTempSync('frames');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final (name, red) in [('01.png', 20), ('10.png', 30), ('00.png', 10)]) {
      File('${dir.path}/$name').writeAsBytesSync(img.encodePng(_solid(2, 2, red)));
    }
    File('${dir.path}/notes.txt').writeAsStringSync('skip');
    expect(loadFrames(dir.path).map((f) => f.getPixel(0, 0).r.toInt()), [10, 20, 30]);
  });

  test('cleanPng drops text metadata such as the source file path', () {
    final source = _solid(2, 2, 10)..addTextData({'File': '/Users/someone/cat.blend'});
    final withText = img.decodePng(img.encodePng(source))!;
    expect(withText.textData, isNotEmpty);
    final bytes = cleanPng(withText);
    expect(String.fromCharCodes(bytes).contains('/Users/'), isFalse);
    expect(img.decodePng(bytes)!.getPixel(0, 0).r.toInt(), 10);
  });
}
