import '../cat/phrases.dart';

enum CatTheme {
  normal('cat', [], hasTree: false, hasSnow: false),
  newYear('cat_new_year', newYearLines, hasTree: true, hasSnow: true);

  const CatTheme(this.spriteFolder, this.lines, {required this.hasTree, required this.hasSnow});

  final String spriteFolder;
  final List<String> lines;
  final bool hasTree;
  final bool hasSnow;
}
