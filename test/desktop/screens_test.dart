import 'dart:ui';

import 'package:desktop_cat/desktop/screens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const laptop = Screen(
    name: 'laptop',
    bounds: Rect.fromLTWH(0, 0, 1440, 900),
    workArea: Rect.fromLTWH(0, 25, 1440, 875),
    scale: 2,
    isPrimary: true,
  );
  const dell = Screen(
    name: 'dell',
    bounds: Rect.fromLTWH(1440, -200, 2560, 1440),
    workArea: Rect.fromLTWH(1440, -200, 2560, 1400),
    scale: 1.5,
    isPrimary: false,
  );
  const screens = [laptop, dell];

  group('screenAt', () {
    test('finds the screen under a point', () {
      expect(screenAt(screens, const Offset(2000, 0)), dell);
      expect(screenAt(screens, const Offset(10, 10)), laptop);
    });

    test('returns null outside every screen', () {
      expect(screenAt(screens, const Offset(1000, 1200)), isNull);
    });
  });

  group('pickHome', () {
    test('matches name and bounds', () {
      expect(pickHome(screens, SavedScreen(name: 'dell', bounds: dell.bounds)), dell);
    });

    test('matches bounds when the name differs', () {
      expect(pickHome(screens, SavedScreen(name: 'other', bounds: dell.bounds)), dell);
    });

    test('matches the name when the bounds differ', () {
      expect(pickHome(screens, const SavedScreen(name: 'dell', bounds: Rect.fromLTWH(0, 0, 10, 10))), dell);
    });

    test('prefers name and bounds over a bounds-only match', () {
      const twin = Screen(
        name: 'twin',
        bounds: Rect.fromLTWH(1440, -200, 2560, 1440),
        workArea: Rect.fromLTWH(1440, -200, 2560, 1400),
        scale: 1,
        isPrimary: false,
      );
      expect(pickHome([laptop, twin, dell], SavedScreen(name: 'dell', bounds: dell.bounds)), dell);
    });

    test('skips a name shared by two screens and falls back to the primary', () {
      const left = Screen(
        name: 'dell',
        bounds: Rect.fromLTWH(-1920, 0, 1920, 1080),
        workArea: Rect.fromLTWH(-1920, 0, 1920, 1040),
        scale: 1,
        isPrimary: false,
      );
      const saved = SavedScreen(name: 'dell', bounds: Rect.fromLTWH(0, 0, 10, 10));
      expect(pickHome([left, dell, laptop], saved), laptop);
    });

    test('skips a name shared by two screens and matches the bounds', () {
      const left = Screen(
        name: 'dell',
        bounds: Rect.fromLTWH(-1920, 0, 1920, 1080),
        workArea: Rect.fromLTWH(-1920, 0, 1920, 1040),
        scale: 1,
        isPrimary: false,
      );
      const renamed = Screen(
        name: 'dell 2',
        bounds: Rect.fromLTWH(4000, 0, 1920, 1080),
        workArea: Rect.fromLTWH(4000, 0, 1920, 1040),
        scale: 1,
        isPrimary: false,
      );
      final saved = SavedScreen(name: 'dell', bounds: renamed.bounds);
      expect(pickHome([left, dell, laptop, renamed], saved), renamed);
    });

    test('skips bounds shared by two screens and matches a unique name', () {
      const mirror = Screen(
        name: 'mirror',
        bounds: Rect.fromLTWH(0, 0, 1440, 900),
        workArea: Rect.fromLTWH(0, 0, 1440, 900),
        scale: 1,
        isPrimary: false,
      );
      const saved = SavedScreen(name: 'dell', bounds: Rect.fromLTWH(0, 0, 1440, 900));
      expect(pickHome([mirror, laptop, dell], saved), dell);
    });

    test('falls back to the primary for an unknown screen', () {
      const saved = SavedScreen(name: 'gone', bounds: Rect.fromLTWH(5, 5, 5, 5));
      expect(pickHome([dell, laptop], saved), laptop);
    });

    test('falls back to the primary without a saved screen', () {
      expect(pickHome([dell, laptop], null), laptop);
    });

    test('falls back to the first screen when none is primary', () {
      const second = Screen(
        name: 'second',
        bounds: Rect.fromLTWH(0, 0, 100, 100),
        workArea: Rect.fromLTWH(0, 0, 100, 100),
        scale: 1,
        isPrimary: false,
      );
      expect(pickHome([dell, second], null), dell);
    });
  });

  test('saved screens compare by value', () {
    expect(
      const SavedScreen(name: 'a', bounds: Rect.fromLTWH(0, 0, 1, 1)),
      const SavedScreen(name: 'a', bounds: Rect.fromLTWH(0, 0, 1, 1)),
    );
  });
}
