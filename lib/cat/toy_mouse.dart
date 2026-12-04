import 'dart:math';
import 'dart:ui';

class ToyMouse {
  ToyMouse({required this.x, required this.direction, required this.random}) {
    _turnIn = _nextTurn();
  }

  static const speed = 140.0;
  static const fleeSpeed = 320.0;
  static const dodgeSpeed = 260.0;
  static const scale = 3.0;
  static const frame = Size(16, 12);
  static const width = 16 * scale;
  static const height = 12 * scale;
  static const fps = 8.0;

  final Random random;
  double x;
  double direction;
  bool fleeing = false;
  bool pinned = false;
  double time = 0;
  double _turnIn = 0;
  double _dodgeFor = 0;

  int get frameIndex => (time * fps).floor() % 2;

  void update(double dt, Size area) {
    time += dt;
    if (pinned) return;
    final currentSpeed = fleeing ? fleeSpeed : (_dodgeFor > 0 ? dodgeSpeed : speed);
    _dodgeFor = max(0, _dodgeFor - dt);
    x += direction * currentSpeed * dt;
    if (fleeing) return;
    _turnIn -= dt;
    final inside = x - width / 2 >= 0 && x + width / 2 <= area.width;
    if (_turnIn <= 0 && inside) {
      direction = -direction;
      _turnIn = _nextTurn();
    }
    if (x - width / 2 <= 0 && direction < 0) direction = 1;
    if (x + width / 2 >= area.width && direction > 0) direction = -1;
  }

  void flee(double awayFromX) {
    pinned = false;
    fleeing = true;
    direction = x >= awayFromX ? 1 : -1;
  }

  void dodge(double awayFromX) {
    direction = x >= awayFromX ? 1 : -1;
    _dodgeFor = 0.6;
    _turnIn = _nextTurn();
  }

  bool isGone(Size area) => fleeing && (x + width / 2 < 0 || x - width / 2 > area.width);

  Rect rect(Size area) => Rect.fromLTWH(x - width / 2, area.height - height, width, height);

  double _nextTurn() => 1.5 + random.nextDouble() * 1.5;
}
