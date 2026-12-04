import 'dart:math';

import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_world.dart';
import 'package:desktop_cat/cat/phrases.dart';
import 'package:desktop_cat/cat/snowfall.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

const area = Size(1000, 800);
final world = CatWorld(area: area, now: DateTime(2026, 12, 3, 16), uptime: const Duration(minutes: 5));

void run(Cat cat, double seconds) {
  for (var t = 0.0; t < seconds - 1e-9; t += 0.1) {
    cat.update(0.1, world);
  }
}

void main() {
  test('when the talk countdown is due the cat talks after its rest', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Rest(0.5));
    cat.talkIn = 0;
    run(cat, 0.6);
    expect(cat.activity, isA<Talk>());
    expect(catLines, contains(cat.speech));
    run(cat, 4.3);
    expect(cat.speech, isNotNull);
    run(cat, 0.3);
    expect(cat.speech, isNull);
  });

  test('in the New Year theme the cat can say a New Year line', () {
    final cat = Cat(random: ScriptedRandom(doubles: [0.5, 0.2, 0.0]))
      ..theme = CatTheme.newYear
      ..startActivity(Rest(0.05));
    cat.talkIn = 0;
    cat.update(0.1, world);
    expect(newYearLines, contains(cat.speech));
  });

  test('the snow line needs snow', () {
    final cat = Cat(random: ScriptedRandom(doubles: [0.5, 0.2, 0.99]))
      ..theme = CatTheme.newYear
      ..snow = Snowfall(random: Random(1), seconds: 100)
      ..startActivity(Rest(0.05));
    cat.talkIn = 0;
    cat.update(0.1, world);
    expect(cat.speech, snowLine);
  });

  test('talk countdown only runs while resting', () {
    final cat = Cat(random: ScriptedRandom(), x: 240)..startActivity(Stroll(900));
    final before = cat.talkIn;
    run(cat, 1);
    expect(cat.talkIn, before);
  });

  test('picking the cat up mid-talk clears the bubble', () {
    final cat = Cat(random: ScriptedRandom())..startActivity(Talk('мяу', 4.5));
    expect(cat.speech, 'мяу');
    cat.pickUp();
    expect(cat.speech, isNull);
  });

  test('petting mid-talk cancels the talk and clears the bubble', () {
    final cat = Cat(random: ScriptedRandom(doubles: [0.9]))..startActivity(Talk('мяу', 4.5));
    run(cat, 1);
    expect(cat.speech, 'мяу');
    cat.pet();
    expect(cat.activity, isA<Petted>());
    expect(cat.speech, isNull);
  });

  test('talk countdown restarts between 300 and 450 rest seconds', () {
    final low = Cat(random: ScriptedRandom(doubles: [0.0]))..startActivity(Rest(0.05));
    low.talkIn = 0;
    low.update(0.1, world);
    expect(low.talkIn, closeTo(300, 0.01));
    final high = Cat(random: ScriptedRandom(doubles: [1.0]))..startActivity(Rest(0.05));
    high.talkIn = 0;
    high.update(0.1, world);
    expect(high.talkIn, closeTo(450, 0.01));
  });

  test('petting sometimes purrs', () {
    final cat = Cat(random: ScriptedRandom(doubles: [0.1]));
    cat.pet();
    expect(cat.speech, purrLine);
    run(cat, 2.1);
    expect(cat.speech, isNull);
  });

  test('petting usually stays quiet', () {
    final cat = Cat(random: ScriptedRandom(doubles: [0.9]));
    cat.pet();
    expect(cat.speech, isNull);
  });
}
