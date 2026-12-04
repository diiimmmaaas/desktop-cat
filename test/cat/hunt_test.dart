import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:desktop_cat/cat/phrases.dart';
import 'package:desktop_cat/cat/toy_mouse.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

const area = Size(1000, 800);
final world = CatWorld(area: area, now: DateTime(2026, 12, 3, 16), uptime: const Duration(minutes: 5));

Cat hunting({List<double> rolls = const []}) {
  final cat = Cat(random: ScriptedRandom(doubles: rolls), x: 200);
  cat.mouse = ToyMouse(x: 700, direction: 1, random: ScriptedRandom());
  cat.startActivity(Hunt());
  return cat;
}

Set<CatAnim> runUntil(Cat cat, bool Function() done, {double limit = 20}) {
  final seen = <CatAnim>{};
  for (var t = 0.0; t < limit && !done(); t += 0.1) {
    cat.update(0.1, world);
    seen.add(cat.anim);
  }
  return seen;
}

void main() {
  test('the cat chases, pounces and catches the mouse', () {
    final cat = hunting();
    final seen = runUntil(cat, () => cat.mouse == null);
    expect(cat.mouse, isNull);
    expect(cat.speech, caughtLine);
    expect(seen, containsAll([CatAnim.run]));
    expect(seen.intersection({CatAnim.runningJump, CatAnim.attack}), isNotEmpty);
  });

  test('a missed pounce stuns the cat, then it tries again', () {
    final cat = hunting(rolls: [0.1]);
    final seen = runUntil(cat, () => cat.mouse == null);
    expect(seen, contains(CatAnim.hurt));
    expect(cat.mouse, isNull);
    expect(cat.speech, caughtLine);
  });

  test('a scared mouse runs away and the hunt ends when it is gone', () {
    final cat = hunting();
    cat.update(0.1, world);
    cat.scareMouse();
    expect(cat.mouse!.fleeing, isTrue);
    runUntil(cat, () => cat.mouse == null);
    expect(cat.mouse, isNull);
    cat.update(0.1, world);
    expect(cat.activity, isA<Rest>());
  });

  test('picking the cat up mid-hunt scares the mouse', () {
    final cat = hunting();
    cat.update(0.1, world);
    cat.pickUp();
    expect(cat.mouse!.fleeing, isTrue);
  });

  test('petting the cat mid-hunt scares the mouse', () {
    final cat = hunting();
    cat.update(0.1, world);
    cat.pet();
    expect(cat.mouse!.fleeing, isTrue);
  });

  test('when the hunt countdown is due a mouse appears after the rest', () {
    final cat = Cat(random: ScriptedRandom(), x: 200)..startActivity(Rest(0.05));
    cat.huntIn = 0;
    cat.update(0.1, world);
    expect(cat.activity, isA<Hunt>());
    expect(cat.mouse, isNotNull);
    expect(cat.mouse!.x, greaterThan(area.width));
    expect(cat.needsFastFrames, isTrue);
  });

  test('hunt countdown restarts between 300 and 600 rest seconds', () {
    final low = Cat(random: ScriptedRandom(doubles: [0.0]), x: 200)..startActivity(Rest(0.05));
    low.huntIn = 0;
    low.update(0.1, world);
    expect(low.huntIn, closeTo(300, 0.01));
    final high = Cat(random: ScriptedRandom(doubles: [1.0]), x: 200)..startActivity(Rest(0.05));
    high.huntIn = 0;
    high.update(0.1, world);
    expect(high.huntIn, closeTo(600, 0.01));
  });
}
