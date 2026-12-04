import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/sprites/sprite_library.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('loads every cat anim and the mouse with their frame counts', (tester) async {
    final library = (await tester.runAsync(() => SpriteLibrary.load(rootBundle)))!;
    for (final anim in CatAnim.values) {
      expect(library.cat(anim).frameCount, anim.frames);
      expect(library.cat(anim).frameWidth, 288);
      expect(library.cat(anim).frameHeight, 234);
    }
    expect(library.mouse.frameWidth, 96);
    expect(library.mouse.frameHeight, 72);
  });
}
