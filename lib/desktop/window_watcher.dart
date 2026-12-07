import 'dart:async';

import 'desktop_window.dart';
import 'window_rate.dart';

class WindowWatcher {
  WindowWatcher({required this.fetch, required this.onWindows});

  final Future<List<DesktopWindow>> Function() fetch;
  final void Function(List<DesktopWindow>) onWindows;
  Timer? _timer;
  WindowRate _rate = WindowRate.idle;
  int? _fetchingRun;
  bool _reportedFailure = false;
  bool _disposed = false;
  int _run = 0;

  WindowRate get rate => _rate;

  set rate(WindowRate value) {
    if (value == _rate) return;
    _rate = value;
    if (_timer != null) _schedule();
  }

  void start() {
    if (_timer != null || _disposed) return;
    _schedule();
    _poll();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(_rate.period, (_) => _poll());
  }

  Future<void> _poll() async {
    final run = _run;
    if (_fetchingRun == run) return;
    _fetchingRun = run;
    List<DesktopWindow>? windows;
    try {
      windows = await fetch();
    } catch (_) {
      windows = null;
    } finally {
      if (_fetchingRun == run) _fetchingRun = null;
    }
    if (_disposed || run != _run) return;
    if (windows != null) {
      _reportedFailure = false;
      onWindows(windows);
    } else if (!_reportedFailure) {
      _reportedFailure = true;
      onWindows(const []);
    }
  }

  void refresh() {
    _run++;
    if (_timer != null) _poll();
  }

  void stop() {
    _run++;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}
