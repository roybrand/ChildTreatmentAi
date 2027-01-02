import 'dart:math' as math;

import '../strings.dart';

/// A slope: so much up for so much to the right.
class Slope {
  const Slope(this.up, [this.over = 1]);

  final int up, over;
  double get value => up / over;

  /// As it is written in a book: 2, −1, ½, 1½. Only halves are used.
  String get text => over == 1 ? _n(up) : '${up < 0 ? '−' : ''}${up.abs() > over ? up.abs() ~/ over : ''}½';

  @override
  bool operator ==(Object other) => other is Slope && other.up * over == up * other.over;
  @override
  int get hashCode => value.hashCode;

  /// All that can be set on the laser, from the steepest way down to the steepest way up.
  static const all = [Slope(-3), Slope(-2), Slope(-3, 2), Slope(-1), Slope(-1, 2), Slope(0), Slope(1, 2), Slope(1), Slope(3, 2), Slope(2), Slope(3)];
}

String _n(int n) => n < 0 ? '−${-n}' : '$n';

/// The laser: y = mx + b. It leaves the bike, which is always at x = 0, so b is how high the bike is.
class Beam {
  const Beam(this.m, this.b);

  final Slope m;
  final int b;

  double at(num x) => m.value * x + b;
  bool through((int, int) p) => p.$2 * m.over == m.up * p.$1 + b * m.over;

  /// As it is written in a book: no 1 before x, and nothing that is 0.
  String get text {
    final x = switch (m) { Slope(up: 0) => '', Slope(up: 1, over: 1) => 'x', Slope(up: -1, over: 1) => '−x', _ => '${m.text}x' };
    final end = b == 0 ? '' : b > 0 ? '+ $b' : '− ${-b}';
    return 'y = ${[if (x.isNotEmpty) x, if (x.isEmpty) _n(b) else if (end.isNotEmpty) end].join(' ')}';
  }
}

/// What is looked for.
enum HackKind { height, slope, both, parallel }

/// One line that has to pass through every drone at once, and through no friend. Everything here is made and checked by
/// code.
class Hack {
  Hack(this.kind, this.beam, this.targets, {this.friends = const [], this.live = false, this.other});

  final HackKind kind;
  final Beam beam;
  final List<(int, int)> targets, friends;

  /// The line is seen while it is set, to get to know it. Later only where it leaves the bike is seen.
  final bool live;

  /// The line that this one has to be parallel to.
  final Beam? other;

  bool get asksSlope => kind != HackKind.height;
  bool get asksHeight => kind != HackKind.slope;

  static const width = 10, top = 8;

  bool solves(Beam b) => targets.every(b.through) && !friends.any(b.through);
  int hit(Beam b) => targets.where(b.through).length;

  static String point((int, int) p) => '\u2066(${p.$1}, ${p.$2})\u2069';

  String get ask => switch (kind) {
        HackKind.height => Strings.hackHeight(beam.m.text),
        HackKind.slope => Strings.hackSlope(beam.b),
        HackKind.both => Strings.hackBoth(targets.length),
        HackKind.parallel => Strings.hackParallel('\u2066${other!.text}\u2069', point(targets.single)),
      };

  /// What to look at after a line that missed: first what is already right in it.
  String hint(Beam b) {
    if (friends.any(b.through)) {
      return Strings.hackFriend;
    }
    if (b.m == beam.m) {
      return b.b > beam.b ? Strings.hackTooHigh : Strings.hackTooLow;
    }
    if (kind == HackKind.parallel) {
      return Strings.hackNotParallel;
    }
    if (b.m.up.sign * beam.m.up.sign < 0) {
      return beam.m.up > 0 ? Strings.hackGoesUp : Strings.hackGoesDown;
    }
    if (b.b == beam.b) {
      return b.m.value.abs() > beam.m.value.abs() ? Strings.hackTooSteep : Strings.hackTooFlat;
    }
    return hit(b) > 0 ? Strings.hackOneHit : Strings.hackStairs;
  }

  /// The way to the line, from its beginning to its end.
  List<(String, String?)> get steps {
    final m = beam.m, p = targets.first;
    final climb = m.up * p.$1 / m.over;
    final each = Slope(m.up.abs(), m.over).text;
    final back = (Strings.hackBack(point(p), p.$1, climb > 0, each), '${p.$2} ${climb < 0 ? '+' : '−'} ${p.$1}·$each = ${_n(beam.b)}');
    return [
      if (kind == HackKind.height) (Strings.hackStepGiven(m.text), null),
      if (kind == HackKind.slope) ...[
        (Strings.hackStepFrom(beam.b, point(p)), '${_n(p.$2 - beam.b)} : ${p.$1} = ${m.text}'),
      ],
      if (kind == HackKind.both) ...[
        (Strings.hackStepRise(point(p), point(targets.last)), '${targets.last.$2} − ${p.$2} = ${_n(targets.last.$2 - p.$2)}'),
        (Strings.hackStepRun, '${targets.last.$1} − ${p.$1} = ${targets.last.$1 - p.$1}'),
        (Strings.hackStepDivide, '${_n(targets.last.$2 - p.$2)} : ${targets.last.$1 - p.$1} = ${m.text}'),
      ],
      if (kind == HackKind.parallel) (Strings.hackStepParallel, 'm = ${m.text}'),
      if (asksHeight) back,
      (Strings.hackStepEnd, beam.text),
    ];
  }

  /// The seven of the first district: four groups of drones, and three shields of its keeper. Each one asks a little more.
  static List<Hack> district(int seed) {
    final r = math.Random(seed);
    return [
      _make(r, HackKind.height, const [Slope(1), Slope(2)], live: true),
      _make(r, HackKind.slope, const [Slope(1), Slope(2), Slope(3)], live: true),
      _make(r, HackKind.both, const [Slope(1), Slope(2), Slope(3)]),
      _make(r, HackKind.both, const [Slope(-1), Slope(-2)], many: 3, friend: true),
      _make(r, HackKind.both, const [Slope(1, 2), Slope(3, 2)]),
      _make(r, HackKind.parallel, const [Slope(2), Slope(-1), Slope(1, 2)]),
      _make(r, HackKind.both, const [Slope(-1, 2), Slope(-3, 2), Slope(-2)], friend: true),
    ];
  }

  static Hack _make(math.Random r, HackKind kind, List<Slope> slopes, {bool live = false, int many = 2, bool friend = false}) {
    while (true) {
      final beam = Beam(slopes[r.nextInt(slopes.length)], r.nextInt(top + 1));
      final on = [for (var x = 2; x < width; x++) if ((beam.m.up * x) % beam.m.over == 0) (x, beam.b + beam.m.up * x ~/ beam.m.over)].where((p) => p.$2 >= 0 && p.$2 <= top).toList()..shuffle(r);
      final need = kind == HackKind.parallel ? 1 : many;
      if (on.length < need) {
        continue;
      }
      final targets = on.take(need).toList()..sort((a, b) => a.$1.compareTo(b.$1));
      final friends = <(int, int)>[];
      if (friend) {
        // Near the way of the line, and never on it. Level with the first drone, so a flat shot does not do.
        final f = (targets.first.$1 + 2, targets.first.$2);
        // Not so near to another one that it is hard to tell them apart.
        if (f.$1 > width || beam.through(f) || targets.any((t) => math.sqrt(math.pow(t.$1 - f.$1, 2) + math.pow(t.$2 - f.$2, 2)) < 1.4)) {
          continue;
        }
        friends.add(f);
      }
      Beam? other;
      if (kind == HackKind.parallel) {
        final b = beam.b + (beam.b > 4 ? -1 : 1) * (2 + r.nextInt(2));
        other = Beam(beam.m, b);
      }
      return Hack(kind, beam, targets, friends: friends, live: live, other: other);
    }
  }
}

/// A short question that starts the bike again: how high is this line there?
class Reboot {
  Reboot(this.beam, this.x, this.answers);

  final Beam beam;
  final int x;
  final List<int> answers;
  int get right => beam.at(x).round();
  final gone = <int>{};
  String? hint;
  bool shown = false, solved = false;
  bool get full => shown || solved;

  factory Reboot.make(math.Random r) {
    final m = Slope(1 + r.nextInt(3)), x = 2 + r.nextInt(3), b = 1 + r.nextInt(5);
    final beam = Beam(m, b), right = m.up * x + b;
    // The b was forgotten, or everything was added up.
    final wrong = {m.up * x, m.up + x + b, right + 1, right + 2}..remove(right);
    return Reboot(beam, x, [right, ...wrong.take(2)]..shuffle(r));
  }

  String why(int answer) => answer == beam.m.up * x ? Strings.rebootForgot(beam.b) : Strings.rebootTimes(beam.m.up, x);
  String get line => '${beam.m.up}·$x + ${beam.b} = $right';

  void choose(int answer) {
    if (full || gone.contains(answer)) {
      return;
    }
    if (answer == right) {
      solved = true;
      hint = null;
    } else {
      gone.add(answer);
      hint = why(answer);
    }
  }
}
