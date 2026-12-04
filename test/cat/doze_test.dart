import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

CatWorld world({int hour = 15, double idle = 0}) => CatWorld(
  area: const Size(1000, 800),
  now: DateTime(2026, 12, 3, hour),
  uptime: const Duration(minutes: 5),
  userIdleSeconds: idle,
);

Cat afterRest(CatWorld w, double roll) {
  final cat = Cat(random: ScriptedRandom(doubles: [roll]))..startActivity(Rest(0.05));
  cat.update(0.1, w);
  return cat;
}

void main() {
  test('dozes off at night', () {
    final cat = afterRest(world(hour: 2), 0.2);
    expect(cat.isDozing, isTrue);
    expect(cat.anim, CatAnim.sleep);
  });

  test('rarely dozes in the afternoon', () {
    expect(afterRest(world(hour: 15), 0.2).activity, isA<Stroll>());
    expect(afterRest(world(hour: 15), 0.01).isDozing, isTrue);
  });

  test('dozes when the user has been away', () {
    expect(afterRest(world(hour: 15, idle: 400), 0.2).isDozing, isTrue);
  });

  test('petting wakes the cat', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Doze(60));
    cat.pet();
    expect(cat.isDozing, isFalse);
    expect(cat.heartsFor, greaterThan(0));
  });

  test('a doze ends in a rest', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Doze(60));
    for (var i = 0; i < 601; i++) {
      cat.update(0.1, world());
    }
    expect(cat.isDozing, isFalse);
    expect(cat.activity, isA<Rest>());
  });

  test('dozing is drawn at the slow frame rate', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Doze(60));
    cat.update(0.1, world());
    cat.update(0.1, world());
    expect(cat.needsFastFrames, isFalse);
  });
}
