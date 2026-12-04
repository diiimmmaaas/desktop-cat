enum CatAnim {
  idle('idle.png', 8, 8, true),
  walk('walk.png', 12, 12, true),
  run('run.png', 8, 14, true),
  runningJump('running_jump.png', 3, 10, false),
  attack('attack.png', 8, 14, false),
  hurt('hurt.png', 4, 8, false),
  jump('jump.png', 3, 8, false),
  sleep('sleep.png', 2, 1.5, true);

  const CatAnim(this.file, this.frames, this.fps, this.loops);

  final String file;
  final int frames;
  final double fps;
  final bool loops;

  double get duration => frames / fps;

  int frameAt(double t) {
    final index = (t * fps).floor();
    if (loops) return index % frames;
    return index.clamp(0, frames - 1);
  }
}
