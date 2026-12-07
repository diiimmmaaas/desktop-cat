import 'package:flutter/services.dart';

import 'desktop_window.dart';

const _channel = MethodChannel('desktop_cat/windows');

Future<List<DesktopWindow>> fetchDesktopWindows() async =>
    parseWindows(await _channel.invokeMethod<Object?>('list'));

List<DesktopWindow> parseWindows(Object? raw) {
  if (raw is! List) return const [];
  final windows = <DesktopWindow>[];
  for (final entry in raw) {
    final window = _parse(entry);
    if (window != null) windows.add(window);
  }
  return windows;
}

DesktopWindow? _parse(Object? entry) {
  if (entry is! Map) return null;
  final id = entry['id'];
  final left = entry['left'];
  final top = entry['top'];
  final width = entry['width'];
  final height = entry['height'];
  if (id is! num || left is! num || top is! num || width is! num || height is! num) return null;
  return DesktopWindow(id.toInt(), Rect.fromLTWH(left.toDouble(), top.toDouble(), width.toDouble(), height.toDouble()));
}
