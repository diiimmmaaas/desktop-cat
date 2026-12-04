import 'dart:ui' as ui;

import 'package:desktop_cat/sprites/sprite_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('frameRect slices one row into equal frames', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder);
    final image = await recorder.endRecording().toImage(240, 64);
    final sheet = SpriteSheet(image, 3);
    expect(sheet.frameRect(0), const ui.Rect.fromLTWH(0, 0, 80, 64));
    expect(sheet.frameRect(2), const ui.Rect.fromLTWH(160, 0, 80, 64));
  });
}
