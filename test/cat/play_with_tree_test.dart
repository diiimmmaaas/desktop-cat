import 'dart:ui';

import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:desktop_cat/cat/christmas_tree.dart';
import 'package:desktop_cat/cat/ledges.dart';
import 'package:desktop_cat/cat/phrases.dart';
import 'package:desktop_cat/desktop/desktop_window.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

const area = Size(1000, 800);
final world = CatWorld(area: area, now: DateTime(2026, 12, 20, 16), uptime: const Duration(minutes: 5));

Cat treeDue({double x = 200, CatTheme theme = CatTheme.newYear, List<double> rolls = const [], double fallback = 0.5}) {
  final cat =
      Cat(
          random: ScriptedRandom(doubles: rolls, fallback: fallback),
          x: x,
        )
        ..theme = theme
        ..treeIn = 0
        ..activity = Rest(0.05);
  return cat;
}

void main() {
  test('when the tree is due in the New Year theme, it appears and the cat goes to play', () {
    final cat = treeDue();
    cat.update(0.1, world);
    expect(cat.activity, isA<PlayWithTree>());
    final tree = cat.tree!;
    final gap = (tree.x - cat.x).abs();
    expect(gap, inInclusiveRange(area.width / 4, area.width / 2));
    expect(tree.rect(area).left, greaterThanOrEqualTo(100));
    expect(tree.rect(area).right, lessThanOrEqualTo(area.width - 100));
    expect(cat.treeIn, inInclusiveRange(600, 1200));
    expect(cat.needsFastFrames, isTrue);
  });

  test('the tree goes to whichever side has room', () {
    final cat = treeDue(x: 800);
    cat.update(0.1, world);
    final tree = cat.tree!;
    expect(tree.x, lessThan(cat.x));
    expect((tree.x - cat.x).abs(), inInclusiveRange(area.width / 4, area.width / 2));
    expect(tree.rect(area).left, greaterThanOrEqualTo(100));
  });

  test('with no room for the tree the visit is skipped', () {
    const narrow = Size(400, 800);
    final cat = treeDue(x: 200);
    cat.update(0.1, CatWorld(area: narrow, now: world.now, uptime: world.uptime));
    expect(cat.tree, isNull);
    expect(cat.activity, isNot(isA<PlayWithTree>()));
    expect(cat.treeIn, inInclusiveRange(600, 1200));
  });

  test('in the normal theme there is never a tree', () {
    final cat = treeDue(theme: CatTheme.normal);
    cat.update(0.1, world);
    expect(cat.tree, isNull);
    expect(cat.activity, isNot(isA<PlayWithTree>()));
  });

  test('on a ledge no tree appears', () {
    final win = DesktopWindow(7, const Rect.fromLTWH(100, 500, 600, 300));
    final w = CatWorld(
      area: area,
      now: world.now,
      uptime: world.uptime,
      windows: [win],
      ledges: visibleLedges([win], area),
    );
    final cat = treeDue(x: 400, rolls: [0.9, 0.9, 0.5]);
    cat.standOn(w.ledges.first, w, stay: 100);
    cat.update(0.1, w);
    expect(cat.tree, isNull);
    expect(cat.activity, isNot(isA<PlayWithTree>()));
  });

  test('no hunt starts while the tree stands', () {
    final cat = treeDue()..huntIn = 0;
    cat.tree = ChristmasTree(x: 600);
    cat.treeIn = 500;
    cat.update(0.1, world);
    expect(cat.mouse, isNull);
    expect(cat.activity, isNot(isA<Hunt>()));
  });

  test('no tree comes while a mouse runs', () {
    final cat = treeDue();
    cat.spawnMouse(area);
    cat.update(0.1, world);
    expect(cat.tree, isNull);
  });

  test('the cat walks to the bauble, faces it and bats it once per attack', () {
    final cat = treeDue();
    cat.update(0.1, world);
    final tree = cat.tree!;
    final play = cat.activity as PlayWithTree;
    var attacks = 0;
    var pushes = 0;
    var last = cat.anim;
    var speed = tree.bauble.speed;
    final seen = <CatAnim>{};
    for (var t = 0.0; t < 30 && identical(cat.activity, play); t += 0.05) {
      cat.update(0.05, world);
      seen.add(cat.anim);
      if (cat.anim == CatAnim.attack && last != CatAnim.attack) {
        attacks++;
        expect(cat.x, closeTo(tree.playX, 0.01));
        expect(cat.facing, 1);
      }
      if (tree.bauble.speed > speed + 0.5) pushes++;
      speed = tree.bauble.speed;
      last = cat.anim;
    }
    expect(seen, contains(CatAnim.walk));
    expect(attacks, inInclusiveRange(2, 4));
    expect(pushes, attacks);
    expect(play.finished, isTrue);
    expect(tree.leavingIn, inInclusiveRange(29, 60));
  });

  test('after playing she sometimes says a New Year line', () {
    final cat = treeDue(fallback: 0.2);
    cat.update(0.1, world);
    final play = cat.activity as PlayWithTree;
    for (var t = 0.0; t < 30 && identical(cat.activity, play); t += 0.05) {
      cat.update(0.05, world);
    }
    expect(cat.activity, isA<Talk>());
    expect(newYearLines, contains(cat.speech));
  });

  test('picking her up mid-play stops the play and the tree leaves on its timer', () {
    final cat = treeDue();
    cat.update(0.1, world);
    for (var t = 0.0; t < 4; t += 0.05) {
      cat.update(0.05, world);
    }
    cat.pickUp();
    expect(cat.activity, isA<Held>());
    final tree = cat.tree!;
    expect(tree.leavingIn, inInclusiveRange(29, 60));
    cat.drop();
    for (
      var t = 0.0;
      t < 20 && !(cat.activity is Rest && cat.fadingFrom == null && tree.bauble.still && !tree.fading);
      t += 0.05
    ) {
      cat.update(0.05, world);
    }
    expect(cat.activity, isA<Rest>());
    expect(cat.needsFastFrames, isFalse);
  });

  test('after the play and the leave timer the tree is gone', () {
    final cat = treeDue();
    cat.update(0.1, world);
    for (var t = 0.0; t < 120; t += 0.1) {
      cat.update(0.1, world);
    }
    expect(cat.tree, isNull);
  });
}
