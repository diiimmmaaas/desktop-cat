import 'package:desktop_cat/cat/christmas_tree.dart';
import 'package:desktop_cat/cat/tree_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the tree repaints only when it fades or the bauble swings', (tester) async {
    final image = (await tester.runAsync(() => createTestImage(width: 4, height: 4)))!;
    final model = ChristmasTree(x: 300)..update(1);
    TreePainter painter() => TreePainter(tree: image, bauble: image, model: model);
    final first = painter();
    expect(painter().shouldRepaint(first), isFalse);
    model.bauble.push(1);
    model.update(0.1);
    final swung = painter();
    expect(swung.shouldRepaint(first), isTrue);
    model.leaveNow();
    model.bauble
      ..angle = swung.angle
      ..speed = 0;
    model.update(0);
    expect(painter().shouldRepaint(swung), isFalse);
    model.update(0.1);
    expect(painter().shouldRepaint(swung), isTrue);
  });
}
