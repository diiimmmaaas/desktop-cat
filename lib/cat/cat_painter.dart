import 'package:flutter/widgets.dart';

import '../sprites/sprite_library.dart';
import '../theme/cat_theme.dart';
import 'cat.dart';
import 'cat_anim.dart';
import 'cat_geometry.dart';

class CatPainter extends CustomPainter {
  CatPainter({required this.sprites, required Cat cat})
    : anim = cat.anim,
      frame = cat.anim.frameAt(cat.animTime),
      fadingFrom = cat.fadingFrom,
      fadingFromFrame = cat.fadingFromFrame,
      fadeOpacity = cat.fadingFrom == null ? 0 : (1 - cat.fadeTime / Cat.fadeDuration).clamp(0.0, 1.0),
      mirrored = cat.facing > 0,
      hearts = cat.heartsFor / Cat.petDuration,
      dozePhase = cat.isDozing ? (cat.animTime / _zCycle) % 1 : null,
      theme = cat.theme;

  final SpriteLibrary sprites;
  final CatAnim anim;
  final int frame;
  final CatAnim? fadingFrom;
  final int fadingFromFrame;
  final double fadeOpacity;
  final bool mirrored;
  final double hearts;
  final double? dozePhase;
  final CatTheme theme;

  static const _heart = Color(0xFFE9567B);
  static const _zInk = Color(0xFF5B6B8C);
  static const _zCycle = 3.0;
  static const headX = 30.0;
  static const headTopY = 25.0;
  static const filter = FilterQuality.medium;

  static Offset heartsOrigin(Size size, {required bool mirrored}) {
    final scale = size.width / catFrame.width;
    return Offset((mirrored ? catFrame.width - headX : headX) * scale, (headTopY - 6) * scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final from = fadingFrom;
    if (from != null) _drawFrame(canvas, size, from, fadingFromFrame, fadeOpacity);
    _drawFrame(canvas, size, anim, frame, 1);
    if (hearts > 0) _hearts(canvas, size);
    final doze = dozePhase;
    if (doze != null) _snore(canvas, size, doze);
  }

  void _snore(Canvas canvas, Size size, double phase) {
    final scale = size.width / 80;
    final x = (mirrored ? 80 - headX : headX) * scale;
    final away = mirrored ? -1.0 : 1.0;
    for (var i = 0; i < 3; i++) {
      final t = (phase + i / 3) % 1;
      final painter = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontSize: 12 + t * 10,
            fontWeight: FontWeight.w700,
            color: _zInk.withValues(alpha: 1 - t),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(x + away * (8 + t * 24) - painter.width / 2, headTopY * scale - 8 - t * 40));
    }
  }

  void _drawFrame(Canvas canvas, Size size, CatAnim anim, int index, double opacity) {
    final sheet = sprites.cat(anim);
    final paint = Paint()
      ..filterQuality = filter
      ..color = Color.fromRGBO(255, 255, 255, opacity);
    canvas.save();
    if (mirrored) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final scale = size.width / catFrame.width;
    final art = Rect.fromLTRB(
      catArtBox.left * scale,
      catArtBox.top * scale,
      catArtBox.right * scale,
      catArtBox.bottom * scale,
    );
    canvas.drawImageRect(sheet.image, sheet.frameRect(index), art, paint);
    canvas.restore();
  }

  void _hearts(Canvas canvas, Size size) {
    final progress = 1 - hearts;
    final origin = heartsOrigin(size, mirrored: mirrored);
    for (var i = 0; i < 3; i++) {
      final t = (progress * 1.5 + i / 3) % 1;
      final painter = TextPainter(
        text: TextSpan(
          text: '♥',
          style: TextStyle(fontSize: 18, color: _heart.withValues(alpha: 1 - t)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(origin.dx + (i - 1) * 18 - painter.width / 2, origin.dy - t * 40));
    }
  }

  @override
  bool shouldRepaint(CatPainter old) =>
      old.anim != anim ||
      old.frame != frame ||
      old.fadingFrom != fadingFrom ||
      old.fadingFromFrame != fadingFromFrame ||
      old.fadeOpacity != fadeOpacity ||
      old.mirrored != mirrored ||
      old.hearts != hearts ||
      old.dozePhase != dozePhase ||
      old.theme != theme;
}
