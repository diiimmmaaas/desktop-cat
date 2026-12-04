import 'dart:ui';

import '../desktop/desktop_window.dart';
import 'ledges.dart';

class CatWorld {
  const CatWorld({
    required this.area,
    required this.now,
    required this.uptime,
    this.cursor,
    this.userIdleSeconds = 0,
    this.windows = const [],
    this.ledges = const [],
  });

  final Size area;
  final DateTime now;
  final Duration uptime;
  final Offset? cursor;
  final double userIdleSeconds;
  final List<DesktopWindow> windows;
  final List<Ledge> ledges;
}
