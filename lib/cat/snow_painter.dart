import 'package:flutter/widgets.dart';

import 'snowfall.dart';

class SnowPainter extends CustomPainter {
  SnowPainter(this.snow, {required Listenable repaint}) : super(repaint: repaint);

  static const _flake = Color(0xFFFFFFFF);
  static const _shadow = Color(0x59586070);

  final Snowfall snow;

  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = _flake;
    final shadow = Paint()..color = _shadow;
    for (final flake in snow.flakes) {
      final centre = Offset(flake.dx, flake.y);
      canvas.drawCircle(centre + const Offset(0.5, 0.8), flake.size / 2, shadow);
      canvas.drawCircle(centre, flake.size / 2, white);
    }
  }

  @override
  bool shouldRepaint(SnowPainter old) => !identical(old.snow, snow);
}
