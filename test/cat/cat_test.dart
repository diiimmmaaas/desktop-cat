import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:desktop_cat/desktop/window_rate.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

CatWorld world({Size area = const Size(1000, 800)}) =>
    CatWorld(area: area, now: DateTime(2026, 12, 3, 15), uptime: const Duration(minutes: 5));

void run(Cat cat, double seconds, {CatWorld? w, double step = 0.1}) {
  for (var t = 0.0; t < seconds - 1e-9; t += step) {
    cat.update(step, w ?? world());
  }
}

void main() {
  test('stroll ends in rest at the target', () {
    final cat = Cat(random: ScriptedRandom(), x: 240)..startActivity(Stroll(400));
    run(cat, 3);
    expect(cat.x, 400);
    expect(cat.anim, CatAnim.idle);
    expect(cat.activity, isA<Rest>());
  });

  test('stays inside when the area shrinks', () {
    final cat = Cat(random: ScriptedRandom(), x: 900);
    cat.update(0.1, world(area: const Size(600, 800)));
    expect(cat.x + catHalfBody, lessThanOrEqualTo(600));
  });

  test('dt is clamped so a time jump does not teleport the cat', () {
    final cat = Cat(random: ScriptedRandom(), x: 240)..startActivity(Stroll(800));
    cat.update(30, world());
    expect(cat.x - 240, lessThanOrEqualTo(7.0001));
  });

  test('play cross-fades from the previous anim', () {
    final cat = Cat(random: ScriptedRandom());
    cat.play(CatAnim.walk);
    expect(cat.fadingFrom, CatAnim.idle);
    cat.update(0.1, world());
    expect(cat.fadingFrom, CatAnim.idle);
    cat.update(0.05, world());
    expect(cat.fadingFrom, isNull);
  });

  test('cross-fade remembers the frame the old animation was on', () {
    final cat = Cat(random: ScriptedRandom());
    cat.animTime = 0.3;
    cat.play(CatAnim.walk);
    expect(cat.fadingFromFrame, CatAnim.idle.frameAt(0.3));
    expect(cat.fadingFromFrame, 2);
  });

  test('held shows a fixed jump frame', () {
    final cat = Cat(random: ScriptedRandom())..pickUp();
    final frame = CatAnim.jump.frameAt(cat.animTime);
    run(cat, 2);
    expect(CatAnim.jump.frameAt(cat.animTime), frame);
    expect(frame, 1);
  });

  test('fall restarts the jump animation from its first frame', () {
    final cat = Cat(random: ScriptedRandom())..pickUp();
    cat.drag(const Offset(0, -300), world().area);
    run(cat, 2);
    cat.drop();
    expect(cat.anim, CatAnim.jump);
    expect(CatAnim.jump.frameAt(cat.animTime), 0);
    cat.update(0.1, world());
    expect(CatAnim.jump.frameAt(cat.animTime), 0);
    cat.update(0.1, world());
    expect(CatAnim.jump.frameAt(cat.animTime), 1);
  });

  test('the first snow comes two minutes in, counted in real time between rest ticks', () {
    final cat = Cat(random: ScriptedRandom(), x: 400)..useTheme(CatTheme.newYear);
    run(cat, 119, step: 0.125);
    expect(cat.snow, isNull);
    run(cat, 2, step: 0.125);
    expect(cat.snow, isNotNull);
  });

  test('a long pause does not bring the snow early', () {
    final cat = Cat(random: ScriptedRandom(), x: 400)..useTheme(CatTheme.newYear);
    cat.update(60, world());
    expect(cat.snowIn, greaterThanOrEqualTo(119));
  });

  test('talk and hunt countdowns are in rest seconds', () {
    final cat = Cat(random: ScriptedRandom());
    expect(cat.talkIn, 375);
    expect(cat.huntIn, 120);
    expect(cat.treeIn, 60);
  });

  test('pick up interrupts anything and drop falls to the floor', () {
    final cat = Cat(random: ScriptedRandom(), x: 240)..startActivity(Stroll(800));
    cat.update(0.1, world());
    cat.pickUp();
    cat.drag(const Offset(0, -300), world().area);
    expect(cat.height, 300);
    expect(cat.anim, CatAnim.jump);
    cat.drop();
    run(cat, 1);
    expect(cat.height, 0);
    expect(cat.activity, isA<Rest>());
  });

  test('pet shows hearts while sitting', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Stroll(800));
    cat.pet();
    expect(cat.heartsFor, Cat.petDuration);
    expect(cat.anim, CatAnim.idle);
  });

  test('pet is ignored while held', () {
    final cat = Cat(random: ScriptedRandom())..pickUp();
    cat.pet();
    expect(cat.activity, isA<Held>());
    expect(cat.heartsFor, 0);
  });

  test('rest is cheap to draw, strolling is not', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Rest(10));
    run(cat, 1);
    expect(cat.needsFastFrames, isFalse);
    cat.startActivity(Stroll(800));
    expect(cat.needsFastFrames, isTrue);
  });

  test('after a rest the cat strolls and never plans to leave the screen', () {
    final cat = Cat(
      random: ScriptedRandom(doubles: [0.9], bools: [true]),
      x: 900,
    )..startActivity(Rest(0.1));
    cat.update(0.1, world());
    final stroll = cat.activity as Stroll;
    expect(stroll.targetX, lessThan(900));
    expect(stroll.targetX, greaterThanOrEqualTo(catHalfWidth));
  });

  test('hit rect follows facing', () {
    final cat = Cat(random: ScriptedRandom(), x: 200);
    expect(cat.hitRect(world().area), catHitRect(x: 200, height: 0, facing: cat.facing, area: world().area));
  });
  test('settle puts a hunting cat on the floor at rest', () {
    final cat = Cat(random: ScriptedRandom(), x: 300)..spawnMouse(const Size(1000, 800));
    cat.startActivity(Hunt());
    cat.speech = 'мяу';
    cat.heartsFor = 1;
    cat.settle();
    expect(cat.mouse, isNull);
    expect(cat.speech, isNull);
    expect(cat.heartsFor, 0);
    expect(cat.activity, isA<Rest>());
    expect(cat.anim, CatAnim.idle);
    expect(cat.fadingFrom, isNull);
    expect(cat.x, 300);
  });

  test('arriveAt puts her under the cursor and lets her fall', () {
    final cat = Cat(random: ScriptedRandom(), x: 300)..spawnMouse(const Size(1000, 800));
    cat.ledgeId = 7;
    cat.speech = 'мяу';
    cat.heartsFor = 1;
    cat.startActivity(Held());
    cat.arriveAt(const Offset(560, 700), const Size(2560, 1400));
    expect(cat.x, 560);
    expect(cat.height, 1400 - 700 - 48);
    expect(cat.activity, isA<Fall>());
    expect(cat.onLedge, isFalse);
    expect(cat.mouse, isNull);
    expect(cat.tree, isNull);
    expect(cat.snow, isNull);
    expect(cat.speech, isNull);
    expect(cat.heartsFor, 0);
  });

  test('arriveAt keeps her inside', () {
    final cat = Cat(random: ScriptedRandom(), x: 300)..startActivity(Held());
    cat.arriveAt(const Offset(2559, 1399), const Size(2560, 1400));
    expect(cat.x, 2560 - catHalfBody);
    expect(cat.height, 0);
    expect(cat.activity, isA<Fall>());
  });

  test('the grab lift is from her paws to the middle of the hit box', () {
    expect(catGrabLift, 48);
  });

  test('settle takes the cat off a ledge', () {
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.ledgeId = 7;
    cat.height = 400;
    cat.startActivity(Fall());
    cat.settle();
    expect(cat.onLedge, isFalse);
    expect(cat.height, 0);
    expect(cat.activity, isA<Rest>());
    expect(cat.windowRate, WindowRate.idle);
  });
}
