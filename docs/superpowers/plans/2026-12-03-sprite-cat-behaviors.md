# Sprite Cat and Behaviors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the code-drawn placeholder cat with the xzany pixel sprites and add activities: stroll, sit, talk in a bubble, doze, hunt a toy mouse, turn toward the cursor, plus petting and drag/fall on sprites.

**Architecture:** Pure-Dart cat model (`Cat` + activities) driven by `update(dt, world)` with injected `Random` and time, rendered by a sprite `CustomPainter` inside the existing full-screen transparent overlay. Click capture is decided in one place from the cursor position and hit rects; the cursor comes from forwarded hover events, or from polling where forwarding is unavailable (Windows fallback).

**Tech Stack:** Flutter 3.47.7 / Dart 3.13, `window_manager` 0.6.0, `nativeapi` 0.5.10, `flutter_test`, `image` (dev only, sprite generator).

**Spec:** [docs/superpowers/specs/2026-12-03-desktop-cat-behaviors-design.md](../specs/2026-12-03-desktop-cat-behaviors-design.md)

## Global Constraints

- No explanatory comments in code (user preference). Explanations go to commit messages and README.
- Every task updates `README.md` (state, structure table, decisions) in the same commit as the code.
- Frame timer stays timer-driven: 30 fps while anything moves, sprite rate (8 fps) at rest. Release CPU on Mac must not exceed the prototype: ~2.5% at rest, ~10% walking.
- Sprites: frame 80×64, one row per sheet, cat faces **left**, paws bottom row 47 (floor at y = 48), drawn ×3 with `FilterQuality.none`.
- Sprites live in the private repo under `assets/sprites/` with the pack's `License.txt`.
- Single primary display; overlay bounds = `DisplayManager.getPrimary().workArea`.
- `dart format` with `page_width: 120` (already in `analysis_options.yaml`); `flutter analyze` clean; `flutter test` green before every commit.
- No `Co-Authored-By` lines in commits (user's request); push to `origin main` after each task (triggers the Windows build).

## Review Focus

- Screen edges: cat never leaves `[0, area.width]`, the bubble is clamped inside the screen, a hunt ends when the mouse leaves the screen. → tests in Tasks 4, 5, 7.
- Interrupting: picking the cat up or petting it mid-talk / mid-doze / mid-hunt cancels that activity, clears speech, and makes the mouse flee. → tests in Tasks 5, 6, 7.
- Time jumps (Mac sleep/wake, a stalled timer): `dt` is clamped to 0.1 s so the cat doesn't teleport or skip whole activities. → test in Task 4.
- Work area shrinks (Dock resized, resolution change): cat is pulled back inside on the next update. → test in Task 4.
- Click-through must never stick "on": after a drag ends with the cursor off the cat, clicks pass through again. → test in Task 1.

---

### Task 1: Click capture from cursor position, with polling fallback

The prototype toggles click capture from `MouseRegion.onEnter/onExit`. That only works while the OS forwards mouse moves to an ignoring window, which is unverified on Windows. Move the decision to one pure function fed by a cursor source.

**Files:**
- Create: `lib/input/click_capture.dart`
- Create: `lib/input/cursor_tracker.dart`
- Modify: `lib/overlay_window.dart`, `lib/cat/cat_stage.dart`, `lib/main.dart`, `pubspec.yaml` (dev_dependency `fake_async`, so the import doesn't trip `depend_on_referenced_packages`)
- Test: `test/input/click_capture_test.dart`, `test/input/cursor_tracker_test.dart`

**Interfaces:**
- Produces:
  - `bool shouldCaptureClicks({required Offset? cursor, required Iterable<Rect> hitRects, required bool dragging})`
  - `class CursorTracker { CursorTracker({required bool forwardsMouseMoves, required Offset? Function() poll, required void Function(Offset) onCursor, Duration pollEvery = const Duration(milliseconds: 100)}); void start(); void reportHover(Offset local); void dispose(); }`
  - `OverlayWindow`: `bool get forwardsMouseMoves` (from `window.isMouseMoveForwardingEnabled` after the first `setIgnoreMouseEvents`), `Offset? cursorInWindow()` (`DisplayManager.instance.getCursorPosition()` minus `window.bounds` top-left).
  - `CatStage` gets `required CursorTracker Function(void Function(Offset)) createCursorTracker` instead of relying on `MouseRegion` enter/exit for capture. `MouseRegion` stays only for the grab cursor.

- [ ] **Step 1: Write failing tests**

```dart
test('captures when cursor inside a hit rect', () {
  expect(shouldCaptureClicks(cursor: const Offset(15, 15), hitRects: [const Rect.fromLTWH(10, 10, 20, 20)], dragging: false), isTrue);
});
test('passes through when cursor outside all rects', () {
  expect(shouldCaptureClicks(cursor: const Offset(5, 5), hitRects: [const Rect.fromLTWH(10, 10, 20, 20)], dragging: false), isFalse);
});
test('captures while dragging even off the cat', () {
  expect(shouldCaptureClicks(cursor: const Offset(500, 500), hitRects: const [], dragging: true), isTrue);
});
test('passes through again after drag ends off the cat', () {
  expect(shouldCaptureClicks(cursor: const Offset(500, 500), hitRects: [const Rect.fromLTWH(10, 10, 20, 20)], dragging: false), isFalse);
});
test('unknown cursor passes through', () {
  expect(shouldCaptureClicks(cursor: null, hitRects: [const Rect.fromLTWH(10, 10, 20, 20)], dragging: false), isFalse);
});
```

`cursor_tracker_test.dart` (use `fakeAsync` from `package:fake_async`):
- `forwarding tracker reports hover and never polls`: `poll` throws if called; `reportHover(Offset(3,4))` → `onCursor` got `Offset(3,4)`; elapse 1 s → no poll.
- `fallback tracker polls every 100 ms`: `forwardsMouseMoves: false`, `poll` returns successive offsets; elapse 350 ms → `onCursor` called 3 times with those offsets; `dispose()` → no further calls.
- `fallback tracker skips null polls`: `poll` returns null → `onCursor` not called.

- [ ] **Step 2: Run tests, expect failures** — `flutter test test/input` → FAIL (files missing).

- [ ] **Step 3: Implement** `click_capture.dart`, `cursor_tracker.dart`, the two `OverlayWindow` members, and in `CatStage`: a root `Listener(onPointerHover:, onPointerMove:)` that calls `tracker.reportHover(event.localPosition)`; on every cursor update and every frame recompute `shouldCaptureClicks(cursor, [catHitRect], dragging)` and call `onInteractiveChanged` only on change.

- [ ] **Step 4: Run tests** — `flutter test` → PASS; `flutter analyze` → No issues.

- [ ] **Step 5: Manual Mac check** — `flutter run -d macos`: clicks pass through beside the cat, hover shows grab cursor, click pets, drag/drop works, after dropping with cursor off the cat clicks pass through.

- [ ] **Step 6: README + commit + push**, then download the Windows artifact from Actions and give the user/friend the Windows checklist (pass-through, hover, pet, drag, right-click quit). If on Windows the cat can't be grabbed while `forwardsMouseMoves` is true, record that in README and switch Windows to polling (`forwardsMouseMoves: Platform.isWindows ? false : …`). If polled coordinates are off by the display scale, divide by `PlatformDispatcher.instance.views.first.devicePixelRatio`.

---

### Task 2: Sprite assets and generator

**Files:**
- Create: `assets/sprites/cat/{idle,walk,run,running_jump,attack,hurt,jump}.png`, `assets/sprites/cat/License.txt` (copied from `~/Desktop/FREE_Cat 2D Pixel Art.zip`: `IDLE`, `WALK`, `RUN`, `RUNNING JUMP`, `ATTACK 1`, `HURT`, `JUMP`)
- Create: `tool/make_sprites.dart`, outputs `assets/sprites/cat/sleep.png`, `assets/sprites/mouse.png`
- Modify: `pubspec.yaml` (`flutter: assets: [assets/sprites/cat/, assets/sprites/]`, dev_dependency `image`)
- Test: `test/assets_test.dart`

**Interfaces:**
- Produces: asset paths above. `sleep.png`: 2 frames of 80×64 built from `idle.png` frame 0, eyes replaced by a closed-eye line in the pack's darkest outline color, frame 2 differs by a 1-px breathing change. `mouse.png`: 2 frames of 16×12, gray toy mouse facing left (body `#8A8A8A`, outline `#4A4A4A`, ear and tail `#E89AA0`), feet on the bottom row.

- [ ] **Step 1: Write failing test** — `assets_test.dart` loads every PNG via `rootBundle` + `decodeImageFromList` and asserts sizes: idle 640×64, walk 960×64, run 640×64, running_jump 240×64, attack 640×64, hurt 320×64, jump 240×64, sleep 160×64, mouse 32×12.
- [ ] **Step 2: Run** `flutter test test/assets_test.dart` → FAIL.
- [ ] **Step 3: Copy pack files, write `tool/make_sprites.dart`, run** `dart run tool/make_sprites.dart`.
- [ ] **Step 4: Run** test → PASS. Look at both generated PNGs upscaled ×8 (e.g. `ffmpeg -i x.png -vf scale=iw*8:ih*8:flags=neighbor`) and fix until they read as "sleeping kitten" and "toy mouse".
- [ ] **Step 5: README (assets section) + commit + push.**

---

### Task 3: Sprite player

**Files:**
- Create: `lib/sprites/sprite_sheet.dart`, `lib/sprites/sprite_library.dart`, `lib/cat/cat_anim.dart`, `lib/cat/cat_geometry.dart`
- Test: `test/sprites/sprite_sheet_test.dart`, `test/cat/cat_anim_test.dart`, `test/cat/cat_geometry_test.dart`

**Interfaces:**
- Produces:
  - `enum CatAnim { idle, walk, run, runningJump, attack, hurt, jump, sleep }` with `String file`, `int frames`, `double fps`, `bool loops`, `double get duration`, `int frameAt(double t)` (loops wrap, one-shots clamp to last frame). Values: idle 8/8/loop, walk 12/12/loop, run 8/14/loop, runningJump 3/10/once, attack 8/14/once, hurt 4/8/once, jump 3/8/once, sleep 2/1.5/loop.
  - `class SpriteSheet { SpriteSheet(ui.Image image, int frameCount); Rect frameRect(int index); }` frame width = `image.width / frameCount`.
  - `class SpriteLibrary { static Future<SpriteLibrary> load(AssetBundle bundle); SpriteSheet cat(CatAnim anim); SpriteSheet get mouse; }`
  - `cat_geometry.dart`: `const catScale = 3.0; const catFrame = Size(80, 64); const catFloorRow = 48.0; const catHitBoxLeft = Rect.fromLTRB(20, 16, 58, 48);` and `Rect catFrameRect({required double x, required double height, required Size area})` (x = horizontal center of the frame on screen; bottom of frame row 48 sits `height` px above `area.height`), `Rect catHitRect({required double x, required double height, required double facing, required Size area})` (hit box mirrored around the frame center when `facing > 0`).

- [ ] **Step 1: Write failing tests**
  - `frameAt`: `CatAnim.walk.frameAt(0) == 0`, `frameAt(1/12) == 1`, `frameAt(1.0) == 0` (wraps); `CatAnim.attack.frameAt(10) == 7` (clamps); `CatAnim.runningJump.duration == 0.3`.
  - `SpriteSheet.frameRect(2)` on a 240×64 image with 3 frames == `Rect.fromLTWH(160, 0, 80, 64)` (build the image with `ui.PictureRecorder`).
  - `catFrameRect(x: 200, height: 0, area: Size(1000, 800))` == `Rect.fromLTWH(80, 800 - 144, 240, 192)`.
  - `catHitRect(... facing: -1 ...)` left == 80 + 20*3; with `facing: 1` left == 80 + (80-58)*3.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test` → PASS.
- [ ] **Step 5: README + commit + push.**

---

### Task 4: Cat core on sprites (rest, stroll, pet, drag, fall, transitions)

Rewrite `Cat` around activities and switch rendering to sprites. After this task the app does what the prototype did, but with the pixel cat.

**Files:**
- Rewrite: `lib/cat/cat.dart`, `lib/cat/cat_painter.dart`, `lib/cat/cat_stage.dart`
- Create: `lib/cat/cat_world.dart`, `lib/cat/activities.dart`
- Modify: `lib/main.dart` (await `SpriteLibrary.load(rootBundle)` before `runApp`)
- Create: `test/support/scripted_random.dart`
- Test: `test/cat/cat_test.dart`

**Interfaces:**
- Consumes: `CatAnim`, `SpriteLibrary`, `catFrameRect`, `catHitRect` (Task 3); `shouldCaptureClicks`, `CursorTracker` (Task 1).
- Produces:
  - `class CatWorld { const CatWorld({required Size area, required DateTime now, required Duration uptime, Offset? cursor, double userIdleSeconds = 0}); }`
  - `abstract class Activity { CatAnim get anim; bool update(Cat cat, CatWorld world, double dt); void cancel(Cat cat) {} }` (`update` returns true when finished).
  - `class Cat` fields read by the painter/stage: `CatAnim anim`, `double animTime`, `CatAnim? fadingFrom`, `double fadeTime`, `double x`, `double height`, `double facing` (−1 left, 1 right), `String? speech`, `double heartsFor`, `Activity activity`. Methods: `Cat({required Random random, double x = 240})`, `void update(double dt, CatWorld world)` (clamps `dt` to 0.1), `void play(CatAnim anim)` (starts a 0.15 s cross-fade from the previous anim), `void startActivity(Activity a)` (cancels the current one), `void pet()`, `void pickUp()`, `void drag(Offset delta, Size area)`, `void drop()`, `bool get needsFastFrames`, `Rect hitRect(Size area)`.
  - Activities in `activities.dart`: `Rest(seconds)` (idle), `Stroll(targetX)` (walk at 70 px/s), `Petted()` (idle + `heartsFor = 1.6`), `Held()` (jump frame 1), `Fall()` (gravity 2400 px/s², jump frames, lands → `Rest`).
  - Next-activity choice after one finishes: `Rest(5..15 s)` and `Stroll(150..500 px away, flipped if it would leave the screen)` alternate; Tasks 5–7 add their own entries.
  - `needsFastFrames` is true for walk, run, jump, attack, runningJump, hurt, any cross-fade in progress, hearts showing, or a mouse present; false for idle, sleep and talk without fades.

- [ ] **Step 1: Write failing tests** (`ScriptedRandom implements Random` returns queued `nextDouble`/`nextBool` values, default 0.5/false):
  - `stroll ends in rest at the target`: start `Stroll(400)` from x 240, update 0.1 s steps for 3 s → `x == 400`, `anim == CatAnim.idle`.
  - `stays inside when the area shrinks`: x 900, update with area width 600 → `x + catFrame.width*catScale/2 <= 600`.
  - `dt is clamped`: during `Stroll`, `update(30, world)` moves at most 7 px.
  - `play cross-fades`: `play(walk)` from idle → `fadingFrom == idle`; after 0.15 s `fadingFrom == null`.
  - `pick up interrupts anything and drop falls to floor`: during Stroll `pickUp()`, `drag(Offset(0,-300))` → `height == 300`, `anim == jump`; `drop()` then update 1 s → `height == 0`, activity is `Rest`.
  - `pet shows hearts`: `pet()` → `heartsFor == 1.6`, `anim == idle`.
  - `needsFastFrames` false after 1 s of `Rest` with no hearts, true during `Stroll`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement model and activities.**
- [ ] **Step 4: Painter**: `CatPainter({required SpriteLibrary sprites, required Cat cat})` draws the current frame of `cat.anim` into `catFrameRect`, mirrored when `facing > 0`; during a fade draws `fadingFrom` at opacity `1 - fadeTime/0.15` underneath; hearts above the hit rect as in the prototype. Delete the code-drawn cat.
- [ ] **Step 5: Stage**: hit rect from `cat.hitRect(area)`, gesture detector sized to that rect, timer at 30 fps when `needsFastFrames`, else 8 fps; pass `CatWorld(now: DateTime.now(), uptime: since start, cursor: last cursor, userIdleSeconds: since last cursor move or click)`.
- [ ] **Step 6: Run** `flutter test` → PASS; `flutter run -d macos`: kitten walks, sits looking at you, pets, drags, falls. Measure release CPU (`flutter build macos`, `ps -o %cpu`): rest ≤ ~3%, walking ≤ ~10%.
- [ ] **Step 7: README + commit + push.**

---

### Task 5: Talking with a speech bubble

**Files:**
- Create: `lib/cat/phrases.dart`, `lib/cat/speech_bubble.dart`
- Modify: `lib/cat/activities.dart` (add `Talk`), `lib/cat/cat.dart` (talk scheduling, purr on pet), `lib/cat/cat_stage.dart` (bubble overlay)
- Test: `test/cat/phrases_test.dart`, `test/cat/talk_test.dart`, `test/cat/speech_bubble_test.dart`

**Interfaces:**
- Produces:
  - `phrases.dart`:
    - `const catLines = ['мяу', 'мрр', 'погладь меня', 'мне скучно'];`
    - `const caughtLine = 'поймал!'; const purrLine = 'мрр…';`
    - `const morningLine = 'доброе утро'; const lunchLine = 'обед?'; const lateLine = 'уже поздно, иди спать'; const careLine = 'ты давно сидишь, разомнись';`
    - `String pickPhrase({required DateTime now, required Duration uptime, required Duration? sinceCareLine, required Random random})`: care line first if `uptime >= 2h` and (`sinceCareLine == null` or `>= 1h`); otherwise, when the hour has a time line (6–11 morning, 12–14 lunch, 0–5 late), that line with probability 0.5; otherwise a random `catLines` entry.
  - `Talk(text, seconds)`: idle, sets `cat.speech`, clears it on finish or cancel.
  - Scheduling: talk countdown 600–900 s, counted only while the cat is resting; when it hits zero the next activity after the current `Rest` is `Talk(pickPhrase(...), 4.5)`.
  - `pet()` also shows `purrLine` for 2 s with probability 0.3.
  - `SpeechBubble({required String text})` widget: white rounded box, dark 2-px outline, tail pointing down, max 2 lines, max width 220. The stage puts it 8 px above the hit rect, centered on it, clamped to `[8, area.width - 8 - bubbleWidth]`. The bubble is not a hit rect.

- [ ] **Step 1: Write failing tests**
  - phrases: uptime 3 h, sinceCare null → `careLine`; uptime 3 h, sinceCare 30 min, hour 8, random 0.2 → `morningLine`; hour 8, random 0.8 → one of `catLines`; hour 16 → one of `catLines`; hour 2, random 0.2 → `lateLine`.
  - talk: countdown forced to 0 → after the current Rest the activity is `Talk`, `speech` is non-null for 4.5 s, then null; `pickUp()` mid-talk → `speech == null`.
  - bubble: widget test pumps the stage with the cat at x = 30 on a 400-px-wide area and checks the bubble's left ≥ 8; at x = 390 checks its right ≤ 392.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test` → PASS; on Mac temporarily shorten the countdown and watch a bubble appear above the kitten near both screen edges.
- [ ] **Step 5: README + commit + push.**

---

### Task 6: Dozing

**Files:**
- Modify: `lib/cat/activities.dart` (add `Doze`), `lib/cat/cat.dart` (doze choice, wake on pet), `lib/cat/cat_painter.dart` (z-z-z)
- Test: `test/cat/doze_test.dart`

**Interfaces:**
- Produces: `Doze(seconds)` plays `CatAnim.sleep`, `bool get isDozing` on `Cat`. When a `Rest` ends, the cat dozes instead of strolling with probability 0.3 if `world.now.hour` is 0–5 or `world.userIdleSeconds >= 300`, else 0.05; doze lasts 60–180 s. Painter draws three "z" letters drifting up-right from the head while dozing. `pet()` during `Doze` wakes the cat (cross-fade to idle) and shows hearts.

- [ ] **Step 1: Write failing tests**: at 02:00 with random 0.2 after Rest → `isDozing`; at 15:00, idle 0, random 0.2 → strolls; at 15:00, `userIdleSeconds` 400, random 0.2 → dozes; `pet()` while dozing → `!isDozing`, `heartsFor > 0`; doze of 60 s ends in `Rest`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test` → PASS; check on Mac with a forced doze: closed eyes, breathing, z-z-z; a click wakes the kitten.
- [ ] **Step 5: README + commit + push.**

---

### Task 7: Mouse hunt

**Files:**
- Create: `lib/cat/toy_mouse.dart`
- Modify: `lib/cat/activities.dart` (add `Hunt`), `lib/cat/cat.dart` (hunt countdown, `mouse`), `lib/cat/cat_painter.dart` or new `lib/cat/mouse_painter.dart`, `lib/cat/cat_stage.dart` (mouse hit rect and tap)
- Test: `test/cat/toy_mouse_test.dart`, `test/cat/hunt_test.dart`

**Interfaces:**
- Produces:
  - `class ToyMouse { ToyMouse({required double x, required double direction, required Random random}); double x; double direction; bool fleeing; void update(double dt, Size area); void flee(double awayFromX); bool isGone(Size area); Rect rect(Size area); }`. Runs at 140 px/s, reverses direction every 1.5–3 s while inside the screen, flees at 320 px/s toward the nearer edge away from `awayFromX`; drawn at ×3 (48×36) on the floor; gone when fully off-screen.
  - `Cat.mouse` (`ToyMouse?`), `void spawnMouse(Size area)` (from the screen edge farther from the cat, heading inward), `void scareMouse()` (mouse flees, hunt ends when it's gone).
  - `Hunt` sequence: notice (turn toward the mouse, idle 0.5 s) → run toward it at 220 px/s → within 120 px: `runningJump` (or `attack` if within 50 px) → catch if the distance after the move is < 40 px and `random.nextDouble() >= 0.3`; on a miss `hurt` for 1 s, then chase again; on a catch remove the mouse and `Talk(caughtLine, 3)`.
  - Hunt countdown 600–1200 s, counted while resting. `pickUp()` or `pet()` during a hunt cancels it and calls `scareMouse()`.
  - Stage: mouse rect is a hit rect while the mouse exists; tapping it calls `scareMouse()`.

- [ ] **Step 1: Write failing tests**
  - toy mouse: stays inside while not fleeing over 30 s of updates; after `flee` it is gone within 10 s; `rect` sits on the floor.
  - hunt: scripted random with catch → within 20 s `mouse == null` and `speech == caughtLine`; first roll a miss → `anim == hurt` seen before the catch; `scareMouse()` mid-hunt → the hunt ends once the mouse is gone, cat back to `Rest`; `pickUp()` mid-hunt → `mouse!.fleeing`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test` → PASS; on Mac force a hunt: the mouse runs, the kitten chases and pounces, sometimes misses, clicking the mouse scares it away.
- [ ] **Step 5: README + commit + push.**

---

### Task 8: Turn toward the cursor

**Files:**
- Modify: `lib/cat/cat.dart` or `lib/cat/activities.dart` (`Rest`, `Talk`)
- Test: `test/cat/look_at_cursor_test.dart`

**Interfaces:**
- Produces: while in `Rest` or `Talk`, if `world.cursor` is within 250 px horizontally of the cat's x, `facing` becomes the sign toward the cursor (no change when exactly above). Not in `Doze`, `Hunt`, `Held`, `Fall`, `Stroll`.

- [ ] **Step 1: Write failing tests**: resting at x 500, cursor (650, y) → `facing == 1`; cursor (350, y) → `facing == -1`; cursor (900, y) → unchanged; dozing with cursor nearby → unchanged.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test` → PASS; Mac check: move the mouse around the sitting kitten, it turns.
- [ ] **Step 5: README + commit + push.**

---

### Task 9: Final pass

- [ ] **Step 1:** `flutter analyze` → No issues; `flutter test` → all pass.
- [ ] **Step 2:** `flutter build macos`, run the release app for 2 minutes, sample `ps -o %cpu` every 2 s: rest ≤ ~3%, walking/hunt ≤ ~10%. If worse, report numbers and the probable cause before changing anything.
- [ ] **Step 3:** README: "Текущее состояние" lists every behavior, structure table matches `lib/`, the "Планы" section moves done items out.
- [ ] **Step 4:** Commit, push, confirm the Windows Actions run is green; hand the user the Windows checklist from Task 1 plus: bubble, doze, hunt.
