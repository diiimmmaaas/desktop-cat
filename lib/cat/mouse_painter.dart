import 'package:flutter/widgets.dart';

import '../sprites/sprite_sheet.dart';
import 'toy_mouse.dart';

class MousePainter extends CustomPainter {
  MousePainter({required this.sheet, required ToyMouse mouse})
    : frame = mouse.pinned ? 0 : mouse.frameIndex,
      mirrored = mouse.direction > 0;

  static const filter = FilterQuality.medium;

  final SpriteSheet sheet;
  final int frame;
  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (mirrored) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawImageRect(
      sheet.image,
      sheet.frameRect(frame),
      Offset.zero & size,
      Paint()..filterQuality = filter,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(MousePainter old) => old.frame != frame || old.mirrored != mirrored;
}
