import 'dart:ui';

import 'cat_art.dart';

export 'cat_art.dart';

const catScale = 3.0;
const catFrame = Size(80, 64);
const catFloorRow = 48.0;
const catHitBoxLeft = Rect.fromLTRB(20, 16, 58, 48);
const catArtBox = Rect.fromLTRB(catArtLeft, catArtTop, catArtRight, catArtBottom);

const catHalfBody = 57.0;
const catGrabLift = (catFloorRow - 32) * catScale;

double get catHalfWidth => catFrame.width * catScale / 2;

Rect catFrameRect({required double x, required double height, required Size area, double pixelRatio = 1}) {
  double snap(double v) => (v * pixelRatio).roundToDouble() / pixelRatio;
  final top = area.height - catFloorRow * catScale - height;
  return Rect.fromLTWH(snap(x - catHalfWidth), snap(top), catFrame.width * catScale, catFrame.height * catScale);
}

Rect catHitRect({required double x, required double height, required double facing, required Size area}) {
  final frame = catFrameRect(x: x, height: height, area: area);
  final left = facing > 0 ? catFrame.width - catHitBoxLeft.right : catHitBoxLeft.left;
  return Rect.fromLTWH(
    frame.left + left * catScale,
    frame.top + catHitBoxLeft.top * catScale,
    catHitBoxLeft.width * catScale,
    catHitBoxLeft.height * catScale,
  );
}
