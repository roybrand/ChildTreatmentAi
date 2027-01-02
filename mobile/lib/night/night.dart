import 'dart:math' as math;

import 'hack.dart';

enum NightBeat { near, hurt, hacked, missed, boom, drive, ray, rayFire, arrive, boss, open, shut, crash, done, scout, fence }

enum NightPhase { run, wave, boss, done }

/// A drone of a group, or one of the locks on the shield of the keeper. Its place is a point with whole numbers.
class Drone {
  Drone(this.at, this.wait, {this.friend = false, this.lock = false});

  final (int, int) at;
  final bool friend, lock;

  /// How long until it comes.
  double wait;
  double come = 0;
  double hp = full;
  bool cracked = false, gone = false;

  static const full = 40.0;
  double x = 15, y = 4;
  bool get there => come >= 1;
}

class Scout {
  Scout(this.x, this.base, this.turn);
  double x;
  final double base, turn;
  double y = 4;
  bool gone = false;
}

/// A wall of light with a gap in it.
class Fence {
  Fence(this.x, this.gap);
  double x;
  final double gap;
  bool passed = false, broken = false;
  static const half = 1.45;
}

class Orb {
  Orb(this.x, this.y, this.vx, this.vy);
  double x, y;
  final double vx, vy;
  bool near = false;
}

/// A laser of the keeper. First only its line is seen, with its equation beside it, and then it fires.
class Ray {
  Ray(this.beam);
  final Beam beam;
  double t = 0;
  static const warn = 1.35, end = 1.75;
  bool get fires => t >= warn;
}

class Pulse {
  Pulse(this.x, this.y);
  double x;
  final double y;
}

/// Something that bursts, in the field.
class Boom {
  Boom(this.x, this.y, this.size, this.hue);
  final double x, y, size;
  final int hue;
  double t = 0;
}

/// A ride through the city at night. Real time is for riding. A hack brings the world almost to a stop for as long as the
/// learner likes, and nothing can touch them in it.
///
/// The field is the plane itself: the bike is always at x = 0, and its height is y.
class Night {
  Night(this.seed, {this.part = false, this.calm = false, this.beat}) : hacks = Hack.district(seed), _random = math.Random(seed + 7);

  final int seed;

  /// The part that was won here before: two pulses at a time instead of one.
  final bool part;
  final void Function(NightBeat)? beat;

  /// Only the hacks, one after the other: nothing comes at the bike, and it does not shoot by itself.
  final bool calm;

  /// How high the line that is being set leaves the bike. The bike goes there.
  int set = 3;

  /// Up to the next time that something is waited for, for a screen on which nothing moves.
  void settle() {
    for (var i = 0; i < 4000 && !canHack && !(hacking && shot == null) && phase != NightPhase.done; i++) {
      step(0.05);
    }
  }
  final List<Hack> hacks;
  final math.Random _random;

  static const fullShield = 4, waves = 4;
  int shield = fullShield;
  double safe = 1.5;

  double t = 0, way = 0;
  double y = 3, lean = 0;

  /// Where to ride to, by a finger or the mouse, and the keys that are held.
  double? aim;
  int hold = 0;

  NightPhase phase = NightPhase.run;

  /// Which of the hacks is next.
  int turn = 0;
  double left = 9;
  Hack get hack => hacks[math.min(turn, hacks.length - 1)];
  bool get atBoss => turn >= waves;

  bool hacking = false;

  /// How fast the world goes, from almost nothing to 1.
  double pace = 1;

  /// The laser that was fired, and for how long.
  Beam? shot;
  double shotT = 0;
  bool _struck = false;
  static const flash = 0.45, after = 1.35;
  bool get shotGood => shot != null && hack.solves(shot!);

  /// Found without a miss and without help. Three of them, with close passes on the way, start the overdrive.
  double cells = 0;
  double drive = 0;
  static const driveTime = 7.0;

  /// The keeper: how much is left of it, and for how long its shield is open.
  double bossHp = 1, open = 0, bossIn = 0, bossHit = 0;
  static const openTime = 5.5;

  double shake = 0, hurtFlash = 0;
  final drones = <Drone>[], scouts = <Scout>[], fences = <Fence>[], orbs = <Orb>[], rays = <Ray>[], pulses = <Pulse>[], booms = <Boom>[];
  double _fenceIn = 1.2, _scoutIn = 3.2, _orbIn = 2, _rayIn = 3, _pulseIn = 0, _lastGap = 3;

  bool get crashed => shield <= 0;

  /// The drones stand in their places, and the line can be set.
  bool get canHack => !crashed && shot == null && !hacking && drones.isNotEmpty && drones.every((d) => d.there || d.gone) && open <= 0;

  bool get _real => !hacking && shot == null && pace > 0.5;

  void startHack() {
    if (canHack) {
      hacking = true;
    }
  }

  void leaveHack() {
    hacking = false;
    safe = math.max(safe, 1);
    orbs.clear();
  }

  /// Fires a line. What it does is seen at once, whether it is the one or not.
  void fire(Beam beam) {
    if (!hacking || shot != null) {
      return;
    }
    shot = beam;
    shotT = 0;
    _struck = false;
  }

  /// Everything starts again from the same spot.
  void reboot() {
    shield = fullShield;
    safe = 2.5;
    _sweep();
  }

  void _sweep() {
    orbs.clear();
    rays.clear();
    fences.clear();
    for (final s in scouts) {
      _burst(s.x, s.y, 0.7, 1);
    }
    scouts.clear();
    _fenceIn = 1.6;
    _orbIn = 1.6;
    _rayIn = 2.5;
  }

  void _burst(double x, double y, double size, int hue) => booms.add(Boom(x, y, size, hue));

  void step(double dt) {
    dt = math.min(dt, 0.05);
    t += dt;
    shake = math.max(0, shake - dt);
    hurtFlash = math.max(0, hurtFlash - dt * 1.8);
    bossHit = math.max(0, bossHit - dt * 5);
    for (final b in booms) {
      b.t += dt;
    }
    booms.removeWhere((b) => b.t > 0.9);
    if (crashed) {
      return;
    }
    pace += ((hacking || shot != null ? 0.03 : 1) - pace) * math.min(1, dt * (hacking ? 9 : 6));
    if (shot != null) {
      _shoot(dt);
    }
    final g = dt * pace;
    way += g * (drive > 0 ? 15 : 9);
    _ride(dt, g);
    if (phase == NightPhase.done) {
      return;
    }
    safe = math.max(0, safe - g);
    drive = math.max(0, drive - g);
    _drones(g);
    _pulses(g);
    _hazards(g);
    if (!crashed && _real) {
      _plan(g);
    }
  }

  void _ride(double dt, double g) {
    final before = y;
    if (hacking) {
      y += (set - y) * math.min(1, dt * 11);
      aim = null;
    }
    if (calm && _real) {
      aim = 4;
    }
    if (_real) {
      if (hold != 0) {
        aim = null;
        y += hold * 9 * g;
      } else if (aim case final aim?) {
        y += (aim - y).clamp(-11 * g, 11 * g);
      }
      y = y.clamp(0.0, Hack.top.toDouble());
    }
    lean += (((y - before) / dt * 0.05).clamp(-0.45, 0.45) - lean) * math.min(1, dt * 10);
  }

  // ---- What comes ----

  void _plan(double g) {
    switch (phase) {
      case NightPhase.run:
        left -= calm ? g * 5 : g;
        if (calm) {
          if (left <= 0) {
            _meet();
          }
          return;
        }
        _fenceIn -= g;
        _scoutIn -= g;
        if (_fenceIn <= 0 && left > 2) {
          _fenceIn = math.max(1.25, 1.9 - turn * 0.12);
          // Never farther than can be ridden in time.
          _lastGap = (_lastGap + (_random.nextDouble() * 2 - 1) * 4.2).clamp(1.3, 6.7);
          fences.add(Fence(16, _lastGap));
        }
        if (_scoutIn <= 0 && left > 3) {
          _scoutIn = 3.4;
          final base = 2 + _random.nextDouble() * 4;
          for (var i = 0; i < 5; i++) {
            scouts.add(Scout(16.0 + i * 1.1, base, i * 0.7));
          }
        }
        if (left <= 0 && fences.isEmpty) {
          _meet();
        }
      case NightPhase.wave:
        _orbs(g, 1.9 - turn * 0.15);
      case NightPhase.boss:
        bossIn = math.min(1, bossIn + g);
        if (open > 0) {
          open -= calm ? g * 3 : g;
          if (open <= 0) {
            _locks();
            beat?.call(NightBeat.shut);
          }
          return;
        }
        if (calm) {
          return;
        }
        _orbs(g, 1.7);
        _rayIn -= g;
        if (_rayIn <= 0) {
          _rayIn = 3.4;
          final b = y.round().clamp(0, Hack.top);
          final up = b <= 4;
          const ways = [Slope(1, 2), Slope(1), Slope(0)];
          final m = ways[_random.nextInt(3)];
          rays.add(Ray(Beam(up ? m : Slope(-m.up, m.over), b)));
          beat?.call(NightBeat.ray);
        }
      case NightPhase.done:
        break;
    }
  }

  void _orbs(double g, double every) {
    if (calm) {
      return;
    }
    _orbIn -= g;
    final from = [for (final d in drones) if (d.there && !d.friend && !d.gone) d];
    if (_orbIn > 0 || from.isEmpty) {
      return;
    }
    _orbIn = every + _random.nextDouble() * 0.5;
    final d = from[_random.nextInt(from.length)];
    final far = math.sqrt(d.x * d.x + (y - d.y) * (y - d.y));
    orbs.add(Orb(d.x, d.y, -d.x / far * 6, (y - d.y) / far * 6));
  }

  void _meet() {
    scouts.clear();
    if (atBoss) {
      phase = NightPhase.boss;
      beat?.call(NightBeat.boss);
      _locks();
    } else {
      phase = NightPhase.wave;
      beat?.call(NightBeat.arrive);
      _place(false);
    }
    _orbIn = 2.4;
    _rayIn = 3.2;
  }

  void _locks() => _place(true);

  void _place(bool lock) {
    drones.clear();
    var wait = 0.2;
    for (final p in hack.targets) {
      drones.add(Drone(p, wait, lock: lock));
      wait += 0.25;
    }
    for (final p in hack.friends) {
      drones.add(Drone(p, wait, friend: true));
    }
  }

  void _drones(double g) {
    for (final d in drones) {
      if (d.wait > 0) {
        d.wait -= g;
        continue;
      }
      d.come = math.min(1, d.come + g / 0.9);
      final in0 = 1 - math.pow(1 - d.come, 3).toDouble();
      final away = pace * (d.lock ? 0.05 : 0.22);
      d.x = 15 + (d.at.$1 - 15) * in0 + math.sin(t * 1.3 + d.at.$1) * away;
      d.y = d.at.$2 + math.sin(t * 1.9 + d.at.$1 * 2) * away + (1 - in0) * 2;
      if (!d.lock && !d.friend && d.hp < Drone.full) {
        d.hp = math.min(Drone.full, d.hp + g * 1.2);
      }
    }
  }

  void _pulses(double g) {
    _pulseIn -= g;
    if (_pulseIn <= 0 && _real && !(calm && open <= 0)) {
      _pulseIn = drive > 0 ? 0.1 : 0.2;
      for (final off in part || drive > 0 ? const [-0.22, 0.22] : const [0.0]) {
        pulses.add(Pulse(0.9, y + off));
      }
    }
    for (final p in [...pulses]) {
      p.x += g * 24;
      var hit = false;
      for (final s in scouts) {
        if (!s.gone && (s.x - p.x).abs() < 0.6 && (s.y - p.y).abs() < 0.6) {
          s.gone = hit = true;
          _burst(s.x, s.y, 0.8, 1);
          beat?.call(NightBeat.scout);
        }
      }
      for (final d in drones) {
        if (!hit && !d.gone && d.there && !d.friend && (d.x - p.x).abs() < 0.6 && (d.y - p.y).abs() < 0.6) {
          hit = true;
          if (!d.lock) {
            d.hp -= 1;
            if (d.hp <= 0) {
              d.gone = true;
              _burst(d.x, d.y, 1.4, 0);
              beat?.call(NightBeat.boom);
            }
          }
        }
      }
      if (!hit && phase == NightPhase.boss && p.x > 9.6 && (p.y - 4).abs() < 2.6) {
        hit = true;
        if (open > 0) {
          bossHit = 1;
          _burst(9.8, p.y, 0.4, 2);
        }
      }
      if (hit || p.x > 20) {
        pulses.remove(p);
      }
    }
    scouts.removeWhere((s) => s.gone);
    if (phase == NightPhase.wave && drones.isNotEmpty && drones.every((d) => d.gone || d.friend)) {
      // It was done the long way, without a line.
      _next();
    }
  }

  void _hazards(double g) {
    for (final f in [...fences]) {
      f.x -= g * (8 + turn * 0.3);
      if (!f.passed && f.x < 0.3) {
        f.passed = true;
        final off = (y - f.gap).abs();
        if (drive > 0) {
          f.broken = true;
          _burst(0.3, y, 1.2, 2);
          beat?.call(NightBeat.fence);
        } else if (off > Fence.half - 0.25) {
          _hurt();
        } else if (off > Fence.half - 0.75) {
          _near();
        }
      }
      if (f.x < -4) {
        fences.remove(f);
      }
    }
    for (final s in [...scouts]) {
      s.x -= g * 6.5;
      s.y = s.base + math.sin(t * 2 + s.turn) * 1.6;
      if (s.x.abs() < 0.5 && (s.y - y).abs() < 0.5) {
        s.gone = true;
        _burst(s.x, s.y, 0.8, 1);
        _hurt();
      }
      if (s.x < -4 || s.gone) {
        scouts.remove(s);
      }
    }
    for (final o in [...orbs]) {
      o
        ..x += o.vx * g
        ..y += o.vy * g;
      final far = math.sqrt(o.x * o.x + (o.y - y) * (o.y - y));
      if (far < 0.5) {
        orbs.remove(o);
        _hurt();
      } else if (far < 1 && o.x < 0.2 && !o.near) {
        o.near = true;
        _near();
      } else if (o.x < -3) {
        orbs.remove(o);
      }
    }
    for (final r in [...rays]) {
      final before = r.fires;
      r.t += g;
      if (r.fires && !before) {
        shake = math.max(shake, 0.25);
        beat?.call(NightBeat.rayFire);
        final off = (r.beam.b - y).abs();
        if (off < 0.6) {
          _hurt();
        } else if (off < 1.3) {
          _near();
        }
      }
      if (r.t > Ray.end) {
        rays.remove(r);
      }
    }
  }

  void _near() {
    if (safe <= 0 && _real) {
      _charge(0.12);
      beat?.call(NightBeat.near);
    }
  }

  void _charge(double much) {
    if (drive > 0) {
      return;
    }
    cells += much;
    if (cells >= 3) {
      cells = 0;
      drive = driveTime;
      beat?.call(NightBeat.drive);
    }
  }

  void _hurt() {
    if (!_real || safe > 0 || drive > 0 || crashed) {
      return;
    }
    shield--;
    safe = 1.5;
    shake = 0.4;
    hurtFlash = 1;
    beat?.call(NightBeat.hurt);
    if (crashed) {
      _sweep();
      beat?.call(NightBeat.crash);
    }
  }

  // ---- The laser ----

  /// Whether the line that is set now was found without a miss and without help.
  bool clean = true;

  void _shoot(double dt) {
    shotT += dt;
    if (!_struck && shotT >= flash) {
      _struck = true;
      shake = 0.35;
      for (final d in drones) {
        if (!d.gone && shot!.through(d.at)) {
          d.cracked = true;
          _burst(d.at.$1.toDouble(), d.at.$2.toDouble(), shotGood ? 2 : 0.8, shotGood ? 0 : 2);
        }
      }
      if (shotGood) {
        drones.clear();
        _sweep();
        beat?.call(NightBeat.hacked);
      } else {
        beat?.call(NightBeat.missed);
      }
    }
    if (shotT >= after) {
      final good = shotGood;
      shot = null;
      if (!good) {
        // Back to the same line, with all the time there is.
        clean = false;
        return;
      }
      hacking = false;
      if (clean) {
        _charge(1);
      }
      _next();
    }
  }

  void _next() {
    final boss = phase == NightPhase.boss;
    turn++;
    clean = true;
    drones.clear();
    safe = math.max(safe, 1);
    if (boss) {
      bossHp = math.max(0, 1 - (turn - waves) / (hacks.length - waves));
      if (turn >= hacks.length) {
        phase = NightPhase.done;
        for (var i = 0; i < 9; i++) {
          _burst(8 + _random.nextDouble() * 3.5, 1.5 + _random.nextDouble() * 5, 1.5 + _random.nextDouble() * 2, i % 3);
        }
        shake = 0.8;
        beat?.call(NightBeat.done);
        return;
      }
      open = openTime;
      beat?.call(NightBeat.open);
      return;
    }
    phase = NightPhase.run;
    left = atBoss ? 6 : 9;
    _fenceIn = 1;
    _scoutIn = 2.2;
  }
}
