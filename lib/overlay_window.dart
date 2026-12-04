import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:nativeapi/nativeapi.dart' as native;
import 'package:window_manager/window_manager.dart';

class OverlayWindow {
  OverlayWindow._(this._window);

  final Window _window;
  bool? _interactive;

  static Future<OverlayWindow?> attach() async {
    final window = Platform.isWindows ? await _windowsOverlay() : WindowManager.instance.getCurrent();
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
    if (Platform.isWindows) window.blur();
    return OverlayWindow._(window)..setInteractive(false);
  }

  static Future<Window?> _windowsOverlay() async {
    final handle = await const MethodChannel('desktop_cat/windows').invokeMethod<int>('overlay');
    if (handle == null || handle == 0) return null;
    return Window.createWithNativeWindow(ffi.Pointer<ffi.Void>.fromAddress(handle));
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
