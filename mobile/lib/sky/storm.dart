import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'ride.dart';

/// What just happened, for the sound and for the words on the screen.
enum StormBeat { stones, lightning, warn, strike, dodge, hurt, charge, threw, hit, missed, burst, slam, caught }

/// Away while something is asked, or a part of the chase: dodging, a big strike that is being charged, and the last
/// stretch up to the storm, where nothing falls any more.
enum StormPhase { away, run, charge, closing }

/// A lane that lights up, and then lightning comes down on it.
class Bolt {
  Bolt(this.lane);

  final int lane;
  double t = 0;

  static const warn = 1.15, gone = 1.6;
  bool get struck => t >= warn;
}

/// A stone on the road. [at] is measured along the road, as the stars are.
class Stone {
  Stone(this.at, this.lane);

  final double at;
  final int lane;
  bool passed = false;
}

/// A star on its way to the storm.
class Shot {
  Shot(this.x);

  final double x;
  double t = 0;

  static const time = 0.4;
}

/// A storm that flies off with a friend in a cage. It knows nothing of questions: between them there is a chase with
/// dangers in it, and while something is asked nothing here moves. Only a crash costs a heart, and never an answer.
class Storm {
  Storm({required int seed, required this.friend, this.beat, this.onCaught, this.onEmpty}) : _random = math.Random(seed);

  /// Who is in the cage, as one of the looks.
  final int friend;
  final math.Random _random;
  final ValueChanged<StormBeat>? beat;

  /// The storm was caught up with, and something can be asked.
  final VoidCallback? onCaught;

  /// No hearts are left. Everything waits for [repair].
  final VoidCallback? onEmpty;

  static const fullHearts = 5, lanes = [-0.67, 0.0, 0.67];
  int hearts = fullHearts;

  /// The stars that were picked up, to throw.
  int stars = 0;

  /// The locks of the cage that broke. One does with every question that is solved.
  int broken = 0;

  /// It pulls ahead with every answer that was not it, and then there is more of the chase.
  int ahead = 0;

  StormPhase phase = StormPhase.away;
  bool get chasing => phase != StormPhase.away;
  bool get dangerous => phase == StormPhase.run || phase == StormPhase.charge;

  /// Which part of the chase this is. Stones come from the first, lightning from the second, and every second one ends
  /// with a big strike that has to be stopped.
  int stretch = 0;
  double left = 0;

  static const chargeTime = 11.0;
  int need = 0;

  /// How full the big strike is, from 0 to 1.
  double get charged => phase == StormPhase.charge ? (1 - left / chargeTime).clamp(0.0, 1.0) : 0;

  double t = 0;

  /// For a moment after a crash nothing else hits.
  double safe = 0;
  double shake = 0, flash = 0, hurtFlash = 0, weather = 0;
  final bolts = <Bolt>[];
  final stones = <Stone>[];
  final shots = <Shot>[];
  double _stoneIn = 0, _boltIn = 0, _cool = 0;
  bool _told = false;

  /// Where it is over the road, from side to side, and how far in front.
  double x = 0, far = farAsked;
  static const farAsked = 17.0, farRun = 15.0, farCharge = 10.0, farClose = 7.5;

  void start(int which) {
    stretch = which;
    phase = StormPhase.run;
    left = (which == 0 ? 7.0 : 9.0) + math.min(ahead, 3) * 2;
    ahead = 0;
    _clear();
    _stoneIn = 0.4;
    _boltIn = 1.2;
    _told = false;
    beat?.call(StormBeat.stones);
  }

  void _clear() {
    bolts.clear();
    stones.clear();
    shots.clear();
  }

  /// The board is whole again, and the chase goes on from the same spot.
  void repair() {
    hearts = fullHearts;
    safe = 2.5;
    _clear();
    _stoneIn = _boltIn = 1.5;
  }

  /// A star goes up from where the rider is. It hits when the storm is over them.
  bool throwStar(double from) {
    if (phase != StormPhase.charge || stars <= 0 || _cool > 0) {
      return false;
    }
    stars--;
    _cool = 0.28;
    shots.add(Shot(from));
    beat?.call(StormBeat.threw);
    return true;
  }

  /// What it does when nothing is played: it eases into its place.
  void rest(double dt) {
    t += dt;
    weather += ((chasing ? 1 : 0) - weather) * math.min(1, dt * 2);
    safe = math.max(0, safe - dt);
    shake = math.max(0, shake - dt);
    flash = math.max(0, flash - dt * 3);
    hurtFlash = math.max(0, hurtFlash - dt * 2);
    final to = switch (phase) { StormPhase.away => farAsked + math.min(ahead, 3) * 3, StormPhase.run => farRun, StormPhase.charge => farCharge, StormPhase.closing => farClose };
    far += (to - far) * math.min(1, dt * 2.2);
    final side = phase == StormPhase.closing || phase == StormPhase.away ? 0.0 : math.sin(t * (phase == StormPhase.charge ? 1.25 : 0.8)) * 0.72;
    x += (side - x) * math.min(1, dt * 4);
  }

  void step(double dt, Ride ride) {
    rest(dt);
    if (!chasing || hearts <= 0) {
      return;
    }
    left -= dt;
    _cool = math.max(0, _cool - dt);
    if (phase == StormPhase.closing) {
      if (left <= 0) {
        phase = StormPhase.away;
        onCaught?.call();
      }
      return;
    }
    _spawn(dt, ride);
    _stones(ride);
    if (hearts > 0) {
      _bolts(dt, ride);
    }
    if (hearts > 0) {
      _shots(dt);
    }
    if (hearts <= 0 || left > 0 || !dangerous) {
      return;
    }
    if (phase == StormPhase.run && stretch.isOdd) {
      phase = StormPhase.charge;
      left = chargeTime;
      need = 3 + stretch ~/ 2;
      // Nobody is left with nothing to throw.
      stars = math.max(stars, need);
      stones.clear();
      bolts.clear();
      _boltIn = 2.2;
      beat?.call(StormBeat.charge);
      return;
    }
    if (phase == StormPhase.charge) {
      // It was not stopped. It costs a heart, and the chase goes on all the same.
      flash = 1;
      shake = 0.6;
      safe = 0;
      beat?.call(StormBeat.slam);
      _close();
      _hurt();
      return;
    }
    _close();
    beat?.call(StormBeat.caught);
  }

  void _close() {
    phase = StormPhase.closing;
    left = 0.9;
    _clear();
  }

  void _spawn(double dt, Ride ride) {
    _stoneIn -= dt;
    _boltIn -= dt;
    // The last ones have room to pass before the storm is caught.
    if (phase == StormPhase.run && _stoneIn <= 0 && left > 2.6) {
      _stoneIn = math.max(0.75, 1.35 - stretch * 0.1) + _random.nextDouble() * 0.4;
      final at = ride.d + 46;
      final lane = _random.nextBool() ? _under(ride.x) : _random.nextInt(3);
      stones.add(Stone(at, lane));
      if (stretch >= 3 && _random.nextInt(3) == 0) {
        stones.add(Stone(at, (lane + 1 + _random.nextInt(2)) % 3));
      }
    }
    if (stretch > 0 && _boltIn <= 0 && left > Bolt.gone) {
      _boltIn = (phase == StormPhase.charge ? 2.6 : math.max(1.5, 2.5 - stretch * 0.15)) + _random.nextDouble() * 0.5;
      final lane = _under(ride.x);
      bolts.add(Bolt(lane));
      // One lane is always left.
      if (stretch >= 4 && _random.nextBool()) {
        bolts.add(Bolt((lane + 1 + _random.nextInt(2)) % 3));
      }
      beat?.call(_told ? StormBeat.warn : StormBeat.lightning);
      _told = true;
    }
  }

  static int _under(double x) => x < -0.33 ? 0 : x > 0.33 ? 2 : 1;

  void _stones(Ride ride) {
    final flying = ride.trick > 0.04 && ride.trick < 0.96;
    for (final s in stones) {
      final way = s.at - ride.d - SkyView.riderZ;
      if (s.passed || way > 0.5) {
        continue;
      }
      s.passed = true;
      final off = (lanes[s.lane] - ride.x).abs();
      if (off < 0.34 && !flying) {
        _hurt();
        if (hearts <= 0) {
          return;
        }
      } else if (off < 0.85) {
        beat?.call(StormBeat.dodge);
      }
    }
    stones.removeWhere((s) => s.at < ride.d + 1);
  }

  void _bolts(double dt, Ride ride) {
    var struck = false;
    for (final b in [...bolts]) {
      final before = b.struck;
      b.t += dt;
      if (b.struck && !before) {
        struck = true;
        if ((lanes[b.lane] - ride.x).abs() < 0.33) {
          _hurt();
        }
      }
    }
    if (struck) {
      flash = math.max(flash, 0.7);
      beat?.call(StormBeat.strike);
    }
    bolts.removeWhere((b) => b.t > Bolt.gone);
  }

  void _shots(double dt) {
    for (final s in [...shots]) {
      s.t += dt;
      if (s.t < Shot.time || phase != StormPhase.charge) {
        continue;
      }
      shots.remove(s);
      if ((s.x - x).abs() > 0.5) {
        beat?.call(StormBeat.missed);
      } else if (--need > 0) {
        beat?.call(StormBeat.hit);
      } else {
        beat?.call(StormBeat.burst);
        _close();
      }
    }
  }

  void _hurt() {
    if (safe > 0 || hearts <= 0) {
      return;
    }
    hearts--;
    safe = 1.7;
    shake = 0.45;
    hurtFlash = 1;
    beat?.call(StormBeat.hurt);
    if (hearts == 0) {
      _clear();
      onEmpty?.call();
    }
  }
}
