import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

CatWorld worldWith(Offset? cursor) => CatWorld(
  area: const Size(1000, 800),
  now: DateTime(2026, 12, 3, 15),
  uptime: const Duration(minutes: 5),
  cursor: cursor,
);

Cat catWith(Activity activity, {double facing = -1}) {
  final cat = Cat(random: ScriptedRandom())
    ..x = 500
    ..facing = facing
    ..startActivity(activity);
  return cat;
}

void main() {
  test('a resting cat turns to a cursor on its right', () {
    final cat = catWith(Rest(10), facing: -1);
    cat.update(0.1, worldWith(const Offset(650, 700)));
    expect(cat.facing, 1);
  });

  test('a resting cat turns to a cursor on its left', () {
    final cat = catWith(Rest(10), facing: 1);
    cat.update(0.1, worldWith(const Offset(350, 700)));
    expect(cat.facing, -1);
  });

  test('a far cursor is ignored', () {
    final cat = catWith(Rest(10), facing: -1);
    cat.update(0.1, worldWith(const Offset(900, 700)));
    expect(cat.facing, -1);
  });

  test('a cursor exactly above changes nothing', () {
    final cat = catWith(Rest(10), facing: -1);
    cat.update(0.1, worldWith(const Offset(500, 700)));
    expect(cat.facing, -1);
  });

  test('a talking cat turns to the cursor', () {
    final cat = catWith(Talk('мяу', 10), facing: -1);
    cat.update(0.1, worldWith(const Offset(600, 700)));
    expect(cat.facing, 1);
  });

  test('a dozing cat does not turn', () {
    final cat = catWith(Doze(10), facing: -1);
    cat.update(0.1, worldWith(const Offset(600, 700)));
    expect(cat.facing, -1);
  });

  test('no cursor changes nothing', () {
    final cat = catWith(Rest(10), facing: -1);
    cat.update(0.1, worldWith(null));
    expect(cat.facing, -1);
  });
}
