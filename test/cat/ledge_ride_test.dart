import 'dart:ui';

import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:desktop_cat/cat/ledges.dart';
import 'package:desktop_cat/desktop/desktop_window.dart';
import 'package:desktop_cat/desktop/window_rate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

const area = Size(1600, 1000);

CatWorld worldWith(List<DesktopWindow> windows) => CatWorld(
  area: area,
  now: DateTime(2026, 12, 3, 15),
  uptime: const Duration(minutes: 5),
  windows: windows,
  ledges: visibleLedges(windows, area),
);

DesktopWindow window(Rect rect, {int id = 7}) => DesktopWindow(id, rect);

void run(Cat cat, double seconds, CatWorld w, {double step = 0.1}) {
  for (var t = 0.0; t < seconds - 1e-9; t += step) {
    cat.update(step, w);
  }
}

Cat standing(CatWorld w, {double x = 700}) {
  final cat = Cat(random: ScriptedRandom(), x: x);
  cat.standOn(w.ledges.first, w, stay: 100);
  return cat;
}

void main() {
  final start = window(const Rect.fromLTWH(400, 500, 600, 300));

  test('standOn puts paws on the edge and clamps x', () {
    final w = worldWith([start]);
    final cat = Cat(random: ScriptedRandom(), x: 390);
    cat.standOn(w.ledges.first, w);
    expect(cat.height, 500);
    expect(cat.x, 400 + catHalfBody);
    expect(cat.ledgeId, 7);
    expect(cat.onLedge, isTrue);
  });

  test('standOn stay defaults to 60 plus random times 180', () {
    final w = worldWith([start]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.5]), x: 700);
    cat.standOn(w.ledges.first, w);
    expect(cat.ledgeTimeLeft, 150);
  });

  test('constructing a cat consumes no random numbers', () {
    final random = ScriptedRandom(doubles: [0.1]);
    Cat(random: random);
    expect(random.nextDouble(), 0.1);
  });

  test('rides along when the window moves', () {
    final cat = standing(worldWith([start]));
    final moved = worldWith([window(const Rect.fromLTWH(480, 460, 600, 300))]);
    cat.update(0.1, moved);
    expect(cat.x, 780);
    expect(cat.height, 540);
    expect(cat.needsFastFrames, isTrue);
    expect(cat.windowRate, WindowRate.moving);
    run(cat, 0.6, moved);
    expect(cat.needsFastFrames, isFalse);
    expect(cat.windowRate, WindowRate.active);
  });

  test('window rate settles on a still ledge and wakes when it moves', () {
    final w = worldWith([start]);
    final cat = standing(w);
    expect(cat.windowRate, WindowRate.active);
    run(cat, 1.9, w);
    expect(cat.windowRate, WindowRate.active);
    run(cat, 0.2, w);
    expect(cat.windowRate, WindowRate.settled);
    final moved = worldWith([window(const Rect.fromLTWH(480, 460, 600, 300))]);
    cat.update(0.1, moved);
    expect(cat.windowRate, WindowRate.moving);
    run(cat, 0.6, moved);
    expect(cat.windowRate, WindowRate.active);
    run(cat, 1.2, moved);
    expect(cat.windowRate, WindowRate.active);
    run(cat, 0.4, moved);
    expect(cat.windowRate, WindowRate.settled);
  });

  test('window rate is active while falling', () {
    final cat = standing(worldWith([start]));
    run(cat, 3, worldWith([start]));
    cat.update(0.1, worldWith([]));
    expect(cat.activity, isA<Fall>());
    expect(cat.windowRate, WindowRate.active);
  });

  test('a still ledge does not need fast frames', () {
    final w = worldWith([start]);
    final cat = standing(w);
    run(cat, 1, w);
    expect(cat.needsFastFrames, isFalse);
  });

  test('another window moving does not move the cat', () {
    final other = window(const Rect.fromLTWH(1200, 300, 300, 300), id: 9);
    final cat = standing(worldWith([start, other]));
    final moved = worldWith([start, window(const Rect.fromLTWH(1100, 300, 300, 300), id: 9)]);
    cat.update(0.1, moved);
    expect(cat.x, 700);
    expect(cat.height, 500);
    expect(cat.ledgeMovedFor, 0);
  });

  test('falls to the floor when the window is gone', () {
    final cat = standing(worldWith([start]));
    final gone = worldWith([]);
    cat.update(0.1, gone);
    expect(cat.activity, isA<Fall>());
    expect(cat.onLedge, isFalse);
    run(cat, 2, gone);
    expect(cat.height, 0);
  });

  test('falls when a front window covers the cat', () {
    final cat = standing(worldWith([start]));
    final covered = worldWith([window(const Rect.fromLTWH(600, 450, 300, 400), id: 8), start]);
    cat.update(0.1, covered);
    expect(cat.activity, isA<Fall>());
    expect(cat.onLedge, isFalse);
    run(cat, 2, covered);
    expect(cat.height, 0);
  });

  test('dropped over a window lands on its edge', () {
    final w = worldWith([start]);
    final cat = Cat(random: ScriptedRandom(), x: 240);
    cat.pickUp();
    cat.drag(const Offset(360, -700), area);
    expect(cat.x, 600);
    expect(cat.height, 700);
    cat.drop();
    run(cat, 2, w);
    expect(cat.ledgeId, 7);
    expect(cat.height, 500);
  });

  test('dropped beside a window lands on the floor', () {
    final w = worldWith([start]);
    final cat = Cat(random: ScriptedRandom(), x: 1200);
    cat.pickUp();
    cat.drag(const Offset(0, -700), area);
    cat.drop();
    run(cat, 2, w);
    expect(cat.ledgeId, isNull);
    expect(cat.height, 0);
  });

  test('pickUp releases the ledge', () {
    final cat = standing(worldWith([start]));
    cat.pickUp();
    expect(cat.ledgeId, isNull);
    expect(cat.windowRate, WindowRate.active);
  });

  test('strolls only within the ledge', () {
    final w = worldWith([start]);
    final cat = standing(w);
    for (var t = 0.0; t < 30; t += 0.1) {
      cat.update(0.1, w);
      expect(cat.x, inInclusiveRange(400 + catHalfBody, 1000 - catHalfBody));
      expect(cat.height, 500);
    }
  });

  test('window rate is idle on the floor', () {
    expect(Cat(random: ScriptedRandom()).windowRate, WindowRate.idle);
  });

  test('a high ledge keeps the paws on the edge', () {
    final w = worldWith([window(const Rect.fromLTWH(400, 150, 600, 300))]);
    final cat = standing(w);
    cat.update(0.1, w);
    expect(cat.height, 850);
  });

  test('dropped from the top lands on a high ledge', () {
    final w = worldWith([window(const Rect.fromLTWH(400, 150, 600, 300))]);
    final cat = Cat(random: ScriptedRandom(), x: 600);
    cat.pickUp();
    cat.drag(const Offset(0, -2000), area);
    cat.drop();
    run(cat, 2, w);
    expect(cat.ledgeId, 7);
    expect(cat.height, 850);
  });

  test('dropped from as high as she can be carried lands on a window starting 117 points from the top', () {
    final w = worldWith([window(const Rect.fromLTWH(400, 117, 600, 300))]);
    final cat = Cat(random: ScriptedRandom(), x: 600);
    cat.pickUp();
    cat.drag(const Offset(0, -2000), area);
    cat.drop();
    run(cat, 2, w);
    expect(cat.ledgeId, 7);
    expect(cat.height, area.height - 117);
  });

  test('a stroll in progress follows a moving window', () {
    final w = worldWith([start]);
    final cat = standing(w)..startActivity(Stroll(800));
    var moved = w;
    for (var i = 0; i < 100; i++) {
      moved = worldWith([window(Rect.fromLTWH(400 + (i < 3 ? i * 100.0 : 300), 500, 600, 300))]);
      cat.update(0.1, moved);
      if (cat.activity is! Stroll) break;
    }
    expect(cat.activity, isA<Rest>());
    expect(cat.x, 1100);
  });

  test('a stroll whose target leaves the ledge ends', () {
    final w = worldWith([start]);
    final cat = standing(w, x: 450)..startActivity(Stroll(900));
    final narrowed = worldWith([window(const Rect.fromLTWH(700, 450, 300, 400), id: 8), start]);
    run(cat, 1, narrowed);
    expect(cat.activity, isNot(isA<Stroll>()));
  });

  test('leaving a ledge beside the screen edge does not move the cat sideways', () {
    final edge = window(const Rect.fromLTWH(0, 500, 600, 300));
    final w = worldWith([edge]);
    final cat = standing(w, x: 60);
    expect(cat.x, 60);
    final gone = worldWith([]);
    for (var i = 0; i < 20; i++) {
      cat.update(0.1, gone);
      expect(cat.x, 60);
    }
    expect(cat.height, 0);
  });
}
