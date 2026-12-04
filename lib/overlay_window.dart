import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:nativeapi/nativeapi.dart' as native;
import 'package:window_manager/window_manager.dart';

class OverlayWindow {
  OverlayWindow._(this._window);

  final Window _window;
  bool? _interactive;

  static final bool _tracing = Platform.isWindows && Platform.environment.containsKey('DESKTOP_CAT_TRACE');

  static Future<void> trace(String label) async {
    if (_tracing) await const MethodChannel('desktop_cat/windows').invokeMethod<void>('trace', label);
  }

  static Future<OverlayWindow?> attach() async {
    await trace('attach start');
    final window = Platform.isWindows ? await _windowsOverlay() : WindowManager.instance.getCurrent();
    await trace('got window ${window != null}');
    if (window == null) return null;
    window.setFrameless(true);
    await trace('frameless');
    window.hasShadow = false;
    await trace('no shadow');
    window.backgroundColor = const Color(0x00000000).toNative();
    await trace('background');
    window.isAlwaysOnTop = true;
    await trace('always on top');
    window.isVisibleInTaskbar = false;
    await trace('not in taskbar');
    window.isVisibleOnAllWorkspaces = true;
    await trace('all workspaces');
    window.isMovable = false;
    await trace('not movable');
    window.isResizable = false;
    await trace('not resizable');
    if (Platform.isWindows) window.isNonActivating = true;
    await trace('non activating');
    final display = native.DisplayManager.instance.getPrimary();
    if (display != null) window.bounds = display.workArea;
    await trace('bounds');
    final overlay = OverlayWindow._(window)..setInteractive(false);
    await trace('click-through');
    return overlay;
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
