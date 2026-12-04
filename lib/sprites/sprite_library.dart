import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../cat/cat_anim.dart';
import '../theme/cat_theme.dart';
import 'sprite_sheet.dart';

class SpriteLibrary {
  SpriteLibrary._(this._cat, this._theme, this.mouse, this._tree, this._bauble);

  static const mouseFrames = 2;

  Map<CatAnim, SpriteSheet> _cat;
  CatTheme _theme;
  final SpriteSheet mouse;
  ui.Image? _tree;
  ui.Image? _bauble;

  CatTheme get theme => _theme;

  ui.Image? get tree => _tree;

  ui.Image? get bauble => _bauble;

  SpriteSheet cat(CatAnim anim) => _cat[anim]!;

  static Future<SpriteLibrary> load(AssetBundle bundle, {CatTheme theme = CatTheme.normal}) async {
    final cat = await _catSheets(bundle, theme);
    final mouse = SpriteSheet(await _image(bundle, 'assets/sprites/mouse.png'), mouseFrames);
    final (tree, bauble) = await _treeImages(bundle, theme);
    return SpriteLibrary._(cat, theme, mouse, tree, bauble);
  }

  Future<void> useTheme(AssetBundle bundle, CatTheme theme) async {
    if (theme == _theme) return;
    final next = await _catSheets(bundle, theme);
    final (tree, bauble) = await _treeImages(bundle, theme);
    final old = _cat;
    final oldTree = _tree;
    final oldBauble = _bauble;
    _cat = next;
    _tree = tree;
    _bauble = bauble;
    _theme = theme;
    for (final sheet in old.values) {
      sheet.image.dispose();
    }
    oldTree?.dispose();
    oldBauble?.dispose();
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

  static Future<(ui.Image?, ui.Image?)> _treeImages(AssetBundle bundle, CatTheme theme) async {
    if (!theme.hasTree) return (null, null);
    return (await _image(bundle, 'assets/sprites/tree.png'), await _image(bundle, 'assets/sprites/bauble.png'));
  }

  static Future<ui.Image> _image(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }
}
