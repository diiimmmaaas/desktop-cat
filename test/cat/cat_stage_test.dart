import 'package:desktop_cat/cat/activities.dart';
import 'package:desktop_cat/cat/cat.dart';
import 'package:desktop_cat/cat/cat_painter.dart';
import 'package:desktop_cat/cat/christmas_tree.dart';
import 'package:desktop_cat/cat/snow_painter.dart';
import 'package:desktop_cat/cat/snowfall.dart';
import 'package:desktop_cat/cat/toy_mouse.dart';
import 'package:desktop_cat/cat/tree_painter.dart';
import 'package:desktop_cat/cat/cat_world.dart';

import 'dart:math';

import 'package:desktop_cat/cat/cat_geometry.dart';
import 'package:desktop_cat/cat/cat_stage.dart';
import 'package:desktop_cat/desktop/screen_keeper.dart';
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

  Future<void> pumpStage(
    WidgetTester tester, {
    Cat? cat,
    ScreenHop? Function()? onRelease,
    Listenable? relocated,
  }) async {
    sprites = (await tester.runAsync(() => SpriteLibrary.load(rootBundle, theme: theme.value)))!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CatStage(
          sprites: sprites,
          hidden: hidden,
          theme: theme,
          random: ScriptedRandom(),
          cat: cat,
          onRelease: onRelease,
          relocated: relocated,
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

  testWidgets('a theme change while hidden keeps the stage paused and showing resumes it', (tester) async {
    final cat = Cat(random: ScriptedRandom());
    await pumpStage(tester, cat: cat);
    await tester.pump(const Duration(seconds: 1));
    hidden.value = true;
    await tester.pump();
    theme.value = CatTheme.newYear;
    await tester.pump();
    final animTime = cat.animTime;
    final before = fetches;
    await tester.pump(const Duration(seconds: 3));
    expect(cat.animTime, animTime);
    expect(fetches, before);
    cat.tree = ChristmasTree(x: 400);
    hidden.value = false;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(fetches, greaterThan(before));
    expect(cat.tree, isNull);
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

  Finder treePaint() => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is TreePainter);

  testWidgets('the tree is drawn under the cat and lets clicks through', (tester) async {
    theme.value = CatTheme.newYear;
    final cat = Cat(random: ScriptedRandom(), x: 150);
    await pumpStage(tester, cat: cat);
    cat.tree = ChristmasTree(x: 600)..update(1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(treePaint(), findsOneWidget);
    final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).toList();
    final treeIndex = paints.indexWhere((p) => p.painter is TreePainter);
    final catIndex = paints.indexWhere((p) => p.painter is CatPainter);
    expect(treeIndex, lessThan(catIndex));
    expect(find.ancestor(of: treePaint(), matching: find.byType(IgnorePointer)), findsWidgets);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(10, 10));
    await mouse.moveTo(tester.getRect(treePaint()).center);
    await tester.pump(const Duration(milliseconds: 100));
    expect(interactive, isNot(contains(true)));
    await mouse.moveTo(tester.getRect(catPaint()).center);
    await tester.pump(const Duration(milliseconds: 100));
    expect(interactive.last, isTrue);
    await mouse.removePointer();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no tree is drawn without one', (tester) async {
    theme.value = CatTheme.newYear;
    await pumpStage(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(treePaint(), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  Finder snowPaint() => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is SnowPainter);

  Future<int> ticksIn(WidgetTester tester, CountingCat cat, Duration span) async {
    final before = cat.ticks;
    await tester.pump(span);
    return cat.ticks - before;
  }

  testWidgets('without the New Year theme no snow falls and rest stays at 8 frames a second', (tester) async {
    final cat = CountingCat()..snowIn = 0;
    await pumpStage(tester, cat: cat);
    await tester.pump(const Duration(seconds: 1));
    expect(cat.snow, isNull);
    expect(snowPaint(), findsNothing);
    expect(await ticksIn(tester, cat, const Duration(seconds: 1)), inInclusiveRange(7, 9));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('snow falls in its own layer at 20 frames a second, then rest goes back to 8', (tester) async {
    theme.value = CatTheme.newYear;
    final cat = CountingCat();
    await pumpStage(tester, cat: cat);
    await tester.pump(const Duration(seconds: 1));
    expect(await ticksIn(tester, cat, const Duration(seconds: 1)), inInclusiveRange(7, 9));
    cat.snowIn = 0;
    await tester.pump(const Duration(milliseconds: 200));
    expect(cat.snow, isNotNull);
    expect(cat.snowing, isTrue);
    expect(snowPaint(), findsOneWidget);
    expect(find.ancestor(of: snowPaint(), matching: find.byType(RepaintBoundary)), findsWidgets);
    expect(find.ancestor(of: snowPaint(), matching: find.byType(IgnorePointer)), findsWidgets);
    final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).toList();
    expect(
      paints.indexWhere((p) => p.painter is SnowPainter),
      lessThan(paints.indexWhere((p) => p.painter is CatPainter)),
    );
    expect(await ticksIn(tester, cat, const Duration(seconds: 1)), inInclusiveRange(19, 21));
    final first = painter(tester);
    await tester.pump(const Duration(milliseconds: 50));
    final second = painter(tester);
    if (second.frame == first.frame && second.anim == first.anim) expect(second.shouldRepaint(first), isFalse);
    cat.snow = Snowfall(random: Random(1), seconds: 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(cat.snow, isNull);
    expect(cat.snowIn, inInclusiveRange(480, 900));
    expect(await ticksIn(tester, cat, const Duration(seconds: 1)), inInclusiveRange(7, 9));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('turning the theme off clears the snow and the tree at once', (tester) async {
    theme.value = CatTheme.newYear;
    final cat = CountingCat();
    await pumpStage(tester, cat: cat);
    cat.snow = Snowfall(random: Random(1), seconds: 100);
    cat.tree = ChristmasTree(x: 600);
    cat.startActivity(PlayWithTree());
    await tester.pump(const Duration(milliseconds: 100));
    expect(treePaint(), findsOneWidget);
    theme.value = CatTheme.normal;
    await tester.pump();
    expect(cat.snow, isNull);
    expect(cat.tree, isNull);
    expect(treePaint(), findsNothing);
    expect(snowPaint(), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(cat.activity, isNot(isA<PlayWithTree>()));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hiding and showing her again starts clean, with no snow or tree', (tester) async {
    theme.value = CatTheme.newYear;
    final cat = CountingCat();
    await pumpStage(tester, cat: cat);
    cat.snow = Snowfall(random: Random(1), seconds: 100);
    cat.tree = ChristmasTree(x: 600);
    cat.height = 200;
    await tester.pump(const Duration(milliseconds: 100));
    hidden.value = true;
    await tester.pump(const Duration(seconds: 1));
    hidden.value = false;
    await tester.pump(const Duration(milliseconds: 100));
    expect(cat.snow, isNull);
    expect(cat.tree, isNull);
    expect(cat.height, 0);
    expect(snowPaint(), findsNothing);
    expect(treePaint(), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  group('a drag survives layers coming and going', () {
    Future<void> carryUp(WidgetTester tester, Cat cat, {void Function()? midway}) async {
      final start = tester.getRect(catPaint()).center;
      final gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 34));
        if (i == 2) midway?.call();
      }
      expect(cat.activity, isA<Held>());
      expect(cat.height, greaterThan(40));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 34));
      expect(cat.activity, isA<Fall>());
    }

    testWidgets('picking her up while she talks', (tester) async {
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat);
      cat.startActivity(Talk('Мяу', 5));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Мяу'), findsOneWidget);
      await carryUp(tester, cat);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('snow starting while she is carried', (tester) async {
      theme.value = CatTheme.newYear;
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat);
      await tester.pump(const Duration(milliseconds: 100));
      await carryUp(tester, cat, midway: () => cat.snow = Snowfall(random: Random(1), seconds: 100));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the toy mouse leaving while she is carried', (tester) async {
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat);
      cat.mouse = ToyMouse(x: 700, direction: 1, random: ScriptedRandom());
      await tester.pump(const Duration(milliseconds: 100));
      await carryUp(tester, cat, midway: () => cat.mouse = null);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('another screen', () {
    const hop = ScreenHop(cursor: Offset(1000, 300), area: Size(1600, 1000));

    Future<TestGesture> pickUp(WidgetTester tester) async {
      final gesture = await tester.startGesture(tester.getRect(catPaint()).center, kind: PointerDeviceKind.mouse);
      for (var i = 0; i < 3; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 34));
      }
      return gesture;
    }

    testWidgets('releasing over another screen hands her over', (tester) async {
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat, onRelease: () => hop);
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await pickUp(tester);
      final before = fetches;
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 34));
      expect(cat.activity, isA<Fall>());
      expect(cat.x, 1000);
      expect(tester.getRect(catPaint()), catFrameRect(x: cat.x, height: cat.height, area: hop.area));
      expect(fetches, greaterThan(before));
      await gesture.moveTo(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 34));
      expect(interactive.last, isFalse);
      await gesture.removePointer();
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a failing release drops her where she is and the drag ends', (tester) async {
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat, onRelease: () => throw StateError('release'));
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await pickUp(tester);
      final x = cat.x;
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 34));
      expect(cat.activity, isA<Fall>());
      expect(cat.x, x);
      await gesture.moveTo(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 34));
      expect(interactive.last, isFalse);
      await gesture.removePointer();
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the stage waits at most 500 ms for the new size', (tester) async {
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat, onRelease: () => hop);
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await pickUp(tester);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 400));
      expect(cat.x, 1000);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(cat.x, 800 - catHalfBody);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the stage goes on as soon as the new size arrives', (tester) async {
      final cat = CountingCat();
      await pumpStage(tester, cat: cat, onRelease: () => hop);
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await pickUp(tester);
      await gesture.up();
      expect(await ticksIn(tester, cat, const Duration(milliseconds: 100)), 0);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1601, 999);
      addTearDown(tester.view.reset);
      await tester.pump();
      expect(await ticksIn(tester, cat, const Duration(milliseconds: 100)), greaterThan(0));
      expect(cat.x, 1000);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('releasing over her own screen drops her as before', (tester) async {
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat, onRelease: () => null);
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await pickUp(tester);
      final x = cat.x;
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 34));
      expect(cat.activity, isA<Fall>());
      expect(cat.x, x);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('her screen going away mid-drag puts her on the floor and the drag still ends', (tester) async {
      final relocated = ChangeNotifier();
      addTearDown(relocated.dispose);
      final cat = Cat(random: ScriptedRandom());
      await pumpStage(tester, cat: cat, relocated: relocated);
      await tester.pump(const Duration(milliseconds: 100));
      final gesture = await pickUp(tester);
      expect(cat.activity, isA<Held>());
      final before = fetches;
      relocated.notifyListeners();
      await tester.pump(const Duration(milliseconds: 34));
      expect(cat.activity, isA<Rest>());
      expect(cat.height, 0);
      expect(fetches, greaterThan(before));
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 34));
      expect(cat.activity, isA<Rest>());
      expect(interactive.last, isTrue);
      await gesture.up();
      await gesture.moveTo(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 34));
      expect(interactive.last, isFalse);
      await gesture.removePointer();
      await tester.pumpWidget(const SizedBox());
    });
  });
}

class CountingCat extends Cat {
  CountingCat() : super(random: ScriptedRandom(), x: 150);

  int ticks = 0;

  @override
  void update(double dt, CatWorld world) {
    ticks++;
    super.update(dt, world);
  }
}
