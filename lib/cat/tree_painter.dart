import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'christmas_tree.dart';

class TreePainter extends CustomPainter {
  TreePainter({required this.tree, required this.bauble, required ChristmasTree model})
    : opacity = model.opacity,
      angle = model.bauble.angle;

  static const filter = FilterQuality.medium;
  static const _thread = Color(0xFF3C2D1E);

  final ui.Image tree;
  final ui.Image bauble;
  final double opacity;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..filterQuality = filter
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    final source = Offset.zero & Size(tree.width.toDouble(), tree.height.toDouble());
    canvas.drawImageRect(tree, source, Offset.zero & size, paint);
    final hook = Offset(size.width / 2, size.height) + ChristmasTree.hook;
    canvas.save();
    canvas.translate(hook.dx, hook.dy);
    canvas.rotate(-angle);
    canvas.drawLine(
      Offset.zero,
      const Offset(0, Bauble.thread),
      Paint()
        ..color = _thread.withValues(alpha: opacity)
        ..strokeWidth = 1,
    );
    canvas.drawImageRect(
      bauble,
      Offset.zero & Size(bauble.width.toDouble(), bauble.height.toDouble()),
      Rect.fromCenter(
        center: const Offset(0, Bauble.thread + Bauble.diameter / 2),
        width: Bauble.diameter,
        height: Bauble.diameter,
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(TreePainter old) =>
      old.opacity != opacity || old.angle != angle || old.tree != tree || old.bauble != bauble;
}
