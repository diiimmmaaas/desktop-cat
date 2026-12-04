import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sheets = {
    'idle.png': 2304,
    'walk.png': 3456,
    'run.png': 2304,
    'running_jump.png': 864,
    'attack.png': 2304,
    'hurt.png': 1152,
    'jump.png': 864,
    'sleep.png': 576,
  };
  final sprites = {
    for (final folder in ['cat', 'cat_new_year'])
      for (final MapEntry(key: file, value: width) in sheets.entries) 'assets/sprites/$folder/$file': (width, 246),
    'assets/sprites/mouse.png': (192, 72),
  };
  final sizes = {
    ...sprites,
    'assets/sprites/tree.png': (240, 336),
    'assets/sprites/bauble.png': (28, 28),
    'assets/tray/tray_mac.png': (36, 36),
    'assets/tray/tray_win.png': (32, 32),
  };

  for (final MapEntry(key: path, value: (width, height)) in sizes.entries) {
    testWidgets('$path is ${width}x$height', (tester) async {
      final image = await tester.runAsync(() async {
        final data = await rootBundle.load(path);
        return decodeImageFromList(data.buffer.asUint8List());
      });
      expect(image!.width, width);
      expect(image.height, height);
    });
  }

  test('both decoded sets with their mipmaps fit in 40 MB while the theme switches', () {
    var bytes = 0;
    for (final path in sprites.keys) {
      final image = img.decodePng(File(path).readAsBytesSync())!;
      bytes += image.width * image.height * 4 * 4 ~/ 3;
    }
    expect(bytes, lessThanOrEqualTo(40 * 1024 * 1024));
  });

  test('the sprite pack licence is gone', () {
    expect(File('assets/sprites/cat/License.txt').existsSync(), isFalse);
  });

  test('mac tray icon is a template', () {
    final icon = img.decodePng(File('assets/tray/tray_mac.png').readAsBytesSync())!;
    var opaque = 0;
    for (final p in icon) {
      if (p.a == 0) continue;
      opaque++;
      expect([p.r, p.g, p.b], [0, 0, 0]);
    }
    expect(opaque, greaterThan(100));
  });
}
