import 'package:desktop_cat/desktop/desktop_window.dart';
import 'package:desktop_cat/desktop/window_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const overlay = Rect.fromLTWH(0, 25, 1600, 975);

  test('shifts rects by the overlay origin', () {
    final result = parseWindows([
      {'id': 1, 'left': 100, 'top': 125.0, 'width': 400, 'height': 300},
      {'id': 2, 'left': 10, 'top': 30, 'width': 50, 'height': 60},
    ], overlay);
    expect(result, [
      DesktopWindow(1, const Rect.fromLTWH(100, 100, 400, 300)),
      DesktopWindow(2, const Rect.fromLTWH(10, 5, 50, 60)),
    ]);
  });

  test('drops malformed entries', () {
    final result = parseWindows([
      {'id': 1, 'left': 0, 'top': 0, 'height': 5},
      'junk',
      {'id': 3, 'left': 0, 'top': 0, 'width': 5, 'height': 5},
    ], overlay);
    expect(result.map((w) => w.id), [3]);
  });

  test('drops the overlay itself within a pixel', () {
    final result = parseWindows([
      {'id': 1, 'left': 0.5, 'top': 25.5, 'width': 1600, 'height': 975},
      {'id': 2, 'left': 0, 'top': 25, 'width': 1600, 'height': 977},
    ], overlay);
    expect(result.map((w) => w.id), [2]);
  });

  test('null or non-list gives empty', () {
    expect(parseWindows(null, overlay), isEmpty);
    expect(parseWindows('x', overlay), isEmpty);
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
    expect(await fetchDesktopWindows(overlay), [DesktopWindow(7, const Rect.fromLTWH(5, 5, 20, 20))]);
  });

  test('missing plugin propagates', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('desktop_cat/windows'),
      null,
    );
    expect(fetchDesktopWindows(overlay), throwsA(isA<MissingPluginException>()));
  });
}
