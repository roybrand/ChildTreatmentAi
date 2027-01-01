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
