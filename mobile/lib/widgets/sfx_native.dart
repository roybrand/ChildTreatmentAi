import 'package:flutter/services.dart';

/// On a phone: the system's own click for a tone, and a short buzz you can feel.
class SfxPlayer {
  const SfxPlayer._();

  static void notes(List<(double, double)> notes, {double volume = 0.18, String wave = 'sine'}) {
    SystemSound.play(SystemSoundType.click);
  }

  /// A phone has no such sound of its own.
  static void crowd(double volume, double seconds) {}

  static void buzz({bool strong = false}) {
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }
}
