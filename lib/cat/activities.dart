import 'dart:math';

import 'cat.dart';
import 'cat_anim.dart';
import 'cat_world.dart';
import 'ledges.dart';
import 'phrases.dart';
import 'toy_mouse.dart';

abstract class Activity {
  static const lookRange = 250.0;

  CatAnim get anim;

  void start(Cat cat) => cat.play(anim);

  bool update(Cat cat, CatWorld world, double dt);

  void cancel(Cat cat) {}

  void faceCursor(Cat cat, CatWorld world) {
    final cursor = world.cursor;
    if (cursor == null) return;
    final gap = cursor.dx - cat.x;
    if (gap != 0 && gap.abs() <= lookRange) cat.facing = gap.sign;
  }
}

class Rest extends Activity {
  Rest(this.seconds);

  double seconds;

  @override
  CatAnim get anim => CatAnim.idle;

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    faceCursor(cat, world);
    seconds -= dt;
    return seconds <= 0;
  }
}

class Stroll extends Activity {
  Stroll(this.targetX);

  static const speed = 70.0;

  double targetX;

  @override
  CatAnim get anim => CatAnim.walk;

  @override
  void start(Cat cat) {
    if (targetX != cat.x) cat.facing = targetX > cat.x ? 1 : -1;
    super.start(cat);
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    final step = speed * dt;
    if ((targetX - cat.x).abs() <= step) {
      cat.x = targetX;
      return true;
    }
    cat.facing = targetX > cat.x ? 1 : -1;
    cat.x += step * cat.facing;
    return false;
  }
}

class Petted extends Activity {
  Petted({this.purr = false}) : _left = purr ? Cat.purrDuration : Cat.petDuration;

  final bool purr;
  double _left;

  @override
  CatAnim get anim => CatAnim.idle;

  @override
  void start(Cat cat) {
    super.start(cat);
    if (purr) cat.speech = purrLine;
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    _left -= dt;
    if (_left > 0) return false;
    cancel(cat);
    return true;
  }

  @override
  void cancel(Cat cat) {
    if (purr) cat.speech = null;
  }
}

class Talk extends Activity {
  Talk(this.text, this.seconds);

  final String text;
  double seconds;

  @override
  CatAnim get anim => CatAnim.idle;

  @override
  void start(Cat cat) {
    super.start(cat);
    cat.speech = text;
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    faceCursor(cat, world);
    seconds -= dt;
    if (seconds > 0) return false;
    cancel(cat);
    return true;
  }

  @override
  void cancel(Cat cat) => cat.speech = null;
}

class Doze extends Activity {
  Doze(this.seconds);

  double seconds;

  @override
  CatAnim get anim => CatAnim.sleep;

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    seconds -= dt;
    return seconds <= 0;
  }
}

class Held extends Activity {
  static const _frame = 1;

  @override
  CatAnim get anim => CatAnim.jump;

  @override
  void start(Cat cat) {
    super.start(cat);
    _hold(cat);
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    _hold(cat);
    return false;
  }

  void _hold(Cat cat) => cat.animTime = (_frame + 0.5) / anim.fps;
}

class Fall extends Activity {
  static const gravity = 2400.0;

  double _velocity = 0;

  @override
  CatAnim get anim => CatAnim.jump;

  @override
  void start(Cat cat) {
    cat.ledgeId = null;
    super.start(cat);
    cat.animTime = 0;
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    _velocity += gravity * dt;
    final before = cat.height;
    final after = before - _velocity * dt;
    Ledge? landing;
    for (final ledge in world.ledges) {
      if (!ledge.contains(cat.x)) continue;
      final top = world.area.height - ledge.y;
      if (before >= top && top > after && (landing == null || ledge.y < landing.y)) landing = ledge;
    }
    if (landing != null) {
      cat.standOn(landing, world);
      return true;
    }
    cat.height = after;
    if (after > 0) return false;
    cat.height = 0;
    return true;
  }
}

class Leap extends Activity {
  Leap({required this.toX, required this.toLedge, this.stay});

  static const apexMargin = 40.0;
  static const apexSlope = 0.25;

  final double toX;
  final int? toLedge;
  final double? stay;
  bool missed = false;

  double _fromX = 0;
  double _fromHeight = 0;
  double _toHeight = 0;
  double _apex = 0;
  double _riseTime = 0;
  double _flightTime = 0;
  double _elapsed = 0;
  bool _resolved = false;

  @override
  CatAnim get anim => CatAnim.jump;

  @override
  void start(Cat cat) {
    cat.ledgeId = null;
    _fromX = cat.x;
    _fromHeight = cat.height;
    if (toX != cat.x) cat.facing = toX > cat.x ? 1 : -1;
    super.start(cat);
    cat.animTime = 0;
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    if (!_resolved) _resolve(world);
    _elapsed += dt;
    if (_elapsed < _flightTime) {
      final progress = _elapsed / _flightTime;
      cat.x = _fromX + (toX - _fromX) * progress;
      final offset = _elapsed < _riseTime ? _riseTime - _elapsed : _elapsed - _riseTime;
      cat.height = _apex - 0.5 * Fall.gravity * offset * offset;
      return false;
    }
    cat.x = toX;
    cat.height = _toHeight;
    final id = toLedge;
    if (id == null || missed) return true;
    for (final ledge in world.ledges) {
      if (ledge.windowId == id && ledge.contains(toX)) {
        cat.standOn(ledge, world, stay: stay == null ? null : stay! - _flightTime);
        return true;
      }
    }
    missed = true;
    return true;
  }

  void _resolve(CatWorld world) {
    _resolved = true;
    final id = toLedge;
    var target = 0.0;
    var found = id == null;
    if (id != null) {
      for (final ledge in world.ledges) {
        if (ledge.windowId == id && ledge.contains(toX)) {
          target = world.area.height - ledge.y;
          found = true;
        }
      }
    }
    if (!found) missed = true;
    _toHeight = target;
    _apex = max(_fromHeight, _toHeight) + max(apexMargin, apexSlope * (toX - _fromX).abs());
    _riseTime = sqrt(2 * (_apex - _fromHeight) / Fall.gravity);
    _flightTime = _riseTime + sqrt(2 * (_apex - _toHeight) / Fall.gravity);
  }
}

enum _HuntPhase { notice, chase, strike, stunned, watch }

class Hunt extends Activity {
  static const runSpeed = 220.0;
  static const pounceSpeed = 500.0;
  static const pounceRange = 120.0;
  static const swipeRange = 50.0;
  static const missChance = 0.3;
  static const noticeSeconds = 0.5;
  static const stunSeconds = 1.0;

  _HuntPhase _phase = _HuntPhase.notice;
  double _left = noticeSeconds;
  bool _hit = false;
  bool caught = false;

  @override
  CatAnim get anim => CatAnim.idle;

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    final mouse = cat.mouse;
    if (mouse == null) return true;
    if (mouse.fleeing && _phase != _HuntPhase.watch) {
      _phase = _HuntPhase.watch;
      cat.play(CatAnim.idle);
    }
    if (mouse.x != cat.x) cat.facing = mouse.x > cat.x ? 1 : -1;
    switch (_phase) {
      case _HuntPhase.notice:
        _left -= dt;
        if (_left <= 0) _chase(cat);
      case _HuntPhase.chase:
        final distance = (mouse.x - cat.x).abs();
        if (distance <= swipeRange) {
          _strike(cat, mouse, CatAnim.attack);
        } else if (distance <= pounceRange) {
          _strike(cat, mouse, CatAnim.runningJump);
        } else {
          _approach(cat, mouse, runSpeed * dt);
        }
      case _HuntPhase.strike:
        if (cat.anim == CatAnim.runningJump) _approach(cat, mouse, pounceSpeed * dt);
        _left -= dt;
        if (_left > 0) return false;
        if (_hit) {
          cat.mouse = null;
          caught = true;
          return true;
        }
        _phase = _HuntPhase.stunned;
        _left = stunSeconds;
        cat.play(CatAnim.hurt);
      case _HuntPhase.stunned:
        _left -= dt;
        if (_left <= 0) _chase(cat);
      case _HuntPhase.watch:
        break;
    }
    return false;
  }

  @override
  void cancel(Cat cat) {
    if (cat.mouse != null) cat.scareMouse();
  }

  void _chase(Cat cat) {
    _phase = _HuntPhase.chase;
    cat.play(CatAnim.run);
  }

  void _strike(Cat cat, ToyMouse mouse, CatAnim strike) {
    _phase = _HuntPhase.strike;
    _left = strike.duration;
    cat.play(strike);
    _hit = cat.random.nextDouble() >= missChance;
    if (_hit) {
      mouse.pinned = true;
    } else {
      mouse.dodge(cat.x);
    }
  }

  void _approach(Cat cat, ToyMouse mouse, double step) {
    final gap = mouse.x - cat.x;
    cat.x += gap.sign * (gap.abs() < step ? gap.abs() : step);
  }
}

enum _PlayPhase { notice, walk, bat, pause }

class PlayWithTree extends Activity {
  static const noticeSeconds = 0.5;
  static const pushFrame = 2;

  _PlayPhase _phase = _PlayPhase.notice;
  double _left = noticeSeconds;
  int _batsLeft = 0;
  bool _pushed = false;
  bool finished = false;

  @override
  CatAnim get anim => CatAnim.idle;

  @override
  void start(Cat cat) {
    super.start(cat);
    _batsLeft = 2 + cat.random.nextInt(3);
  }

  @override
  bool update(Cat cat, CatWorld world, double dt) {
    final tree = cat.tree;
    if (tree == null) return true;
    switch (_phase) {
      case _PlayPhase.notice:
        if (tree.x != cat.x) cat.facing = tree.x > cat.x ? 1 : -1;
        _left -= dt;
        if (_left <= 0) {
          _phase = _PlayPhase.walk;
          cat.play(CatAnim.walk);
        }
      case _PlayPhase.walk:
        final gap = tree.playX - cat.x;
        final step = Stroll.speed * dt;
        if (gap.abs() > step) {
          cat.facing = gap.sign;
          cat.x += gap.sign * step;
          return false;
        }
        cat.x = tree.playX;
        cat.facing = 1;
        _bat(cat);
      case _PlayPhase.bat:
        if (!_pushed && cat.animTime >= pushFrame / CatAnim.attack.fps) {
          _pushed = true;
          tree.bauble.push(cat.facing);
        }
        if (cat.animTime < CatAnim.attack.duration) return false;
        _batsLeft--;
        if (_batsLeft <= 0) {
          finished = true;
          tree.leaveIn(30 + 30 * cat.random.nextDouble());
          return true;
        }
        _phase = _PlayPhase.pause;
        _left = 0.6 + 0.4 * cat.random.nextDouble();
        cat.play(CatAnim.idle);
      case _PlayPhase.pause:
        _left -= dt;
        if (_left <= 0) _bat(cat);
    }
    return false;
  }

  @override
  void cancel(Cat cat) {
    if (finished) return;
    cat.tree?.leaveIn(30 + 30 * cat.random.nextDouble());
  }

  void _bat(Cat cat) {
    _phase = _PlayPhase.bat;
    _pushed = false;
    cat.play(CatAnim.attack);
  }
}
