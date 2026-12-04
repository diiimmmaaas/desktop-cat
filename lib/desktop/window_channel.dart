import 'package:flutter/services.dart';

import 'desktop_window.dart';

const _channel = MethodChannel('desktop_cat/windows');

Future<List<DesktopWindow>> fetchDesktopWindows(Rect overlay) async =>
    parseWindows(await _channel.invokeMethod<Object?>('list'), overlay);

List<DesktopWindow> parseWindows(Object? raw, Rect overlay) {
  if (raw is! List) return const [];
  final windows = <DesktopWindow>[];
  for (final entry in raw) {
    final window = _parse(entry, overlay);
    if (window != null) windows.add(window);
  }
  return windows;
}

DesktopWindow? _parse(Object? entry, Rect overlay) {
  if (entry is! Map) return null;
  final id = entry['id'];
  final left = entry['left'];
  final top = entry['top'];
  final width = entry['width'];
  final height = entry['height'];
  if (id is! num || left is! num || top is! num || width is! num || height is! num) return null;
  final global = Rect.fromLTWH(left.toDouble(), top.toDouble(), width.toDouble(), height.toDouble());
  if (_sameRect(global, overlay)) return null;
  return DesktopWindow(id.toInt(), global.shift(-overlay.topLeft));
}

bool _sameRect(Rect a, Rect b) =>
    (a.left - b.left).abs() <= 1 &&
    (a.top - b.top).abs() <= 1 &&
    (a.right - b.right).abs() <= 1 &&
    (a.bottom - b.bottom).abs() <= 1;
