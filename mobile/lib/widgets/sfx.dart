/// The sounds of the games: soft, short, and never a sound for a mistake, since nothing is marked wrong.
///
/// In the browser they are tones made on the spot. On a phone they are the system click and a light buzz.
/// They can be switched off from any game, and they are off in tests.
library;

import 'sfx_stub.dart' if (dart.library.js_interop) 'sfx_web.dart' if (dart.library.io) 'sfx_native.dart';

class Sfx {
  const Sfx._();

  /// Switched off by the learner from a game's bar, and in tests.
  static bool muted = false;

  /// Picking something up, or taking it off.
  static void pick() => _play([(660, 0.08)], buzz: true);

  /// Putting something down.
  static void drop() => _play([(440, 0.09)], buzz: true);

  /// One thing dealt into its place.
  static void tick() => _play([(880, 0.05)], volume: 0.1);

  /// The pans tip: a low, soft note, not a buzzer.
  static void tip() => _play([(330, 0.12)], volume: 0.12, wave: 'triangle');

  /// Something came right: three rising notes.
  static void success() => _play([(523, 0.12), (659, 0.12), (784, 0.22)], strong: true);

  /// The end of an episode: a short tune.
  static void fanfare() => _play([(523, 0.12), (659, 0.12), (784, 0.12), (1047, 0.3)], strong: true);

  /// A nail is finished: each one a step higher, so a hand is a little tune.
  static void nail(int index) => _play([(const [523.0, 587.0, 659.0, 784.0, 880.0][index % 5], 0.1), (const [784.0, 880.0, 988.0, 1175.0, 1319.0][index % 5], 0.22)], volume: 0.12, buzz: true);

  /// The brush on a nail: hardly heard.
  static void brush() => _play([(1200, 0.03)], volume: 0.025, wave: 'triangle');

  /// A gem set in its place.
  static void gem() => _play([(1568, 0.05), (2093, 0.05), (2637, 0.16)], volume: 0.08, buzz: true);

  /// Something that was closed opens.
  static void unlock() => _play([(523, 0.09), (659, 0.09), (784, 0.09), (1047, 0.09), (1319, 0.09), (1568, 0.4)], volume: 0.15, strong: true);

  /// A ball is sent off: a short, low thump.
  static void kick() => _play([(170, 0.05), (85, 0.13)], volume: 0.3, wave: 'triangle', buzz: true);

  /// The ball is in, and the crowd is glad: [much] from 0 to 1.
  static void cheer(double much) {
    _play([(523, 0.1), (784, 0.1), (1047, 0.25)], strong: true);
    if (!muted) {
      SfxPlayer.crowd(0.06 + 0.1 * much, 1.4 + 1.4 * much);
    }
  }

  /// Something is poured into the glass: the fuller it is, from 0 to 1, the higher it sounds, like a real glass.
  static void pour(double full) => _play([(260 + 520 * full, 0.05), (300 + 560 * full, 0.07)], volume: 0.12, buzz: true);

  /// The spoon goes around.
  static void stir(double done) => _play([(392 * (1 + done), 0.07), (494 * (1 + done), 0.09)], volume: 0.07);

  /// A bubble pops.
  static void pop() => _play([(900, 0.02), (1500, 0.04)], volume: 0.1, buzz: true);

  /// The board rushes ahead.
  static void whoosh() => _play([(220, 0.05), (330, 0.05), (494, 0.06), (740, 0.1)], volume: 0.14, wave: 'triangle', buzz: true);

  /// A star on the way: each one the next note of a tune that goes up and down.
  static void star(int index) {
    const tune = [523.0, 587.0, 659.0, 784.0, 880.0, 1047.0, 880.0, 784.0, 659.0, 587.0];
    _play([(tune[index % tune.length], 0.06), (tune[index % tune.length] * 2, 0.12)], volume: 0.08);
  }

  /// Through the gate, into another world.
  static void portal() => _play([(392, 0.07), (523, 0.07), (659, 0.07), (784, 0.07), (1047, 0.07), (1319, 0.07), (1568, 0.45)], volume: 0.16, strong: true);

  /// A puff of perfume.
  static void spray() => _play([(3200, 0.03), (2600, 0.04), (2100, 0.05)], volume: 0.03, wave: 'triangle', buzz: true);

  /// The camera.
  static void shutter() => _play([(2400, 0.02), (900, 0.05), (1047, 0.12), (1568, 0.3)], volume: 0.12, buzz: true);

  /// Off the ground, and off the air.
  static void jump() => _play([(330, 0.05), (494, 0.06), (659, 0.07)], volume: 0.09, wave: 'triangle');
  static void leap() => _play([(494, 0.05), (740, 0.06), (988, 0.08)], volume: 0.09, wave: 'triangle');

  /// A star is sent.
  static void zap() => _play([(1400, 0.03), (880, 0.04), (520, 0.05)], volume: 0.05, wave: 'square');

  /// Somebody was caught: the more in a row, the higher.
  static void caught(int inRow) => _play([(440 * (1 + 0.12 * (inRow > 10 ? 10 : inRow)), 0.05), (880 * (1 + 0.12 * (inRow > 10 ? 10 : inRow)), 0.1)], volume: 0.11, wave: 'square', buzz: true);

  /// The hero was touched: a soft fall, and up again.
  static void oof() => _play([(392, 0.07), (294, 0.1), (440, 0.08)], volume: 0.1, wave: 'triangle', buzz: true);

  /// Something heavy came down.
  static void slam() => _play([(140, 0.06), (70, 0.2)], volume: 0.28, wave: 'triangle', strong: true);

  /// How long the piece of music of [music] is, in seconds.
  static double bar(MusicMood mood) => 16 * _eighth(mood);
  static double _eighth(MusicMood mood) => switch (mood) { MusicMood.run => 0.2, MusicMood.rush => 0.165, MusicMood.think => 0.3 };

  /// Two bars of the music of the adventure, made on the spot. While the world waits, only its quiet part is heard.
  static void music(int part, MusicMood mood) {
    if (muted) {
      return;
    }
    final e = _eighth(mood);
    // Four chords that go around: the root of each, and its tune.
    const roots = [110.0, 87.31, 130.81, 98.0];
    const third = [1.2, 1.25, 1.25, 1.25];
    final notes = <(double, double, double, String, double)>[];
    for (var half = 0; half < 2; half++) {
      final c = (part * 2 + half) % 4, root = roots[c];
      final chord = [root * 4, root * 4 * third[c], root * 6, root * 8];
      for (var i = 0; i < 8; i++) {
        final at = (half * 8 + i) * e;
        if (mood == MusicMood.think) {
          if (i % 2 == 0) {
            notes.add((at, chord[const [0, 1, 2, 1][i ~/ 2]], e * 2.4, 'sine', 0.022));
          }
          continue;
        }
        notes.add((at, root * (i.isOdd ? 2 : 1), e * 0.85, 'triangle', 0.075));
        final tune = const [[0, 2, 3, 2, 1, 2, 0, -1], [3, -1, 2, 1, 2, -1, 1, 0], [0, 1, 2, 3, 2, 3, 1, 2]][(part ~/ 2 + half) % 3][i];
        if (tune >= 0) {
          notes.add((at, chord[tune], e * 0.7, 'square', mood == MusicMood.rush ? 0.02 : 0.016));
        }
        if (i % 4 == 0 || (mood == MusicMood.rush && i.isEven)) {
          notes.add((at, 150, 0.13, 'drum', 0.16));
        }
        if (i % 4 == 2) {
          notes.add((at, 1900, 0.04, 'square', 0.012));
        }
      }
    }
    SfxPlayer.tune(notes);
  }

  static void _play(
    List<(double, double)> notes, {
    double volume = 0.18,
    String wave = 'sine',
    bool buzz = false,
    bool strong = false,
  }) {
    if (muted) {
      return;
    }
    SfxPlayer.notes(notes, volume: volume, wave: wave);
    if (buzz || strong) {
      SfxPlayer.buzz(strong: strong);
    }
  }
}

/// What the music goes with: the road, something that runs after the hero, or a quiet moment to think.
enum MusicMood { run, rush, think }
