import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'level.dart';

/// What a player holds down. A second player would send only this.
class Pad {
  bool left = false, right = false, jump = false, fire = false;

  bool get still => !left && !right && !jump && !fire;
  void clear() => left = right = jump = fire = false;
}

class Hero {
  double x = 1.5, y = 3, vx = 0, vy = 0;
  double face = 1;
  bool grounded = true;
  int jumps = 0;
  int hearts = World.fullHearts;

  /// Nothing touches the hero while this runs down, after a hit.
  double safe = 0;

  /// Stronger stars, for a while after something was solved.
  double mega = 0;
  double run = 0, squash = 0, shooting = 0, cool = 0, spin = 1;
  double _coyote = 0, _wish = 0;
  bool _held = false;
  double safeX = 1.5;

  static const half = 0.35, tall = 1.15;
}

class Shot {
  Shot(this.x, this.y, this.vx, this.vy, {this.mine = true, this.big = false, this.heavy = false, this.to});

  double x, y, vx, vy, t = 0;
  final bool mine, big, heavy;

  /// The answer it was sent to, when it was sent to one.
  final Crystal? to;
  bool over = false;
  final hit = <Object>{};
}

/// An answer that hangs in the air. It is chosen by jumping into it, or by sending a star to it.
class Crystal {
  Crystal(this.index, this.x, this.y);

  final int index;
  final double x, y;

  /// It was in disguise, and ran away.
  bool gone = false;

  /// The right one flies to what it opens, from 0 to 1.
  double fly = -1;
  double born = 0, bump = 0;

  static const high = 1.25;
}

/// What comes of something that was caught: it was right, it turned to smoke, or it is for later.
enum Pick { taken, smoke, stays }

/// Something to catch for somebody: a thief with a sign, a chest, or a piece in the air.
class Token {
  Token(this.index, this.home, this.y, {this.gone = false}) : x = home;

  final int index;
  final double home, y;
  double x, dir = -1, born = 0, bump = 0, cool = 0, t = 0;
  bool gone;

  static const high = 1.05;
}

enum BossState { away, shielded, struck, dizzy, angry, beaten }

class Boss {
  double x = 0, y = 0, t = 0, hurt = 0, rest = 2.5, _left = 0;
  BossState state = BossState.away;

  /// How many shields were broken, out of [shields], and what is left of it until the next one.
  int broken = 0, life = 0;
  static const shields = 3, lives = 7, half = 1.25;
}

/// A speck of light that flies and fades.
class Spark {
  Spark(this.x, this.y, this.vx, this.vy, this.hue, this.size, this.life);

  double x, y, vx, vy, t = 0;
  final double hue, size, life;
}

/// Words that rise from a place, such as how many were caught in a row.
class Cry {
  Cry(this.text, this.x, this.y);

  final String text;
  final double x, y;
  double t = 0;
}

enum Beat { jump, leap, land, fire, pop, gem, star, hurt, bubble, spring, box, ask, choose, open, mega, chase, slam, struck, shield, win, first, errand, helped, laid, sent, falls, fits }

/// What an answer is made into: a bridge as long as it, a cannon that is turned by as many degrees, or a tank that is
/// filled up to it. Where there is no pit, in front of the big one, a star is thrown as far as it.
enum WorkKind { bridge, cannon, tank, sling }

/// Something that is made by hand, as large as the answer. Blocks over the road add to it, and then it is sent: a
/// bridge over a pit that is as wide as [goal], the shot of a cannon at a lock that is [goal] degrees up from the road
/// on the right, or the power of a tank to a gate that needs exactly so much. What does not fit is seen to miss.
class Work {
  Work(this.steps, this.goal, this.most, {this.kind = WorkKind.bridge, this.places = 0, this.note, this.among = const []});

  final WorkKind kind;

  /// What each block adds. Before them hangs one that takes the last piece back, and after them one that sends it.
  final List<int> steps;
  final int goal;

  /// The end of the line on the road, half a circle, or a full tank.
  final int most;

  /// Everything here is counted in whole numbers. With two places, 33 is 0.33.
  final int places;

  /// Something more to say about the right level once it is found, such as the percent that it is.
  final String? note;

  /// What the question compares, when it is written only in its answers.
  final List<String> among;
  final laid = <int>[];

  int get length => laid.fold(0, (a, b) => a + b);
  bool get empty => length == 0;
  bool get fits => length == goal;
  bool get short => length < goal;
  int get blocks => steps.length + 2;

  /// What was made so far: its number, as it is written, and how much of everything it is, from 0 to 1.
  double get value => length / math.pow(10, places);
  String get label => say(length);
  double get level => math.min(1, length / most);
  double get goalLevel => goal / most;
  String say(int n) => places == 0 ? '$n' : '${n / math.pow(10, places)}'.replaceFirst(RegExp(r'\.0$'), '');

  /// The words on the blocks, without the last.
  List<String> get signs => ['−${laid.isEmpty ? '' : say(laid.last)}', for (final s in steps) '+${say(s)}'];

  /// The block was hit. False when there is no room for it.
  bool add(int block) {
    if (length + steps[block - 1] > most) {
      return false;
    }
    laid.add(steps[block - 1]);
    return true;
  }

  /// The number was written, and it is made of the blocks at once. It may be more than there is room for, and then it is
  /// seen to miss.
  void measure(double number) {
    var left = (number * math.pow(10, places)).round();
    laid.clear();
    for (final s in steps.reversed) {
      for (; left >= s; left -= s) {
        laid.add(s);
      }
    }
  }

  /// The same length, to throw instead of to cross.
  Work thrown() => Work(steps, goal, most, kind: WorkKind.sling, places: places);

  /// Where a star is thrown from, and where it has to land, in tiles from the middle of the field.
  static const slingFrom = -4.4, slingTo = 2.6;

  /// Where it lands. It is as far next to the mark as its number is next to the answer, but one that is off by a little
  /// is still seen to be off, and one that is off by much still lands in the picture.
  double get lands {
    const far = slingTo - slingFrom;
    final true0 = far * length / goal;
    return slingFrom + (fits ? far : short ? math.min(far - 0.9, true0) : true0.clamp(far + 0.9, far + 2.5));
  }

  /// How far from its place a cannon shoots, in tiles, and how high over the road it turns.
  static const reach = 4.5, pivot = 0.4;

  /// Where the lock is seen, in degrees. The cannon always stands at its true degrees, and a lock that it misses by a
  /// little is moved aside just enough to be seen beside the shot.
  double get lock => fits ? goal.toDouble() : short ? math.min(180, math.max(goal, length + 8)).toDouble() : math.max(0, math.min(goal, length - 8)).toDouble();

  /// How high a full tank is, in tiles.
  static const high = 3.2;

  /// Where the line of what is needed is seen on a tank, from 0 to 1. Like the lock, it is moved only when it would be
  /// hidden by the level itself.
  double get line => fits ? goalLevel : short ? math.min(1, math.max(goalLevel, level + 0.08)) : math.max(0, math.min(goalLevel, level - 0.08));

  /// The time since it was sent, in seconds. Below 0 it is still being built.
  double run = -1;
  bool get sent => run >= 0;

  /// It is out after [out]. One that fits is crossed soon after, and one that does not is seen for a while, and falls.
  static const out = 1.4, hold = 2.5, end = 3.3;

  /// What the one who knows would hit next.
  int get next {
    if (fits) {
      return blocks - 1;
    }
    final left = goal - length;
    return left < 0 ? 0 : 1 + steps.lastIndexWhere((s) => s <= left);
  }
}

/// A tank for a fraction. First it is cut into equal parts, and then some of them are filled. Any way to cut it is good
/// that gives the same level, so 2/4 is 1/2.
class Parts extends Work {
  /// [words] are on the blocks: take back, one part more, five parts more, and fill one.
  Parts(int goal, int of, this.words, {super.among}) : super(const [1, 5, 1], goal, of, kind: WorkKind.tank);

  final List<String> words;
  static const most0 = 25;

  /// Here [laid] holds which blocks were hit.
  int get parts => 1 + laid.fold(0, (a, b) => a + (b == 1 ? 1 : b == 2 ? 5 : 0));
  int get full => laid.where((b) => b == 3).length;

  @override
  int get length => full;
  @override
  bool get fits => full * most == goal * parts;
  @override
  bool get short => full * most < goal * parts;
  @override
  double get value => full / parts;
  @override
  double get level => math.min(1, full / parts);
  @override
  String get label => parts == 1 ? '$full' : '$full/$parts';
  @override
  List<String> get signs => words;

  /// The fraction was written, and the tank is cut and filled by it at once. It may have more parts than the blocks cut,
  /// since 28/64 is 7/16 too.
  void write(int some, int of) {
    laid
      ..clear()
      ..addAll([for (var i = 0; i < (of - 1) ~/ 5; i++) 2, for (var i = 0; i < (of - 1) % 5; i++) 1, for (var i = 0; i < some; i++) 3]);
  }

  @override
  bool add(int block) {
    if (block == 3 ? full >= parts : parts + (block == 1 ? 1 : 5) > most0) {
      return false;
    }
    laid.add(block);
    return true;
  }

  @override
  int get next => fits && !empty
      ? blocks - 1
      : parts > most || full > goal
          ? 0
          : parts < most
              ? (most - parts >= 5 ? 2 : 1)
              : 3;
}

/// The game itself. It knows nothing of mathematics or English: it hangs as many answers as it is told, says which
/// one was hit, and is told what to do about it.
///
/// While something is asked, the world moves only when the player does. Whoever stands still to think has all the
/// time there is.
class World extends ChangeNotifier {
  World(this.seed) : level = Level.make(seed) {
    hero.y = level.top(hero.x);
    hero.safeX = hero.x;
  }

  final int seed;
  final Level level;
  final hero = Hero();
  final boss = Boss();
  final shots = <Shot>[];
  final crystals = <Crystal>[];
  final sparks = <Spark>[];
  final cries = <Cry>[];

  static const fullHearts = 3;
  static const _gravity = 42.0, _speed = 7.6, _leap = 15.6, _leap2 = 14.2;
  static const _step = 1 / 60;

  /// The time of everything that is not the hero.
  double t = 0;
  double _rest = 0, _still = 0;

  /// How fast the world goes, from 0 to 1.
  double pace = 1;
  double shake = 0;

  /// What is asked at now: the last stop that was come to and is not open.
  Stop? asking;
  double _wave = 0;

  /// What is built now to get over the pit, and how long the one that was built is.
  Work? work;
  int? built;

  /// A bridge was sent, and it is known whether it fits.
  void Function(Work work, bool fits)? onWork;

  /// Whether something is asked at a place also when its way was already won.
  bool Function(Stop)? stillAsks;

  /// Who needs help where the hero is now, and what can be caught for them.
  Errand? errand;
  final tokens = <Token>[];

  /// Somebody is in need here: [lay] says how many things there are to catch.
  VoidCallback? onErrand;

  /// This was caught. [picked] is called back with what it was.
  ValueChanged<int>? onPick;
  int get helped => level.errands.where((e) => e.done).length;
  bool get _looking => errand != null && tokens.any((k) => !k.gone);

  // ---- The light ----

  /// The big one took the light. Every place that is opened and everyone who is helped brings some of it back, and
  /// when the big one is beaten all of it is here. It never goes down.
  static const fullLight = 7;
  int get lights => done || boss.state == BossState.beaten ? fullLight : level.stops.where((s) => s.open && s.kind != StopKind.boss).length + helped;

  /// How much light there was before the last of it came back, how much there is since, and from where it spreads.
  double lightWas = 0, light = 0, lightX = 0, lightY = 0;

  /// How far the last light has spread, from 0 to 1.
  double spread = 1;

  /// How much light there is at [x], from 0 to 1.
  double lightAt(double x) => (x - lightX).abs() < spread * lightReach ? light : lightWas;
  static const lightReach = 30.0;

  void _shine(double dt) {
    final now = lights / fullLight;
    if (now > light) {
      final giver = level.errands.where((e) => e.done).fold<double?>(null, (best, e) => best == null || (e.giver - hero.x).abs() < (best - hero.x).abs() ? e.giver : best);
      lightWas = light;
      light = now;
      lightX = boss.state == BossState.beaten ? boss.x : giver != null && (giver - hero.x).abs() < 14 ? giver : hero.x;
      lightY = hero.y + 1.5;
      spread = 0;
    }
    if (spread < 1) {
      spread = math.min(1, spread + dt / 2);
    }
  }

  /// Someone who was let out, and helps.
  bool friend = false;
  double friendX = 0, friendY = 0, _friendCool = 0;

  /// Who else is on the way, and how far they are. They wait whenever something is asked.
  double rival = 0;
  bool first = false, second = false;

  /// What runs after the hero, when something does.
  double? chaser;
  bool _chased = false;

  int score = 0, combo = 0, popped = 0, gems = 0;
  double _comboLeft = 0;
  bool star = false;
  bool done = false;
  double _ending = 0;

  ValueChanged<Beat>? onBeat;

  /// Something is to be asked here: [hang] says how many answers there are.
  VoidCallback? onAsk;

  /// This answer was hit. [answer] is called back with what it was.
  ValueChanged<int>? onChoose;
  VoidCallback? onDone;

  /// No hearts are left. Whoever listens gives them back with [revive], and until then nothing moves. Without a
  /// listener a bubble carries the hero back, with all the hearts.
  VoidCallback? onEmpty;
  bool empty = false;

  double get bossX => level.stops.last.start;
  double get way => (hero.x / bossX).clamp(0, 1).toDouble();
  double get rivalWay => (rival / bossX).clamp(0, 1).toDouble();
  int get gemsHere => level.gems.where((g) => !g.star).length;
  bool get inArena => asking?.kind == StopKind.boss || boss.state != BossState.away;

  void _say(Beat beat) => onBeat?.call(beat);

  void step(double dt, Pad pad) {
    _rest += math.min(dt, 0.1);
    while (_rest >= _step && !empty) {
      _rest -= _step;
      _tick(pad);
    }
    notifyListeners();
  }

  void touch() => notifyListeners();

  void _tick(Pad pad) {
    const dt = _step;
    _still = pad.still && hero.grounded && hero.vx.abs() < 0.4 ? _still + dt : 0;
    // The sparks of a chosen answer finish their way even then.
    final quiet = (crystals.any((c) => !c.gone && c.fly < 0) && boss.state != BossState.dizzy || _looking) && _still > 0.2;
    pace += ((quiet ? 0 : 1) - pace) * (quiet ? 0.14 : 0.5);
    if (pace < 0.01) {
      pace = 0;
    }
    final slow = dt * pace;
    t += slow;
    _heroStep(dt, pad);
    _foes(slow);
    _shotsStep(slow);
    _places(dt, slow);
    _errands(dt, slow);
    _bossStep(slow);
    _racers(slow);
    _after(dt, slow);
  }

  // ---- The hero ----

  void _heroStep(double dt, Pad pad) {
    final h = hero;
    // While a bridge is on its way there is only that to look at.
    if (done || (work?.sent ?? false)) {
      pad = Pad();
    }
    final want = ((pad.right ? 1 : 0) - (pad.left ? 1 : 0)) * _speed;
    h.vx += (want - h.vx).clamp(-(h.grounded ? 60 : 42) * dt, (h.grounded ? 60 : 42) * dt);
    if (want != 0) {
      h.face = want.sign;
    }
    h.run += h.vx.abs() * dt * 1.5;
    h.safe = math.max(0, h.safe - dt * pace);
    h.mega = math.max(0, h.mega - dt * pace);
    h.squash *= 0.86;
    h.shooting = math.max(0, h.shooting - dt);
    h.cool = math.max(0, h.cool - dt);
    h.spin = math.min(1, h.spin + dt / 0.4);

    // A jump may be asked for a moment early or a moment late.
    h._wish = pad.jump && !h._held ? 0.12 : math.max(0, h._wish - dt);
    if (h._held && !pad.jump && h.vy > 6) {
      h.vy *= 0.55;
    }
    h._held = pad.jump;
    h._coyote = h.grounded ? 0.09 : math.max(0, h._coyote - dt);
    if (h._wish > 0) {
      if (h._coyote > 0) {
        h
          ..vy = _leap
          ..jumps = 1
          ..grounded = false
          .._coyote = 0
          .._wish = 0
          ..squash = -0.25;
        _say(Beat.jump);
      } else if (h.jumps < 2) {
        h
          ..vy = _leap2
          ..jumps = 2
          ..spin = 0
          .._wish = 0;
        _burst(h.x, h.y, 6, 0.5, 2.5);
        _say(Beat.leap);
      }
    }
    if (pad.fire && h.cool <= 0) {
      fire();
    }

    _sideways(h.vx * dt);
    _upDown(dt);

    if (h.y < -4) {
      _fell();
    }
  }

  double? _wallRight() {
    final a = asking;
    return a != null && !a.open ? a.wall : null;
  }

  void _sideways(double by) {
    final h = hero;
    var x = h.x + by;
    final edge = x + by.sign * Hero.half;
    if (by != 0 && level.top(edge) > h.y + 0.08) {
      x = by > 0 ? edge.floorToDouble() - Hero.half - 0.001 : edge.floorToDouble() + 1 + Hero.half + 0.001;
      h.vx = 0;
    }
    if (_wallRight() case final wall? when x + Hero.half > wall) {
      x = wall - Hero.half;
      h.vx = math.min(0, h.vx);
    }
    // There is no way back out of the last place.
    final left = inArena ? level.stops.last.start + 0.2 : 0.4;
    h.x = math.max(left + Hero.half, x);
  }

  void _upDown(double dt) {
    final h = hero;
    final before = h.y;
    h.vy = math.max(-24, h.vy - _gravity * dt);
    var y = h.y + h.vy * dt;
    final was = h.grounded;
    h.grounded = false;
    if (h.vy <= 0) {
      double? floor;
      for (final edge in [h.x - Hero.half + 0.05, h.x + Hero.half - 0.05]) {
        final top = level.top(edge);
        if (top <= before + 0.1 && y <= top) {
          floor = math.max(floor ?? top, top);
        }
      }
      final ground = floor;
      for (final ledge in level.ledges) {
        if (ledge.there && h.x > ledge.x0 - 0.2 && h.x < ledge.x0 + (ledge.x1 - ledge.x0) * ledge.grown + 0.2) {
          final top = ledge.at(t);
          if (before >= top - 0.16 && y <= top + (was ? 0.06 : 0)) {
            floor = math.max(floor ?? top, top);
          }
        }
      }
      for (final box in level.boxes) {
        if ((h.x - box.x).abs() < 0.7 && before >= box.y + 0.9 && y <= box.y + 1) {
          floor = math.max(floor ?? 0, box.y + 1);
        }
      }
      if (floor != null) {
        y = floor;
        if (!was && h.vy < -9) {
          h.squash = 0.28;
          _say(Beat.land);
        }
        h
          ..vy = 0
          ..grounded = true
          ..jumps = 0;
        if (ground == floor && level.top(h.x - 1.2) == ground && level.top(h.x + 1.2) == ground) {
          h.safeX = h.x;
        }
      } else if (was) {
        h.jumps = 1;
      }
    } else {
      final head = before + Hero.tall, next = y + Hero.tall;
      for (final box in level.boxes) {
        if ((h.x - box.x).abs() < 0.72 && head <= box.y + 0.12 && next > box.y) {
          y = box.y - Hero.tall;
          h.vy = -2;
          _openBox(box);
        }
      }
      if (errand?.kind == ErrandKind.chests) {
        for (final k in tokens) {
          if (!k.gone && (h.x - k.x).abs() < 1.4 && head <= k.y + 0.12 && next > k.y) {
            y = k.y - Hero.tall;
            h.vy = -2;
            _caught(k);
            break;
          }
        }
      }
      for (final c in crystals) {
        if (!c.gone && c.fly < 0 && (h.x - c.x).abs() < _reach && head <= c.y + 0.12 && next > c.y) {
          y = c.y - Hero.tall;
          h.vy = -2;
          _choose(c);
          break;
        }
      }
    }
    h.y = y;
  }

  double get _reach => crystals.length < 2 ? 1.2 : math.min(1.2, (crystals[1].x - crystals[0].x).abs() / 2);

  void _openBox(Box box) {
    box.bump = 1;
    if (!box.full) {
      _say(Beat.land);
      return;
    }
    box.full = false;
    if (box.heart && hero.hearts < fullHearts) {
      hero.hearts++;
      cries.add(Cry('❤', box.x, box.y + 1.6));
      _say(Beat.mega);
    } else {
      _gem(box.x, box.y + 1.5, 3);
      _say(Beat.box);
    }
    _burst(box.x, box.y + 1, 8, 0.15, 4);
  }

  void _gem(double x, double y, int many) {
    gems += many;
    score += 5 * many;
    cries.add(Cry('+$many', x, y));
  }

  /// A star forward, or to whatever is near enough and in front.
  void fire({Crystal? to}) {
    final h = hero;
    if (done) {
      return;
    }
    h
      ..cool = h.mega > 0 ? 0.16 : 0.24
      ..shooting = 0.18;
    final y = h.y + 0.62, x = h.x + h.face * 0.5;
    const speed = 17.0;
    if (to != null) {
      h.face = (to.x - h.x) < 0 ? -1 : 1;
      shots.add(Shot(h.x, y, 0, 0, to: to));
      _say(Beat.fire);
      return;
    }
    var aim = h.face > 0 ? 0.0 : math.pi;
    var best = 9.5;
    for (final (fx, fy) in [
      for (final f in level.foes)
        if (!f.gone && f.awake) (f.x, f.y + 0.4),
      if (boss.state == BossState.dizzy || boss.state == BossState.angry) (boss.x, boss.y),
    ]) {
      final dx = fx - x, dy = fy - y, far = math.sqrt(dx * dx + dy * dy);
      final open = boss.state == BossState.angry ? true : dx * h.face > 0 && dy.abs() < dx.abs() * 0.9 + 0.3;
      if (open && far < best) {
        best = far;
        aim = math.atan2(dy, dx);
      }
    }
    for (final turn in h.mega > 0 ? const [-0.2, 0.0, 0.2] : const [0.0]) {
      shots.add(Shot(x, y, math.cos(aim + turn) * speed, math.sin(aim + turn) * speed, big: h.mega > 0));
    }
    _say(Beat.fire);
  }

  void _hurt({double push = 0}) {
    final h = hero;
    if (h.safe > 0 || pace < 0.35 || done || boss.state == BossState.beaten) {
      return;
    }
    h
      ..hearts -= 1
      ..safe = 1.7
      ..vy = 9
      ..vx = push == 0 ? -h.face * 6 : push
      ..grounded = false;
    combo = 0;
    shake = 0.35;
    _burst(h.x, h.y + 0.6, 10, 0, 5);
    if (h.hearts <= 0) {
      _bubble();
    } else {
      _say(Beat.hurt);
    }
  }

  /// A bubble carries the hero back to the last place that was opened. Nothing that was done is undone.
  void _bubble() {
    if (onEmpty case final ask?) {
      if (level.top(hero.x) < 0) {
        hero.x = hero.safeX;
      }
      hero
        ..y = math.max(hero.y, level.top(hero.x) + 0.6)
        ..vx = 0
        ..vy = 0;
      empty = true;
      _rest = 0;
      ask();
      return;
    }
    final back = [for (final s in level.stops) if (s.open) s.wall + (s.kind == StopKind.bridge ? 11.5 : 1.5)].lastOrNull ?? 1.5;
    final inside = asking != null && hero.x > asking!.start - 2;
    hero
      ..hearts = fullHearts
      ..x = inside ? asking!.start + 1 : back
      ..vx = 0
      ..vy = 0
      ..safe = 2.4;
    hero.y = level.top(hero.x) + 2.5;
    if (chaser != null) {
      chaser = null;
      _chased = false;
    }
    _say(Beat.bubble);
  }

  /// The hearts are back, and the hero goes on from the same spot. For a moment nothing can touch them.
  void revive() {
    if (!empty) {
      return;
    }
    empty = false;
    hero
      ..hearts = fullHearts
      ..vy = 9
      ..grounded = false
      ..safe = 3;
    if (chaser case final c?) {
      chaser = math.min(c, hero.x - 9);
    }
    _burst(hero.x, hero.y + 0.6, 24, 1, 7);
  }

  void _fell() {
    final h = hero;
    h
      ..hearts -= 1
      ..vx = 0
      ..vy = 0
      ..x = h.safeX
      ..y = math.max(1, level.top(h.safeX)) + 2.5
      ..safe = 2;
    combo = 0;
    if (chaser case final c?) {
      chaser = math.min(c, h.x - 8);
    }
    if (h.hearts <= 0) {
      _bubble();
    } else {
      _say(Beat.bubble);
    }
  }

  // ---- Foes and stars ----

  void _foes(double dt) {
    if (dt == 0) {
      return;
    }
    final h = hero;
    for (final f in level.foes) {
      if (f.gone) {
        continue;
      }
      if (!f.awake) {
        f.awake = (f.x - h.x).abs() < 13;
        continue;
      }
      f.t += dt;
      f.hurt = math.max(0, f.hurt - dt * 4);
      switch (f.kind) {
        case FoeKind.bat:
          f.x = f.home + math.sin(f.t * 0.9) * 3;
          f.dir = math.cos(f.t * 0.9) < 0 ? -1 : 1;
          f.y += (math.cos(f.t * 3) * 1.4) * dt;
        case FoeKind.spitter:
          f.dir = h.x < f.x ? -1 : 1;
          if (f.t > 2.2 && (h.x - f.x).abs() < 10) {
            f.t = 0;
            shots.add(Shot(f.x + f.dir * 0.6, f.y + 0.9, f.dir * 5.2, 3.2, mine: false));
          }
        default:
          final speed = f.kind == FoeKind.thorn ? 1.1 : 1.9;
          final next = f.x + f.dir * speed * dt, ahead = next + f.dir * 0.4;
          if ((level.top(ahead) - f.y).abs() > 0.1 && f.vy == 0) {
            f.dir = -f.dir;
          } else {
            f.x = next;
          }
          f.vy -= 30 * dt;
          f.y += f.vy * dt;
          final top = level.top(f.x);
          if (f.y <= top) {
            f
              ..y = top
              ..vy = 0;
          }
      }
      if (f.y < -4) {
        f.life = 0;
        continue;
      }
      if ((f.x - h.x).abs() < 0.72 && h.y < f.y + f.height && h.y + Hero.tall > f.y) {
        if (h.vy < -0.5 && h.y > f.y + f.height * 0.35 && f.kind != FoeKind.thorn) {
          f.life = 0;
          h
            ..vy = 12
            ..jumps = 1;
          _pop(f);
        } else {
          _hurt(push: h.x < f.x ? -6 : 6);
        }
      }
    }
  }

  void _pop(Foe f) {
    popped++;
    combo++;
    _comboLeft = 3.2;
    score += 10 * combo;
    cries.add(Cry(combo > 1 ? '×$combo' : '+10', f.x, f.y + 1.2));
    _burst(f.x, f.y + 0.4, 16, f.kind.index / 4, 6);
    shake = math.max(shake, 0.12);
    _say(Beat.pop);
  }

  void _shotsStep(double dt) {
    for (final s in shots) {
      // A star that was sent to an answer gets there even when the world stands.
      final own = s.to == null ? dt : _step;
      s.t += own;
      if (s.to case final to?) {
        final dx = to.x - s.x, dy = to.y + Crystal.high / 2 - s.y, far = math.sqrt(dx * dx + dy * dy);
        if (to.gone || to.fly >= 0) {
          s.over = true;
        } else if (far < 0.5) {
          s.over = true;
          _choose(to);
        } else {
          s
            ..x += dx / far * 18 * own
            ..y += dy / far * 18 * own;
        }
        continue;
      }
      if (own == 0) {
        continue;
      }
      if (!s.mine) {
        s.vy -= (s.heavy ? 16 : 7) * own;
      }
      s
        ..x += s.vx * own
        ..y += s.vy * own;
      if (s.t > (s.mine ? 0.75 : 5) || (s.y < level.top(s.x))) {
        s.over = true;
        if (s.heavy && s.y > -1) {
          _burst(s.x, s.y + 0.2, 8, 0.08, 4);
        }
        continue;
      }
      if (s.mine) {
        for (final f in level.foes) {
          if (!f.gone && f.awake && (f.x - s.x).abs() < 0.65 && (f.y + f.height / 2 - s.y).abs() < 0.75 && s.hit.add(f)) {
            f
              ..life -= s.big ? 2 : 1
              ..hurt = 1;
            s.over = !s.big;
            if (f.gone) {
              _pop(f);
            }
            break;
          }
        }
        final hit = boss.state == BossState.dizzy || boss.state == BossState.angry;
        if (hit && !s.over && (boss.x - s.x).abs() < Boss.half && (boss.y - s.y).abs() < Boss.half && s.hit.add(boss)) {
          s.over = true;
          _bossHit(1);
        }
      } else if ((s.x - hero.x).abs() < 0.55 && s.y > hero.y - 0.1 && s.y < hero.y + Hero.tall) {
        s.over = true;
        _hurt(push: s.vx == 0 ? 0 : s.vx.sign * 6);
      }
    }
    shots.removeWhere((s) => s.over);
  }

  // ---- Places, and what lies on the way ----

  void _places(double dt, double slow) {
    final h = hero;
    for (final g in level.gems) {
      if (g.taken) {
        continue;
      }
      final dx = h.x - g.x, dy = h.y + 0.55 - g.y;
      if (dx.abs() > 4) {
        continue;
      }
      if (h.mega > 0 && !g.star && dx * dx + dy * dy < 9) {
        g
          ..x += dx * 0.16
          ..y += dy * 0.16;
      }
      if (dx.abs() < 0.7 && dy.abs() < 0.95) {
        g.taken = true;
        if (g.star) {
          star = true;
          score += 100;
          cries.add(Cry('⭐', g.x, g.y + 0.6));
          _burst(g.x, g.y, 40, 0.14, 7);
          _say(Beat.star);
        } else {
          gems++;
          score += 5;
          _burst(g.x, g.y, 3, 0.14, 2);
          _say(Beat.gem);
        }
      }
    }
    for (final s in level.springs) {
      s.push *= 0.9;
      if (h.grounded && (h.x - s.x).abs() < 0.6 && (h.y - s.y).abs() < 0.2) {
        h
          ..vy = 22
          ..grounded = false
          ..jumps = 1
          ..spin = 0;
        s.push = 1;
        _say(Beat.spring);
      }
    }
    for (final b in level.boxes) {
      b.bump *= 0.85;
    }
    if (asking == null || asking!.open) {
      for (final s in level.stops) {
        if (!s.open && h.x > s.start + 0.6) {
          chaser = null;
          // What was won on the way opens this one.
          if (s.kind != StopKind.boss && level.errands[level.stops.indexOf(s)].done && !(stillAsks?.call(s) ?? false)) {
            _pass(s);
            break;
          }
          asking = s;
          _wave = 1.5;
          if (s.kind == StopKind.boss) {
            boss
              ..state = BossState.shielded
              ..x = s.middle
              ..y = s.y + 11;
            _say(Beat.shield);
            if (!second) {
              first = true;
              score += 100;
              _say(Beat.first);
            }
          } else {
            _say(Beat.ask);
          }
          onAsk?.call();
          break;
        }
      }
    }
    for (final s in level.stops) {
      if (s.open && s.opened < 1) {
        s.opened = math.min(1, s.opened + dt * 1.6);
      }
    }
    for (final l in level.ledges) {
      if (l.there && l.grown < 1) {
        l.grown = math.min(1, l.grown + dt * 1.8);
      }
    }
    for (final c in crystals) {
      c
        ..born = math.min(1, c.born + dt * 2.4)
        ..bump *= 0.86;
      if (c.fly >= 0) {
        c.fly += dt * 1.9;
        _burst(flyAt(c).$1, flyAt(c).$2, 1, 0.13, 2);
        if (c.fly >= 1) {
          _arrived(c);
          break;
        }
      }
    }
    _workStep(dt);
    // While something is asked there is always somebody to jump on.
    final a = asking;
    if (a != null && !a.open && a.kind != StopKind.boss && crystals.isNotEmpty) {
      _wave -= slow;
      if (_wave <= 0) {
        _wave = 4.2;
        if (level.foes.where((f) => !f.gone && (f.x - a.middle).abs() < 8).length < 2) {
          _drop(a.wall - 0.9, a.y + 5, dir: -1);
        }
      }
    }
  }

  void _drop(double x, double y, {double dir = -1}) => level.foes.add(Foe(FoeKind.blob, x, y, dir: dir)..awake = true);

  /// Hangs this many answers over the place where something is asked.
  void hang(int many) {
    final a = asking;
    if (a == null || a.open) {
      return;
    }
    crystals.clear();
    work = null;
    final each = Stop.field / many;
    for (var i = 0; i < many; i++) {
      crystals.add(Crystal(i, a.middle + (i - (many - 1) / 2) * each, a.y + 4.35));
    }
  }

  /// Hangs the blocks of a bridge instead of answers.
  void build(Work b) {
    hang(b.blocks);
    work = b;
  }

  void _lay(Work b, Crystal c) {
    if (b.sent) {
      return;
    }
    if (c.index == b.blocks - 1) {
      send();
    } else if (c.index == 0) {
      if (b.laid.isNotEmpty) {
        if (b is! Parts) {
          cries.add(Cry('−${b.say(b.laid.last)}', c.x, c.y + 1.5));
        }
        b.laid.removeLast();
        _say(Beat.choose);
      }
    } else if (b.add(c.index)) {
      if (b is! Parts) {
        cries.add(Cry('+${b.say(b.laid.last)}', c.x, c.y + 1.5));
      }
      _burst(c.x, c.y, 6, 0.13, 3);
      _say(Beat.laid);
    }
  }

  /// The bridge that was built goes out over the pit.
  void send() {
    final b = work;
    if (b == null || b.sent || b.empty) {
      return;
    }
    b.run = 0;
    _say(Beat.sent);
  }

  void _workStep(double dt) {
    final b = work, a = asking;
    if (b == null || !b.sent || a == null) {
      return;
    }
    final before = b.run;
    b.run += dt;
    if (a.kind == StopKind.boss && b.kind == WorkKind.cannon) {
      // The big one keeps out of the way of the shot, so a miss is not taken for a hit.
      final side = math.cos(b.length * math.pi / 180) < 0 ? 3.4 : -3.4;
      boss.x += (a.middle + side - boss.x) * math.min(1, dt * 5);
    }
    bool comesTo(double time) => before < time && b.run >= time;
    if (comesTo(Work.out)) {
      if (b.fits) {
        final way = b.goal * math.pi / 180;
        switch (b.kind) {
          case WorkKind.bridge:
            _burst(a.wall + 10, a.y + 0.5, 40, 0.13, 7);
          case WorkKind.cannon:
            _burst(a.middle + math.cos(way) * Work.reach, a.y + Work.pivot + math.sin(way) * Work.reach, 50, 0.13, 7);
          case WorkKind.tank:
            _burst(a.middle, a.y + 0.2 + b.level * Work.high, 50, 0.13, 7);
          case WorkKind.sling:
            _burst(a.middle + Work.slingTo, a.y + 0.6, 50, 0.13, 7);
        }
        if (a.kind == StopKind.boss) {
          _burst(boss.x, boss.y, 40, 0.55, 8);
          shake = 0.35;
        }
      }
      _say(b.fits ? Beat.fits : Beat.falls);
    }
    if (b.fits && comesTo(Work.hold)) {
      if (b.kind == WorkKind.bridge) {
        built = b.goal;
      }
      work = null;
      crystals.clear();
      score += 50;
      onWork?.call(b, true);
      if (a.kind == StopKind.boss) {
        _strike();
        return;
      }
      _pass(a);
      for (final l in level.ledges) {
        if (b.kind == WorkKind.bridge && l.x0 > a.start && l.x0 < a.wall + 4) {
          l.grown = 1;
        }
      }
    } else if (!b.fits && comesTo(Work.end)) {
      // What was laid stays, to add to it or to take from it. What is longer than the line has no place on it.
      if (b is! Parts && b.length > b.most) {
        b.laid.clear();
      }
      b.run = -1;
      onWork?.call(b, false);
    }
  }

  void _choose(Crystal c) {
    c.bump = 1;
    if (work case final b?) {
      _lay(b, c);
      return;
    }
    shake = math.max(shake, 0.1);
    _say(Beat.choose);
    onChoose?.call(c.index);
  }

  /// The one who knows says what the answer that was hit is. What was not it turns out to be a blob in disguise.
  void answer(int index, bool right) {
    final c = crystals.where((c) => c.index == index && !c.gone && c.fly < 0).firstOrNull;
    if (c == null) {
      return;
    }
    if (right) {
      c.fly = 0;
      for (final other in crystals) {
        if (other != c && !other.gone) {
          other.gone = true;
          _burst(other.x, other.y + 0.6, 10, 0.6, 4);
        }
      }
    } else {
      c.gone = true;
      _burst(c.x, c.y + 0.6, 14, 0.75, 4);
      if (level.foes.where((f) => !f.gone && f.awake).length < 4) {
        _drop(c.x, c.y, dir: c.x < hero.x ? -1 : 1);
      }
    }
  }

  /// Where the chosen answer is on its way to what it opens.
  (double, double) flyAt(Crystal c) {
    final a = asking!;
    final (tx, ty) = a.kind == StopKind.boss ? (boss.x, boss.y) : (a.wall, a.y + 2);
    final p = _easeIn(c.fly.clamp(0, 1).toDouble());
    return (c.x + (tx - c.x) * p, c.y + 0.6 + (ty - c.y - 0.6) * p + math.sin(p * math.pi) * 1.5);
  }

  void _arrived(Crystal c) {
    final a = asking!;
    crystals.clear();
    shake = 0.5;
    score += 50;
    a.kind == StopKind.boss ? _strike() : _pass(a);
  }

  /// A shield is broken, and the big one falls.
  void _strike() {
    boss
      ..state = BossState.dizzy
      // Everyone who was helped is here to help.
      ..life = Boss.lives - helped
      .._left = 6;
    hero.mega = math.max(hero.mega, 4);
    _burst(boss.x, boss.y, 60, 0.55, 9);
    _say(Beat.struck);
  }

  void _pass(Stop a) {
    a.open = true;
    asking = null;
    _burst(a.wall, a.y + 2, 50, 0.13, 8);
    hero
      ..mega = a.kind == StopKind.forge ? 16 : 9
      ..hearts = math.min(fullHearts, hero.hearts + 1);
    if (a.kind == StopKind.cage) {
      friend = true;
      friendX = a.wall;
      friendY = a.y + 2;
    }
    for (final l in level.ledges) {
      if (!l.there && l.x0 > a.start && l.x0 < a.wall + 4) {
        l.there = true;
      }
    }
    _say(Beat.open);
  }

  // ---- Those who need help ----

  void _errands(double dt, double slow) {
    final h = hero;
    final here = asking != null ? null : level.errands.where((e) => !e.done && h.x > e.start && h.x < e.end).firstOrNull;
    if (here != errand) {
      errand = here;
      tokens.clear();
      if (here != null) {
        if (!here.met) {
          here.met = true;
          _say(Beat.errand);
        }
        onErrand?.call();
      }
    }
    for (final e in level.errands) {
      if (e.done && e.glad < 1) {
        e.glad = math.min(1, e.glad + dt * 0.5);
      }
    }
    final e = errand;
    if (e == null) {
      return;
    }
    Token? got;
    for (final k in tokens) {
      k
        ..t += slow
        ..born = math.min(1, k.born + dt * 2.6)
        ..bump *= 0.86
        ..cool = math.max(0, k.cool - dt);
      if (k.gone || k.born < 0.8) {
        continue;
      }
      final dx = h.x - k.x;
      switch (e.kind) {
        case ErrandKind.thieves:
          // They run from whoever comes near, but not far, and only when the hero moves.
          final near = dx.abs() < 2.6;
          if (near) {
            k.dir = dx > 0 ? -1 : 1;
          }
          final next = k.x + k.dir * (near ? 3.2 : 1.3) * slow;
          if ((next - k.home).abs() > 1.3) {
            k.dir = near ? k.dir : -k.dir;
          } else {
            k.x = next;
          }
          if (h.vy < -0.5 && dx.abs() < 1 && h.y > k.y + 0.15 && h.y < k.y + 1.15) {
            h
              ..vy = 12
              ..grounded = false
              ..jumps = 1;
            got ??= k;
          }
        case ErrandKind.pieces:
          if (k.cool <= 0 && dx.abs() < (tokens.length > 4 ? 0.8 : 1.1) && h.y < k.y + Token.high * 0.4 && h.y + Hero.tall > k.y - Token.high * 0.4) {
            k.cool = 0.8;
            got ??= k;
          }
        case ErrandKind.chests:
          break;
      }
    }
    if (got != null) {
      _caught(got);
    }
  }

  void _caught(Token k) {
    k.bump = 1;
    shake = math.max(shake, 0.1);
    _say(Beat.choose);
    onPick?.call(k.index);
  }

  /// Lays this many things over the field. Where [gone] is true there is nothing any more.
  void lay(int many, {Set<int> gone = const {}}) {
    final e = errand;
    if (e == null) {
      return;
    }
    tokens.clear();
    final each = Errand.field / many;
    for (var i = 0; i < many; i++) {
      final y = switch (e.kind) {
        ErrandKind.thieves => e.y,
        ErrandKind.chests => e.y + 2.5,
        // Many pieces hang in two rows, so there is room for the words on them.
        ErrandKind.pieces => e.y + (many > 4 && i.isOdd ? 4.9 : 2.9),
      };
      tokens.add(Token(i, e.middle + (i - (many - 1) / 2) * each, y, gone: gone.contains(i)));
    }
  }

  void picked(int index, Pick what) {
    final k = tokens.where((k) => k.index == index && !k.gone).firstOrNull;
    if (k == null || what == Pick.stays) {
      return;
    }
    k.gone = true;
    _burst(k.x, k.y + 0.5, what == Pick.taken ? 26 : 14, what == Pick.taken ? 0.13 : 0.75, what == Pick.taken ? 6 : 4);
    if (what == Pick.taken) {
      score += 10;
      _say(Beat.gem);
    }
  }

  /// Everything was found, and the gift is the hero's.
  void help() {
    final e = errand;
    if (e == null) {
      return;
    }
    e.done = true;
    errand = null;
    tokens.clear();
    score += 50;
    hero.hearts = math.min(fullHearts, hero.hearts + 1);
    _burst(e.giver, e.y + 1, 40, 0.13, 7);
    _say(Beat.helped);
  }

  // ---- The big one ----

  void _bossStep(double dt) {
    final b = boss;
    if (b.state == BossState.away || dt == 0) {
      return;
    }
    final a = level.stops.last;
    b
      ..t += dt
      ..hurt = math.max(0, b.hurt - dt * 5);
    final high = a.y + 7.35;
    switch (b.state) {
      case BossState.shielded || BossState.angry:
        b
          ..x += (a.middle + math.sin(b.t * 0.8) * 4 - b.x) * math.min(1, dt * 2)
          ..y += (high + math.sin(b.t * 2) * 0.25 - b.y) * math.min(1, dt * 2.4)
          ..rest -= dt;
        if (b.rest <= 0 && (b.state == BossState.angry || crystals.isNotEmpty)) {
          // Something that is made takes more jumps than one answer, so there is more time between what falls.
          b.rest = (2.4 - b.broken * 0.35) * (work == null ? 1 : 2);
          if (b.broken > 0 && level.foes.where((f) => !f.gone && f.awake).length < 2 && (b.t * 10).floor().isEven) {
            _drop(b.x, b.y - 1, dir: hero.x < b.x ? -1 : 1);
          } else {
            shots.add(Shot(b.x, b.y - 1, ((hero.x - b.x) * 0.9).clamp(-5.0, 5.0), 1, mine: false, heavy: true));
          }
          _say(Beat.slam);
        }
      case BossState.dizzy:
        final floor = a.y + 1.1;
        if (b.y > floor) {
          b.y = math.max(floor, b.y - dt * 13);
          if (b.y == floor) {
            shake = 0.6;
            _burst(b.x, a.y, 24, 0.1, 6);
            _say(Beat.slam);
          }
        } else if (hero.vy < -0.5 && (hero.x - b.x).abs() < Boss.half + 0.2 && hero.y < b.y + Boss.half && hero.y > b.y) {
          hero
            ..vy = 14
            ..jumps = 1;
          _bossHit(2);
        }
        if ((b._left -= dt) <= 0 && b.state == BossState.dizzy) {
          b.state = BossState.angry;
        }
      case BossState.beaten:
        b.y -= dt * 0.8;
        if ((b.t * 9).floor() != ((b.t - dt) * 9).floor()) {
          _burst(b.x + math.sin(b.t * 31) * 1.3, b.y + math.cos(b.t * 23) * 1.3, 18, (b.t * 0.7) % 1, 7);
          shake = 0.3;
          _say(Beat.pop);
        }
        _ending += dt;
        if (_ending > 2.6 && !done) {
          done = true;
          b.state = BossState.away;
          onDone?.call();
        }
      default:
    }
  }

  void _bossHit(int by) {
    final b = boss;
    b
      ..life -= by
      ..hurt = 1;
    score += 5 * by;
    _burst(b.x, b.y, 6, 0.02, 5);
    _say(Beat.pop);
    if (b.life > 0) {
      return;
    }
    b.broken++;
    // This may be called while the stars are gone through, so they are only marked.
    for (final s in shots) {
      s.over |= !s.mine;
    }
    if (b.broken < Boss.shields) {
      b
        ..state = BossState.shielded
        ..rest = 3;
      _burst(b.x, b.y, 50, 0.6, 8);
      _say(Beat.shield);
      onAsk?.call();
    } else {
      b
        ..state = BossState.beaten
        ..t = 0;
      for (final f in level.foes) {
        if (f.awake) {
          f.life = 0;
        }
      }
      score += 200;
      level.stops.last.open = true;
      asking = null;
      _say(Beat.win);
    }
  }

  // ---- The race, the chase and the friend ----

  void _racers(double dt) {
    final h = hero;
    // The other one runs only while the hero can, so thinking never costs the race.
    if (asking == null && !_looking && !second && !first && h.x > 4) {
      final ahead = rival - h.x;
      rival += dt * (ahead > 14 ? 2.6 : ahead < -14 ? 6.2 : 4.7);
      if (rival >= bossX) {
        second = true;
      }
    }
    if (chaser == null && !_chased && h.x > level.chaseFrom && h.x < level.chaseTo - 6) {
      chaser = h.x - 9;
      _chased = true;
      shake = 0.6;
      _say(Beat.chase);
    }
    if (chaser case final c?) {
      chaser = math.max(c + dt * 6, h.x - 8.5);
      if (chaser! > h.x - 2.2) {
        chaser = h.x - 6;
        _hurt(push: 11);
      }
      if (h.x > level.chaseTo) {
        chaser = null;
      }
      shake = math.max(shake, 0.06);
    }
    if (friend) {
      friendX += (h.x - h.face * 1.3 - friendX) * math.min(1, dt * 5);
      friendY += (h.y + 1.7 + math.sin(t * 3) * 0.2 - friendY) * math.min(1, dt * 5);
      _friendCool -= dt;
      if (_friendCool <= 0) {
        for (final f in level.foes) {
          if (!f.gone && f.awake && (f.x - friendX).abs() < 7 && (f.y - friendY).abs() < 4) {
            final dx = f.x - friendX, dy = f.y + 0.4 - friendY, far = math.sqrt(dx * dx + dy * dy);
            shots.add(Shot(friendX, friendY, dx / far * 13, dy / far * 13));
            _friendCool = 1.3;
            break;
          }
        }
      }
    }
  }

  void _after(double dt, double slow) {
    shake = math.max(0, shake - dt * 1.4);
    _shine(dt);
    _comboLeft -= slow;
    if (_comboLeft <= 0) {
      combo = 0;
    }
    for (final s in sparks) {
      s
        ..t += dt
        ..vy -= 9 * dt
        ..x += s.vx * dt
        ..y += s.vy * dt;
    }
    sparks.removeWhere((s) => s.t > s.life);
    for (final c in cries) {
      c.t += dt;
    }
    cries.removeWhere((c) => c.t > 1);
  }

  int _salt = 0;
  double _any() => (math.sin(++_salt * 12.9898) * 43758.5453) % 1;

  void _burst(double x, double y, int count, double hue, double speed) {
    for (var i = 0; i < count && sparks.length < 260; i++) {
      final way = _any() * math.pi * 2, fast = speed * (0.3 + _any() * 0.7);
      sparks.add(Spark(x, y, math.cos(way) * fast, math.sin(way) * fast + speed * 0.3, (hue + _any() * 0.12) % 1, 0.06 + _any() * 0.12, 0.35 + _any() * 0.5));
    }
  }

  // ---- Without movement ----

  /// On a screen that keeps still there is no running: every answer that is found takes the hero to the next place.
  void arriveStill() {
    _arriveStill();
    _shine(10);
    notifyListeners();
  }

  void _arriveStill() {
    final a = asking;
    if (a == null) {
      hero.x = level.stops.first.start + 2;
    } else if (a.kind != StopKind.boss) {
      a
        ..open = true
        ..opened = 1;
      friend |= a.kind == StopKind.cage;
      for (final l in level.ledges) {
        if (!l.there) {
          l
            ..there = true
            ..grown = 1;
        }
      }
      hero.x = level.stops[level.stops.indexOf(a) + 1].start + 2;
    } else if (++boss.broken >= Boss.shields) {
      boss.state = BossState.away;
      a.open = true;
      asking = null;
      crystals.clear();
      done = true;
      onDone?.call();
      notifyListeners();
      return;
    }
    hero.y = level.top(hero.x);
    friendX = hero.x - 1.3;
    friendY = hero.y + 1.7;
    asking = level.stops.firstWhere((s) => !s.open);
    if (asking!.kind == StopKind.boss) {
      boss
        ..state = BossState.shielded
        ..x = asking!.middle
        ..y = asking!.y + 7.35;
    }
    crystals.clear();
    onAsk?.call();
    notifyListeners();
  }
}

double _easeIn(double p) => p * p * (3 - 2 * p) * 0.6 + p * p * 0.4;
