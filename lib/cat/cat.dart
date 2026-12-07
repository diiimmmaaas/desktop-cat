import 'dart:math';
import 'dart:ui';

import 'activities.dart';
import 'cat_anim.dart';
import 'cat_geometry.dart';
import 'cat_world.dart';
import 'christmas_tree.dart';
import 'ledges.dart';
import 'phrases.dart';
import 'snowfall.dart';
import 'toy_mouse.dart';
import '../desktop/window_rate.dart';
import '../theme/cat_theme.dart';

class Cat {
  Cat({required this.random, this.x = 240}) {
    activity = Rest(2);
  }

  static const maxStep = 0.1;
  static const fadeDuration = 0.15;
  static const petDuration = 1.6;
  static const purrDuration = 2.0;
  static const purrChance = 0.3;
  static const talkSeconds = 4.5;
  static const nightDozeChance = 0.3;
  static const dayDozeChance = 0.05;
  static const awaySeconds = 300.0;
  static const climbChance = 0.25;
  static const hopChance = 0.2;
  static const hopRange = 400.0;
  static const _fastAnims = {
    CatAnim.walk,
    CatAnim.run,
    CatAnim.jump,
    CatAnim.attack,
    CatAnim.runningJump,
    CatAnim.hurt,
  };

  final Random random;

  CatAnim anim = CatAnim.idle;
  double animTime = 0;
  CatAnim? fadingFrom;
  int fadingFromFrame = 0;
  double fadeTime = 0;
  double x;
  double height = 0;
  double facing = -1;
  String? speech;
  double heartsFor = 0;
  double talkIn = 375;
  double huntIn = 120;
  ToyMouse? mouse;
  ChristmasTree? tree;
  double treeIn = 60;
  Duration? lastCareAt;
  int? ledgeId;
  double ledgeTimeLeft = 0;
  double ledgeMovedFor = 0;
  double ledgeStillFor = 0;
  Rect? _ledgeRect;
  Leap? pendingLeap;
  Stroll? _runUp;
  CatTheme theme = CatTheme.normal;
  Snowfall? snow;
  double snowIn = 120;
  late Activity activity;

  bool get onLedge => ledgeId != null;

  bool get snowing => snow != null;

  bool get reactsToWindows {
    final a = activity;
    return onLedge || a is Fall || a is Leap || a is Held;
  }

  bool get isDozing => activity is Doze;

  bool get needsFastFrames =>
      _fastAnims.contains(anim) ||
      fadingFrom != null ||
      heartsFor > 0 ||
      mouse != null ||
      ledgeMovedFor > 0 ||
      _treeMoving;

  bool get _treeMoving {
    final t = tree;
    return t != null && (t.fading || !t.bauble.still);
  }

  WindowRate get windowRate {
    if (ledgeMovedFor > 0) return WindowRate.moving;
    final a = activity;
    if (a is Held || a is Fall || a is Leap || pendingLeap != null) return WindowRate.active;
    if (!onLedge) return WindowRate.idle;
    return ledgeStillFor > 2 ? WindowRate.settled : WindowRate.active;
  }

  Rect hitRect(Size area) => catHitRect(x: x, height: height, facing: facing, area: area);

  void update(double dt, CatWorld world) {
    final step = min(dt, maxStep);
    animTime += step;
    if (fadingFrom != null) {
      fadeTime += step;
      if (fadeTime >= fadeDuration) fadingFrom = null;
    }
    heartsFor = max(0, heartsFor - step);
    ledgeMovedFor = max(0, ledgeMovedFor - step);
    if (onLedge) {
      ledgeTimeLeft -= step;
      ledgeStillFor += step;
    }
    _ride(world);
    if (activity is Rest) {
      talkIn -= step;
      huntIn -= step;
      treeIn -= step;
    }
    _snowfall(step, min(dt, 1.0), world.area);
    final fir = tree;
    if (fir != null) {
      fir.update(step);
      if (fir.isGone) tree = null;
    }
    final toy = mouse;
    if (toy != null) {
      toy.update(step, world.area);
      if (toy.isGone(world.area)) mouse = null;
    }
    if (activity.update(this, world, step)) startActivity(nextActivity(world));
    _keepInside(world.area);
  }

  void _snowfall(double step, double wait, Size area) {
    if (!theme.hasSnow) return;
    final falling = snow;
    if (falling == null) {
      snowIn -= wait;
      if (snowIn <= 0) {
        snow = Snowfall(random: Random(random.nextInt(1 << 32)), seconds: 60 + random.nextDouble() * 60);
      }
      return;
    }
    falling.update(step, area);
    if (falling.isOver) {
      snow = null;
      snowIn = 480 + random.nextDouble() * 420;
    }
  }

  void useTheme(CatTheme next) {
    theme = next;
    if (!next.hasTree) tree = null;
    if (!next.hasSnow) snow = null;
  }

  void play(CatAnim next) {
    if (next == anim) return;
    fadingFrom = anim;
    fadingFromFrame = anim.frameAt(animTime);
    fadeTime = 0;
    anim = next;
    animTime = 0;
  }

  void startActivity(Activity next) {
    if (!identical(next, _runUp)) pendingLeap = null;
    activity.cancel(this);
    activity = next;
    next.start(this);
  }

  Activity nextActivity(CatWorld world) {
    final done = activity;
    if (done is Hunt && done.caught) return Talk(caughtLine, 3);
    if (done is Leap && done.missed) return Fall();
    if (done is PlayWithTree && done.finished && theme.lines.isNotEmpty && random.nextDouble() < 0.5) {
      return Talk(theme.lines[random.nextInt(theme.lines.length)], talkSeconds);
    }
    final pending = pendingLeap;
    if (done is Stroll && pending != null && identical(done, _runUp)) {
      pendingLeap = null;
      return pending;
    }
    if (done is Rest) {
      if (talkIn <= 0) return _talk(world);
      if (huntIn <= 0 && !onLedge && tree == null) return _hunt(world.area);
      if (theme.hasTree && treeIn <= 0 && !onLedge && mouse == null && tree == null) {
        final play = _treeTime(world.area);
        if (play != null) return play;
      }
      if (random.nextDouble() < _dozeChance(world)) return Doze(60 + random.nextDouble() * 120);
      return onLedge ? _ledgeChoice(world) : _floorChoice(world);
    }
    return Rest(5 + random.nextDouble() * 10);
  }

  Activity _floorChoice(CatWorld world) {
    if (world.ledges.isEmpty || random.nextDouble() >= climbChance) return Stroll(_strollTarget(world));
    final ledge = world.ledges[random.nextInt(world.ledges.length)];
    final x1 = _pointOn(ledge);
    final gap = x1 - x;
    final side = gap == 0 ? 1.0 : gap.sign;
    final x0 = (x1 - side * (60 + random.nextDouble() * 60)).clamp(catHalfWidth, _maxX(world.area));
    final leap = Leap(toX: x1, toLedge: ledge.windowId);
    if ((x0 - x).abs() < 1) return leap;
    final runUp = Stroll(x0);
    _runUp = runUp;
    pendingLeap = leap;
    return runUp;
  }

  Activity _ledgeChoice(CatWorld world) {
    if (ledgeTimeLeft <= 0) {
      final side = random.nextBool() ? 1.0 : -1.0;
      final target = x + side * (60 + random.nextDouble() * 60);
      return Leap(toX: target.clamp(catHalfWidth, _maxX(world.area)), toLedge: null);
    }
    final near = world.ledges.where((l) => l.windowId != ledgeId && _distanceTo(l) <= hopRange).toList();
    if (near.isNotEmpty && random.nextDouble() < hopChance) {
      final ledge = near[random.nextInt(near.length)];
      return Leap(
        toX: _pointOn(ledge, within: hopRange),
        toLedge: ledge.windowId,
        stay: ledgeTimeLeft,
      );
    }
    return Stroll(_strollTarget(world));
  }

  double _pointOn(Ledge ledge, {double? within}) {
    final low = ledge.left + catHalfBody;
    final high = max(low, ledge.right - catHalfBody);
    if (within == null) return low + random.nextDouble() * (high - low);
    final from = max(low, x - within);
    final to = min(high, x + within);
    if (to < from) return x.clamp(low, high);
    return from + random.nextDouble() * (to - from);
  }

  double _distanceTo(Ledge ledge) => x < ledge.left ? ledge.left - x : (x > ledge.right ? x - ledge.right : 0);

  double _maxX(Size area) => max(catHalfWidth, area.width - catHalfWidth);

  Activity _hunt(Size area) {
    huntIn = 120 + random.nextDouble() * 120;
    spawnMouse(area);
    return Hunt();
  }

  Activity? _treeTime(Size area) {
    treeIn = 180 + random.nextDouble() * 180;
    final margin = 100 + ChristmasTree.size.width / 2;
    final low = margin;
    final high = area.width - margin;
    final spans = <(double, double)>[
      for (final side in const [-1.0, 1.0]) ?_span(side, area, low, high),
    ];
    if (spans.isEmpty) return null;
    final (from, to) = spans[spans.length == 1 ? 0 : random.nextInt(spans.length)];
    tree = ChristmasTree(x: from + random.nextDouble() * (to - from));
    return PlayWithTree();
  }

  (double, double)? _span(double side, Size area, double low, double high) {
    final near = x + side * area.width / 4;
    final far = x + side * area.width / 2;
    final from = max(low, min(near, far));
    final to = min(high, max(near, far));
    if (to < from) return null;
    if (from + ChristmasTree.hook.dx + ChristmasTree.standOffset < catHalfBody) return null;
    return (from, to);
  }

  void spawnMouse(Size area) {
    final fromRight = x < area.width / 2;
    mouse = ToyMouse(
      x: fromRight ? area.width + ToyMouse.width / 2 : -ToyMouse.width / 2,
      direction: fromRight ? -1 : 1,
      random: random,
    );
  }

  void scareMouse() => mouse?.flee(x);

  double _dozeChance(CatWorld world) {
    final night = world.now.hour <= 5;
    final away = world.userIdleSeconds >= awaySeconds;
    return night || away ? nightDozeChance : dayDozeChance;
  }

  Activity _talk(CatWorld world) {
    talkIn = 300 + random.nextDouble() * 150;
    final last = lastCareAt;
    final text = pickPhrase(
      now: world.now,
      uptime: world.uptime,
      sinceCareLine: last == null ? null : world.uptime - last,
      random: random,
      themeLines: theme.lines,
      snowing: snowing,
    );
    if (text == careLine) lastCareAt = world.uptime;
    return Talk(text, talkSeconds);
  }

  void pet() {
    if (activity is Held || activity is Fall || activity is Leap) return;
    startActivity(Petted(purr: random.nextDouble() < purrChance));
    heartsFor = petDuration;
  }

  void pickUp() {
    heartsFor = 0;
    ledgeId = null;
    startActivity(Held());
  }

  void drag(Offset delta, Size area) {
    if (activity is! Held) return;
    x += delta.dx;
    height -= delta.dy;
    if (delta.dx != 0) facing = delta.dx.sign;
    _keepInside(area);
  }

  void drop() {
    if (activity is Held) startActivity(Fall());
  }

  void settle() {
    _clearScene();
    height = 0;
    startActivity(Rest(2));
    anim = CatAnim.idle;
    animTime = 0;
    fadingFrom = null;
  }

  void arriveAt(Offset cursor, Size area) {
    _clearScene();
    x = cursor.dx;
    height = area.height - cursor.dy - catGrabLift;
    _keepInside(area);
    startActivity(Fall());
  }

  void _clearScene() {
    ledgeId = null;
    _ledgeRect = null;
    ledgeTimeLeft = 0;
    ledgeMovedFor = 0;
    ledgeStillFor = 0;
    mouse = null;
    tree = null;
    snow = null;
    speech = null;
    heartsFor = 0;
    _runUp = null;
  }

  void standOn(Ledge ledge, CatWorld world, {double? stay}) {
    ledgeId = ledge.windowId;
    height = world.area.height - ledge.y;
    x = _clampToLedge(x, ledge);
    _ledgeRect = _windowRect(world, ledge.windowId);
    ledgeTimeLeft = stay ?? 60 + random.nextDouble() * 180;
    ledgeStillFor = 0;
  }

  double _clampToLedge(double value, Ledge ledge) {
    final minX = ledge.left + catHalfBody;
    final maxX = max(minX, ledge.right - catHalfBody);
    return value.clamp(minX, maxX);
  }

  Rect? _windowRect(CatWorld world, int id) {
    for (final window in world.windows) {
      if (window.id == id) return window.rect;
    }
    return null;
  }

  Ledge? _ledgeUnder(CatWorld world) {
    for (final ledge in world.ledges) {
      if (ledge.windowId == ledgeId && ledge.contains(x)) return ledge;
    }
    return null;
  }

  void _ride(CatWorld world) {
    final id = ledgeId;
    if (id == null || activity is Held || activity is Fall || activity is Leap) return;
    final rect = _windowRect(world, id);
    if (rect == null) {
      startActivity(Fall());
      return;
    }
    final previous = _ledgeRect;
    final shift = previous == null ? 0.0 : rect.left - previous.left;
    x += shift;
    final current = activity;
    if (current is Stroll) current.targetX += shift;
    height = world.area.height - rect.top;
    if (rect != previous) {
      ledgeMovedFor = 0.5;
      ledgeStillFor = 0;
    }
    _ledgeRect = rect;
    final ledge = _ledgeUnder(world);
    if (ledge == null) {
      startActivity(Fall());
      return;
    }
    x = _clampToLedge(x, ledge);
    if (current is Stroll) {
      final minX = ledge.left + catHalfBody;
      final maxX = max(minX, ledge.right - catHalfBody);
      if (current.targetX < minX - 0.01 || current.targetX > maxX + 0.01) startActivity(nextActivity(world));
    }
  }

  double _strollTarget(CatWorld world) {
    final ledge = _ledgeUnder(world);
    final minX = ledge == null ? catHalfWidth : ledge.left + catHalfBody;
    final maxX = ledge == null ? max(minX, world.area.width - catHalfWidth) : max(minX, ledge.right - catHalfBody);
    final distance = 150 + random.nextDouble() * 350;
    var direction = random.nextBool() ? 1.0 : -1.0;
    final target = x + direction * distance;
    if (target < minX || target > maxX) direction = -direction;
    return (x + direction * distance).clamp(minX, maxX);
  }

  void _keepInside(Size area) {
    if (onLedge) return;
    final minX = catHalfBody;
    final maxX = max(minX, area.width - catHalfBody);
    x = x.clamp(minX, maxX);
    if (activity is! Leap) height = height.clamp(0, max(0, area.height - ledgeHeadroom));
  }
}
