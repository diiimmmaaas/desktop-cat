import 'dart:io';
import 'dart:math';

import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_art.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:image/image.dart' as img;

import 'sprite_pack.dart';

const _frames = 'build/cat_frames';
const _mouseFrames = 2;
const _plateColor = (0x4F, 0x7C, 0xAC);

void main() {
  for (final theme in CatTheme.values) {
    final source = theme == CatTheme.normal ? _frames : '${_frames}_${_renderName(theme)}';
    Directory('assets/sprites/${theme.spriteFolder}').createSync(recursive: true);
    for (final anim in CatAnim.values) {
      final frames = [for (final f in _load(anim.file.replaceAll('.png', ''), anim.frames, from: source)) _art(f)];
      if (anim == CatAnim.hurt) frames[0] = whiteFlash(frames[0]);
      _write('assets/sprites/${theme.spriteFolder}/${anim.file}', packSheet(frames));
    }
  }
  _write('assets/sprites/mouse.png', packSheet(_load('mouse', _mouseFrames)));
  _write('assets/sprites/tree.png', _load('tree', 1).single);
  _write('assets/sprites/bauble.png', _load('bauble', 1).single);
  final cat = _crop(_load('icon', 1).single);
  final tray = _crop(_load('tray', 1).single);
  Directory('assets/tray').createSync();
  _write('assets/tray/tray_mac.png', _trayTemplate(tray, 36));
  _write('assets/tray/tray_win.png', _centered(tray, 32, 30));
  final macIcon = _macAppIcon(cat);
  for (final size in const [16, 32, 64, 128, 256, 512, 1024]) {
    _write(
      'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$size.png',
      size == 1024 ? macIcon : _shrink(macIcon, size),
    );
  }
  final large = _centered(cat, 256, 232);
  File('windows/runner/resources/app_icon.ico').writeAsBytesSync(
    img.IcoEncoder().encodeImages([
      large,
      for (final size in const [64, 48, 32, 24, 16]) _shrink(large, size),
    ]),
  );
}

String _renderName(CatTheme theme) => switch (theme) {
  CatTheme.normal => '',
  CatTheme.newYear => 'new_year',
};

List<img.Image> _load(String name, int count, {String from = _frames}) {
  final frames = loadFrames('$from/$name');
  if (frames.length != count) {
    throw StateError(
      '$from/$name has ${frames.length} frames, expected $count; render them with render.py from desktop-cat-art',
    );
  }
  return frames;
}

img.Image _art(img.Image frame) => cropFrame(
  frame,
  x: (catArtLeft * catArtDensity).round(),
  y: (catArtTop * catArtDensity).round(),
  width: ((catArtRight - catArtLeft) * catArtDensity).round(),
  height: ((catArtBottom - catArtTop) * catArtDensity).round(),
);

void _write(String path, img.Image image) => File(path).writeAsBytesSync(img.encodePng(image, level: 9));

img.Image _shrink(img.Image image, int size) =>
    img.copyResize(image, width: size, height: size, interpolation: img.Interpolation.average);

img.Image _crop(img.Image frame) {
  var minX = frame.width, minY = frame.height, maxX = -1, maxY = -1;
  for (final p in frame) {
    if (p.a == 0) continue;
    minX = min(minX, p.x);
    maxX = max(maxX, p.x);
    minY = min(minY, p.y);
    maxY = max(maxY, p.y);
  }
  return img.copyCrop(frame, x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1);
}

img.Image _fit(img.Image cat, int box) {
  final k = box / max(cat.width, cat.height);
  return img.copyResize(
    cat,
    width: max(1, (cat.width * k).round()),
    height: max(1, (cat.height * k).round()),
    interpolation: img.Interpolation.average,
  );
}

img.Image _centered(img.Image cat, int size, int box) {
  final fitted = _fit(cat, box);
  final icon = img.Image(width: size, height: size, numChannels: 4);
  img.compositeImage(icon, fitted, dstX: (size - fitted.width) ~/ 2, dstY: (size - fitted.height) ~/ 2);
  return icon;
}

bool _isEye(img.Pixel p) => p.a > 0 && p.g > p.r + 20 && p.g > p.b + 70;

img.Image _trayTemplate(img.Image cat, int size) {
  final eyes = img.Image(width: cat.width, height: cat.height, numChannels: 4);
  for (final p in cat) {
    if (_isEye(p)) eyes.setPixelRgba(p.x, p.y, 0, 0, 0, 255);
  }
  final body = _centered(cat, size, size - 2);
  final holes = _centered(eyes, size, size - 2);
  final icon = img.Image(width: size, height: size, numChannels: 4);
  for (final p in body) {
    final cut = min(1.0, holes.getPixel(p.x, p.y).a / 255 * 1.5);
    final alpha = (p.a * (1 - cut)).round();
    if (alpha > 0) icon.setPixelRgba(p.x, p.y, 0, 0, 0, alpha);
  }
  return icon;
}

img.Image _macAppIcon(img.Image cat) {
  const size = 1024, inset = 100, radius = 185.0, samples = 4;
  final icon = img.Image(width: size, height: size, numChannels: 4);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      var covered = 0;
      for (var sy = 0; sy < samples; sy++) {
        for (var sx = 0; sx < samples; sx++) {
          if (_inPlate(x + (sx + 0.5) / samples, y + (sy + 0.5) / samples, inset, size - inset, radius)) covered++;
        }
      }
      if (covered == 0) continue;
      icon.setPixelRgba(x, y, _plateColor.$1, _plateColor.$2, _plateColor.$3, covered * 255 ~/ (samples * samples));
    }
  }
  final fitted = _fit(cat, 620);
  img.compositeImage(icon, fitted, dstX: (size - fitted.width) ~/ 2, dstY: (size - fitted.height) ~/ 2 + 20);
  return icon;
}

bool _inPlate(double x, double y, int lo, int hi, double radius) {
  if (x < lo || x > hi || y < lo || y > hi) return false;
  final cx = x.clamp(lo + radius, hi - radius);
  final cy = y.clamp(lo + radius, hi - radius);
  final dx = x - cx, dy = y - cy;
  return dx * dx + dy * dy <= radius * radius;
}
