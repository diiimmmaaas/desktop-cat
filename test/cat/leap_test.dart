import 'dart:math';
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

void main() {
  fixRoundTests();
  final win = DesktopWindow(7, const Rect.fromLTWH(400, 500, 600, 300));

  test('leap from the floor lands on the ledge with an arc', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    var peak = 0.0;
    var t = 0.0;
    while (cat.activity is Leap && t < 2) {
      cat.update(0.01, w);
      peak = max(peak, cat.height);
      t += 0.01;
    }
    expect(t, lessThan(2));
    expect(cat.ledgeId, 7);
    expect(cat.height, 500);
    expect(cat.x, 600);
    expect(peak, closeTo(575, 1));
  });

  test('leap down to the floor', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(), x: 600);
    cat.standOn(w.ledges.first, w, stay: 100);
    cat.startActivity(Leap(toX: 700, toLedge: null));
    for (var i = 0; i < 60 && cat.activity is Leap; i++) {
      cat.update(0.033, w);
    }
    expect(cat.activity, isNot(isA<Leap>()));
    expect(cat.height, 0);
    expect(cat.onLedge, isFalse);
    expect(cat.x, 700);
  });

  test('a ledge far above the paws is still reached', () {
    final high = DesktopWindow(7, const Rect.fromLTWH(400, 150, 600, 300));
    final w = worldWith([high]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    for (var i = 0; i < 100 && cat.activity is Leap; i++) {
      cat.update(0.033, w);
    }
    expect(cat.ledgeId, 7);
    expect(cat.height, 850);
  });

  test('target vanishing mid-flight ends in a fall to the floor', () {
    final w = worldWith([win]);
    final empty = worldWith([]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    cat.update(0.033, w);
    var t = 0.033;
    var leapSeconds = 0.0;
    while (cat.activity is Leap && t < 3) {
      cat.update(0.033, empty);
      t += 0.033;
      leapSeconds = t;
    }
    expect(leapSeconds, lessThan(1.5));
    expect(cat.activity, isA<Fall>());
    for (var i = 0; i < 100 && cat.activity is Fall; i++) {
      cat.update(0.033, empty);
    }
    expect(cat.height, 0);
    expect(cat.onLedge, isFalse);
  });

  test('target already gone at the first update does not freeze the cat', () {
    final empty = worldWith([]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    for (var i = 0; i < 100 && (cat.activity is Leap || cat.activity is Fall); i++) {
      cat.update(0.033, empty);
    }
    expect(cat.height, 0);
    expect(cat.activity, isNot(isA<Leap>()));
    expect(cat.activity, isNot(isA<Fall>()));
  });

  test('pickUp cancels a leap', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    cat.update(0.033, w);
    cat.pickUp();
    expect(cat.activity, isA<Held>());
  });

  test('leaping is a fast, active window rate', () {
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    expect(cat.needsFastFrames, isTrue);
    expect(cat.windowRate.name, 'active');
  });
}

void fixRoundTests() {
  final win = DesktopWindow(7, const Rect.fromLTWH(400, 500, 600, 300));

  test('petting mid-leap does not interrupt the leap', () {
    final w = worldWith([win]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    for (var i = 0; i < 15; i++) {
      cat.update(0.033, w);
    }
    cat.pet();
    expect(cat.activity, isA<Leap>());
    for (var i = 0; i < 200; i++) {
      cat.update(0.033, w);
    }
    expect(cat.ledgeId, 7);
    expect(cat.height, 500);
  });

  test('target absent at first update but back at arrival leaves the cat on the floor', () {
    final w = worldWith([win]);
    final empty = worldWith([]);
    final cat = Cat(random: ScriptedRandom(), x: 300);
    cat.startActivity(Leap(toX: 600, toLedge: 7));
    cat.update(0.033, empty);
    for (var i = 0; i < 200; i++) {
      cat.update(0.033, w);
    }
    expect(cat.height, 0);
    expect(cat.onLedge, isFalse);
  });

  test('a hop carries over the remaining stay', () {
    final other = DesktopWindow(8, const Rect.fromLTWH(1100, 600, 400, 300));
    final w = worldWith([win, other]);
    final cat = Cat(random: ScriptedRandom(), x: 900);
    cat.standOn(w.ledges.firstWhere((l) => l.windowId == 7), w, stay: 30);
    cat.startActivity(Leap(toX: 1300, toLedge: 8, stay: cat.ledgeTimeLeft));
    for (var i = 0; i < 100 && cat.activity is Leap; i++) {
      cat.update(0.033, w);
    }
    expect(cat.ledgeId, 8);
    expect(cat.ledgeTimeLeft, inInclusiveRange(28, 30));
  });

  test('a long same-height hop does not fly flat and fast', () {
    final a = DesktopWindow(7, const Rect.fromLTWH(0, 500, 400, 300));
    final b = DesktopWindow(8, const Rect.fromLTWH(800, 500, 600, 300));
    final w = worldWith([a, b]);
    final cat = Cat(random: ScriptedRandom(), x: 390);
    cat.standOn(w.ledges.firstWhere((l) => l.windowId == 7), w, stay: 100);
    cat.startActivity(Leap(toX: 790 + 57, toLedge: 8, stay: 90));
    var t = 0.0;
    while (cat.activity is Leap && t < 5) {
      cat.update(0.01, w);
      t += 0.01;
    }
    expect(cat.ledgeId, 8);
    expect(457 / t, lessThan(800));
  });
}
