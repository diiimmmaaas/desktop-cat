import 'dart:io';

import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:desktop_cat/theme/new_year.dart';
import 'package:desktop_cat/theme/theme_controller.dart';
import 'package:desktop_cat/theme/theme_store.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeThemeStore implements ThemeStore {
  FakeThemeStore([this.saved]);

  ThemeOverride? saved;

  @override
  Future<ThemeOverride?> load() async => saved;

  @override
  Future<void> save(ThemeOverride value) async => saved = value;
}

class BrokenThemeStore implements ThemeStore {
  @override
  Future<ThemeOverride?> load() async => throw const FormatException('truncated');

  @override
  Future<void> save(ThemeOverride value) async => throw const FileSystemException('disk full');
}

void main() {
  late DateTime now;
  late FakeThemeStore store;

  Future<ThemeController> controller() async {
    final c = ThemeController(store: store, clock: () => now);
    await c.load();
    return c;
  }

  setUp(() => store = FakeThemeStore());

  test('without a choice the date decides', () async {
    now = DateTime(2026, 12, 20);
    expect((await controller()).theme.value, CatTheme.newYear);
    now = DateTime(2026, 8, 3);
    expect((await controller()).theme.value, CatTheme.normal);
  });

  test('turning it off in the holidays lasts until 15 January', () async {
    now = DateTime(2026, 12, 20);
    final c = await controller();
    await c.toggle();
    expect(c.theme.value, CatTheme.normal);
    expect(store.saved!.on, isFalse);
    expect(store.saved!.until, DateTime(2027, 1, 15));
    now = DateTime(2027, 12, 16);
    c.refresh();
    expect(c.theme.value, CatTheme.newYear);
  });

  test('turning it on in summer lasts until 15 December', () async {
    now = DateTime(2026, 8, 3);
    final c = await controller();
    await c.toggle();
    expect(c.theme.value, CatTheme.newYear);
    expect(store.saved!.until, DateTime(2026, 12, 15));
  });

  test('a saved choice is used after a restart', () async {
    now = DateTime(2026, 12, 20);
    store = FakeThemeStore(ThemeOverride(on: false, until: DateTime(2027, 1, 15)));
    expect((await controller()).theme.value, CatTheme.normal);
  });

  test('listeners hear only real changes', () async {
    now = DateTime(2026, 12, 14, 23);
    final c = await controller();
    var calls = 0;
    c.theme.addListener(() => calls++);
    c.refresh();
    expect(calls, 0);
    now = DateTime(2026, 12, 15, 0, 1);
    c.refresh();
    expect(calls, 1);
    c.refresh();
    expect(calls, 1);
  });

  test('a broken store lets the date decide and the toggle still works', () async {
    now = DateTime(2026, 12, 20);
    final c = ThemeController(store: BrokenThemeStore(), clock: () => now);
    await c.load();
    expect(c.theme.value, CatTheme.newYear);
    await c.toggle();
    expect(c.theme.value, CatTheme.normal);
  });
}
