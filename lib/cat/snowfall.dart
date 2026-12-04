import 'dart:math';
import 'dart:ui';

class Flake {
  Flake({required this.x, required this.y, required this.size, required this.speed, required this.phase});

  final double x;
  double y;
  final double size;
  final double speed;
  final double phase;
  double drift = 0;

  double get dx => x + drift;
}

class Snowfall {
  Snowfall({required this.random, required this.seconds});

  static const maxFlakes = 100;
  static const _minSpeed = 20.0;
  static const _maxSpeed = 45.0;
  static const _sway = 10.0;

  final Random random;
  final double seconds;
  final List<Flake> flakes = [];
  double _time = 0;
  double _due = 0;

  double get intensity {
    final edge = seconds / 5;
    if (edge <= 0) return 0;
    return min(_time / edge, (seconds - _time) / edge).clamp(0.0, 1.0);
  }

  bool get isOver => _time >= seconds && flakes.isEmpty;

  void update(double dt, Size area) {
    _time += dt;
    for (final flake in flakes) {
      flake.y += flake.speed * dt;
      flake.drift = sin(_time * 0.9 + flake.phase) * _sway;
    }
    flakes.removeWhere((f) => f.y > area.height);
    if (area.height <= 0) return;
    final fallSeconds = area.height / ((_minSpeed + _maxSpeed) / 2);
    _due += dt * intensity * maxFlakes / fallSeconds;
    while (_due >= 1) {
      _due -= 1;
      if (flakes.length >= maxFlakes) continue;
      flakes.add(
        Flake(
          x: random.nextDouble() * area.width,
          y: 0,
          size: 2 + random.nextDouble() * 3,
          speed: _minSpeed + random.nextDouble() * (_maxSpeed - _minSpeed),
          phase: random.nextDouble() * 2 * pi,
        ),
      );
    }
  }
}
