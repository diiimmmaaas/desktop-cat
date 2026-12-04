import 'dart:ui';

import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:desktop_cat/cat/ledges.dart';
import 'package:desktop_cat/desktop/desktop_window.dart';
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

void finishRest(Cat cat, CatWorld w) {
  for (var i = 0; i < 200 && cat.activity is Rest; i++) {
    cat.update(0.1, w);
  }
}

void main() {
  runUpRate();
  final win = DesktopWindow(7, const Rect.fromLTWH(400, 500, 600, 300));

  test('climb roll hit starts a run-up stroll with a pending leap', () {
    final w = worldWith([win]);
    final random = ScriptedRandom(doubles: [0.9, 0.1, 0.5, 0.5, 0.5]);
    final cat = Cat(random: random, x: 100);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    expect(cat.activity, isA<Stroll>());
    final leap = cat.pendingLeap!;
    expect(leap.toLedge, 7);
    expect(leap.toX, 700);
    for (var i = 0; i < 400 && cat.activity is Stroll; i++) {
      cat.update(0.1, w);
    }
    expect(cat.activity, same(leap));
  });

  test('pet during the run-up clears the pending leap', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9, 0.1, 0.5, 0.5, 0.5]), x: 100);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    expect(cat.pendingLeap, isNotNull);
    cat.pet();
    expect(cat.pendingLeap, isNull);
  });

  test('no ledges: plain stroll and no pending leap', () {
    final w = worldWith([]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9]), x: 100);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    expect(cat.activity, isA<Stroll>());
    expect(cat.pendingLeap, isNull);
  });

  test('on a ledge no hunt starts even when due', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9, 0.9, 0.5]), x: 700);
    cat.standOn(w.ledges.first, w, stay: 100);
    cat.huntIn = 0;
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    expect(cat.mouse, isNull);
    expect(cat.activity, isNot(isA<Hunt>()));
  });

  test('on the floor a due hunt still starts', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(), x: 700);
    cat.huntIn = 0;
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    expect(cat.activity, isA<Hunt>());
  });

  test('on a ledge with the stay elapsed the next choice leaps to the floor', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9, 0.5]), x: 700);
    cat.standOn(w.ledges.first, w, stay: 0.01);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    final a = cat.activity;
    expect(a, isA<Leap>());
    expect((a as Leap).toLedge, isNull);
  });

  test('hop picks a ledge within range and never one beyond it', () {
    final near = DesktopWindow(8, const Rect.fromLTWH(1300, 600, 250, 300));
    final w = worldWith([win, near]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9, 0.1, 0.0, 0.5]), x: 900);
    cat.standOn(w.ledges.firstWhere((l) => l.windowId == 7), w, stay: 100);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    final a = cat.activity;
    expect(a, isA<Leap>());
    expect((a as Leap).toLedge, 8);

    final base = DesktopWindow(7, const Rect.fromLTWH(0, 500, 400, 300));
    final far = DesktopWindow(9, const Rect.fromLTWH(1000, 600, 500, 300));
    final w2 = worldWith([base, far]);
    final cat2 = Cat(random: ScriptedRandom(doubles: [0.9, 0.1, 0.0, 0.5]), x: 200);
    cat2.standOn(w2.ledges.firstWhere((l) => l.windowId == 7), w2, stay: 100);
    cat2.activity = Rest(0.05);
    cat2.update(0.1, w2);
    expect(cat2.activity, isA<Stroll>());
  });

  test('a hop to a long ledge lands within range of the start', () {
    final base = DesktopWindow(7, const Rect.fromLTWH(0, 500, 400, 300));
    final long = DesktopWindow(9, const Rect.fromLTWH(450, 500, 1100, 300));
    final w = worldWith([base, long]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9, 0.1, 0.0, 0.99]), x: 200);
    cat.standOn(w.ledges.firstWhere((l) => l.windowId == 7), w, stay: 100);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    final a = cat.activity;
    expect(a, isA<Leap>());
    expect((a as Leap).toLedge, 9);
    expect((a.toX - 200).abs(), lessThanOrEqualTo(Cat.hopRange));
  });
}

void runUpRate() {
  test('run-up stroll polls windows actively', () {
    final w = worldWith([DesktopWindow(7, const Rect.fromLTWH(400, 500, 600, 300))]);
    final cat = Cat(random: ScriptedRandom(doubles: [0.9, 0.1, 0.5, 0.5, 0.5]), x: 100);
    cat.activity = Rest(0.05);
    cat.update(0.1, w);
    expect(cat.activity, isA<Stroll>());
    expect(cat.windowRate.name, 'active');
  });
}
