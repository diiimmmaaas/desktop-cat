import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/sprites/sprite_library.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('loads every cat anim and the mouse with their frame counts', (tester) async {
    final library = (await tester.runAsync(() => SpriteLibrary.load(rootBundle)))!;
    for (final anim in CatAnim.values) {
      expect(library.cat(anim).frameCount, anim.frames);
      expect(library.cat(anim).frameWidth, 288);
      expect(library.cat(anim).frameHeight, 246);
    }
    expect(library.mouse.frameWidth, 96);
    expect(library.mouse.frameHeight, 72);
  });

  testWidgets('switches to the New Year sprites and back', (tester) async {
    final library = (await tester.runAsync(() => SpriteLibrary.load(rootBundle)))!;
    final plain = library.cat(CatAnim.idle).image;
    expect(library.theme, CatTheme.normal);
    await tester.runAsync(() => library.useTheme(rootBundle, CatTheme.newYear));
    expect(library.theme, CatTheme.newYear);
    expect(library.cat(CatAnim.idle).image, isNot(same(plain)));
    for (final anim in CatAnim.values) {
      expect(library.cat(anim).frameCount, anim.frames);
    }
    await tester.runAsync(() => library.useTheme(rootBundle, CatTheme.normal));
    expect(library.theme, CatTheme.normal);
  });

  testWidgets('loads straight into a theme', (tester) async {
    final library = (await tester.runAsync(() => SpriteLibrary.load(rootBundle, theme: CatTheme.newYear)))!;
    expect(library.theme, CatTheme.newYear);
  });

  testWidgets('the tree and bauble come with the New Year set only', (tester) async {
    final library = (await tester.runAsync(() => SpriteLibrary.load(rootBundle)))!;
    expect(library.tree, isNull);
    expect(library.bauble, isNull);
    await tester.runAsync(() => library.useTheme(rootBundle, CatTheme.newYear));
    expect(library.tree!.width, 240);
    expect(library.bauble!.width, 28);
    await tester.runAsync(() => library.useTheme(rootBundle, CatTheme.normal));
    expect(library.tree, isNull);
  });

  testWidgets('following the theme shows only what is loaded and ends on the last choice', (tester) async {
    final library = (await tester.runAsync(() => SpriteLibrary.load(rootBundle)))!;
    final wanted = ValueNotifier(CatTheme.normal);
    final shown = library.follow(rootBundle, wanted);
    final seen = <(CatTheme, CatTheme)>[];
    shown.addListener(() => seen.add((shown.value, library.theme)));
    await tester.runAsync(() async {
      wanted.value = CatTheme.newYear;
      wanted.value = CatTheme.normal;
      wanted.value = CatTheme.newYear;
      for (var i = 0; i < 200 && shown.value != CatTheme.newYear; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(shown.value, CatTheme.newYear);
    expect(library.theme, CatTheme.newYear);
    for (final (shownTheme, loaded) in seen) {
      expect(shownTheme, loaded);
    }
  });
}
