import 'package:desktop_cat/cat/cat_anim.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('looping anim advances one frame per 1/fps', () {
    expect(CatAnim.walk.frameAt(0), 0);
    expect(CatAnim.walk.frameAt(1 / 12 + 1e-9), 1);
  });

  test('looping anim wraps', () {
    expect(CatAnim.walk.frameAt(1.0 + 1e-9), 0);
  });

  test('one-shot anim clamps to last frame', () {
    expect(CatAnim.attack.frameAt(10), 7);
  });

  test('duration is frames over fps', () {
    expect(CatAnim.runningJump.duration, closeTo(0.3, 1e-9));
  });

  test('every anim names its file', () {
    expect(CatAnim.values.map((a) => a.file), [
      'idle.png',
      'walk.png',
      'run.png',
      'running_jump.png',
      'attack.png',
      'hurt.png',
      'jump.png',
      'sleep.png',
    ]);
  });
}
