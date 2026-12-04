import 'dart:io';
import 'dart:ui';

import 'package:nativeapi/nativeapi.dart' as native;
import 'package:window_manager/window_manager.dart';

class OverlayWindow {
  OverlayWindow._(this._window);

  final Window _window;
  bool? _interactive;

  static OverlayWindow? attach() {
    final window = WindowManager.instance.getCurrent();
    if (window == null) return null;
    window
      ..setFrameless(true)
      ..hasShadow = false
      ..backgroundColor = const Color(0x00000000).toNative()
      ..isAlwaysOnTop = true
      ..isVisibleInTaskbar = false
      ..isVisibleOnAllWorkspaces = true
      ..isResizable = false
      ..isMovable = false;
    if (Platform.isWindows) window.isNonActivating = true;
    final display = native.DisplayManager.instance.getPrimary();
    if (display != null) window.bounds = display.workArea;
    return OverlayWindow._(window)..setInteractive(false);
  }

  bool get forwardsMouseMoves => _window.isMouseMoveForwardingEnabled;

  Rect get bounds => _window.bounds.toRect();

  Offset? cursorInWindow() {
    final cursor = native.DisplayManager.instance.getCursorPosition().toOffset();
    return cursor - _window.bounds.toRect().topLeft;
  }

  void setVisible(bool visible) {
    if (visible) {
      _window.showInactive();
      _interactive = null;
      setInteractive(false);
    } else {
      _window.hide();
    }
  }

  void setInteractive(bool value) {
    if (value == _interactive) return;
    _interactive = value;
    _window.setIgnoreMouseEvents(!value, true);
  }
}
