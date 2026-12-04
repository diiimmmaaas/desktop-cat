# New Year Theme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A New Year theme for Desktop Cat: Santa hat in every animation, a tree that appears so the cat can bat its low bauble, snowfalls, New Year phrases, and a «Новогодняя тема» checkbox in the tray menu; shipped as v0.2.0.

**Architecture:** The theme is data (`CatTheme`): a cat sprite folder, extra phrases, "has tree", "has snow". Whether it is on comes from a pure function of the date and a saved user override (`ThemeOverride`, persisted with `shared_preferences` behind a small `ThemeStore` interface). A `ThemeController` owns the current theme as a `ValueNotifier<CatTheme>`; the tray toggles it and `CatStage` swaps sprite sets and starts/stops the tree and snow. Hat, tree and bauble are rendered by Blender scripts in the private `desktop-cat-art` repo, like the whiskers.

**Tech Stack:** Flutter 3.47.7, Dart, nativeapi 0.5.10, shared_preferences (new), `image` (dev), Blender 5.3 headless.

**Spec:** [docs/superpowers/specs/2026-12-04-new-year-theme-design.md](../specs/2026-12-04-new-year-theme-design.md)

## Global Constraints

- No explanatory comments in code.
- One new pub dependency only: `shared_preferences`.
- Commits: plain messages, no `Co-Authored-By` or "Generated with" lines. Art changes are committed in `~/desktop-cat-art`, app changes in `~/desktop-cat`.
- README.md (English and Russian halves) and `docs/development.md` updated in the same task as the behaviour they describe.
- Menu copy, exact: `Новогодняя тема`; menu order: «Спрятать кота», «Новогодняя тема», «Запускать при входе», separator, «Выйти».
- Season: 15 December to 14 January inclusive. A user click lasts until the next season change: the next 15 December or 15 January after the click.
- Ears never change: no rotation, scaling or splaying, in any pose, to fit the hat.
- Phrases, exact: `с наступающим!`, `мандаринку бы…`, `где мой подарок?`, `ёлочка!`, and `снег!` only while it is snowing.
- Tree and bauble never catch clicks; the cat is drawn over the tree.
- Snow CPU budget: at most +5 percentage points over the "sits" and "walks" medians in `docs/development.md` (release, Mac, 120 Hz, sample every 2 s for 2 minutes).
- No permissions (Screen Recording, Accessibility) of any kind.

## Review Focus

- Turning the theme off while the tree stands or it snows: both vanish at once, no hat on the next frame, no New Year phrase afterwards. (Task 9 test.)
- Hiding the cat during a tree visit or a snowfall, then showing her: no tree, no snow, cat on the floor. (Task 9 test.)
- Picking the cat up or pressing her mid-play: play stops, the tree leaves by its own timer, no stuck "fast frames". (Task 7 test.)
- The app starts with a saved override whose date has passed: the date decides, the stale override is ignored. (Task 1 test.)
- Theme flips while an animation is mid-frame: frame index carries over, no blank frame while the new sprite set loads. (Task 5 test.)

---

### Task 1: Season rule and saved choice

**Files:**
- Create: `lib/theme/new_year.dart`, `lib/theme/theme_store.dart`
- Modify: `pubspec.yaml` (add `shared_preferences`)
- Test: `test/theme/new_year_test.dart`, `test/theme/theme_store_test.dart`

**Interfaces:**
- Produces:
  - `bool inNewYearSeason(DateTime now)`
  - `DateTime nextSeasonChange(DateTime now)` — next 15 Dec or 15 Jan (midnight, local) strictly after `now`'s date.
  - `class ThemeOverride { const ThemeOverride({required bool on, required DateTime until}); final bool on; final DateTime until; }`
  - `bool newYearOn({required DateTime now, ThemeOverride? override})` — the override wins while `now.isBefore(override.until)`, else the season.
  - `abstract interface class ThemeStore { Future<ThemeOverride?> load(); Future<void> save(ThemeOverride value); }`
  - `class PrefsThemeStore implements ThemeStore` using `SharedPreferencesAsync`, keys `newYearOn` (bool) and `newYearUntil` (ISO-8601 string). A missing or unparsable value loads as `null`.

- [ ] **Step 1: Write failing tests in `test/theme/new_year_test.dart`**

```dart
test('season covers 15 Dec to 14 Jan', () {
  expect(inNewYearSeason(DateTime(2026, 12, 14, 23, 59)), isFalse);
  expect(inNewYearSeason(DateTime(2026, 12, 15)), isTrue);
  expect(inNewYearSeason(DateTime(2026, 12, 31, 23)), isTrue);
  expect(inNewYearSeason(DateTime(2027, 1, 1)), isTrue);
  expect(inNewYearSeason(DateTime(2027, 1, 14, 23, 59)), isTrue);
  expect(inNewYearSeason(DateTime(2027, 1, 15)), isFalse);
});

test('next season change', () {
  expect(nextSeasonChange(DateTime(2026, 12, 20)), DateTime(2027, 1, 15));
  expect(nextSeasonChange(DateTime(2026, 8, 3)), DateTime(2026, 12, 15));
  expect(nextSeasonChange(DateTime(2027, 1, 15, 10)), DateTime(2027, 12, 15));
  expect(nextSeasonChange(DateTime(2026, 12, 15)), DateTime(2027, 1, 15));
});

test('override wins until it expires', () {
  final off = ThemeOverride(on: false, until: DateTime(2027, 1, 15));
  expect(newYearOn(now: DateTime(2026, 12, 20), override: off), isFalse);
  expect(newYearOn(now: DateTime(2027, 1, 15), override: off), isFalse);
  expect(newYearOn(now: DateTime(2027, 12, 16), override: off), isTrue);
  final summer = ThemeOverride(on: true, until: DateTime(2026, 12, 15));
  expect(newYearOn(now: DateTime(2026, 8, 3), override: summer), isTrue);
  expect(newYearOn(now: DateTime(2026, 12, 20), override: summer), isTrue);
  expect(newYearOn(now: DateTime(2027, 1, 20), override: summer), isFalse);
});

test('a stale override is ignored', () {
  final stale = ThemeOverride(on: true, until: DateTime(2026, 1, 15));
  expect(newYearOn(now: DateTime(2026, 7, 1), override: stale), isFalse);
});
```

- [ ] **Step 2: Run** `flutter test test/theme/new_year_test.dart` — Expected: FAIL, `new_year.dart` missing.
- [ ] **Step 3: Implement `lib/theme/new_year.dart`.**
- [ ] **Step 4: Run** the same command — Expected: PASS.
- [ ] **Step 5: `flutter pub add shared_preferences`, then write `test/theme/theme_store_test.dart`**: round-trip `save`→`load` returns equal `on`/`until`; `load` with no keys returns `null`. Use `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty()` from `package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart` in `setUp` (add the platform interface as a dev dependency if the import needs it).
- [ ] **Step 6: Implement `PrefsThemeStore`; run** `flutter test test/theme` — Expected: PASS.
- [ ] **Step 7: Commit** `Decide the New Year theme from the date and a saved choice`.

### Task 2: Theme data and New Year phrases

**Files:**
- Create: `lib/theme/cat_theme.dart`
- Modify: `lib/cat/phrases.dart`, `lib/cat/cat.dart` (`_talk` passes theme lines and `snowing`)
- Test: `test/theme/cat_theme_test.dart`, `test/cat/phrases_test.dart`

**Interfaces:**
- Produces:
  - `enum CatTheme { normal, newYear }` with `String get spriteFolder` (`'cat'` / `'cat_new_year'`), `List<String> get lines` (`[]` / `newYearLines`), `bool get hasTree`, `bool get hasSnow`.
  - In `phrases.dart`: `const newYearLines = ['с наступающим!', 'мандаринку бы…', 'где мой подарок?', 'ёлочка!'];`, `const snowLine = 'снег!';`
  - `pickPhrase` gains `List<String> themeLines = const []` and `bool snowing = false`.
  - `Cat` gains `CatTheme theme = CatTheme.normal;` and `bool snowing = false;` (set by the stage).

- [ ] **Step 1: Write failing tests** in `test/cat/phrases_test.dart` (existing `ScriptedRandom` style):
  - with `themeLines: newYearLines` at hour 16, first roll `0.2` → result is in `newYearLines`; roll `0.8` → result is in `catLines`;
  - with `snowing: true` and a roll that picks a theme line, the candidate set is `[...newYearLines, snowLine]`; with `snowing: false`, `snowLine` is never returned (loop all `nextInt` positions);
  - the care line still wins after two hours regardless of theme;
  - existing morning/lunch/late tests unchanged.
- [ ] **Step 2: Run** `flutter test test/cat/phrases_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement.** Order in `pickPhrase`: care line → if `themeLines` non-empty and roll `< 0.5`, a theme line (plus `snowLine` when `snowing`) → existing time-of-day rule → `catLines`.
- [ ] **Step 4: Add `cat_theme_test.dart`**: folders `'cat'`/`'cat_new_year'`, `CatTheme.newYear.hasTree && hasSnow`, `CatTheme.normal` has neither and no lines.
- [ ] **Step 5: Run** `flutter test` — Expected: all PASS.
- [ ] **Step 6: Commit** `Add the New Year theme data and phrases`.

### Task 3: Tray checkbox and theme controller

**Files:**
- Create: `lib/theme/theme_controller.dart`
- Modify: `lib/app/tray_menu.dart`, `lib/main.dart`, `README.md`, `docs/development.md`
- Test: `test/theme/theme_controller_test.dart`

**Interfaces:**
- Consumes: Task 1 (`newYearOn`, `nextSeasonChange`, `ThemeOverride`, `ThemeStore`), Task 2 (`CatTheme`).
- Produces:
  - `class ThemeController { ThemeController({required ThemeStore store, required DateTime Function() clock}); Future<void> load(); ValueListenable<CatTheme> get theme; Future<void> toggle(); void refresh(); }`
    - `toggle()` saves `ThemeOverride(on: !current, until: nextSeasonChange(clock()))` and updates `theme`.
    - `refresh()` recomputes from `clock()` and the loaded override; called every minute from `main.dart` with a `Timer.periodic(const Duration(minutes: 1), ...)`.
  - `TrayMenu.create` gains `required ValueListenable<CatTheme> theme, required VoidCallback onToggleNewYear`. Label constant `newYearLabel = 'Новогодняя тема'`. Checkbox state is `theme.value == CatTheme.newYear`, set on `MenuOpenedEvent` and on every `theme` change.

- [ ] **Step 1: Write failing tests** with a fake `ThemeStore` (same fake style as `FakeLoginItem` in `test/app/autostart_test.dart`) and a mutable clock:
  - `load()` with nothing saved on 20 Dec → `newYear`; on 3 Aug → `normal`;
  - `toggle()` on 20 Dec → `normal`, store holds `on: false, until: 2027-01-15`;
  - after that, clock moves to 2027-12-16 and `refresh()` → `newYear`;
  - `toggle()` on 3 Aug → `newYear`, `until: 2026-12-15`;
  - `theme` notifies listeners exactly once per real change, not on a `refresh()` that changes nothing.
- [ ] **Step 2: Run** `flutter test test/theme/theme_controller_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement `ThemeController`; run** — Expected: PASS.
- [ ] **Step 4: Add the checkbox item to `TrayMenu`** after the hide item, wire it in `main.dart` (`PrefsThemeStore`, `await controller.load()` before `runApp`, the minute timer, pass `theme` and `onToggleNewYear: controller.toggle`). `CatStage` receives `theme` in Task 5; until then `main.dart` only feeds the tray.
- [ ] **Step 5: Manual check:** `flutter run -d macos`; the menu shows the items in the order from Global Constraints; clicking «Новогодняя тема» flips the tick; quit and relaunch keeps it.
- [ ] **Step 6: Docs:** README «The menu» / «Меню» describe the checkbox and the season rule in one or two sentences each; `docs/development.md` code map gets `lib/theme/*`.
- [ ] **Step 7: Run** `flutter analyze && flutter test` — Expected: no issues, all PASS.
- [ ] **Step 8: Commit** `Add a New Year theme checkbox to the tray menu`.

### Task 4: Santa hat in the art pipeline (user checkpoint)

**Files (in `~/desktop-cat-art`):**
- Create: `hat.py`
- Modify: `render.py` (theme flag), `sit.py`, `rig.py` (attach the hat like `whiskers.add`), `README.md`

**Interfaces:**
- Produces:
  - `hat.add(scene, head, suffix='')`, the same contract as `whiskers.add`; objects named `Hat*` so `whiskers.place`-style hiding works.
  - `render.py -- --theme new_year [anim ...]` writes to `build/cat_frames_new_year/<anim>/NN.png`; without the flag, output and objects are exactly as today (no hat objects created). `icon` and `tray` are never rendered with the hat.

- [ ] **Step 1: Build the hat** with a dark outline the same way as the whiskers (a slightly larger dark shape directly behind, offset away from the camera along +Y, in `place`). Red close to `#C8302E`, trim and pompom cream like `CreamMat`. It sits on the crown between the ears, tilted slightly sideways and back, the tip with the pompom hanging to one side.
- [ ] **Step 2: Verify the ears are untouched:** a script that renders `idle` frame 0 and `walk` frame 0 with and without `--theme new_year` and compares the ear objects' world matrices — Expected: identical.
- [ ] **Step 3: Render a close-up and two poses** (`icon`-scale close-up of `idle` frame 0, `walk` frame 2, `attack` frame 2) into the scratchpad; open them for the user.
- [ ] **Step 4: STOP — user checkpoint.** The user accepts the hat look or asks for changes; iterate Steps 1–3 until accepted. Do not render the full set before acceptance.
- [ ] **Step 5: Commit in `desktop-cat-art`** `Add a Santa hat for the New Year theme`.

### Task 5: New Year sprite set in the app

**Files:**
- Modify: `tool/make_sprites.dart` (also packs `build/cat_frames_new_year` into `assets/sprites/cat_new_year/`), `pubspec.yaml` (asset folder), `lib/sprites/sprite_library.dart`, `lib/cat/cat_stage.dart`, `lib/main.dart`, `test/sprites/cat_frames_test.dart`, `test/sprites/sprite_library_test.dart`, `test/cat/cat_stage_test.dart`
- Create: `assets/sprites/cat_new_year/*.png` (generated)

**Interfaces:**
- Consumes: Task 2 `CatTheme.spriteFolder`, Task 3 `ThemeController.theme`, Task 4 render flag.
- Produces:
  - `SpriteLibrary.load(AssetBundle bundle, {CatTheme theme = CatTheme.normal})`
  - `Future<void> SpriteLibrary.useTheme(AssetBundle bundle, CatTheme theme)` — loads the new set fully, then swaps and disposes the old images; `CatTheme get theme`.
  - `CatStage` gains `required ValueListenable<CatTheme> theme`; on change it awaits `useTheme`, then sets `cat.theme`.

- [ ] **Step 1: Render and pack:** from `~/desktop-cat`, run Blender with `--theme new_year`, then `dart run tool/make_sprites.dart`. Expected: `assets/sprites/cat_new_year/` has the same eight file names as `assets/sprites/cat/`; `git diff --stat assets/sprites/cat` shows no change.
- [ ] **Step 2: Parametrize `cat_frames_test.dart`** over both folders; every existing check runs for `cat_new_year` too. If the hat pushes a frame above `catArtBox`, first shrink or tilt the hat (back to Task 4 Step 1); only if that fails, raise `catArtTop` for all sets and update these tests.
- [ ] **Step 3: Run** `flutter test test/sprites` — Expected: PASS.
- [ ] **Step 4: Write failing tests:**
  - `sprite_library_test.dart`: after `useTheme(rootBundle, CatTheme.newYear)` the sheets come from `cat_new_year` (frame counts equal, `theme == newYear`), and back.
  - `cat_stage_test.dart`: flipping the `theme` notifier mid-walk keeps `cat.anim` and the frame index, and the stage paints a frame on every pump during the switch (no empty paint).
- [ ] **Step 5: Implement, run** `flutter test` — Expected: PASS.
- [ ] **Step 6: Manual check:** toggling the tray item puts the hat on and takes it off within a second.
- [ ] **Step 7: Commit** `Switch the cat to her New Year sprites with the theme`.

### Task 6: Tree and bauble art

**Files:**
- Create in `~/desktop-cat-art`: `tree.py` (builds scene `Tree` procedurally in the cat's style: dark outline, three tiers, static garland lights, a few baubles, a star; plus the separate low bauble)
- Modify in `~/desktop-cat-art`: `poses.py` (anims `tree` and `bauble`, model `tree`), `render.py`, `README.md`
- Modify: `tool/make_sprites.dart` (writes `assets/sprites/tree.png`, `assets/sprites/bauble.png`), `test/assets_test.dart`
- Create: `lib/cat/christmas_tree.dart` with only the measured constants below in `ChristmasTree` and `Bauble`; Task 7 adds the behaviour.

**Interfaces:**
- Produces (in `lib/cat/christmas_tree.dart`, used by Tasks 7–9), measured from the renders and `attack.png`:
  - `static const Size ChristmasTree.size` — on-screen points, about 1.6 × the sitting cat's height (around 120 × 168).
  - `static const Offset ChristmasTree.hook` — where the bauble's thread hangs from, relative to the tree's bottom-centre, on the tree's left side.
  - `static const double Bauble.diameter` (around 12) and `static const double Bauble.thread`.
  - `static const double ChristmasTree.standOffset` — the cat's `x` minus the bauble's `x` when she stands left of the tree, facing right, so that `attack` frame 2's raised front paw lands on the bauble.
  - Density as for the cat: 2 image pixels per on-screen point.

- [ ] **Step 1: Measure the paw** in `assets/sprites/cat/attack.png` frame 2: the front paw tip's position relative to the frame's floor point and centre, converted to points (`col / 6 + catArtLeft`, `row / 6 + catArtTop`, × `catScale` relative to `catFloorRow` and the frame centre). Expected: roughly 27 points above the floor (spec). Record both numbers.
- [ ] **Step 2: Build and render the tree and bauble**; the hook height and thread length put the bauble's centre at the measured paw height.
- [ ] **Step 3: Pack and add an asset test:** `tree.png` and `bauble.png` exist and decode, sizes equal `size × 2` and `diameter × 2` (± 2 px).
- [ ] **Step 4: Show the user** the tree with the cat standing beside it at `attack` frame 2 (a composite in the scratchpad). Proceed on acceptance.
- [ ] **Step 5: Commit** both repos: `Add the New Year tree and bauble`.

### Task 7: Tree, bauble and the play activity

**Files:**
- Create: `lib/cat/christmas_tree.dart`
- Modify: `lib/cat/activities.dart` (`PlayWithTree`), `lib/cat/cat.dart` (scheduling)
- Test: `test/cat/christmas_tree_test.dart`, `test/cat/play_with_tree_test.dart`

**Interfaces:**
- Consumes: Task 2 `Cat.theme`, Task 6 constants.
- Produces:
  - `class Bauble { double angle = 0; double speed = 0; void push(double direction); void update(double dt); bool get still; }` — damped pendulum; `push` adds about 0.35 rad of swing in `direction`; `still` when `|angle| < 0.01 && |speed| < 0.01`.
  - `class ChristmasTree { ChristmasTree({required double x}); final double x; final Bauble bauble; double opacity; void update(double dt); void leaveIn(double seconds); void leaveNow(); bool get isGone; Rect rect(Size area); Offset baubleCentre(Size area); double get playX; }` — fades in and out over 0.5 s; `playX = baubleX + standOffset`.
  - `Cat` gains `ChristmasTree? tree;` and `double treeIn = 900;`; `treeIn` counts down only in `Rest`, like `huntIn`; reset to 600–1200.
  - `class PlayWithTree extends Activity` — phases: notice 0.5 s (idle, facing the tree) → walk to `playX` → 2–4 `attack`s, pushing the bauble once per attack when `animTime` reaches frame 2 (`2 / CatAnim.attack.fps`), with a 0.6–1.0 s idle between attacks → done; on done the tree gets `leaveIn(30 + 30 * random)`. `cancel` calls `tree.leaveIn(...)` the same way.
  - In `nextActivity` (Rest branch, after the hunt check): `if (theme.hasTree && treeIn <= 0 && !onLedge && mouse == null) return _treeTime(world)`. The hunt check gains `&& tree == null`. After a finished `PlayWithTree`, return `Talk` with a New Year line half the time.
  - Tree position: `|treeX − cat.x|` between `area.width / 4` and `area.width / 2`, the tree fully inside the screen with at least 100 points to each edge, and room for the cat on its left; if no such spot exists, skip this visit (reset `treeIn`).

- [ ] **Step 1: Write failing `christmas_tree_test.dart`:** a pushed bauble swings to the pushed side first, then is `still` within 6 s; opacity goes 0 → 1 in 0.5 s and back to 0 after `leaveNow()`, then `isGone`; `rect` sits on the floor (`bottom == area.height`).
- [ ] **Step 2: Write failing `play_with_tree_test.dart`** (style of `test/cat/hunt_test.dart`, `ScriptedRandom`):
  - Rest with `treeIn = 0`, theme `newYear` → `PlayWithTree`, `tree` placed per the position rule;
  - theme `normal` → never a tree even when `treeIn <= 0`;
  - on a ledge → no tree;
  - while `tree != null` no hunt starts even if `huntIn <= 0`;
  - the cat walks to `playX`, faces right, plays `attack` 2–4 times, the bauble gets exactly one push per attack;
  - `pickUp()` mid-play → activity `Held`, the tree has a leave timer, `needsFastFrames` false once the tree is still and not fading;
  - after the play and the leave timer, `tree == null`.
- [ ] **Step 3: Run** `flutter test test/cat` — Expected: FAIL.
- [ ] **Step 4: Implement.** `needsFastFrames` is also true while the tree fades or the bauble is not `still`.
- [ ] **Step 5: Run** `flutter test` — Expected: PASS.
- [ ] **Step 6: Commit** `Let the cat play with the New Year tree`.

### Task 8: Draw the tree and bauble

**Files:**
- Create: `lib/cat/tree_painter.dart`
- Modify: `lib/sprites/sprite_library.dart` (`tree`, `bauble` sheets, loaded with the New Year set and released with it), `lib/cat/cat_stage.dart`
- Test: `test/cat/cat_stage_test.dart`, `test/cat/tree_painter_test.dart`

**Interfaces:**
- Consumes: Task 7 `ChristmasTree`, Task 5 `SpriteLibrary.useTheme`.
- Produces: `TreePainter({required ui.Image tree, required ui.Image bauble, required ChristmasTree model})`; draws the tree at `opacity`, the thread as a 1-point dark line from `hook` to the bauble, and the bauble rotated about `hook` by `bauble.angle`.

- [ ] **Step 1: Write failing tests:** the stage paints the tree layer below the cat (`find.byType` order in the `Stack`), wrapped in `IgnorePointer`; `_hitRects()` never includes the tree; `TreePainter.shouldRepaint` is false when angle and opacity are unchanged.
- [ ] **Step 2: Implement; run** `flutter test` — Expected: PASS.
- [ ] **Step 3: Manual check** with a debug-only shortcut removed before commit (or temporarily `treeIn = 5`): the tree fades in, the cat walks over, bats the bauble, it swings, the tree fades out.
- [ ] **Step 4: Commit** `Draw the New Year tree and its swinging bauble`.

### Task 9: Snow, theme off, hide

**Files:**
- Create: `lib/cat/snowfall.dart`, `lib/cat/snow_painter.dart`
- Modify: `lib/cat/cat_stage.dart`, `docs/development.md`, `README.md`
- Test: `test/cat/snowfall_test.dart`, `test/cat/cat_stage_test.dart`

**Interfaces:**
- Produces:
  - `class Snowfall { Snowfall({required Random random, required double seconds}); void update(double dt, Size area); List<Flake> get flakes; bool get isOver; double get intensity; }` — intensity rises over the first fifth of `seconds`, falls over the last fifth; at most 100 flakes; flakes 2–5 points in diameter, falling 20–45 points/s with a slow sideways sway; a flake past the bottom is dropped, never piled.
  - Stage scheduling: `snowIn` counts real seconds (900–1800) while the theme has snow and the cat is visible; a snowfall lasts 60–120 s; `cat.snowing` mirrors it.
  - Snow advances on the stage's own tick. While snowing the rest frame is 50 ms (20 fps) instead of 125 ms; moving stays 33 ms.
  - `SnowPainter` is a `CustomPainter` with `repaint:` a `ChangeNotifier` the stage ticks, inside its own `RepaintBoundary`, under `IgnorePointer`, at the bottom of the `Stack`. Flakes are white circles with a soft grey shadow.

- [ ] **Step 1: Write failing `snowfall_test.dart`:** flake count never exceeds 100; intensity 0 at start and end, peak mid-way; `isOver` after `seconds`; no flake has `y > area.height` after an update.
- [ ] **Step 2: Write failing stage tests:**
  - theme `normal` → no snowfall ever, rest frame stays 125 ms;
  - while snowing, the rest timer period is 50 ms; after the snowfall it goes back to 125 ms;
  - turning the theme off mid-snow and mid-tree-visit: snow gone and `cat.tree == null` on the next pump, sprites back to `cat/`;
  - hide then show during snow and a tree visit: neither is present, cat on the floor;
  - `CatPainter` does not repaint because snow advanced.
- [ ] **Step 3: Run** `flutter test` — Expected: FAIL.
- [ ] **Step 4: Implement; run** `flutter test` — Expected: PASS.
- [ ] **Step 5: Measure CPU** (release, as in `docs/development.md`) for "sits during snow" and "walks during snow". Expected: within +5 points of the existing medians. If over, in this order: drop the flake shadow, cap at 40 flakes, rest frame 66 ms (15 fps); if still over, snowfall every 30–45 min for 60 s, and record the numbers.
- [ ] **Step 6: Docs:** README «What she does» / «Что она умеет» get the New Year paragraph; `docs/development.md` gets behaviour, art files, CPU numbers.
- [ ] **Step 7: Commit** `Add snowfalls to the New Year theme`.

### Task 10: Release v0.2.0

**Files:**
- Modify: `pubspec.yaml` (`version: 0.2.0+2`), `README.md` (download names), `docs/development.md`

- [ ] **Step 1: Run** `flutter analyze && flutter test` — Expected: no issues, all PASS.
- [ ] **Step 2: Live check with the user** on macOS: hat on/off from the tray, a tree visit (temporarily short `treeIn` in a debug build only), a snowfall; the user accepts.
- [ ] **Step 3: Build the dmg** with `tool/make_dmg.sh`, rename to `DesktopCat-0.2.0.dmg`.
- [ ] **Step 4: Commit, tag `v0.2.0`, push the tag**; `gh release create v0.2.0 --verify-tag` with English + Russian notes like v0.1.0 and the dmg; wait for the Windows workflow to attach `DesktopCat-Setup-0.2.0.exe` and verify both assets are listed.
- [ ] **Step 5: Install** the new build into `/Applications`, unregister dev builds from Launch Services as before.
- [ ] **Step 6: Ask the user to have the friend check Windows** (hat, tray checkbox, tree, snow).
