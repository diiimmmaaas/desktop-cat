import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

Uint8List cleanPng(img.Image image) => img.encodePng(img.Image.from(image)..textData = null, level: 9);

img.Image packSheet(List<img.Image> frames) {
  final width = frames.first.width;
  final height = frames.first.height;
  if (frames.any((f) => f.width != width || f.height != height)) {
    throw ArgumentError('frames differ in size');
  }
  final sheet = img.Image(width: width * frames.length, height: height, numChannels: 4);
  for (var i = 0; i < frames.length; i++) {
    img.compositeImage(sheet, frames[i], dstX: i * width, blend: img.BlendMode.direct);
  }
  return sheet;
}

img.Image whiteFlash(img.Image frame) {
  final out = img.Image(width: frame.width, height: frame.height, numChannels: 4);
  for (final p in frame) {
    if (p.a == 0) continue;
    out.setPixelRgba(p.x, p.y, 255, 255, 255, p.a);
  }
  return out;
}

img.Image cropFrame(img.Image frame, {required int x, required int y, required int width, required int height}) {
  for (final p in frame) {
    if (p.a == 0) continue;
    if (p.x < x || p.y < y || p.x >= x + width || p.y >= y + height) {
      throw StateError('visible pixel at (${p.x}, ${p.y}) is outside the art box');
    }
  }
  return img.copyCrop(frame, x: x, y: y, width: width, height: height);
}

final _frameName = RegExp(r'^\d+\.png$');

List<img.Image> loadFrames(String dir) {
  final files = Directory(dir)
      .listSync()
      .whereType<File>()
      .where((f) => _frameName.hasMatch(f.uri.pathSegments.last))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return [for (final f in files) img.decodePng(f.readAsBytesSync())!];
}
