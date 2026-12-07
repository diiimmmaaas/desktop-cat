import 'package:desktop_cat/desktop/desktop_window.dart';
import 'package:desktop_cat/desktop/window_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rects pass through unchanged', () {
    final result = parseWindows([
      {'id': 1, 'left': 100, 'top': 125.5, 'width': 400, 'height': 300},
      {'id': 2, 'left': -10, 'top': 30, 'width': 50, 'height': 60},
    ]);
    expect(result, [
      DesktopWindow(1, const Rect.fromLTWH(100, 125.5, 400, 300)),
      DesktopWindow(2, const Rect.fromLTWH(-10, 30, 50, 60)),
    ]);
  });

  test('drops malformed entries', () {
    final result = parseWindows([
      {'id': 1, 'left': 0, 'top': 0, 'height': 5},
      'junk',
      {'id': 3, 'left': 0, 'top': 0, 'width': 5, 'height': 5},
    ]);
    expect(result.map((w) => w.id), [3]);
  });

  test('null or non-list gives empty', () {
    expect(parseWindows(null), isEmpty);
    expect(parseWindows('x'), isEmpty);
  });

  test('fetch calls the channel', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('desktop_cat/windows'),
      (call) async => call.method == 'list'
          ? [
              {'id': 7, 'left': 5, 'top': 30, 'width': 20, 'height': 20},
            ]
          : null,
    );
    expect(await fetchDesktopWindows(), [DesktopWindow(7, const Rect.fromLTWH(5, 30, 20, 20))]);
  });

  test('missing plugin propagates', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('desktop_cat/windows'),
      null,
    );
    expect(fetchDesktopWindows(), throwsA(isA<MissingPluginException>()));
  });
}
