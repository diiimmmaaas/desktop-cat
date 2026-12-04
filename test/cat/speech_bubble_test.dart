import 'package:desktop_cat/cat/speech_bubble.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const area = Size(400, 300);
  const bubble = Size(120, 40);

  test('bubble sits centered above the anchor', () {
    final at = placeBubble(anchor: const Rect.fromLTWH(150, 200, 100, 100), bubble: bubble, area: area);
    expect(at, const Offset(140, 152));
  });

  test('bubble is clamped at the left edge', () {
    final at = placeBubble(anchor: const Rect.fromLTWH(-20, 200, 60, 100), bubble: bubble, area: area);
    expect(at.dx, 8);
  });

  test('bubble is clamped at the right edge', () {
    final at = placeBubble(anchor: const Rect.fromLTWH(370, 200, 60, 100), bubble: bubble, area: area);
    expect(at.dx + bubble.width, 392);
  });

  test('bubble never goes above the screen', () {
    final at = placeBubble(anchor: const Rect.fromLTWH(150, 10, 100, 100), bubble: bubble, area: area);
    expect(at.dy, 8);
  });

  testWidgets('bubble shows its text', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SpeechBubble(text: 'мяу')),
      ),
    );
    expect(find.text('мяу'), findsOneWidget);
  });
}
