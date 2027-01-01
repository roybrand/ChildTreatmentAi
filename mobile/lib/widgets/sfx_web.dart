import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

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

  /// Many notes at once: when each begins, its frequency, its length, its wave, and how loud it is. A note whose
  /// wave is "drum" falls fast, like a drum.
  static void tune(List<(double, double, double, String, double)> notes) {
    try {
      final context = _context ??= web.AudioContext();
      if (context.state == 'suspended') {
        context.resume();
      }
      final now = context.currentTime + 0.05;
      for (final (start, frequency, length, wave, volume) in notes) {
        final at = now + start;
        final drum = wave == 'drum';
        final tone = context.createOscillator()..type = drum ? 'sine' : wave;
        final level = context.createGain();
        tone.frequency.setValueAtTime(frequency, at);
        if (drum) {
          tone.frequency.exponentialRampToValueAtTime(40, at + length);
        }
        level.gain.setValueAtTime(0.0001, at);
        level.gain.exponentialRampToValueAtTime(volume, at + 0.008);
        level.gain.exponentialRampToValueAtTime(0.0001, at + length);
        tone.connect(level);
        level.connect(context.destination);
        tone.start(at);
        tone.stop(at + length + 0.02);
      }
    } catch (_) {
      // As above.
    }
  }

  static web.AudioBuffer? _noise;

  /// Many voices together, far away: soft noise around the pitch of a voice, rising and fading.
  static void crowd(double volume, double seconds) {
    try {
      final context = _context ??= web.AudioContext();
      final rate = context.sampleRate;
      final noise = _noise ??= () {
        final random = math.Random();
        final samples = Float32List((rate * 2).toInt());
        for (var i = 0; i < samples.length; i++) {
          samples[i] = random.nextDouble() * 2 - 1;
        }
        return context.createBuffer(1, samples.length, rate)..copyToChannel(samples.toJS, 0);
      }();
      final at = context.currentTime + 0.01;
      final source = context.createBufferSource()
        ..buffer = noise
        ..loop = true;
      final voices = context.createBiquadFilter()..type = 'bandpass';
      voices.frequency.setValueAtTime(620, at);
      voices.frequency.linearRampToValueAtTime(1050, at + seconds * 0.3);
      voices.frequency.linearRampToValueAtTime(560, at + seconds);
      voices.Q.setValueAtTime(0.9, at);
      final level = context.createGain();
      level.gain.setValueAtTime(0.0001, at);
      level.gain.exponentialRampToValueAtTime(volume, at + 0.18);
      level.gain.exponentialRampToValueAtTime(0.0001, at + seconds);
      source.connect(voices);
      voices.connect(level);
      level.connect(context.destination);
      source.start(at);
      source.stop(at + seconds + 0.05);
    } catch (_) {
      // As above: without sound nothing is lost.
    }
  }

  /// The phone's own short buzz. A browser has none.
  static void buzz({bool strong = false}) {}
}
