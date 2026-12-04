import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../cat/cat_anim.dart';
import 'sprite_sheet.dart';

class SpriteLibrary {
  SpriteLibrary._(this._cat, this.mouse);

  static const mouseFrames = 2;

  final Map<CatAnim, SpriteSheet> _cat;
  final SpriteSheet mouse;

  SpriteSheet cat(CatAnim anim) => _cat[anim]!;

  static Future<SpriteLibrary> load(AssetBundle bundle) async {
    final cat = <CatAnim, SpriteSheet>{};
    for (final anim in CatAnim.values) {
      cat[anim] = SpriteSheet(await _image(bundle, 'assets/sprites/cat/${anim.file}'), anim.frames);
    }
    return SpriteLibrary._(cat, SpriteSheet(await _image(bundle, 'assets/sprites/mouse.png'), mouseFrames));
  }

  static Future<ui.Image> _image(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }
}
