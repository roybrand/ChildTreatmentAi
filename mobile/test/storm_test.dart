import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/sky/ride.dart';
import 'package:child_treatment/sky/storm.dart';
import 'package:flutter_test/flutter_test.dart';

/// A player who sees what is coming: leaves a lit lane, jumps over a stone, and throws when the storm is overhead.
void _play(Storm storm, Ride ride) {
  final lit = {for (final b in storm.bolts) if (!b.struck) b.lane};
  double near(Iterable<int> lanes) => [for (final l in lanes) Storm.lanes[l]].reduce((a, b) => (a - ride.x).abs() <= (b - ride.x).abs() ? a : b);
  if (storm.phase == StormPhase.charge && lit.isEmpty) {
    ride.aim = storm.x.clamp(-1.0, 1.0);
    if ((ride.x - storm.x).abs() < 0.25) {
      storm.throwStar(ride.x);
    }
  } else if (lit.isNotEmpty) {
    ride.aim = near([for (var l = 0; l < 3; l++) if (!lit.contains(l)) l]);
  }
  for (final s in storm.stones) {
    final way = s.at - ride.d - SkyView.riderZ;
    if (!s.passed && way > 0 && way < 5) {
      ride.doTrick();
    }
  }
}

void main() {
  (Storm, Ride, List<StormBeat>, List<int>) make(int seed) {
    final beats = <StormBeat>[];
    final count = [0, 0];
    late final Storm storm;
    storm = Storm(seed: seed, friend: 1, beat: beats.add, onCaught: () => count[0]++, onEmpty: () => count[1]++);
    final ride = Ride(Look.of(LookKind.meadow))
      ..free = true
      ..chasing = true;
    ride.onStar = (_) => storm.stars++;
    return (storm, ride, beats, count);
  }

  double run(Storm storm, Ride ride, {required bool plays, double most = 60}) {
    var time = 0.0;
    while (storm.chasing && storm.hearts > 0 && time < most) {
      if (plays) {
        _play(storm, ride);
      }
      storm.step(1 / 60, ride);
      ride.step(1 / 60);
      time += 1 / 60;
    }
    return time;
  }

  test('whoever looks out is never hit, whatever comes, and every chase ends', () {
    for (var seed = 0; seed < 60; seed++) {
      final (storm, ride, beats, count) = make(seed);
      for (var stretch = 0; stretch < 6; stretch++) {
        storm.ahead = seed % 4;
        storm.start(stretch);
        final time = run(storm, ride, plays: true);
        expect(time, lessThan(30), reason: 'seed $seed, stretch $stretch');
        expect(storm.phase, StormPhase.away);
      }
      expect((storm.hearts, count[0]), (Storm.fullHearts, 6), reason: 'seed $seed: $beats');
      expect(beats.where((b) => b == StormBeat.burst), hasLength(3));
      expect(beats.contains(StormBeat.slam), isFalse);
    }
  });

  test('whoever does nothing is hit, and after the mending goes on from the same spot', () {
    var empty = 0;
    for (var seed = 0; seed < 20; seed++) {
      final (storm, ride, beats, count) = make(seed);
      for (var stretch = 0; stretch < 6; stretch++) {
        storm.start(stretch);
        while (storm.chasing) {
          run(storm, ride, plays: false);
          if (storm.hearts == 0) {
            final left = storm.left;
            // Nothing moves until the board is mended.
            storm.step(1, ride);
            expect(storm.left, left);
            storm.repair();
            expect(storm.hearts, Storm.fullHearts);
          }
        }
      }
      expect(count[0], 6);
      expect(beats, contains(StormBeat.slam));
      empty += count[1];
    }
    expect(empty, greaterThan(20));
  });

  test('the first part has only stones, and answers that were not it make the next chase longer', () {
    final (storm, ride, beats, _) = make(3);
    storm.start(0);
    final short = storm.left;
    run(storm, ride, plays: true);
    expect(beats.contains(StormBeat.lightning), isFalse);
    storm.ahead = 2;
    storm.start(0);
    expect(storm.left, short + 4);
    expect(storm.ahead, 0);
    expect(storm.hearts, Storm.fullHearts);
  });

  test('a crash at the very end leaves no mark on the question after it', () {
    final (storm, ride, _, _) = make(3);
    storm
      ..start(0)
      ..phase = StormPhase.closing
      ..left = 0.01
      ..safe = 1.7
      ..hurtFlash = 1;
    storm.step(0.02, ride);
    expect(storm.phase, StormPhase.away);
    for (var i = 0; i < 120; i++) {
      storm.rest(1 / 60);
    }
    expect((storm.safe, storm.hurtFlash, storm.shake), (0, 0, 0));
  });

  test('a star hits only when the storm is overhead, and it is thrown only at a storm that is charged', () {
    final (storm, ride, beats, _) = make(3);
    storm
      ..start(1)
      ..stars = 9;
    expect(storm.throwStar(0), isFalse);
    while (storm.phase == StormPhase.run) {
      _play(storm, ride);
      storm.step(1 / 60, ride);
      ride.step(1 / 60);
    }
    final need = storm.need;
    while (storm.x > -0.4) {
      storm.step(1 / 60, ride);
    }
    expect(storm.throwStar(0.7), isTrue);
    // Not two at once.
    expect(storm.throwStar(0.7), isFalse);
    for (var i = 0; i < 40; i++) {
      storm.step(1 / 60, ride);
    }
    expect((storm.need, beats.last == StormBeat.missed || beats.contains(StormBeat.missed)), (need, true));
  });
}
