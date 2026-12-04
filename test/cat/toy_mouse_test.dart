import 'package:desktop_cat/cat/toy_mouse.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

const area = Size(1000, 800);

void main() {
  test('stays on screen while not fleeing', () {
    final mouse = ToyMouse(x: 500, direction: 1, random: ScriptedRandom());
    for (var i = 0; i < 300; i++) {
      mouse.update(0.1, area);
      expect(mouse.rect(area).left, greaterThanOrEqualTo(-1));
      expect(mouse.rect(area).right, lessThanOrEqualTo(area.width + 1));
    }
  });

  test('runs in from off screen', () {
    final mouse = ToyMouse(x: -ToyMouse.width / 2, direction: 1, random: ScriptedRandom());
    for (var i = 0; i < 20; i++) {
      mouse.update(0.1, area);
    }
    expect(mouse.rect(area).left, greaterThan(0));
  });

  test('a fleeing mouse leaves the screen', () {
    final mouse = ToyMouse(x: 500, direction: 1, random: ScriptedRandom())..flee(600);
    expect(mouse.direction, -1);
    for (var i = 0; i < 100; i++) {
      mouse.update(0.1, area);
    }
    expect(mouse.isGone(area), isTrue);
  });

  test('a pinned mouse stays put', () {
    final mouse = ToyMouse(x: 500, direction: 1, random: ScriptedRandom())..pinned = true;
    mouse.update(1, area);
    expect(mouse.x, 500);
  });

  test('sits on the floor', () {
    final mouse = ToyMouse(x: 500, direction: 1, random: ScriptedRandom());
    expect(mouse.rect(area).bottom, area.height);
    expect(mouse.rect(area).width, ToyMouse.width);
  });

  test('is not gone before it flees', () {
    final mouse = ToyMouse(x: -100, direction: 1, random: ScriptedRandom());
    expect(mouse.isGone(area), isFalse);
  });
}
