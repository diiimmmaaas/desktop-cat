# Window Ledges Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The cat climbs onto the visible top edges of other apps' windows by itself, walks and rests there, rides along when a window is dragged, falls when the window closes or gets covered, and lands on windows when dropped.

**Architecture:** A small native method channel per platform (Swift in `MainFlutterWindow.swift`, C++ in `windows/runner`) returns front-to-back window rects without any OS permission. A Dart `WindowWatcher` polls it at a rate the cat asks for, and the stage turns each snapshot into `Ledge`s via a pure `visibleLedges` and passes both through `CatWorld`. The cat model gains a support (`ledgeId`), riding/falling logic, ledge-aware `Fall`, a `Leap` activity and a climbing schedule — all pure Dart, tested with `ScriptedRandom`.

**Tech Stack:** Flutter 3.47.7 / Dart 3.13, `window_manager` 0.6.0, `nativeapi` 0.5.10, `flutter_test`, `fake_async`; Swift (CoreGraphics `CGWindowListCopyWindowInfo`); Win32 C++ (`EnumWindows`, DWM).

**Spec:** [docs/superpowers/specs/2026-12-03-window-ledges-design.md](../specs/2026-12-03-window-ledges-design.md)

## Global Constraints

- No OS permissions: on macOS read only `kCGWindowBounds`, `kCGWindowLayer`, `kCGWindowOwnerPID`, `kCGWindowAlpha`, `kCGWindowNumber` — never `kCGWindowName`; nothing requiring Screen Recording or Accessibility.
- No explanatory comments in code (user preference). Explanations go to commit messages and README.
- Every task updates `README.md` (Russian; state, structure table, decisions) in the same commit as the code.
- Frame timer stays timer-driven: 30 fps while anything moves, sprite rate at rest. Mac release CPU targets: rest on floor median ~3% (no worse than now), rest on a ledge median ≤ ~4%, riding a dragged window ~10% (short spikes acceptable).
- Single primary display; overlay = `workArea` of the primary display.
- `dart format` (page_width 120 already configured); `flutter analyze` clean; `flutter test` green before every commit.
- No `Co-Authored-By` or any Claude attribution in commits; push to `origin main` after each task (triggers the Windows Actions build).
- Running the app on the Mac: before every launch `pkill -f desktop_cat.app` and confirm `pgrep -f desktop_cat.app` is empty — exactly one instance; kill it as soon as the check ends. Temporary debug tweaks are never committed.
- Cat geometry (from `lib/cat/cat_geometry.dart`): `x` = center, `height` = paws above the floor (floor = bottom of the overlay); 144 px of frame above the paws; visible body ≈ 114 px wide (`catHitBoxLeft.width * catScale`).

## Review Focus

- Our own overlay, Dock, menu bar, desktop and taskbar never become ledges — the cat must not stand on the screen top or on an invisible window. → native filters in Task 3, checked on Mac by eye; Dart side drops any window whose rect equals the overlay rect (test in Task 2).
- The target window closes or is minimized while the cat is mid-leap → the cat must not freeze in the air; it lands and falls. → test in Task 5.
- Windows partially off-screen, maximized or fullscreen → no ledge at the screen top, segments clipped to the screen. → tests in Task 1.
- The window list is unavailable (channel missing, native error, Windows quirk) → the cat lives on the floor exactly as before, no crash, no exception spam. → test in Task 2.
- The cat is picked up from a ledge and dropped beside a window → falls past it to the floor; dropped across an edge → lands on it. → tests in Task 4.

---

### Task 1: Desktop windows and visible ledges

**Files:**
- Create: `lib/desktop/desktop_window.dart`, `lib/cat/ledges.dart`
- Modify: `lib/cat/cat_world.dart`
- Test: `test/cat/ledges_test.dart`

**Interfaces:**
- Produces:
  - `class DesktopWindow { const DesktopWindow(this.id, this.rect); final int id; final Rect rect; }` with `==`/`hashCode` by value.
  - `class Ledge { const Ledge({required this.windowId, required this.y, required this.left, required this.right}); final int windowId; final double y, left, right; bool contains(double x); }` with value equality. `contains(x)` is `left <= x && x <= right`.
  - `List<Ledge> visibleLedges(List<DesktopWindow> frontToBack, Size area)`, constants in `ledges.dart`: `minLedgeLength = 150.0`, `ledgeHeadroom = 144.0`, `minLedgeLift = 60.0`.
  - `CatWorld` gains `final List<DesktopWindow> windows` and `final List<Ledge> ledges`, both defaulting to `const []`; existing call sites keep compiling.

Algorithm for `visibleLedges` (decided here): for window `i`, start with `[rect.left, rect.right]` clipped to `[0, area.width]` at `y = rect.top`; subtract `[w.left, w.right]` of every window `j < i` with `w.top <= y && y <= w.bottom`; keep pieces with length ≥ `minLedgeLength`, `y >= ledgeHeadroom` and `y <= area.height - minLedgeLift`. Output order: windows front to back, pieces left to right.

- [ ] **Step 1: Write failing tests** in `test/cat/ledges_test.dart` (area `Size(1600, 1000)`):
  - single window `Rect.fromLTWH(200, 400, 600, 300)` → `[Ledge(windowId: 1, y: 400, left: 200, right: 800)]`.
  - a front window `Rect.fromLTWH(400, 300, 200, 400)` covering the middle of that edge → two pieces `200..400` and `600..800` for window 1, plus window 2's own ledge at y 300.
  - a front window whose bottom is above the edge (`Rect.fromLTWH(400, 100, 200, 250)`) does not cut it.
  - clipping: `Rect.fromLTWH(-100, 400, 500, 300)` → `left: 0, right: 400`; `Rect.fromLTWH(1400, 400, 600, 300)` → `left: 1400, right: 1600`.
  - dropped: piece of 149 px; top at 143 (maximized window at top 0 too); top at 941 (`1000 - 60 + 1`).
  - kept boundaries: top exactly 144; top exactly 940; length exactly 150.
  - `Ledge.contains` at both ends is true, just outside is false.
- [ ] **Step 2: Run** `flutter test test/cat/ledges_test.dart` → FAIL (missing library).
- [ ] **Step 3: Implement** the files above.
- [ ] **Step 4: Run** `flutter test` → all PASS; `flutter analyze` → No issues.
- [ ] **Step 5: README + commit + push.** README: structure table rows for the two new files. Commit "Compute visible window ledges".

---

### Task 2: Window watcher in Dart

**Files:**
- Create: `lib/desktop/window_watcher.dart`, `lib/desktop/window_channel.dart`
- Modify: `lib/cat/cat_stage.dart`, `lib/main.dart`, `lib/overlay_window.dart` (expose `Rect get bounds` of the overlay in global logical coords)
- Test: `test/desktop/window_watcher_test.dart`, `test/desktop/window_channel_test.dart`

**Interfaces:**
- Consumes: `DesktopWindow`, `visibleLedges`, `CatWorld.windows/ledges` (Task 1).
- Produces:
  - `enum WindowRate { idle, active, moving }` with periods 1000 ms / 50 ms / 33 ms (`Duration get period`).
  - `class WindowWatcher { WindowWatcher({required Future<List<DesktopWindow>> Function() fetch, required void Function(List<DesktopWindow>) onWindows}); WindowRate rate; void start(); void dispose(); }`. Fetches once immediately on `start`, then every `rate.period`; changing `rate` reschedules from now. Never has two fetches in flight: a tick while one is pending is skipped. A fetch that throws reports `const []` once (not again while errors repeat) and keeps polling.
  - `List<DesktopWindow> parseWindows(Object? raw, Rect overlay)` in `window_channel.dart`: `raw` is a `List` of `Map` with keys `id`, `left`, `top`, `width`, `height` (num). Output rects are shifted by `-overlay.topLeft`; entries that are malformed or whose rect equals the overlay rect (±1 px) are dropped.
  - `Future<List<DesktopWindow>> fetchDesktopWindows(Rect overlay)` — `MethodChannel('desktop_cat/windows').invokeMethod('list')` then `parseWindows`; `MissingPluginException`/`PlatformException` propagate (the watcher handles them).
  - `CatStage` gains `required WindowWatcher Function(void Function(List<DesktopWindow>) onWindows) createWindowWatcher`. On each snapshot it stores the windows and recomputes `ledges = visibleLedges(windows, _area)`; on area change it recomputes ledges from the stored windows. `_world()` passes both. Each tick it sets `watcher.rate = _cat.windowRate` (getter added in Task 4; in this task use `WindowRate.idle` constant until then).
  - `main.dart` wires `WindowWatcher(fetch: () => fetchDesktopWindows(overlay.bounds), onWindows: …)`; when `overlay` is null it passes `fetch: () async => const []`.

- [ ] **Step 1: Write failing tests**
  - watcher (`fake_async`): `start` fetches at 0 ms; at `idle` the next fetch is at 1000 ms; switching to `active` at 1200 ms → fetches at 1250, 1300 …; a fetch whose future is still pending when the next tick fires → no second call until it completes; fetch throwing three times → `onWindows` called once with `[]`, polling continues, a later success delivers the windows.
  - parse: two well-formed maps with overlay `Rect.fromLTWH(0, 25, 1600, 975)` → rects shifted up by 25; a map missing `width` is dropped; an entry equal to the overlay rect is dropped; `null` raw → `[]`.
- [ ] **Step 2: Run** the two test files → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test`, `flutter analyze` → green. On the Mac a debug run still works with no native channel yet (the watcher reports `[]` once; no repeated exception output in the console).
- [ ] **Step 5: README + commit + push.** Commit "Watch desktop windows from Dart".

---

### Task 3: Native window lists (macOS + Windows)

**Files:**
- Modify: `macos/Runner/MainFlutterWindow.swift` (channel lives here so no Xcode project edits are needed)
- Create: `windows/runner/window_list.cpp`, `windows/runner/window_list.h`
- Modify: `windows/runner/flutter_window.cpp`, `windows/runner/flutter_window.h`, `windows/runner/CMakeLists.txt` (add `window_list.cpp`; `dwmapi.lib` is already linked)

**Interfaces:**
- Consumes: channel contract from Task 2 — `desktop_cat/windows`, method `list`, result list of maps `{id, left, top, width, height}`, front to back, logical pixels, global coordinates with origin at the primary screen's top-left.
- Produces: the native side of that contract.
  - macOS: `CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)`; keep `kCGWindowLayer == 0`, `kCGWindowOwnerPID != getpid()`, `kCGWindowAlpha > 0`, bounds ≥ 100×50; `id` = `kCGWindowNumber`; bounds via `CGRect(dictionaryRepresentation:)`. Channel registered in `awakeFromNib` on `flutterViewController.engine.binaryMessenger`.
  - Windows: `EnumWindows` (already front to back); keep `IsWindowVisible`, not `IsIconic`, `DWMWA_CLOAKED == 0`, no `WS_EX_TOOLWINDOW`, other process (`GetWindowThreadProcessId` ≠ `GetCurrentProcessId`), class not `Progman`/`WorkerW`/`Shell_TrayWnd`, bounds ≥ 100×50 after scaling; rect from `DwmGetWindowAttribute(DWMWA_EXTENDED_FRAME_BOUNDS)` divided by `GetDpiForWindow(flutter top-level hwnd) / 96.0`; `id` = `HWND` as `int64_t`. `flutter::MethodChannel<flutter::EncodableValue>` with `StandardMethodCodec`, owned by `FlutterWindow`, created in `OnCreate` after `RegisterPlugins`.

- [ ] **Step 1: Implement the macOS side.**
- [ ] **Step 2: Mac check.** `flutter build macos`, one instance (see Global Constraints), with a temporary uncommitted `debugPrint` of the first three ledges in `CatStage` on each snapshot. Open two app windows, compare the printed `y/left/right` with their positions (e.g. via a screenshot crop of the top edges or by moving a window to a known spot). Expected: values match the visible top edges within ~2 px; no ledge for the menu bar, Dock or the overlay. Revert the debug print.
- [ ] **Step 3: Implement the Windows side.** It compiles only in Actions: push and wait for `gh run watch <id> --exit-status` → success. Fix compile errors until green.
- [ ] **Step 4: Run** `flutter test`, `flutter analyze` → green.
- [ ] **Step 5: README + commit + push.** README: what the native code reads, explicitly "без разрешений", and the Windows filters; add a Windows-checklist line "кот стоит ровно на крае окна". Commit "List desktop windows natively without permissions" (one or two commits; push after the last).

---

### Task 4: Standing on ledges: ride, fall, drop onto windows

**Files:**
- Modify: `lib/cat/cat.dart`, `lib/cat/activities.dart` (`Fall`, `Stroll` target), `lib/cat/cat_stage.dart` (rate from the cat)
- Test: `test/cat/ledge_ride_test.dart`

**Interfaces:**
- Consumes: `Ledge`, `DesktopWindow`, `CatWorld.windows/ledges` (Task 1); `WindowRate` (Task 2).
- Produces on `Cat`:
  - `int? ledgeId` (null = floor), `bool get onLedge`, `double ledgeTimeLeft` (set by `standOn`, counted down every update while on a ledge).
  - `void standOn(Ledge ledge, CatWorld world, {double? stay})` — sets `ledgeId`, `height = world.area.height - ledge.y`, clamps `x` into `[ledge.left + catHalfBody, ledge.right - catHalfBody]` (`catHalfBody = 57.0`, add to `cat_geometry.dart`), remembers the window's current rect for riding, sets `ledgeTimeLeft = stay ?? 60 + random.nextDouble() * 180`.
  - Riding, run at the start of `update` while `onLedge` and the activity is not `Held`, `Fall` or `Leap`: find the window by `ledgeId` in `world.windows`; if missing → `ledgeId = null` and `startActivity(Fall())`. Else shift `x` by the window's `left` delta and set `height` from its new `top`; if the window rect changed, set `ledgeMovedFor = 0.5`. Then find the ledge of that window in `world.ledges` that `contains(x)`; none → `ledgeId = null`, `Fall`; found → clamp `x` into it with `catHalfBody`.
  - `double ledgeMovedFor` counts down; `needsFastFrames` also true while `ledgeMovedFor > 0`.
  - `WindowRate get windowRate` → `moving` if `ledgeMovedFor > 0`; `active` if `onLedge` or the activity is `Held`, `Fall` or `Leap`; else `idle`.
  - `_strollTarget` on a ledge picks within the current ledge (same 150–350 px distance rule, bounds = ledge ± `catHalfBody`).
  - `Fall` lands on ledges: each step, with paws going from `before` to `after` height, choose the highest ledge with `contains(cat.x)` and `before >= h > after` where `h = area.height - ledge.y`; land there via `cat.standOn(ledge, world)`; otherwise the floor as now. `Fall` started from a ledge clears `ledgeId` first. `pickUp()` clears `ledgeId`.
  - The `Rest` countdowns (talk/hunt) are unchanged.

- [ ] **Step 1: Write failing tests** (area `Size(1600, 1000)`, window `DesktopWindow(7, Rect.fromLTWH(400, 500, 600, 300))`, worlds built with a helper that sets `ledges: visibleLedges(windows, area)`):
  - `standOn` puts paws at `height == 500` and clamps `x` from 390 to `457`.
  - riding: window moves to `Rect.fromLTWH(480, 460, 600, 300)` → after one update `x` shifted by +80, `height == 540`, `needsFastFrames` true, `windowRate == WindowRate.moving`; 0.6 s later with the window still → `needsFastFrames` false (resting), `windowRate == WindowRate.active`.
  - a different window moving does not move the cat.
  - window gone → `activity` is `Fall`, `onLedge` false; after 2 s `height == 0`.
  - a front window `DesktopWindow(8, Rect.fromLTWH(600, 450, 300, 400))` appears over the cat at x 700 → `Fall`.
  - drop onto a window: `pickUp`, drag so `x = 600`, `height = 700`, `drop` → lands with `ledgeId == 7`, `height == 500`; same at `x = 1200` → lands on the floor.
  - stroll on a ledge stays within `[457, 943]` over 30 s of updates.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test`, `flutter analyze` → green. Mac check (release, one instance): drop the cat onto a window edge — it stands on it; drag that window — the cat rides; minimize or close it — the cat falls; drop beside a window — it falls to the floor.
- [ ] **Step 5: README + commit + push.** Commit "Let the cat stand on window edges and ride them".

---

### Task 5: Leaping and the climbing schedule

**Files:**
- Modify: `lib/cat/activities.dart` (add `Leap`), `lib/cat/cat.dart` (`nextActivity`, pending leap)
- Test: `test/cat/leap_test.dart`, `test/cat/climb_test.dart`

**Interfaces:**
- Consumes: Task 4's `standOn`, `onLedge`, `ledgeTimeLeft`, riding.
- Produces:
  - `class Leap extends Activity { Leap({required double toX, required int? toLedge}); }` — anim `jump` (restarted at frame 0 on start like `Fall`). On `start` it reads the current height and target height (`toLedge == null` → 0, else `area.height - ledge.y` from the world at the first update), apex = `max(from, to) + 40`, gravity 2400 px/s², flight time from the two vertical legs, constant horizontal speed; `facing` toward `toX`. On arrival (`update` returns true): `toLedge == null` → floor (`height = 0`); else look the ledge up in `world.ledges` by window id with `contains(toX)` → `standOn`; missing → set `bool missed = true`, and `nextActivity` returns `Fall()` when `done is Leap && done.missed` (the cat falls from the arrival point, never freezes). Cancelled by `pickUp`/`pet` like other activities.
  - `Cat.pendingLeap` (`Leap?`): set together with a run-up `Stroll`; when that `Stroll` ends, `nextActivity` returns the pending leap; any `startActivity` other than that leap clears it.
  - `nextActivity` after `Rest`, in this order: talk (as now); hunt only when `!onLedge`; doze (as now); then
    - on the floor: if `world.ledges` is non-empty and `random.nextDouble() < climbChance` (`0.25`) → pick a ledge (`random.nextInt`), landing `x1 = left + catHalfBody + random.nextDouble() * (right - left - 2 * catHalfBody)`, run-up `x0 = x1 - side * (60 + random.nextDouble() * 60)` with `side` = sign of `x1 - cat.x` (or 1 if zero), clamped to the screen; return `Stroll(x0)` with `pendingLeap = Leap(toX: x1, toLedge: id)` (if `|x0 - cat.x| < 1` return the leap directly);
    - on a ledge: if `ledgeTimeLeft <= 0` → `Leap(toX: x ± (60..120) clamped to the screen, toLedge: null)`; else with `hopChance` (`0.2`) and another ledge whose nearest point is within `hopRange` (`400`) px of `x` → `Leap` onto a random point of it; else `Stroll` within the ledge.
  - Leaping down always targets the floor (the spec allows "пол или полка ниже"; the floor is enough here — a ledge below can still be reached via `hop`).

- [ ] **Step 1: Write failing tests**
  - leap: from floor x 300 to a ledge at y 500 (height 500) x 600 → arrives within 2 s with `ledgeId` set, `height == 500`, `x == 600`; the peak height seen during flight ≥ 540; from that ledge to the floor x 700 → `height == 0`, `onLedge` false; a ledge 900 px above the paws is still reached (no height limit).
  - leap target vanishes mid-flight (world without the window from the second update) → cat ends in `Fall`, then on the floor; never stays in `Leap` longer than the computed flight time + 0.2 s.
  - climb: `ScriptedRandom` with the rest roll → `climbChance` hit → `activity` is `Stroll` with `pendingLeap` set; after the stroll the activity is `Leap`; `pet()` during the run-up clears `pendingLeap`.
  - no ledges → behaves as before (stroll).
  - on a ledge with `huntIn <= 0` → no mouse spawns; after leaving to the floor and resting → hunt starts.
  - on a ledge with `ledgeTimeLeft` elapsed → next choice is a `Leap` to the floor.
  - hop: second ledge 300 px away and hop roll hit → `Leap` with that `toLedge`; a ledge 600 px away is never chosen.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test`, `flutter analyze` → green. Mac check (release, one instance, temporary uncommitted `climbChance = 1.0` and `ledgeTimeLeft` 20 s): the kitten walks to a window, jumps up in an arc, walks and sits on the edge, rides when the window is dragged, jumps down after ~20 s. Take 2–3 screenshots cropped to the area around the cat into the session scratchpad for the controller; delete any that show other windows' content after the controller looked. Revert the tweaks.
- [ ] **Step 5: README + commit + push.** Commit "Let the cat climb onto windows by itself".

---

### Task 6: Final pass

- [ ] **Step 1:** `flutter analyze` → No issues; `flutter test` → all pass.
- [ ] **Step 2:** `flutter build macos`, one instance at a time, sample `ps -o %cpu=` every 2 s for 2 minutes for: rest on the floor (no forcing), rest on a ledge (temporary forced climb + long `ledgeTimeLeft`), riding (drag a window for ~20 s by hand is not possible for an agent — instead force `ledgeMovedFor` to stay > 0 temporarily so the moving rate and 30 fps are exercised). Targets from Global Constraints. If worse, report numbers and the probable cause before changing anything.
- [ ] **Step 3:** README: "Текущее состояние" describes ledges (climbing, riding, falling, drop onto windows, no permissions), structure table matches `lib/` and the native files, "Планы" moves window walking out and keeps autostart next, Windows checklist gains: кот стоит на крае окна, залезает сам, едет с окном, падает при закрытии/сворачивании.
- [ ] **Step 4:** Commit, push, confirm the Windows Actions run is green.
