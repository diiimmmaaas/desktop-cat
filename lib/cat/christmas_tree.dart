import 'dart:math';
import 'dart:ui';

class Bauble {
  static const diameter = 14.0;
  static const thread = 8.4;
  static const swing = 0.35;
  static const _omega = 2 * pi / 1.2;
  static const _damping = 2.4;
  static const _step = 1 / 120;

  double angle = 0;
  double speed = 0;

  bool get still => angle.abs() < 0.01 && speed.abs() < 0.01;

  void push(double direction) => speed += direction.sign * swing * _omega;

  void update(double dt) {
    if (still) {
      angle = 0;
      speed = 0;
      return;
    }
    for (var left = dt; left > 0; left -= _step) {
      final h = min(left, _step);
      speed += (-_omega * _omega * angle - _damping * speed) * h;
      angle += speed * h;
    }
  }
}

class ChristmasTree {
  ChristmasTree({required this.x});

  static const size = Size(120, 168);
  static const hook = Offset(-48, -39.4);
  static const standOffset = -16.0;
  static const fadeSeconds = 0.5;

  final double x;
  final Bauble bauble = Bauble();
  double opacity = 0;
  double? _leaveIn;
  bool _leaving = false;

  double? get leavingIn => _leaveIn;

  bool get isGone => _leaving && opacity <= 0;

  bool get fading => _leaving ? opacity > 0 : opacity < 1;

  double get baubleX => x + hook.dx;

  double get playX => baubleX + standOffset;

  void update(double dt) {
    bauble.update(dt);
    final left = _leaveIn;
    if (left != null) {
      _leaveIn = left - dt;
      if (_leaveIn! <= 0) _leaving = true;
    }
    opacity = (opacity + (_leaving ? -dt : dt) / fadeSeconds).clamp(0.0, 1.0);
  }

  void leaveIn(double seconds) {
    final left = _leaveIn;
    if (left == null || seconds < left) _leaveIn = seconds;
  }

  void leaveNow() => _leaving = true;

  Rect rect(Size area) => Rect.fromLTWH(x - size.width / 2, area.height - size.height, size.width, size.height);

  Offset baubleCentre(Size area) {
    final length = Bauble.thread + Bauble.diameter / 2;
    final pivot = Offset(baubleX, area.height + hook.dy);
    return pivot + Offset(sin(bauble.angle), cos(bauble.angle)) * length;
  }
}
