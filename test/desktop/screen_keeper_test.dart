import 'dart:ui';

import 'package:desktop_cat/desktop/screen_keeper.dart';
import 'package:desktop_cat/desktop/screen_store.dart';
import 'package:desktop_cat/desktop/screens.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements ScreenStore {
  _MemoryStore([this.saved]);

  SavedScreen? saved;

  @override
  Future<SavedScreen?> load() async => saved;

  @override
  Future<void> save(SavedScreen value) async => saved = value;
}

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

  late List<Screen> screens;
  late Offset cursor;
  late List<Rect> moved;
  late Rect overlay;
  late _MemoryStore store;
  late ScreenKeeper keeper;
  late int notifications;

  ScreenKeeper keeperWith(ScreenStore store) => ScreenKeeper(
    screens: () => screens,
    cursor: () => cursor,
    moveOverlay: (workArea) {
      moved.add(workArea);
      overlay = workArea;
    },
    overlayBounds: () => overlay,
    store: store,
  );

  Future<void> startOn(Screen home) async {
    store = _MemoryStore(SavedScreen(name: home.name, bounds: home.bounds));
    keeper = keeperWith(store);
    keeper.addListener(() => notifications++);
    await keeper.start();
    moved.clear();
    notifications = 0;
  }

  setUp(() {
    screens = [laptop, dell];
    cursor = Offset.zero;
    moved = [];
    overlay = Rect.zero;
    notifications = 0;
  });

  test('start picks the saved screen and moves the overlay there', () async {
    store = _MemoryStore(SavedScreen(name: 'dell', bounds: dell.bounds));
    keeper = keeperWith(store);
    await keeper.start();
    expect(keeper.current, dell);
    expect(moved, [dell.workArea]);
    expect(store.saved, SavedScreen(name: 'dell', bounds: dell.bounds));
  });

  test('start treats a failing load as no saved screen', () async {
    keeper = keeperWith(_FailingStore());
    await keeper.start();
    expect(keeper.current, laptop);
    expect(moved, [laptop.workArea]);
  });

  test('release over the same screen does nothing', () async {
    await startOn(laptop);
    cursor = const Offset(100, 100);
    expect(keeper.release(), isNull);
    expect(moved, isEmpty);
    expect(store.saved, SavedScreen(name: 'laptop', bounds: laptop.bounds));
  });

  test('release over another screen hops', () async {
    await startOn(laptop);
    cursor = const Offset(2000, 500);
    final hop = keeper.release();
    expect(hop, isNotNull);
    expect(hop!.cursor, const Offset(560, 700));
    expect(hop.area, const Size(2560, 1400));
    expect(keeper.current, dell);
    expect(moved.last, dell.workArea);
    await Future<void>.delayed(Duration.zero);
    expect(store.saved, SavedScreen(name: 'dell', bounds: dell.bounds));
  });

  test('release over another screen survives a failing save', () async {
    await startOn(laptop);
    keeper = keeperWith(_FailingStore());
    await keeper.start();
    moved.clear();
    cursor = const Offset(2000, 500);
    final hop = keeper.release();
    await Future<void>.delayed(Duration.zero);
    expect(hop, isNotNull);
    expect(keeper.current, dell);
  });

  test("release over another screen's taskbar lands just inside its work area", () async {
    await startOn(laptop);
    cursor = const Offset(2000, 1230);
    expect(keeper.release()!.cursor.dy, 1400);
  });

  test('release outside every screen does nothing', () async {
    await startOn(laptop);
    cursor = const Offset(1000, 1200);
    expect(keeper.release(), isNull);
    expect(keeper.current, laptop);
    expect(moved, isEmpty);
  });

  test('her screen unplugged moves her to the primary without saving', () async {
    await startOn(dell);
    screens = [laptop];
    keeper.displaysChanged();
    expect(notifications, 1);
    expect(keeper.current, laptop);
    expect(moved.last, laptop.workArea);
    expect(store.saved, SavedScreen(name: 'dell', bounds: dell.bounds));
  });

  test("her screen's work area changed refits and notifies", () async {
    await startOn(dell);
    const refit = Screen(
      name: 'dell',
      bounds: Rect.fromLTWH(1440, -200, 2560, 1440),
      workArea: Rect.fromLTWH(1440, -200, 2560, 1300),
      scale: 1.5,
      isPrimary: false,
    );
    screens = [laptop, refit];
    keeper.displaysChanged();
    expect(notifications, 1);
    expect(keeper.current, refit);
    expect(moved, [refit.workArea]);
  });

  test("her screen's resolution changed (same name, new bounds) refits instead of moving to the primary", () async {
    await startOn(dell);
    const resized = Screen(
      name: 'dell',
      bounds: Rect.fromLTWH(1440, -200, 1920, 1080),
      workArea: Rect.fromLTWH(1440, -200, 1920, 1040),
      scale: 1,
      isPrimary: false,
    );
    screens = [laptop, resized];
    keeper.displaysChanged();
    expect(notifications, 1);
    expect(keeper.current, resized);
    expect(moved, [resized.workArea]);
  });

  test('a signal that changes nothing about her screen is ignored', () async {
    await startOn(dell);
    const third = Screen(
      name: 'third',
      bounds: Rect.fromLTWH(4000, 0, 1920, 1080),
      workArea: Rect.fromLTWH(4000, 0, 1920, 1080),
      scale: 1,
      isPrimary: false,
    );
    screens = [laptop, dell, third];
    keeper.displaysChanged();
    expect(notifications, 0);
    expect(moved, isEmpty);
    expect(keeper.current, dell);
  });

  test('an overlay found off her work area is moved back and notifies once', () async {
    await startOn(dell);
    overlay = const Rect.fromLTWH(0, 0, 1024, 768);
    keeper.displaysChanged();
    expect(notifications, 1);
    expect(moved, [dell.workArea]);
    expect(keeper.current, dell);
  });

  test('an overlay within 2 px of her work area is left alone when nothing changed', () async {
    await startOn(dell);
    overlay = Rect.fromLTRB(
      dell.workArea.left + 2,
      dell.workArea.top - 2,
      dell.workArea.right - 1.5,
      dell.workArea.bottom + 2,
    );
    keeper.displaysChanged();
    expect(notifications, 0);
    expect(moved, isEmpty);
    expect(keeper.current, dell);
  });

  test('two screens sharing her name and neither with her bounds send her to the primary', () async {
    await startOn(dell);
    const left = Screen(
      name: 'dell',
      bounds: Rect.fromLTWH(-1920, 0, 1920, 1080),
      workArea: Rect.fromLTWH(-1920, 0, 1920, 1040),
      scale: 1,
      isPrimary: false,
    );
    const right = Screen(
      name: 'dell',
      bounds: Rect.fromLTWH(1440, 0, 1920, 1080),
      workArea: Rect.fromLTWH(1440, 0, 1920, 1040),
      scale: 1,
      isPrimary: false,
    );
    screens = [left, right, laptop];
    keeper.displaysChanged();
    expect(notifications, 1);
    expect(keeper.current, laptop);
    expect(moved, [laptop.workArea]);
  });

  test('two screens sharing her name fall back to the one with her bounds', () async {
    await startOn(dell);
    const left = Screen(
      name: 'dell',
      bounds: Rect.fromLTWH(-1920, 0, 1920, 1080),
      workArea: Rect.fromLTWH(-1920, 0, 1920, 1040),
      scale: 1,
      isPrimary: false,
    );
    const below = Screen(
      name: 'dell',
      bounds: Rect.fromLTWH(0, 900, 1920, 1080),
      workArea: Rect.fromLTWH(0, 900, 1920, 1040),
      scale: 1,
      isPrimary: false,
    );
    const renamed = Screen(
      name: 'dell 2',
      bounds: Rect.fromLTWH(1440, -200, 2560, 1440),
      workArea: Rect.fromLTWH(1440, -200, 2560, 1300),
      scale: 1.5,
      isPrimary: false,
    );
    screens = [left, below, laptop, renamed];
    keeper.displaysChanged();
    expect(keeper.current, renamed);
    expect(moved, [renamed.workArea]);
  });

  test('a renamed monitor with her bounds is still hers', () async {
    await startOn(dell);
    const renamed = Screen(
      name: 'dell 2',
      bounds: Rect.fromLTWH(1440, -200, 2560, 1440),
      workArea: Rect.fromLTWH(1440, -200, 2560, 1300),
      scale: 1.5,
      isPrimary: false,
    );
    screens = [laptop, renamed];
    keeper.displaysChanged();
    expect(notifications, 1);
    expect(keeper.current, renamed);
    expect(moved, [renamed.workArea]);
  });
}

class _FailingStore implements ScreenStore {
  @override
  Future<SavedScreen?> load() => Future.error(StateError('load'));

  @override
  Future<void> save(SavedScreen value) => Future.error(StateError('save'));
}
