import 'package:desktop_cat/cat/cat_painter.dart';
import 'package:desktop_cat/cat/cat_stage.dart';
import 'package:desktop_cat/desktop/window_watcher.dart';
import 'package:desktop_cat/input/cursor_tracker.dart';
import 'package:desktop_cat/sprites/sprite_library.dart';
import 'package:desktop_cat/theme/cat_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/scripted_random.dart';

void main() {
  late SpriteLibrary sprites;
  late int fetches;
  late List<bool> interactive;
  late ValueNotifier<bool> hidden;
  late ValueNotifier<CatTheme> theme;

  Future<void> pumpStage(WidgetTester tester) async {
    sprites = (await tester.runAsync(() => SpriteLibrary.load(rootBundle)))!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CatStage(
          sprites: sprites,
          hidden: hidden,
          theme: theme,
          random: ScriptedRandom(),
          onInteractiveChanged: interactive.add,
          createCursorTracker: (onCursor) =>
              CursorTracker(forwardsMouseMoves: true, poll: () => null, onCursor: onCursor),
          createWindowWatcher: (onWindows) => WindowWatcher(
            fetch: () async {
              fetches++;
              return const [];
            },
            onWindows: onWindows,
          ),
        ),
      ),
    );
  }

  Finder catPaint() => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CatPainter);

  CatPainter painter(WidgetTester tester) => tester.widget<CustomPaint>(catPaint()).painter! as CatPainter;

  setUp(() {
    fetches = 0;
    interactive = [];
    hidden = ValueNotifier(false);
    theme = ValueNotifier(CatTheme.normal);
  });

  testWidgets('hidden stage stops polling windows and draws nothing', (tester) async {
    await pumpStage(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(catPaint(), findsOneWidget);
    final before = fetches;
    hidden.value = true;
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(fetches, before);
    expect(catPaint(), findsNothing);
    expect(interactive.last, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('showing again resumes polling', (tester) async {
    await pumpStage(tester);
    hidden.value = true;
    await tester.pump(const Duration(seconds: 2));
    final before = fetches;
    hidden.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(fetches, greaterThan(before));
    expect(catPaint(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('secondary tap on the cat does nothing', (tester) async {
    await pumpStage(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final rect = tester.getRect(catPaint());
    await tester.tapAt(rect.center, buttons: kSecondaryButton);
    await tester.pump(const Duration(milliseconds: 100));
    expect(catPaint(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('switching the theme keeps her pose and repaints her at once', (tester) async {
    await pumpStage(tester);
    await tester.pump(const Duration(seconds: 1));
    final before = painter(tester);
    await tester.runAsync(() => sprites.useTheme(rootBundle, CatTheme.newYear));
    theme.value = CatTheme.newYear;
    await tester.pump();
    final after = painter(tester);
    expect(after.anim, before.anim);
    expect(after.frame, before.frame);
    expect(after.theme, CatTheme.newYear);
    expect(after.shouldRepaint(before), isTrue);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(catPaint(), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
