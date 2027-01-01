import 'dart:math' as math;

/// Chance that comes out the same everywhere for the same seed, so two players could one day run the same level.
class Dice {
  Dice(int seed) : _at = seed % 2147483646 + 1;

  int _at;

  double next() => (_at = _at * 16807 % 2147483647) / 2147483647;
  int of(int n) => (next() * n).floor();
  int from(int low, int high) => low + of(high - low + 1);
  bool chance(double p) => next() < p;
}

enum FoeKind {
  /// Walks, and can be jumped on.
  blob,

  /// Flies in waves.
  bat,

  /// Has thorns, so it can only be shot.
  thorn,

  /// Stands and spits.
  spitter,
}

class Foe {
  Foe(this.kind, this.x, this.y, {this.dir = -1, double? home})
      : home = home ?? x,
        life = switch (kind) { FoeKind.thorn => 2, FoeKind.spitter => 3, _ => 1 };

  final FoeKind kind;
  double x, y, vy = 0, t = 0, hurt = 0;
  final double home;
  double dir;
  int life;

  /// It sleeps until the hero is near.
  bool awake = false;
  bool get gone => life <= 0;
  double get height => kind == FoeKind.spitter ? 1.3 : 0.85;
}

/// Something to stand on from above and to jump through from below. It may go up and down.
class Ledge {
  Ledge(this.x0, this.x1, this.y, {this.sway = 0, this.phase = 0, this.there = true});

  final double x0, x1, y, sway, phase;

  /// A bridge is there only after its gate was opened, and grows from 0 to 1.
  bool there;
  double grown = 1;
  double at(double t) => y + (sway == 0 ? 0 : math.sin(t * 1.5 + phase) * sway);
}

/// A box that is hit from below, and gives what is in it.
class Box {
  Box(this.x, this.y, {this.heart = false});

  /// Its middle, and its lower side.
  final double x, y;
  final bool heart;
  bool full = true;
  double bump = 0;
}

class Gem {
  Gem(this.x, this.y, {this.star = false});

  double x, y;

  /// The one star of the level that is hidden well.
  final bool star;
  bool taken = false;
}

class Spring {
  Spring(this.x, this.y);

  final double x, y;
  double push = 0;
}

/// A board beside the road. What it says is known to the one who draws it.
class Sign {
  const Sign(this.x, this.y, this.kind);

  final double x, y;
  final int kind;
}

enum StopKind { bridge, cage, forge, boss }

/// A place where the way is shut until something is solved.
class Stop {
  Stop(this.kind, this.start, this.y);

  final StopKind kind;
  final double start, y;

  static const field = 10.4, room = 13.0;
  double get middle => start + room / 2;
  double get wall => start + room;
  bool open = false;
  double opened = 0;
}

/// How something is looked for: on the run, in a box, or in pieces that hang over the road.
enum ErrandKind { thieves, chests, pieces }

/// Somebody on the way who needs help, and the open field where what they need is. What is won opens the next gate
/// without a question. Whoever runs by is asked at the gate instead, so nobody is held here.
class Errand {
  Errand(this.index, this.kind, this.start, this.y);

  final int index;

  /// A question that has no pieces makes another kind of it.
  ErrandKind kind;
  final double start, y;

  static const field = 15.6, room = 21.0;
  double get giver => start + 2.2;
  double get middle => start + 4.4 + field / 2;
  double get end => start + room;
  bool met = false, done = false;

  /// How glad they are, from 0 to 1, after they were helped.
  double glad = 0;
}

/// A level: the ground, and everything that waits on it. It is made from a number, and the same number makes the
/// same level again.
class Level {
  Level._();

  factory Level.make(int seed) {
    final level = Level._();
    _Maker(level, Dice(seed)).build();
    return level;
  }

  /// The height of each column, and 0 where there is nothing to stand on.
  final ground = <int>[];
  final ledges = <Ledge>[];
  final boxes = <Box>[];
  final gems = <Gem>[];
  final foes = <Foe>[];
  final springs = <Spring>[];
  final signs = <Sign>[];
  final stops = <Stop>[];
  final errands = <Errand>[];

  /// Where something big runs after the hero, and where it gives up.
  double chaseFrom = 0, chaseTo = 0;

  double top(num x) {
    final c = x.floor();
    final h = c < 0 || c >= ground.length ? 3 : ground[c];
    return h == 0 ? -99 : h.toDouble();
  }
}

class _Maker {
  _Maker(this.l, this.dice);

  final Level l;
  final Dice dice;
  int h = 3, _last = -1;
  double get x => l.ground.length.toDouble();

  void flat(int n) => l.ground.addAll(List.filled(n, h));
  void pit(int n) => l.ground.addAll(List.filled(n, 0));
  void gem(double x, double y) => l.gems.add(Gem(x, y));
  void foe(FoeKind kind, double x, double y) => l.foes.add(Foe(kind, x, y));

  void arc(double from, double wide, double y) {
    final n = math.max(3, wide.round());
    for (var i = 0; i < n; i++) {
      gem(from + wide * (i + 0.5) / n, y + 1.5 + math.sin((i + 0.5) / n * math.pi) * 1.3);
    }
  }

  void build() {
    l.signs.addAll([Sign(3.5, 3, 0), Sign(10.5, 3, 1)]);
    flat(14);
    for (var i = 0; i < 4; i++) {
      gem(6.0 + i, 4);
    }
    // One of the first three parts hides the star.
    final star = dice.of(3);
    // All three ways of looking come in every level, in another order.
    final ways = [...ErrandKind.values];
    for (var i = 2; i > 0; i--) {
      final k = dice.of(i + 1), way = ways[i];
      ways[i] = ways[k];
      ways[k] = way;
    }
    for (final (part, kind) in const [StopKind.bridge, StopKind.cage, StopKind.forge].indexed) {
      final hidden = part == star ? dice.from(1, 4) : -1;
      for (var i = 0; i < 6; i++) {
        i == hidden ? _high(star: true) : _piece(part);
        if (i == 2) {
          flat(3);
          l.errands.add(Errand(part, ways[part], x, h.toDouble()));
          flat(Errand.room.round() + 2);
        }
      }
      _stop(kind);
    }
    _chase();
    _stop(StopKind.boss);
    flat(12);
  }

  void _stop(StopKind kind) {
    flat(3);
    l.stops.add(Stop(kind, x, h.toDouble()));
    flat(Stop.room.round() + 1);
    if (kind == StopKind.bridge) {
      // Nobody jumps over this one. The bridge comes when the gate opens.
      l.ledges.add(Ledge(x, x + 9, h.toDouble(), there: false)..grown = 0);
      arc(x, 9, h - 0.4);
      pit(9);
    }
    flat(3);
  }

  void _piece(int part) {
    var k = dice.of(8);
    if (k == _last) {
      k = (k + 1 + dice.of(6)) % 8;
    }
    _last = k;
    switch (k) {
      case 0:
        _gap(dice.from(2, 3));
      case 1:
        _islands(2 + math.min(1, part));
      case 2:
        _hill(part);
      case 3:
        _boxes();
      case 4:
        _high();
      case 5:
        _spitter();
      case 6:
        _bats(1 + part);
      default:
        _thorns(part);
    }
  }

  void _gap(int wide) {
    flat(3);
    arc(x - 0.5, wide + 1, h.toDouble());
    pit(wide);
    flat(3);
    foe(FoeKind.blob, x - 0.5, h.toDouble());
    flat(2);
  }

  void _islands(int many) {
    flat(2);
    for (var i = 0; i < many; i++) {
      pit(2);
      final y = h + dice.from(0, 3) * 0.5;
      l.ledges.add(Ledge(x, x + 3, y, sway: dice.chance(0.4) ? 0.6 : 0, phase: dice.next() * 6));
      for (var k = 0; k < 3; k++) {
        gem(x + 0.5 + k, y + 1.6);
      }
      pit(3);
    }
    pit(2);
    flat(3);
  }

  void _hill(int part) {
    final up = h >= 5 ? -2 : h <= 2 ? 2 : dice.chance(0.6) ? 1 : -1;
    flat(2);
    h += up;
    flat(2);
    gem(x - 0.5, h + 1.2);
    foe(FoeKind.blob, x - 1, h.toDouble());
    if (up > 0 && h < 6) {
      h++;
      flat(3);
      foe(part > 0 ? FoeKind.thorn : FoeKind.blob, x - 1, h.toDouble());
      h--;
    }
    flat(3);
  }

  void _boxes() {
    flat(2);
    final n = dice.from(2, 4);
    for (var i = 0; i < n; i++) {
      l.boxes.add(Box(x + 0.5 + i, h + 2.6, heart: i == 1 && dice.chance(0.5)));
    }
    foe(FoeKind.blob, x + 1, h.toDouble());
    foe(FoeKind.blob, x + 3, h.toDouble());
    flat(6);
  }

  void _high({bool star = false}) {
    flat(3);
    l.springs.add(Spring(x - 0.5, h.toDouble()));
    final y = h + 5.0;
    l.ledges.add(Ledge(x + 1, x + 6, y));
    for (var i = 0; i < 4; i++) {
      gem(x + 1.8 + i, y + 0.8);
    }
    if (star) {
      l.gems.add(Gem(x + 8, y + 2.2, star: true));
    }
    foe(FoeKind.blob, x + 4, h.toDouble());
    flat(8);
  }

  void _spitter() {
    flat(5);
    h++;
    flat(2);
    foe(FoeKind.spitter, x - 1, h.toDouble());
    h--;
    for (var i = 0; i < 3; i++) {
      gem(x + 0.8 + i, h + 0.8);
    }
    flat(4);
  }

  void _bats(int many) {
    for (var i = 0; i < 8; i++) {
      gem(x + 1 + i, h + 1.4 + math.sin(i * 0.8) * 0.9);
    }
    for (var i = 0; i < many; i++) {
      foe(FoeKind.bat, x + 5 + i * 3, h + 2.2 + i * 0.5);
    }
    flat(10);
  }

  void _thorns(int part) {
    flat(3);
    foe(FoeKind.thorn, x + 1, h.toDouble());
    if (part > 0) {
      foe(FoeKind.blob, x + 3.5, h.toDouble());
    }
    for (var i = 0; i < 4; i++) {
      gem(x + 0.5 + i, h + 2.4);
    }
    flat(6);
  }

  /// A long run with no time to stop: small pits, low hills, and many gems.
  void _chase() {
    flat(6);
    l.chaseFrom = x;
    for (var i = 0; i < 9; i++) {
      flat(3);
      switch (dice.of(3)) {
        case 0:
          arc(x - 0.5, 3, h.toDouble());
          pit(2);
        case 1:
          h += h >= 4 ? -1 : 1;
          for (var k = 0; k < 3; k++) {
            gem(x + 0.5 + k, h + 0.9);
          }
        default:
          l.boxes.add(Box(x + 1.5, h + 2.6));
          for (var k = 0; k < 4; k++) {
            gem(x + k, h + 0.9);
          }
      }
      flat(4);
    }
    flat(4);
    l.chaseTo = x;
    flat(2);
  }
}
