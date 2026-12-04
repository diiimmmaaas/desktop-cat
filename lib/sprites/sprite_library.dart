import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../cat/cat_anim.dart';
import '../theme/cat_theme.dart';
import 'sprite_sheet.dart';

class SpriteLibrary {
  SpriteLibrary._(this._cat, this._theme, this.mouse);

  static const mouseFrames = 2;

  Map<CatAnim, SpriteSheet> _cat;
  CatTheme _theme;
  final SpriteSheet mouse;

  CatTheme get theme => _theme;

  SpriteSheet cat(CatAnim anim) => _cat[anim]!;

  static Future<SpriteLibrary> load(AssetBundle bundle, {CatTheme theme = CatTheme.normal}) async {
    final cat = await _catSheets(bundle, theme);
    return SpriteLibrary._(cat, theme, SpriteSheet(await _image(bundle, 'assets/sprites/mouse.png'), mouseFrames));
  }

  Future<void> useTheme(AssetBundle bundle, CatTheme theme) async {
    if (theme == _theme) return;
    final next = await _catSheets(bundle, theme);
    final old = _cat;
    _cat = next;
    _theme = theme;
    for (final sheet in old.values) {
      sheet.image.dispose();
    }
  }

  ValueListenable<CatTheme> follow(AssetBundle bundle, ValueListenable<CatTheme> wanted) {
    final shown = ValueNotifier(_theme);
    var busy = false;
    Future<void> catchUp() async {
      if (busy) return;
      busy = true;
      while (_theme != wanted.value) {
        await useTheme(bundle, wanted.value);
      }
      busy = false;
      shown.value = _theme;
    }

    wanted.addListener(catchUp);
    catchUp();
    return shown;
  }

  static Future<Map<CatAnim, SpriteSheet>> _catSheets(AssetBundle bundle, CatTheme theme) async => {
    for (final anim in CatAnim.values)
      anim: SpriteSheet(await _image(bundle, 'assets/sprites/${theme.spriteFolder}/${anim.file}'), anim.frames),
  };

  static Future<ui.Image> _image(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }
}
