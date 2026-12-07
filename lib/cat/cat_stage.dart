import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../desktop/desktop_window.dart';
import '../desktop/screen_keeper.dart';
import '../desktop/window_watcher.dart';
import '../input/click_capture.dart';
import '../input/cursor_tracker.dart';
import '../sprites/sprite_library.dart';
import '../theme/cat_theme.dart';
import 'cat.dart';
import 'cat_geometry.dart';
import 'cat_painter.dart';
import 'cat_world.dart';
import 'ledges.dart';
import 'mouse_painter.dart';
import 'snow_painter.dart';
import 'speech_bubble.dart';
import 'tree_painter.dart';

class CatStage extends StatefulWidget {
  const CatStage({
    super.key,
    required this.sprites,
    required this.onInteractiveChanged,
    required this.hidden,
    required this.theme,
    required this.createCursorTracker,
    required this.createWindowWatcher,
    this.random,
    this.cat,
    this.onRelease,
    this.relocated,
  });

  final SpriteLibrary sprites;
  final ValueChanged<bool> onInteractiveChanged;
  final ValueListenable<bool> hidden;
  final ValueListenable<CatTheme> theme;
  final CursorTracker Function(void Function(Offset) onCursor) createCursorTracker;
  final WindowWatcher Function(void Function(List<DesktopWindow>) onWindows) createWindowWatcher;
  final Random? random;
  final Cat? cat;
  final ScreenHop? Function()? onRelease;
  final Listenable? relocated;

  @override
  State<CatStage> createState() => _CatStageState();
}

class _CatStageState extends State<CatStage> {
  static const _activeFrame = Duration(microseconds: 33333);
  static const _restFrame = Duration(milliseconds: 125);
  static const _snowFrame = Duration(milliseconds: 50);
  static const _areaWait = Duration(milliseconds: 500);

  late final Cat _cat = widget.cat ?? Cat(random: widget.random ?? Random());
  final _clock = Stopwatch()..start();
  Timer? _timer;
  final _snowTick = ValueNotifier(0);
  Duration _frame = Duration.zero;
  Duration _lastTick = Duration.zero;
  Duration _lastUserActivity = Duration.zero;
  Size _area = Size.zero;
  Size? _awaitingArea;
  Timer? _areaTimer;
  List<DesktopWindow> _windows = const [];
  List<Ledge> _ledges = const [];
  Offset? _cursor;
  bool _dragging = false;
  bool? _interactive;
  late final CursorTracker _cursorTracker = widget.createCursorTracker(_onCursor);
  late final WindowWatcher _windowWatcher = widget.createWindowWatcher(_onWindows);

  @override
  void initState() {
    super.initState();
    widget.hidden.addListener(_onHiddenChanged);
    widget.theme.addListener(_onThemeChanged);
    widget.relocated?.addListener(_onRelocated);
    _cat.useTheme(widget.theme.value);
    if (!widget.hidden.value) _resume();
  }

  @override
  void didUpdateWidget(CatStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theme != widget.theme) {
      oldWidget.theme.removeListener(_onThemeChanged);
      widget.theme.addListener(_onThemeChanged);
      _onThemeChanged();
    }
    if (oldWidget.relocated != widget.relocated) {
      oldWidget.relocated?.removeListener(_onRelocated);
      widget.relocated?.addListener(_onRelocated);
    }
    if (oldWidget.hidden == widget.hidden) return;
    oldWidget.hidden.removeListener(_onHiddenChanged);
    widget.hidden.addListener(_onHiddenChanged);
    _onHiddenChanged();
  }

  @override
  void dispose() {
    widget.hidden.removeListener(_onHiddenChanged);
    widget.theme.removeListener(_onThemeChanged);
    widget.relocated?.removeListener(_onRelocated);
    _cursorTracker.dispose();
    _windowWatcher.dispose();
    _timer?.cancel();
    _areaTimer?.cancel();
    _snowTick.dispose();
    super.dispose();
  }

  void _onHiddenChanged() {
    setState(widget.hidden.value ? _pause : _resume);
  }

  void _onThemeChanged() {
    setState(() => _cat.useTheme(widget.theme.value));
    if (_timer != null) _pace();
  }

  void _onRelocated() {
    setState(_cat.settle);
    _forgetWindows();
  }

  void _forgetWindows() {
    _windows = const [];
    _ledges = const [];
    _windowWatcher.refresh();
  }

  void _hop(ScreenHop hop) {
    _cat.arriveAt(hop.cursor, hop.area);
    _area = hop.area;
    _awaitingArea = hop.area;
    _cursor = hop.cursor;
    _areaTimer?.cancel();
    _areaTimer = Timer(_areaWait, () => setState(_stopAwaitingArea));
    _forgetWindows();
  }

  void _stopAwaitingArea() {
    _awaitingArea = null;
    _areaTimer?.cancel();
    _areaTimer = null;
  }

  bool _isAwaited(Size area) {
    final awaited = _awaitingArea!;
    return (area.width - awaited.width).abs() <= 2 && (area.height - awaited.height).abs() <= 2;
  }

  void _pause() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    _cursorTracker.stop();
    _windowWatcher.stop();
    _stopAwaitingArea();
    _dragging = false;
    if (_interactive != false) widget.onInteractiveChanged(false);
    _interactive = false;
  }

  void _resume() {
    if (_timer != null) return;
    _cat.settle();
    _interactive = null;
    _cursor = null;
    _cursorTracker.start();
    _windowWatcher.start();
    _runAt(_activeFrame);
  }

  void _runAt(Duration frame) {
    if (_timer != null && _frame == frame) return;
    _timer?.cancel();
    _frame = frame;
    _lastTick = _clock.elapsed;
    _timer = Timer.periodic(frame, (_) => _onTick());
  }

  void _pace() => _runAt(_cat.needsFastFrames ? _activeFrame : (_cat.snowing ? _snowFrame : _restFrame));

  void _onTick() {
    final now = _clock.elapsed;
    final dt = (now - _lastTick).inMicroseconds / 1e6;
    _lastTick = now;
    if (_area.isEmpty || _awaitingArea != null) return;
    _windowWatcher.rate = _cat.windowRate;
    setState(() => _cat.update(dt, _world()));
    if (_cat.snowing) _snowTick.value++;
    _syncInteractive();
    _pace();
  }

  CatWorld _world() => CatWorld(
    area: _area,
    now: DateTime.now(),
    uptime: _clock.elapsed,
    cursor: _cursor,
    windows: _windows,
    ledges: _ledges,
    userIdleSeconds: (_clock.elapsed - _lastUserActivity).inMicroseconds / 1e6,
  );

  void _onWindows(List<DesktopWindow> windows) {
    if (listEquals(windows, _windows)) return;
    _windows = windows;
    _ledges = visibleLedges(windows, _area);
    if (_frame == _restFrame && _cat.reactsToWindows) _onTick();
  }

  void _touched() => _lastUserActivity = _clock.elapsed;

  void _onCursor(Offset cursor) {
    if (cursor != _cursor) _touched();
    _cursor = cursor;
    _syncInteractive();
  }

  void _syncInteractive() {
    if (_area.isEmpty || _timer == null) return;
    final value = shouldCaptureClicks(cursor: _cursor, hitRects: _hitRects(), dragging: _dragging);
    if (value == _interactive) return;
    _interactive = value;
    widget.onInteractiveChanged(value);
  }

  List<Rect> _hitRects() => [_cat.hitRect(_area), if (_cat.mouse case final mouse?) mouse.rect(_area)];

  Widget? _treeLayer() {
    final model = _cat.tree;
    final tree = widget.sprites.tree;
    final bauble = widget.sprites.bauble;
    if (model == null || tree == null || bauble == null) return null;
    return Positioned.fromRect(
      key: const ValueKey('tree'),
      rect: model.rect(_area),
      child: IgnorePointer(
        child: CustomPaint(
          painter: TreePainter(tree: tree, bauble: bauble, model: model),
        ),
      ),
    );
  }

  ScreenHop? _release() {
    try {
      return widget.onRelease?.call();
    } on Object {
      return null;
    }
  }

  void _act(VoidCallback action) {
    _touched();
    setState(action);
    _syncInteractive();
    _pace();
  }

  @override
  Widget build(BuildContext context) {
    if (_timer == null) return const SizedBox.shrink();
    final area = MediaQuery.sizeOf(context);
    if (_awaitingArea != null && _isAwaited(area)) _stopAwaitingArea();
    if (_awaitingArea == null && area != _area) {
      _area = area;
      _ledges = visibleLedges(_windows, _area);
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (event) => _cursorTracker.reportHover(event.localPosition),
      onPointerMove: (event) => _cursorTracker.reportHover(event.localPosition),
      child: Stack(
        children: [
          if (_cat.snow case final snow?)
            Positioned.fill(
              key: const ValueKey('snow'),
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: SnowPainter(snow, repaint: _snowTick)),
                ),
              ),
            ),
          ?_treeLayer(),
          if (_cat.mouse case final mouse?)
            Positioned.fromRect(
              key: const ValueKey('mouse'),
              rect: mouse.rect(_area),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _act(_cat.scareMouse),
                  child: CustomPaint(
                    painter: MousePainter(sheet: widget.sprites.mouse, mouse: mouse),
                  ),
                ),
              ),
            ),
          Positioned.fromRect(
            key: const ValueKey('cat'),
            rect: catFrameRect(
              x: _cat.x,
              height: _cat.height,
              area: _area,
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
            ),
            child: IgnorePointer(
              child: CustomPaint(
                painter: CatPainter(sprites: widget.sprites, cat: _cat),
              ),
            ),
          ),
          if (_cat.speech case final speech?)
            Positioned.fill(
              key: const ValueKey('speech'),
              child: IgnorePointer(
                child: CustomSingleChildLayout(
                  delegate: _BubbleLayout(_cat.hitRect(_area)),
                  child: SpeechBubble(text: speech),
                ),
              ),
            ),
          Positioned.fromRect(
            key: const ValueKey('grab'),
            rect: _cat.hitRect(_area),
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _act(_cat.pet),
                onPanStart: (_) => _act(() {
                  _dragging = true;
                  _cat.pickUp();
                }),
                onPanUpdate: (details) => _act(() => _cat.drag(details.delta, _area)),
                onPanEnd: (_) => _act(() {
                  _dragging = false;
                  final hop = _release();
                  if (hop == null) {
                    _cat.drop();
                  } else {
                    _hop(hop);
                  }
                }),
                onPanCancel: () => _act(() {
                  _dragging = false;
                  _cat.drop();
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleLayout extends SingleChildLayoutDelegate {
  _BubbleLayout(this.anchor);

  final Rect anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => placeBubble(anchor: anchor, bubble: childSize, area: size);

  @override
  bool shouldRelayout(_BubbleLayout oldDelegate) => oldDelegate.anchor != anchor;
}
