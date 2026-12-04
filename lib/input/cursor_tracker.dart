import 'dart:async';
import 'dart:ui';

class CursorTracker {
  CursorTracker({
    required this.forwardsMouseMoves,
    required this.poll,
    required this.onCursor,
    this.pollEvery = const Duration(milliseconds: 100),
    this.hoverTimeout = const Duration(milliseconds: 500),
  });

  final bool forwardsMouseMoves;
  final Duration pollEvery;
  final Duration hoverTimeout;
  final Offset? Function() poll;
  final void Function(Offset) onCursor;
  Timer? _timer;
  int _quietTicks = 0;

  void start() {
    if (_timer != null) return;
    final quietLimit = (hoverTimeout.inMicroseconds / pollEvery.inMicroseconds).ceil();
    _timer = Timer.periodic(pollEvery, (_) {
      if (forwardsMouseMoves && ++_quietTicks < quietLimit) return;
      final cursor = poll();
      if (cursor != null) onCursor(cursor);
    });
  }

  void reportHover(Offset local) {
    _quietTicks = 0;
    onCursor(local);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => stop();
}
