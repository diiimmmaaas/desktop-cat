import 'dart:ui' as ui;

class SpriteSheet {
  SpriteSheet(this.image, this.frameCount);

  final ui.Image image;
  final int frameCount;

  double get frameWidth => image.width / frameCount;

  double get frameHeight => image.height.toDouble();

  ui.Rect frameRect(int index) => ui.Rect.fromLTWH(index * frameWidth, 0, frameWidth, frameHeight);
}
