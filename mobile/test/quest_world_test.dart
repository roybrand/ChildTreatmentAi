import 'package:child_treatment/quest/bot.dart';
import 'package:child_treatment/quest/level.dart';
import 'package:child_treatment/quest/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// A world whose answers are known: the one at [right] opens the way.
World _world(int seed, {int many = 4, int Function(int asked)? right, List<Beat>? beats}) {
  final world = World(seed);
  var asked = -1;
  world
    ..onBeat = beats?.add
    ..onAsk = () {
      asked++;
      _goal[world] = right?.call(asked) ?? 1;
      world.hang(many);
    }
    ..onChoose = (i) => world.answer(i, i == _goal[world]);
  return world;
}

void _run(World world, double seconds, [void Function(Pad pad)? hold]) {
  final pad = Pad();
  for (var i = 0; i < seconds * 60; i++) {
    hold?.call(pad);
    world.step(1 / 60, pad);
  }
}

/// Takes the hero straight to a place where something is asked.
void _at(World world, int stop) {
  for (final s in world.level.stops.take(stop)) {
    s.open = true;
  }
  final s = world.level.stops[stop];
  world.hero
    ..x = s.start + 1
    ..y = s.y;
  _run(world, 0.5);
}

void main() {
  test('every level can be finished, and has all it should', () {
    final times = <double>[];
    for (var seed = 0; seed < 60; seed++) {
      final level = Level.make(seed);
      expect(level.stops.map((s) => s.kind), [StopKind.bridge, StopKind.cage, StopKind.forge, StopKind.boss]);
      expect(level.gems.where((g) => g.star).length, 1, reason: '$seed');
      expect(level.foes.length, greaterThan(8), reason: '$seed');
      final world = _world(seed, right: (n) => n % 4);
      final done = canFinish(world, () => _goal[world]);
      expect(done, isTrue, reason: 'seed $seed stuck at ${world.hero.x.toStringAsFixed(1)}, ${world.hero.y.toStringAsFixed(1)} of ${level.ground.length}, ${world.boss.state}');
      times.add(world.t);
    }
    times.sort();
    printOnFailure('$times');
    // This is without a stop to think or to look around. A child takes a few minutes, and there is an end.
    expect(times[30], inInclusiveRange(45, 200), reason: '$times');
  });

  test('the same number makes the same level, and the same play ends the same', () {
    World played() {
      final world = _world(7);
      _run(world, 12, (pad) => pad
        ..right = true
        ..jump = world.t % 1 < 0.3);
      return world;
    }

    final a = played(), b = played();
    expect(a.level.ground, b.level.ground);
    expect((a.hero.x, a.hero.y, a.score), (b.hero.x, b.hero.y, b.score));
  });

  test('the light comes back place by place, never goes down, and is whole when the big one is beaten', () {
    for (final seed in [2, 9]) {
      final world = _world(seed);
      _run(world, 0.1);
      expect((world.lights, world.light), (0, 0));
      _at(world, 0);
      world.answer(0, false);
      _run(world, 1);
      // An answer that does not fit takes nothing.
      expect(world.light, 0);
      var before = 0.0;
      final seen = <double>{};
      world.addListener(() {
        expect(world.light, greaterThanOrEqualTo(before));
        seen.add(before = world.light);
      });
      expect(canFinish(world, () => _goal[world]), isTrue);
      expect(seen.length, greaterThan(3));
      expect((world.light, world.lights), (1, World.fullLight));
    }
  });

  test('whoever stands still to think has all the time there is', () {
    final world = _world(3);
    _at(world, 0);
    expect(world.crystals, hasLength(4));
    _run(world, 1);
    final (t, rival, hearts) = (world.t, world.rival, world.hero.hearts);
    _run(world, 120);
    expect(world.pace, 0);
    expect(world.t, closeTo(t, 0.01));
    expect(world.rival, rival);
    expect(world.hero.hearts, hearts);
    // Moving brings it back.
    _run(world, 0.5, (pad) => pad.right = true);
    expect(world.pace, greaterThan(0.9));
  });

  test('the big one waits too', () {
    final world = _world(4);
    _at(world, 3);
    _run(world, 3, (pad) => pad.right = (world.t * 2).floor().isEven);
    _run(world, 1);
    final hearts = world.hero.hearts, t = world.t;
    _run(world, 60);
    expect(world.hero.hearts, hearts);
    expect(world.t, closeTo(t, 0.01));
  });

  test('an answer that was not it costs no heart and no points, and leaves the others', () {
    final beats = <Beat>[];
    final world = _world(5, beats: beats);
    _at(world, 0);
    final (hearts, score) = (world.hero.hearts, world.score);
    world.fire(to: world.crystals[0]);
    _run(world, 1);
    expect(world.crystals[0].gone, isTrue);
    expect(world.crystals.where((c) => !c.gone), hasLength(3));
    expect(world.level.stops.first.open, isFalse);
    expect((world.hero.hearts, world.score), (hearts, score));
    // The right one opens the way, and the bridge grows.
    world.fire(to: world.crystals[1]);
    _run(world, 2);
    expect(world.level.stops.first.open, isTrue);
    expect(world.level.ledges.where((l) => !l.there), isEmpty);
    expect(world.hero.mega, greaterThan(0));
    expect(beats, containsAll([Beat.ask, Beat.choose, Beat.open]));
  });

  test('nobody goes past a gate, or over the pit behind it, before it is open', () {
    final world = _world(6);
    _at(world, 0);
    _run(world, 6, (pad) => pad
      ..right = true
      ..jump = (world.t * 3).floor().isEven);
    expect(world.hero.x, lessThan(world.level.stops.first.wall));
  });

  test('one jump does not reach an answer by chance, and two do', () {
    final world = _world(8);
    _at(world, 1);
    world.hero.x = world.crystals[0].x;
    var n = 0;
    _run(world, 1.2, (pad) => pad.jump = n++ < 20);
    expect(world.crystals[0].gone, isFalse);
    n = 0;
    _run(world, 1.2, (pad) {
      n++;
      pad.jump = n < 20 || (n > 24 && n < 50);
    });
    expect(world.crystals[0].gone, isTrue);
  });

  test('a star can finish the big one while what it threw is still in the air', () {
    final world = _world(4);
    _at(world, 3);
    world.boss
      ..state = BossState.angry
      ..life = 1
      ..rest = 9
      ..x = world.hero.x + 3
      ..y = world.hero.y + 3;
    world.shots
      ..add(Shot(world.boss.x, world.boss.y, 0, 0))
      ..add(Shot(world.boss.x - 2, world.boss.y + 3, 0, 1, mine: false, heavy: true))
      ..add(Shot(world.boss.x + 2, world.boss.y + 3, 0, 1, mine: false, heavy: true));
    world.step(1 / 60, Pad());
    expect(world.boss.broken, 1);
    expect(world.shots.where((s) => !s.mine), isEmpty);
    expect(world.boss.state, BossState.shielded);
  });

  test('no hearts left is a bubble back to the last open place, with all that was done', () {
    final world = _world(9);
    _at(world, 1);
    world
      ..score = 500
      ..gems = 12;
    world.hero
      ..hearts = 1
      ..x = world.level.stops[1].start - 4;
    world.asking = null;
    world.level.foes.add(Foe(FoeKind.thorn, world.hero.x + 0.5, world.hero.y)..awake = true);
    _run(world, 0.3, (pad) => pad.right = true);
    expect(world.hero.hearts, World.fullHearts);
    expect((world.score, world.gems), (500, 12));
    expect(world.level.stops.first.open, isTrue);
  });

  test('with a question for the hearts nothing moves until they are back, and it goes on from the same spot', () {
    final world = _world(9);
    var asked = 0;
    world.onEmpty = () => asked++;
    world.hero.hearts = 1;
    world.level.foes.add(Foe(FoeKind.thorn, world.hero.x + 0.5, world.hero.y)..awake = true);
    _run(world, 0.5, (pad) => pad.right = true);
    final (x, y, t) = (world.hero.x, world.hero.y, world.t);
    expect((asked, world.empty, world.hero.hearts), (1, true, 0));
    expect(y, greaterThan(world.level.top(x)));
    _run(world, 3, (pad) => pad.right = true);
    expect((world.hero.x, world.hero.y, world.t, asked), (x, y, t, 1));
    world.revive();
    expect((world.empty, world.hero.hearts), (false, World.fullHearts));
    // What was standing there can not take a heart at once.
    _run(world, 1, (_) {});
    expect(world.hero.hearts, World.fullHearts);
    expect((world.hero.x - x).abs(), lessThan(1));
  });

  test('a fall with the last heart asks on firm ground', () {
    final world = _world(9);
    world.onEmpty = () {};
    world.hero
      ..hearts = 1
      ..y = -20;
    _run(world, 0.1, (_) {});
    expect(world.empty, isTrue);
    expect(world.level.top(world.hero.x), greaterThan(0));
    expect(world.hero.y, greaterThan(world.level.top(world.hero.x)));
  });

  group('the bridge that is as long as the answer', () {
    (World, List<(int, bool)>) at(Work bridge) {
      final world = _world(9), sent = <(int, bool)>[];
      _at(world, 0);
      world
        ..onWork = ((work, fits) => sent.add((work.length, fits)))
        ..build(bridge);
      return (world, sent);
    }

    void hit(World world, int block) {
      world.fire(to: world.crystals[block]);
      _run(world, 0.8, (_) {});
    }

    test('what is too short or too long falls, and what was laid stays to be mended', () {
      final (world, sent) = at(Work(const [1, 5], 12, 20));
      final stop = world.level.stops.first;
      // With nothing laid there is nothing to send.
      hit(world, 3);
      expect(world.work!.sent, isFalse);
      hit(world, 2);
      hit(world, 2);
      hit(world, 3);
      _run(world, Work.end, (pad) => pad.right = true);
      expect((sent.single, world.work!.length, stop.open), ((10, false), 10, false));
      hit(world, 2);
      world.send();
      _run(world, Work.end + 0.2, (_) {});
      expect(sent.last, (15, false));
      hit(world, 0);
      hit(world, 1);
      hit(world, 1);
      expect(world.hero.hearts, World.fullHearts);
      world.send();
      _run(world, Work.end, (_) {});
      expect((sent.last, stop.open, world.built, world.work), ((12, true), true, 12, null));
      // And it holds whoever walks over it.
      _run(world, 4, (pad) => pad.right = world.hero.x < stop.wall + 7);
      expect(world.hero.x, greaterThan(stop.wall + 6));
      expect(world.hero.y, closeTo(stop.y, 0.1));
    });

    test('in front of the big one a star is thrown, and the one that lands on the mark breaks a shield', () {
      final world = _world(9), sent = <(int, bool)>[];
      for (final s in world.level.stops.take(3)) {
        s.open = true;
      }
      _at(world, 3);
      world
        ..onWork = ((work, fits) => sent.add((work.length, fits)))
        ..build(Work(const [1, 5], 11, 20).thrown());
      expect(world.boss.state, BossState.shielded);
      hit(world, 2);
      hit(world, 2);
      world.send();
      _run(world, Work.end + 0.1, (_) {});
      expect((sent.single, world.boss.state, world.work!.length), ((10, false), BossState.shielded, 10));
      hit(world, 1);
      world.send();
      _run(world, Work.hold + 0.1, (_) {});
      expect((sent.last, world.boss.state, world.work, world.crystals.length), ((11, true), BossState.dizzy, null, 0));
      expect((world.boss.broken, world.boss.life, world.built, world.level.stops.last.open), (0, Boss.lives, null, false));
      expect(world.hero.hearts, World.fullHearts);
    });

    test('a star lands as far as its number, and a small miss is still seen', () {
      double lands(int goal, int to) => (Work(const [1], goal, 1000).thrown()..laid.add(to)).lands - Work.slingFrom;
      const far = Work.slingTo - Work.slingFrom;
      expect(lands(20, 20), closeTo(far, 1e-9));
      expect(lands(20, 10), closeTo(far / 2, 1e-9));
      expect(lands(20, 19), closeTo(far - 0.9, 1e-9));
      expect(lands(20, 21), closeTo(far + 0.9, 1e-9));
      expect(lands(20, 25), closeTo(far * 1.25, 1e-9));
      expect(lands(20, 900), closeTo(far + 2.5, 1e-9));
    });

    test('a lock that is missed by a little is seen beside the shot, on the right side and never under the road', () {
      Work turned(int goal, int to) => Work(const [1], goal, 180, kind: WorkKind.cannon)..laid.add(to);
      expect(turned(60, 60).lock, 60);
      expect(turned(60, 59).lock, 67);
      expect(turned(60, 61).lock, 53);
      expect(turned(60, 20).lock, 60);
      expect(turned(3, 4).lock, 0);
      expect(turned(176, 175).lock, 180);
    });

    test('it is never longer than the line on the road, and the next block is always known', () {
      final (world, _) = at(Work(const [1, 5], 18, 20));
      for (var i = 0; i < 5; i++) {
        hit(world, 2);
      }
      expect(world.work!.length, 20);
      for (var i = 0; i < 10 && !world.work!.fits; i++) {
        hit(world, world.work!.next);
      }
      expect((world.work!.length, world.work!.next), (18, 3));
    });
  });

  test('without movement, every answer found leads to the next place until the end', () {
    final world = _world(2);
    var ended = 0;
    world.onDone = () => ended++;
    world.arriveStill();
    for (var i = 0; i < 6; i++) {
      expect(world.crystals, hasLength(4), reason: '$i');
      world.arriveStill();
    }
    expect(world.done, isTrue);
    expect(ended, 1);
  });
}

final _goal = Expando<int>();
