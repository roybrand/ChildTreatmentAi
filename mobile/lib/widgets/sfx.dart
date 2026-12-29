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
