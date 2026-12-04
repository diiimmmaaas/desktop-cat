# Own Bengal Cat Art Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace every xzany sprite with our own smooth Bengal cat (and mouse, tray and app icons) rendered from Blender by scripts in the repo, without changing the cat's behaviour.

**Architecture:** `art/cat.blend` holds the approved sitting model, head details and materials. Python scripts in `tool/cat_art/` (run inside headless Blender) build the rigged standing model, pose every frame and render PNG frames into `build/cat_frames/`. `tool/make_sprites.dart` packs those frames into the existing sheet files and regenerates icons. The app draws the denser sheets with smoothing; its geometry is unchanged.

**Tech Stack:** Blender 5.3 (bpy, EEVEE, numpy), Python 3 inside Blender, Dart + `package:image`, Flutter.

**Spec:** [docs/superpowers/specs/2026-12-04-own-cat-art-design.md](../specs/2026-12-04-own-cat-art-design.md)

## Global Constraints

- No explanatory comments in code (Python, Dart). README updated in the same task as the change it describes. Commits without Claude attribution.
- Logical frame 80×64, `catScale` 3, floor at row 48 (paws' lowest opaque row 47), cat faces left. Render density ×6: frame 480×384. Scene unit: 1 logical cell = 0.035 m; camera ortho, `ortho_scale = 80 * 0.035`, camera z = `16 * 0.035`.
- Animations, frame counts and fps exactly as `CatAnim` today: idle 8, walk 12, run 8, running_jump 3, attack 8, hurt 4, jump 3, sleep 2.
- Mouse: logical 16×12 per frame, 2 frames, render 96×72 per frame, faces left.
- Decoded memory of all cat sheets + mouse ≤ 40 MB.
- Blender binary: `/Applications/Blender.app/Contents/MacOS/Blender`. Frames go to `build/cat_frames/<anim>/NN.png` (two-digit index), not committed.
- Approved look must not drift: coat, face markings, ink outline and eye details come from the materials in `art/cat.blend`; scripts reuse them, never recreate colours by hand.

## Review Focus

- Crossfade between models (idle ↔ walk, walk ↔ jump): the cat must not jump sideways. Test: front edge (leftmost opaque column) of idle, walk and sleep frame 0 within 3 logical cells. (Task 4 test.)
- Grabbing: the cat sitting/walking/sleeping must stay inside the hit box `catHitBoxLeft` (20..58 × 16..48) so clicks on her land. Test: alpha bbox of idle, walk, sleep frames inside the box grown by 3 cells. (Task 4 test.)
- Floating or sunk paws: for idle, walk, sleep, attack, hurt the lowest opaque row of every frame is logical row 47 ±1. (Task 4 test.)
- Friend's 1× Windows monitor: the sheet is drawn at a third of its pixel size there; must look smooth, not jagged. Test: painters use `FilterQuality.medium`. (Task 5 test.)
- "z-z-z" and hearts drawn off the head: `_headX`/`_headTopY` must sit on the new head. Test: the pixel at (`_headX`, `_headTopY + 3`) of sleep frame 0 is opaque and the pixel 3 cells above `_headTopY` at `_headX` is transparent. (Task 5 test.)

---

### Task 1: Art source and headless pipeline (idle, sleep, walk)

**Files:**
- Create: `art/cat.blend` (from the spike file: keep scene `CatSpike` renamed `Sit`, its objects and materials; delete scene `CatRig` and the untouched default `Scene`)
- Create: `tool/cat_art/rig.py`, `tool/cat_art/sit.py`, `tool/cat_art/poses.py`, `tool/cat_art/render.py`
- Delete: `art/bengal_spike.blend`
- Modify: `.gitignore` (nothing new: `build/` is already ignored — verify)

**Interfaces:**
- Produces (`rig.py`, ported from the spike `rig.py` + `face.py`): `build(sit_scene) -> bpy.types.Scene` creates scene `Rig` with mesh `CatMesh`/`TailMesh`, armature `CatArm`, IK empties, head details copied from `Sit`, camera and sun per Global Constraints; materials `CoatRig`/`TailRig` are copies of `BengalCoat`/`BengalTail` with object coordinates swapped for attributes `rest`, `restN`, `tailS`, and head coordinates taken from the head empty. Pose helpers: `reset()`, `root(dx=0, dz=0, pitch=0)`, `planar(bone, deg, yaw=0)`, `front(tag, x, z=0.035, lift=0)`, `hind(tag, x, z=0.035, hock=(0.012, 0.095))`, `tail(*degs)`, `apply()`; `tag` is `'N'` (near, y=-0.065) or `'F'` (far, y=+0.065).
- Produces (`sit.py`): `prepare(sit_scene)` sets the same camera/sun/resolution as `Rig` and shifts the sitting model so its front edge (chest) lines up with the standing rig's within 3 cells; `pose(tail_sway=0.0, eyes='open'|'half'|'closed', head_tilt=0.0, breathe=0.0)`.
- Produces (`poses.py`): `ANIMS: dict[str, Anim]` with `Anim(model: str, frames: int, pose: Callable[[int, int], None])`, `model in {'sit', 'rig', 'mouse'}`; this task fills `idle`, `sleep`, `walk`.
- Produces (`render.py`): CLI `Blender -b art/cat.blend --python tool/cat_art/render.py -- [anim ...]` (no names = all); writes `build/cat_frames/<anim>/NN.png`, RGBA 480×384 (mouse 96×72), transparent background; prints one line per animation `<anim>: <n> frames`.

- [ ] **Step 1: Check the pipeline is missing:** `/Applications/Blender.app/Contents/MacOS/Blender -b art/cat.blend --python tool/cat_art/render.py -- idle` → Expected: error, `art/cat.blend` not found.
- [ ] **Step 2: Create `art/cat.blend`** from `art/bengal_spike.blend` as listed under Files (through the Blender MCP session or a one-off headless script), delete the spike file.
- [ ] **Step 3: Port `rig.py`** from the spike (`art/spike/rig.py`, `art/spike/face.py`; delete `art/spike/` once ported) with the interfaces above. The coat's head exclusion uses the head-shaped mask (`HeadLen > 1.12`), the rosette thresholds 0.6 / 0.46, the face layer from `face.add_face`. Front IK `pole_angle = pi`, hind `0`.
- [ ] **Step 4: Write `sit.py`.** Eyes: `'closed'` replaces each eye with a thin `Liner` arc (scale the eye, pupil and shine to height ~0.1 and keep the liner); `'half'` halves the height. `breathe` scales the body metaball elements' z by `1 + 0.015 * breathe`. Tail sway rotates the `CatTail` elements around the tail base in the side plane.
- [ ] **Step 5: Write `poses.py` for idle, sleep, walk.** idle: tail tip sway `sin(2πi/8)`, eyes `'closed'` on frame 5 and `'half'` on 4 and 6. sleep: eyes `'closed'`, head tilt −8°, breathe `+1` on frame 0 and `−1` on frame 1. walk: the spike's `walk(phase)` with `phase = i / 12`.
- [ ] **Step 6: Write `render.py`** per the interface.
- [ ] **Step 7: Run:** `/Applications/Blender.app/Contents/MacOS/Blender -b art/cat.blend --python tool/cat_art/render.py -- idle sleep walk` → Expected output lines `idle: 8 frames`, `sleep: 2 frames`, `walk: 12 frames`; `python3 -c "from PIL import Image; import glob; fs=sorted(glob.glob('build/cat_frames/*/*.png')); print(len(fs), {Image.open(f).size for f in fs})"` → `22 {(480, 384)}`.
- [ ] **Step 8: Show the user** a GIF of each of idle, sleep, walk (12 fps for walk, 8 for idle, 1.5 for sleep) on light and dark backgrounds; adjust poses until they accept.
- [ ] **Step 9: Commit** `art/cat.blend`, `tool/cat_art/` — message `Render the cat from our own Blender scene`.

---

### Task 2: Remaining rig animations

**Files:**
- Modify: `tool/cat_art/poses.py`

**Interfaces:**
- Consumes: pose helpers from `rig.py` (Task 1).
- Produces: `ANIMS` entries `run`, `running_jump`, `attack`, `hurt`, `jump` per the spec's table.

- [ ] **Step 1: run** (8 frames): rotary gallop — spine flex via `planar('spine_front', ±deg)` and `root(pitch=…)`, front and hind pairs alternating extended/gathered, both front paws off the floor in the extended phase, tail streaming back.
- [ ] **Step 2: running_jump** (3 frames): crouch (root dz −0.05, pitch −8), full stretch in the air (root dz +0.12, front paws reaching forward, hind back), landing on front paws (pitch −15).
- [ ] **Step 3: attack** (8 frames): standing; near front paw lifts (frames 1–2), strikes forward-down (3–4), holds (5), returns (6–7); head yaw follows the paw by ~20°.
- [ ] **Step 4: hurt** (4 frames): frame 0 any pose (it becomes the white flash in Task 4); frames 1–2 recoil back (root dx +0.04, pitch +6, head tilt back, ears flattened by rotating `EarR_r`/`EarL_r` back 35°); frame 3 standing.
- [ ] **Step 5: jump** (3 frames): crouch; push-off stretched upward (root pitch +20, hind legs extended); last frame legs dangling down-forward (it shows while held or falling).
- [ ] **Step 6: Render** `-- run running_jump attack hurt jump` → Expected lines with 8, 3, 8, 4, 3 frames.
- [ ] **Step 7: Show the user** GIFs at each animation's fps; adjust until accepted.
- [ ] **Step 8: Commit** `tool/cat_art/poses.py` — `Pose the run, jumps, attack and hurt`.

---

### Task 3: Toy mouse

**Files:**
- Modify: `art/cat.blend` (scene `Mouse`: small grey toy mouse, pink ears and nose, string tail, same ink outline and toon materials style), `tool/cat_art/poses.py`, `tool/cat_art/render.py`

**Interfaces:**
- Produces: `ANIMS['mouse']` with `model='mouse'`, 2 frames (legs/tail alternate), rendered 96×72 with camera `ortho_scale = 16 * 0.035`, floor at logical row 12 of 12 (lowest opaque row 11).

- [ ] **Step 1: Model the mouse** in scene `Mouse` (MCP session), body ~0.3 m long so it fills ~9 of 16 cells, facing left.
- [ ] **Step 2: Render** `-- mouse` → `mouse: 2 frames`, size (96, 72).
- [ ] **Step 3: Show the user** the mouse next to the cat; adjust until accepted.
- [ ] **Step 4: Commit** — `Add our own toy mouse`.

---

### Task 4: Pack sheets and icons

**Files:**
- Create: `tool/sprite_pack.dart`, `test/tool/sprite_pack_test.dart`, `test/sprites/cat_frames_test.dart`
- Modify: `tool/make_sprites.dart` (drop the pixel mouse and the sleep-from-idle code; pack from `build/cat_frames`; icons from the new idle frame 0), `test/assets_test.dart`
- Regenerate: `assets/sprites/cat/*.png`, `assets/sprites/mouse.png`, `assets/tray/*.png`, `macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png`, `windows/runner/resources/app_icon.ico`
- Delete: `assets/sprites/cat/License.txt`

**Interfaces:**
- Produces (`tool/sprite_pack.dart`): `img.Image packSheet(List<img.Image> frames)` (frames left to right, all must share one size, throws `ArgumentError` otherwise); `img.Image whiteFlash(img.Image frame)` (same alpha, RGB 255); `List<img.Image> loadFrames(String dir)` (sorted `NN.png`).

- [ ] **Step 1: Write failing tests** in `test/tool/sprite_pack_test.dart`: `packSheet` of three 4×3 frames → 12×3 with frame 1's pixel at x 4..7; mixed sizes → `throwsArgumentError`; `whiteFlash` keeps alpha and makes every opaque pixel (255,255,255).
- [ ] **Step 2: Run** `flutter test test/tool/sprite_pack_test.dart` → FAIL (file missing).
- [ ] **Step 3: Implement `tool/sprite_pack.dart`**, run the test → PASS.
- [ ] **Step 4: Rewrite `tool/make_sprites.dart`**: for each `CatAnim` file name, pack `build/cat_frames/<anim>` (hurt: frame 0 through `whiteFlash`); mouse from `build/cat_frames/mouse`; tray and app icons from idle frame 0 area-averaged down (tray: mac 36×36 black template with eyes cut out, win 32×32 colour; app: cat on the `#4F7CAC` plate). Run `dart run tool/make_sprites.dart`.
- [ ] **Step 5: Update `test/assets_test.dart`** sizes: idle 3840×384, walk 5760×384, run 3840×384, running_jump 1440×384, attack 3840×384, hurt 1920×384, jump 1440×384, sleep 960×384, mouse 192×72; tray sizes unchanged. Add a test that the summed `width*height*4` of those files is ≤ 40·1024·1024.
- [ ] **Step 6: Write `test/sprites/cat_frames_test.dart`** for the Review Focus items on the packed sheets, in logical cells (divide pixels by 6): front edge (leftmost opaque column) of idle, walk and sleep frame 0 within 3 cells of each other; bboxes of idle/walk/sleep frames inside `20-3..58+3 × 16-3..48`; lowest opaque row 47 ±1 for idle, walk, sleep, attack, hurt.
- [ ] **Step 7: Run** `flutter test` → all PASS (`app_icon_test` unchanged and green). If a geometry test fails, fix the pose/camera in `tool/cat_art`, re-render, re-pack.
- [ ] **Step 8: Commit** — `Pack our own cat into the sprite sheets and icons`.

---

### Task 5: Draw smoothly and finish

**Files:**
- Modify: `lib/cat/cat_painter.dart` (`FilterQuality.medium`, re-measured `_headX`, `_headTopY`), `lib/cat/mouse_painter.dart` (`FilterQuality.medium`), `README.md`
- Test: `test/cat/cat_painter_test.dart` (create)

**Interfaces:**
- Consumes: sheets from Task 4.
- Produces: `CatPainter.headX`, `CatPainter.headTopY` made public static consts (renamed from `_headX`, `_headTopY`) so the test can read them; `CatPainter.filter` and `MousePainter.filter` public static const `FilterQuality.medium`.

- [ ] **Step 1: Write failing tests:** `CatPainter.filter == FilterQuality.medium`, `MousePainter.filter == FilterQuality.medium`; sleep sheet frame 0 opaque at logical (`headX`, `headTopY + 3`) and transparent at (`headX`, `headTopY - 3`).
- [ ] **Step 2: Run** `flutter test test/cat/cat_painter_test.dart` → FAIL.
- [ ] **Step 3: Implement** the constants, use them in both painters, measure the new head from sleep frame 0.
- [ ] **Step 4: Run** `flutter test` → all PASS; `flutter analyze` → no issues.
- [ ] **Step 5: README:** drop xzany from the intro, the asset list and «Графика»; describe the Bengal and how to re-render (`Blender -b art/cat.blend --python tool/cat_art/render.py`, then `dart run tool/make_sprites.dart`); «Устройство» table gets `art/cat.blend`, `tool/cat_art/*`, `tool/sprite_pack.dart`; cat_painter row says «со сглаживанием»; Планы: remove the «в паке нет сна» note, keep loaf sleep and grooming as ideas; link spec and plan. Update memory `desktop-cat-decisions` (own art, xzany gone).
- [ ] **Step 6: Run the app** (`flutter run -d macos`) for the user to watch idle, walk, hunt (run, pounce, attack), petting, pick-up/drop (jump), sleep; fix what they flag.
- [ ] **Step 7: Commit** — `Draw the new cat smoothly and drop the xzany pack`.
