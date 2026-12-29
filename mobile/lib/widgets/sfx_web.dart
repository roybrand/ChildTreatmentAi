import 'package:web/web.dart' as web;

/// Short sounds made in the browser from plain tones, so the app needs no sound files.
class SfxPlayer {
  const SfxPlayer._();

  static web.AudioContext? _context;

  /// Plays notes one after another: each is a frequency in hertz and a length in seconds.
  static void notes(List<(double, double)> notes, {double volume = 0.18, String wave = 'sine'}) {
    try {
      final context = _context ??= web.AudioContext();
      // A browser starts sound only after the user touched the page; the first tap wakes it.
      if (context.state == 'suspended') {
        context.resume();
      }
      var at = context.currentTime + 0.01;
      for (final (frequency, length) in notes) {
        final tone = context.createOscillator()..type = wave;
        final level = context.createGain();
        tone.frequency.setValueAtTime(frequency, at);
        level.gain.setValueAtTime(0.0001, at);
        level.gain.exponentialRampToValueAtTime(volume, at + 0.015);
        level.gain.exponentialRampToValueAtTime(0.0001, at + length);
        tone.connect(level);
        level.connect(context.destination);
        tone.start(at);
        tone.stop(at + length + 0.02);
        at += length * 0.85;
      }
    } catch (_) {
      // A browser that cannot play sound plays none. Sound is never needed to understand anything.
    }
  }

  /// The phone's own short buzz. A browser has none.
  static void buzz({bool strong = false}) {}
}
