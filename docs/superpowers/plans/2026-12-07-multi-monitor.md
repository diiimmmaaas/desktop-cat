# Several Monitors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The cat can be carried with the mouse to any connected monitor and then lives there; she remembers it across restarts and survives monitors being plugged, unplugged or reconfigured.

**Architecture:** One overlay that hops to the work area of the monitor where the cat was released. A pure-Dart `ScreenKeeper` decides which monitor she lives on (start-up choice, hop on release, forced moves on display changes) and talks to the overlay, the cursor and the prefs through injected functions. Native code reports window rects in overlay-local logical coordinates (fixes mixed-DPI on Windows) and signals display changes over the existing `desktop_cat/windows` channel, because `nativeapi` 0.5.10 does not.

**Tech Stack:** Flutter 3.47.7, `nativeapi` 0.5.10 (`DisplayManager`, `Window.bounds`), `window_manager` 0.6, `shared_preferences` (`SharedPreferencesAsync`), Win32 runner (C++), macOS runner (Swift).

**Spec:** `docs/superpowers/specs/2026-12-07-multi-monitor-design.md`

## Global Constraints

- The cat never changes monitor by herself; only a drag-and-release over another monitor moves her (and forced moves when her monitor disappears or changes).
- Hop happens **after release**, never mid-drag. While carried she is clamped to her own screen (existing `Cat._keepInside`).
- The saved monitor changes **only** on a hop by drag. Forced moves to the primary never overwrite it; no automatic move back mid-session.
- Saved monitor is matched at start-up by name + bounds, then bounds, then name, then the primary. `Display.id` is not used.
- No new OS permissions. Idle CPU budget from `docs/development.md` unchanged (no new polling).
- No code comments (project rule). Commits without Co-Authored-By / "Generated with" lines.
- Every user-visible change goes into README.md (English and Russian parts) and `docs/development.md` (Russian).

## Review Focus

1. Release over the taskbar/Dock strip of another monitor (cursor inside the monitor, outside its work area) → she appears on that monitor just above the floor, falls, no error. Test in Task 2.
2. Release in a dead zone that no monitor covers (non-rectangular layouts) → treated as a normal drop on her current screen. Test in Task 2.
3. After a hop the stage briefly still has the old size (the window resize arrives a frame or more later) → her x must not be clamped to the old width; the stage waits for the new size with a 2-logical-pixel tolerance and a 500 ms cap. Test in Task 3.
4. Her monitor is unplugged while she is being carried → she ends up on the primary floor, the drag still ends on release and the overlay stops capturing clicks. Test in Task 3.
5. A display-change signal that changes nothing about her monitor (it fires on our own hop on Windows via `WM_DPICHANGED`, and on unrelated monitors) → no resettle, no notification. Test in Task 2.

---

### Task 1: Screens and the saved screen

**Files:**
- Create: `lib/desktop/screens.dart`
- Create: `lib/desktop/screen_store.dart`
- Test: `test/desktop/screens_test.dart`

**Interfaces:**
- Produces:
  - `class Screen { const Screen({required String name, required Rect bounds, required Rect workArea, required double scale, required bool isPrimary}); }` with value `==`/`hashCode` over all fields.
  - `Screen? screenAt(List<Screen> screens, Offset point)` — first screen whose `bounds` contains `point`, else null.
  - `class SavedScreen { const SavedScreen({required String name, required Rect bounds}); }` with value equality.
  - `Screen pickHome(List<Screen> screens, SavedScreen? saved)` — match order from Global Constraints; falls back to the primary, then to `screens.first`. Callers guarantee `screens` is non-empty.
  - `abstract interface class ScreenStore { Future<SavedScreen?> load(); Future<void> save(SavedScreen value); }`
  - `class PrefsScreenStore implements ScreenStore` — `SharedPreferencesAsync`, key `homeScreen`, value a JSON string `{"name","left","top","width","height"}`; unreadable or missing → `null`.

- [ ] **Step 1: Write the failing tests** in `test/desktop/screens_test.dart`, with two screens `laptop` (`bounds 0,0,1440,900`, primary) and `dell` (`bounds 1440,-200,2560,1440`, `workArea 1440,-200,2560,1400`, scale 1.5):
  - `screenAt` returns `dell` for `Offset(2000, 0)`, `laptop` for `Offset(10, 10)`, `null` for `Offset(1000, 1200)`.
  - `pickHome` with `SavedScreen(name: 'DELL', bounds: dell.bounds)` → `dell`; with a saved screen whose name differs but bounds equal `dell.bounds` → `dell`; with name `'DELL'` and other bounds → `dell`; with an unknown one → `laptop`; with `null` → `laptop`; when no screen is primary → `screens.first`.
- [ ] **Step 2: Run** `flutter test test/desktop/screens_test.dart` — expected FAIL (missing library).
- [ ] **Step 3: Implement** `screens.dart` and `screen_store.dart` (`PrefsScreenStore` follows `lib/theme/theme_store.dart`).
- [ ] **Step 4: Run** `flutter test test/desktop/screens_test.dart` — expected PASS.
- [ ] **Step 5: Commit** `git commit -m "Screens: find the monitor under a point and the saved home"`

### Task 2: ScreenKeeper

**Files:**
- Create: `lib/desktop/screen_keeper.dart`
- Test: `test/desktop/screen_keeper_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `class ScreenHop { const ScreenHop({required Offset cursor, required Size area}); }` — `cursor` in the new overlay's local coordinates, `area` = new work area size.
  - `class ScreenKeeper extends ChangeNotifier`:
    - `ScreenKeeper({required List<Screen> Function() screens, required Offset Function() cursor, required void Function(Rect workArea) moveOverlay, required ScreenStore store})`
    - `Screen get current`
    - `Future<void> start()` — loads the saved screen, `current = pickHome(...)`, calls `moveOverlay(current.workArea)`. No save.
    - `ScreenHop? release()` — reads `cursor()`; if `screenAt` gives a screen other than `current` (compare by `bounds`), sets `current`, calls `moveOverlay`, saves `SavedScreen(name, bounds)` (fire and forget), returns the hop with `cursor - workArea.topLeft` clamped into the work area. Otherwise `null`.
    - `void displaysChanged()` — re-reads `screens()` and looks for her screen by name + bounds, then by name alone, then by bounds alone (so a resolution change on her monitor is a change, not an unplug). If none matches: `current = pickHome(screens, null)` (primary), `moveOverlay`, `notifyListeners()`, no save. If the matching screen differs from `current` in `workArea`, `bounds` or `scale`: replace `current`, `moveOverlay`, `notifyListeners()`. Otherwise nothing. An empty list is ignored.

- [ ] **Step 1: Write the failing tests** with fake `screens`, `cursor`, a recording `moveOverlay` and an in-memory `ScreenStore`:
  - `start picks the saved screen and moves the overlay there` (saved = dell → `moved == [dell.workArea]`, nothing saved).
  - `release over the same screen does nothing` → `null`, no move, no save.
  - `release over another screen hops`: cursor `Offset(2000, 500)` from laptop → hop `cursor == Offset(560, 700)`, `area == Size(2560, 1400)`, `moved.last == dell.workArea`, store holds `SavedScreen(name: 'DELL', bounds: dell.bounds)`.
  - `release over another screen's taskbar lands just inside its work area`: cursor `Offset(2000, 1230)` → `hop.cursor.dy == 1400`.
  - `release outside every screen does nothing`.
  - `her screen unplugged moves her to the primary without saving` → one notification, `moved.last == laptop.workArea`, store unchanged.
  - `her screen's work area changed refits and notifies`.
  - `her screen's resolution changed (same name, new bounds) refits instead of moving to the primary`.
  - `a signal that changes nothing about her screen is ignored` (other screen added, same dell) → no notification, no move.
- [ ] **Step 2: Run** `flutter test test/desktop/screen_keeper_test.dart` — expected FAIL.
- [ ] **Step 3: Implement** `screen_keeper.dart`.
- [ ] **Step 4: Run** the test — expected PASS.
- [ ] **Step 5: Commit** `git commit -m "ScreenKeeper: choose, hop and follow display changes"`

### Task 3: The cat arrives on a new screen

**Files:**
- Modify: `lib/cat/cat.dart` (add `arriveAt`)
- Modify: `lib/cat/cat_geometry.dart` (add `catGrabLift`)
- Modify: `lib/cat/cat_stage.dart`
- Modify: `lib/desktop/window_watcher.dart` (add `refresh`)
- Test: `test/cat/cat_test.dart`, `test/cat/cat_stage_test.dart`, `test/desktop/window_watcher_test.dart`

**Interfaces:**
- Consumes: `ScreenHop` (Task 2).
- Produces:
  - `const catGrabLift = (catFloorRow - 32) * catScale;` (= 48: from her paws to the middle of the hit box, rows 16–48).
  - `void Cat.arriveAt(Offset cursor, Size area)` — clears what `settle()` clears (ledge, mouse, tree, snow, speech, hearts, run-up), sets `x = cursor.dx`, `height = area.height - cursor.dy - catGrabLift`, applies `_keepInside(area)` (height ≥ 0), starts `Fall()`.
  - `void WindowWatcher.refresh()` — drops any fetch in flight (bump `_run`) and polls at once if started.
  - `CatStage` new parameters: `ScreenHop? Function()? onRelease` and `Listenable? relocated`.
    - `onPanEnd`: `_dragging = false`; `final hop = widget.onRelease?.call()`; with a hop: `_cat.arriveAt(hop.cursor, hop.area)`, `_area = hop.area`, `_awaitingArea = hop.area`, `_cursor = hop.cursor`, `_windows = const []`, `_ledges = const []`, `_windowWatcher.refresh()`; otherwise `_cat.drop()` as today. `onPanCancel` unchanged.
    - While `_awaitingArea` is set, `build` ignores a `MediaQuery` size that is not within 2 logical pixels of it and `_onTick` skips `_cat.update`; it clears when the size matches or when a `Timer` of 500 ms started at the hop fires, whichever is first (a `Timer`, not the stage's `Stopwatch`, so widget tests can drive it).
    - `relocated` fires → `setState(_cat.settle)`, clear windows and ledges, `_windowWatcher.refresh()`. `_dragging` is left alone, so a drag in progress still ends on release.

- [ ] **Step 1: Write the failing tests**
  - `cat_test.dart`: `arriveAt puts her under the cursor and lets her fall` — area `Size(2560, 1400)`, cursor `Offset(560, 700)`: `x == 560`, `height == 1400 - 700 - 48`, activity `Fall`, `mouse`, `tree`, `snow` null; and `arriveAt keeps her inside` — cursor `Offset(2559, 1399)` → `x == 2560 - catHalfBody`, `height == 0`.
  - `window_watcher_test.dart`: `refresh polls at once and drops the fetch in flight` (a slow first fetch's result is not delivered after `refresh`).
  - `cat_stage_test.dart` (use the existing `pumpStage`, extended with the two parameters):
    - `releasing over another screen hands her over` — `onRelease` returns `ScreenHop(cursor: Offset(700, 300), area: Size(1600, 1000))` while the test surface stays 800×600: after `gesture.up()` and one pump, `cat.activity` is `Fall`, `cat.x == 700` (not clamped to 800 − 57), window fetches went up by at least one.
    - `the stage waits at most 500 ms for the new size` — same hop, test surface unchanged; after 600 ms `cat.x == 800 - catHalfBody`.
    - `releasing over her own screen drops her as before` — `onRelease` returns `null` → `Fall`, `x` unchanged.
    - `her screen going away mid-drag puts her on the floor and the drag still ends` — fire `relocated` between moves: `cat.activity` is `Rest`, `height == 0`; after `gesture.up()` and moving the hover away, `interactive.last` is `false`.
- [ ] **Step 2: Run** `flutter test test/cat test/desktop` — expected the new tests FAIL.
- [ ] **Step 3: Implement** the interfaces above.
- [ ] **Step 4: Run** `flutter test` and `flutter analyze` — expected all pass, no issues.
- [ ] **Step 5: Commit** `git commit -m "Hand the cat over to another screen after release"`

### Task 4: Overlay-local window rects and a movable overlay

**Files:**
- Modify: `lib/desktop/window_channel.dart`
- Modify: `lib/overlay_window.dart`
- Modify: `windows/runner/window_list.cpp`
- Modify: `macos/Runner/MainFlutterWindow.swift`
- Test: `test/desktop/window_channel_test.dart`

**Interfaces:**
- Produces:
  - Channel contract: `list` returns rects **relative to the overlay's top-left, in the overlay's logical pixels**, on both platforms.
  - `List<DesktopWindow> parseWindows(Object? raw)` and `Future<List<DesktopWindow>> fetchDesktopWindows()` — no overlay parameter, no shift, no "drop the overlay itself" rule (own process is already excluded natively).
  - `void OverlayWindow.moveTo(Rect workArea)` — `window.bounds = workArea.toNative()` (`nativeapi_flutter` conversion); on Windows `nativeapi`'s `SetBounds` already re-applies the rect after `WM_DPICHANGED`. `attach()` stops placing the overlay on the primary.

- [ ] **Step 1: Update the tests** in `window_channel_test.dart`: `rects pass through unchanged` (replaces the shift test), drop `drops the overlay itself within a pixel`, keep malformed and null cases with the new signature.
- [ ] **Step 2: Run** `flutter test test/desktop/window_channel_test.dart` — expected FAIL (signature).
- [ ] **Step 3: Implement** the Dart side.
- [ ] **Step 4: Windows native:** in `ListDesktopWindows`, take `GetWindowRect(flutter_window)` as the origin and `GetDpiForWindow(flutter_window) / 96.0` as the scale; each rect is `(rect.left - origin.left) / scale`, `(rect.top - origin.top) / scale`, width and height divided by the same scale.
- [ ] **Step 5: macOS native:** in `listWindows`, convert the overlay frame to CG global coordinates (`top = NSScreen.screens[0].frame.maxY - frame.maxY`, `left = frame.minX`) and subtract it from every window's `bounds` origin. `listWindows` becomes an instance method (it needs `self.frame`).
- [ ] **Step 6: Run** `flutter test`, `flutter analyze`, `flutter build macos --debug` — expected pass and a clean build.
- [ ] **Step 7: Commit** `git commit -m "Report window rects relative to the overlay and let the overlay move"`

### Task 5: Display changes from native code, and wiring

**Files:**
- Modify: `windows/runner/flutter_window.cpp`
- Modify: `macos/Runner/MainFlutterWindow.swift`
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: channel method from native to Dart `displaysChanged` (no arguments).

- [ ] **Step 1: Windows:** in `FlutterWindow::MessageHandler`, on `WM_DISPLAYCHANGE`, on `WM_SETTINGCHANGE` with `wparam == SPI_SETWORKAREA`, and on `WM_DPICHANGED`, call `windows_channel_->InvokeMethod("displaysChanged", nullptr)` (after Flutter's own handling; the message still goes on to `Win32Window::MessageHandler`).
- [ ] **Step 2: macOS:** observe `NSApplication.didChangeScreenParametersNotification` in `awakeFromNib` and call `channel.invokeMethod("displaysChanged", arguments: nil)`.
- [ ] **Step 3: Dart wiring in `main.dart`:** build `ScreenKeeper` with `screens` from `native.DisplayManager.instance.getAll()` mapped to `Screen` (`name ?? ''`, `bounds` from `position`/`size`, `workArea.toRect()`, `scaleFactor`, `isPrimary`), `cursor` from `getCursorPosition().toOffset()`, `moveOverlay: overlay.moveTo`, `store: PrefsScreenStore()`; `await keeper.start()` before `runApp`; `MethodChannel('desktop_cat/windows').setMethodCallHandler` routes `displaysChanged` to `keeper.displaysChanged()`; pass `onRelease: keeper.release`, `relocated: keeper` to `CatStage`; `fetchDesktopWindows` without arguments. Without an overlay (`attach` returned null) skip the keeper and pass `onRelease: null`.
- [ ] **Step 4: Run** `flutter test`, `flutter analyze`, `flutter build macos --release` — pass. Launch the build on the Mac: she appears, walks, climbs a window, a drag and release on the same screen behave as before.
- [ ] **Step 5: Windows build check:** do not push; the controller pushes the branch and runs `gh workflow run windows.yml --ref multi-monitor` after review. Make sure the C++ compiles by reading it carefully against `flutter_window.h` (no Windows toolchain locally).
- [ ] **Step 6: Commit** `git commit -m "Move the cat between monitors"`

### Task 6: Docs and version

**Files:**
- Modify: `README.md`, `docs/development.md`, `pubspec.yaml`

- [ ] **Step 1: README** (English and Russian): in "What she does" / "Что она умеет", a line that she can be carried to another monitor and lives there, remembering it after a restart.
- [ ] **Step 2: `docs/development.md`:** behaviour paragraph (hop on release, saved monitor rules, forced moves, overlay-local window rects, `displaysChanged` signals and why `nativeapi` is not enough); code-map rows for `screens.dart`, `screen_store.dart`, `screen_keeper.dart`; Windows checklist items: carry to a second monitor; monitors with different scaling (100% and 150%) — she is the same visible size and stands exactly on window edges; unplug her monitor; restart with the monitor plugged in and without it.
- [ ] **Step 3: Version** `pubspec.yaml` → `0.3.0+BUILD`, where BUILD is the current build number + 1 and the release line in `docs/development.md` like commit `0e6e5bd`.
- [ ] **Step 4: Run** `flutter test` — pass.
- [ ] **Step 5: Commit** `git commit -m "Prepare 0.3.0"`
