import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'screen_store.dart';
import 'screens.dart';

class ScreenHop {
  const ScreenHop({required this.cursor, required this.area});

  final Offset cursor;
  final Size area;
}

class ScreenKeeper extends ChangeNotifier {
  ScreenKeeper({required this.screens, required this.cursor, required this.moveOverlay, required this.store});

  final List<Screen> Function() screens;
  final Offset Function() cursor;
  final void Function(Rect workArea) moveOverlay;
  final ScreenStore store;

  late Screen _current;

  Screen get current => _current;

  Future<void> start() async {
    SavedScreen? saved;
    try {
      saved = await store.load();
    } on Object {
      saved = null;
    }
    _current = pickHome(screens(), saved);
    moveOverlay(_current.workArea);
  }

  ScreenHop? release() {
    final target = screenAt(screens(), cursor());
    if (target == null || target.bounds == _current.bounds) return null;
    final point = cursor();
    _current = target;
    moveOverlay(target.workArea);
    unawaited(store.save(SavedScreen(name: target.name, bounds: target.bounds)).catchError((_) {}));
    final area = target.workArea.size;
    final local = point - target.workArea.topLeft;
    return ScreenHop(cursor: Offset(local.dx.clamp(0, area.width), local.dy.clamp(0, area.height)), area: area);
  }

  void displaysChanged() {
    final all = screens();
    if (all.isEmpty) return;
    final mine = _findCurrent(all);
    if (mine == null) {
      _current = pickHome(all, null);
      moveOverlay(_current.workArea);
      notifyListeners();
      return;
    }
    if (mine.workArea != _current.workArea || mine.bounds != _current.bounds || mine.scale != _current.scale) {
      _current = mine;
      moveOverlay(mine.workArea);
      notifyListeners();
    }
  }

  Screen? _findCurrent(List<Screen> screens) {
    for (final match in [
      (Screen s) => s.name == _current.name && s.bounds == _current.bounds,
      (Screen s) => s.name == _current.name,
      (Screen s) => s.bounds == _current.bounds,
    ]) {
      for (final screen in screens) {
        if (match(screen)) return screen;
      }
    }
    return null;
  }
}
