import 'package:desktop_cat/input/cursor_tracker.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('forwarding tracker reports hover and does not poll right after it', () {
    fakeAsync((async) {
      final seen = <Offset>[];
      final tracker = CursorTracker(
        forwardsMouseMoves: true,
        poll: () => throw StateError('polled'),
        onCursor: seen.add,
      )..start();
      tracker.reportHover(const Offset(3, 4));
      async.elapse(const Duration(milliseconds: 400));
      expect(seen, [const Offset(3, 4)]);
      tracker.dispose();
    });
  });

  test('fallback tracker polls every 100 ms', () {
    fakeAsync((async) {
      final seen = <Offset>[];
      var n = 0;
      final tracker = CursorTracker(
        forwardsMouseMoves: false,
        poll: () => Offset((++n).toDouble(), 0),
        onCursor: seen.add,
      )..start();
      async.elapse(const Duration(milliseconds: 350));
      expect(seen, [const Offset(1, 0), const Offset(2, 0), const Offset(3, 0)]);
      tracker.dispose();
      async.elapse(const Duration(seconds: 1));
      expect(seen, hasLength(3));
    });
  });

  test('fallback tracker skips null polls', () {
    fakeAsync((async) {
      final seen = <Offset>[];
      final tracker = CursorTracker(forwardsMouseMoves: false, poll: () => null, onCursor: seen.add)..start();
      async.elapse(const Duration(seconds: 1));
      expect(seen, isEmpty);
      tracker.dispose();
    });
  });

  test('forwarding tracker does not poll while hovers keep arriving', () {
    fakeAsync((async) {
      final tracker = CursorTracker(forwardsMouseMoves: true, poll: () => throw StateError('polled'), onCursor: (_) {})
        ..start();
      for (var i = 0; i < 20; i++) {
        tracker.reportHover(Offset(i.toDouble(), 0));
        async.elapse(const Duration(milliseconds: 100));
      }
      tracker.dispose();
    });
  });

  test('forwarding tracker polls once hovers go quiet for 500 ms', () {
    fakeAsync((async) {
      var polls = 0;
      final tracker = CursorTracker(
        forwardsMouseMoves: true,
        poll: () {
          polls++;
          return const Offset(5, 5);
        },
        onCursor: (_) {},
      )..start();
      async.elapse(const Duration(milliseconds: 400));
      expect(polls, 0);
      async.elapse(const Duration(milliseconds: 200));
      expect(polls, greaterThan(0));
      final before = polls;
      async.elapse(const Duration(milliseconds: 300));
      expect(polls, greaterThan(before));
      tracker.dispose();
    });
  });

  test('polling stops when hovers resume', () {
    fakeAsync((async) {
      var polls = 0;
      final tracker = CursorTracker(
        forwardsMouseMoves: true,
        poll: () {
          polls++;
          return const Offset(5, 5);
        },
        onCursor: (_) {},
      )..start();
      async.elapse(const Duration(seconds: 1));
      expect(polls, greaterThan(0));
      tracker.reportHover(const Offset(1, 1));
      final before = polls;
      for (var i = 0; i < 10; i++) {
        async.elapse(const Duration(milliseconds: 100));
        tracker.reportHover(const Offset(1, 1));
      }
      expect(polls, before);
      tracker.dispose();
    });
  });

  test('stop halts polling and start resumes', () {
    fakeAsync((async) {
      var polls = 0;
      final tracker = CursorTracker(
        forwardsMouseMoves: false,
        poll: () {
          polls++;
          return Offset.zero;
        },
        onCursor: (_) {},
      )..start();
      async.elapse(const Duration(milliseconds: 300));
      expect(polls, 3);
      tracker.stop();
      async.elapse(const Duration(seconds: 1));
      expect(polls, 3);
      tracker.start();
      async.elapse(const Duration(milliseconds: 300));
      expect(polls, 6);
      tracker.dispose();
    });
  });
}
