import 'package:desktop_cat/input/click_capture.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cat = Rect.fromLTWH(10, 10, 20, 20);

  test('captures when cursor inside a hit rect', () {
    expect(shouldCaptureClicks(cursor: const Offset(15, 15), hitRects: [cat], dragging: false), isTrue);
  });

  test('passes through when cursor outside all rects', () {
    expect(shouldCaptureClicks(cursor: const Offset(5, 5), hitRects: [cat], dragging: false), isFalse);
  });

  test('captures while dragging even off the cat', () {
    expect(shouldCaptureClicks(cursor: const Offset(500, 500), hitRects: const [], dragging: true), isTrue);
  });

  test('passes through again after drag ends off the cat', () {
    expect(shouldCaptureClicks(cursor: const Offset(500, 500), hitRects: [cat], dragging: false), isFalse);
  });

  test('unknown cursor passes through', () {
    expect(shouldCaptureClicks(cursor: null, hitRects: [cat], dragging: false), isFalse);
  });
}
