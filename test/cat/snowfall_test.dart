import 'dart:math';
import 'dart:ui';

import 'package:desktop_cat/cat/snowfall.dart';
import 'package:flutter_test/flutter_test.dart';

const area = Size(1200, 800);

void main() {
  test('flakes never pass 100 and never pile up below the floor', () {
    final snow = Snowfall(random: Random(3), seconds: 90);
    for (var t = 0.0; t < 90; t += 0.05) {
      snow.update(0.05, area);
      expect(snow.flakes.length, lessThanOrEqualTo(Snowfall.maxFlakes));
      for (final flake in snow.flakes) {
        expect(flake.y, lessThanOrEqualTo(area.height));
        expect(flake.size, inInclusiveRange(2, 5));
        expect(flake.speed, inInclusiveRange(20, 45));
      }
    }
  });

  test('the snowfall starts light, thickens and fades out', () {
    final snow = Snowfall(random: Random(3), seconds: 100);
    expect(snow.intensity, 0);
    var peakFlakes = 0;
    for (var t = 0.0; t < 50; t += 0.1) {
      snow.update(0.1, area);
      peakFlakes = max(peakFlakes, snow.flakes.length);
    }
    expect(snow.intensity, 1);
    expect(peakFlakes, greaterThan(Snowfall.maxFlakes * 0.6));
    for (var t = 0.0; t < 50; t += 0.1) {
      snow.update(0.1, area);
    }
    expect(snow.intensity, closeTo(0, 0.01));
  });

  test('it is over once its time is up and the last flakes have fallen', () {
    final snow = Snowfall(random: Random(3), seconds: 60);
    for (var t = 0.0; t < 59.9; t += 0.1) {
      snow.update(0.1, area);
    }
    expect(snow.isOver, isFalse);
    for (var t = 0.0; t < area.height / 20 + 1; t += 0.1) {
      snow.update(0.1, area);
    }
    expect(snow.isOver, isTrue);
    expect(snow.flakes, isEmpty);
  });
}
