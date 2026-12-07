import 'dart:async';

import 'package:desktop_cat/desktop/desktop_window.dart';
import 'package:desktop_cat/desktop/window_rate.dart';
import 'package:desktop_cat/desktop/window_watcher.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ms = Duration(milliseconds: 1);
  final win = DesktopWindow(1, const Rect.fromLTWH(0, 0, 10, 10));

  test('rate periods', () {
    expect(WindowRate.idle.period, const Duration(milliseconds: 1000));
    expect(WindowRate.settled.period, const Duration(milliseconds: 125));
    expect(WindowRate.active.period, const Duration(milliseconds: 50));
    expect(WindowRate.moving.period, const Duration(milliseconds: 33));
  });

  test('fetches at start then every idle period', () {
    fakeAsync((async) {
      final times = <int>[];
      final watcher = WindowWatcher(
        fetch: () async {
          times.add(async.elapsed.inMilliseconds);
          return [win];
        },
        onWindows: (_) {},
      )..start();
      async.elapse(const Duration(milliseconds: 2500));
      expect(times, [0, 1000, 2000]);
      watcher.dispose();
    });
  });

  test('switching rate reschedules from now', () {
    fakeAsync((async) {
      final times = <int>[];
      final watcher = WindowWatcher(
        fetch: () async {
          times.add(async.elapsed.inMilliseconds);
          return [];
        },
        onWindows: (_) {},
      )..start();
      async.elapse(ms * 1200);
      watcher.rate = WindowRate.active;
      async.elapse(ms * 120);
      expect(times, [0, 1000, 1250, 1300]);
      watcher.dispose();
    });
  });

  test('skips ticks while a fetch is pending', () {
    fakeAsync((async) {
      var calls = 0;
      final completer = Completer<List<DesktopWindow>>();
      final watcher = WindowWatcher(
        fetch: () {
          calls++;
          return completer.future;
        },
        onWindows: (_) {},
      )..start();
      async.elapse(const Duration(seconds: 5));
      expect(calls, 1);
      completer.complete([]);
      async.elapse(const Duration(milliseconds: 1000));
      expect(calls, 2);
      watcher.dispose();
    });
  });

  test('errors report empty once, keep polling, later success delivers', () {
    fakeAsync((async) {
      var calls = 0;
      final seen = <List<DesktopWindow>>[];
      final watcher = WindowWatcher(
        fetch: () async {
          calls++;
          if (calls <= 3) throw MissingPluginException();
          return [win];
        },
        onWindows: seen.add,
      )..start();
      async.elapse(const Duration(milliseconds: 2500));
      expect(calls, 3);
      expect(seen, [<DesktopWindow>[]]);
      async.elapse(const Duration(milliseconds: 1000));
      expect(seen, [
        <DesktopWindow>[],
        [win],
      ]);
      watcher.dispose();
    });
  });

  test('error after success reports empty again', () {
    fakeAsync((async) {
      var calls = 0;
      final seen = <List<DesktopWindow>>[];
      final watcher = WindowWatcher(
        fetch: () async {
          if (++calls == 2) throw PlatformException(code: 'x');
          return [win];
        },
        onWindows: seen.add,
      )..start();
      async.elapse(const Duration(milliseconds: 1500));
      expect(seen, [
        [win],
        <DesktopWindow>[],
      ]);
      watcher.dispose();
    });
  });

  test('dispose stops polling', () {
    fakeAsync((async) {
      var calls = 0;
      final watcher = WindowWatcher(
        fetch: () async {
          calls++;
          return [];
        },
        onWindows: (_) {},
      )..start();
      watcher.dispose();
      async.elapse(const Duration(seconds: 3));
      expect(calls, 1);
    });
  });

  test('callback exceptions are not swallowed or reported as empty', () {
    fakeAsync((async) {
      final seen = <List<DesktopWindow>>[];
      final watcher = WindowWatcher(
        fetch: () async => [win],
        onWindows: (windows) {
          seen.add(windows);
          throw StateError('boom');
        },
      );
      Object? error;
      runZonedGuarded(watcher.start, (e, _) => error = e);
      async.flushMicrotasks();
      expect(seen, [
        [win],
      ]);
      expect(error, isA<StateError>());
      watcher.dispose();
    });
  });

  test('a fetch pending at dispose never reports', () {
    fakeAsync((async) {
      final completer = Completer<List<DesktopWindow>>();
      var reports = 0;
      final watcher = WindowWatcher(fetch: () => completer.future, onWindows: (_) => reports++)..start();
      watcher.dispose();
      completer.complete([win]);
      async.elapse(const Duration(seconds: 3));
      expect(reports, 0);
    });
  });

  test('stop halts polling and start resumes', () {
    fakeAsync((async) {
      var fetches = 0;
      final watcher = WindowWatcher(
        fetch: () async {
          fetches++;
          return [win];
        },
        onWindows: (_) {},
      )..start();
      expect(fetches, 1);
      async.elapse(const Duration(seconds: 1));
      expect(fetches, 2);
      watcher.stop();
      async.elapse(const Duration(seconds: 5));
      expect(fetches, 2);
      watcher.start();
      expect(fetches, 3);
      async.elapse(const Duration(seconds: 1));
      expect(fetches, 4);
      watcher.dispose();
    });
  });

  test('a fetch in flight when stopped is not reported', () {
    fakeAsync((async) {
      final pending = Completer<List<DesktopWindow>>();
      final reported = <List<DesktopWindow>>[];
      final watcher = WindowWatcher(fetch: () => pending.future, onWindows: reported.add)..start();
      watcher.stop();
      pending.complete([win]);
      async.flushMicrotasks();
      expect(reported, isEmpty);
      watcher.dispose();
    });
  });

  test('refresh polls at once and drops the fetch in flight', () {
    fakeAsync((async) {
      final slow = Completer<List<DesktopWindow>>();
      final fresh = DesktopWindow(2, const Rect.fromLTWH(0, 0, 20, 20));
      var calls = 0;
      final reported = <List<DesktopWindow>>[];
      final watcher = WindowWatcher(
        fetch: () => ++calls == 1 ? slow.future : Future.value([fresh]),
        onWindows: reported.add,
      )..start();
      watcher.refresh();
      expect(calls, 2);
      async.flushMicrotasks();
      expect(reported, [
        [fresh],
      ]);
      slow.complete([win]);
      async.flushMicrotasks();
      expect(reported, [
        [fresh],
      ]);
      watcher.dispose();
    });
  });

  test('refresh does nothing before start', () {
    fakeAsync((async) {
      var calls = 0;
      final watcher = WindowWatcher(
        fetch: () async {
          calls++;
          return [win];
        },
        onWindows: (_) {},
      );
      watcher.refresh();
      async.elapse(const Duration(seconds: 2));
      expect(calls, 0);
      watcher.dispose();
    });
  });
}
