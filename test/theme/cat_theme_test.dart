import 'package:desktop_cat/cat/phrases.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normal theme is the plain cat', () {
    expect(CatTheme.normal.spriteFolder, 'cat');
    expect(CatTheme.normal.lines, isEmpty);
    expect(CatTheme.normal.hasTree, isFalse);
    expect(CatTheme.normal.hasSnow, isFalse);
  });

  test('New Year theme has its sprites, lines, tree and snow', () {
    expect(CatTheme.newYear.spriteFolder, 'cat_new_year');
    expect(CatTheme.newYear.lines, newYearLines);
    expect(CatTheme.newYear.hasTree, isTrue);
    expect(CatTheme.newYear.hasSnow, isTrue);
  });
}
