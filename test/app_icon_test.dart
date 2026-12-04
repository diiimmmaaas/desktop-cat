import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  const macSizes = [16, 32, 64, 128, 256, 512, 1024];
  const winSizes = [16, 24, 32, 48, 64, 256];

  for (final size in macSizes) {
    test('mac app icon $size is a rounded plate with the cat', () {
      final icon = img.decodePng(
        File('macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$size.png').readAsBytesSync(),
      )!;
      expect(icon.width, size);
      expect(icon.height, size);
      expect(icon.getPixel(0, 0).a, 0);
      expect(icon.getPixel(size ~/ 2, size ~/ 2).a, 255);
      final plate = icon.getPixel(size ~/ 2, (size * 0.15).round());
      expect([plate.r, plate.g, plate.b, plate.a], [0x4F, 0x7C, 0xAC, 255]);
      final colors = <int>{};
      for (final p in icon) {
        if (p.a == 255) colors.add((p.r.toInt() << 16) | (p.g.toInt() << 8) | p.b.toInt());
      }
      expect(colors.length, greaterThan(3));
    });
  }

  test('windows app icon holds every size', () {
    final decoder = img.IcoDecoder()..startDecode(File('windows/runner/resources/app_icon.ico').readAsBytesSync());
    final sizes = [for (var i = 0; i < decoder.numFrames(); i++) decoder.decodeFrame(i)!.width]..sort();
    expect(sizes, winSizes);
  });

  test('app is called Desktop Cat', () {
    expect(File('macos/Runner/Configs/AppInfo.xcconfig').readAsStringSync(), contains('PRODUCT_NAME = Desktop Cat'));
    final rc = File('windows/runner/Runner.rc').readAsStringSync();
    expect(rc, contains('VALUE "FileDescription", "Desktop Cat"'));
    expect(rc, contains('VALUE "ProductName", "Desktop Cat"'));
  });
}
