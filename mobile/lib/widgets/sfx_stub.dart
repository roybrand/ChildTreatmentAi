/// Where no sound can be made.
class SfxPlayer {
  const SfxPlayer._();

  static void notes(List<(double, double)> notes, {double volume = 0.18, String wave = 'sine'}) {}

  static void crowd(double volume, double seconds) {}

  static void tune(List<(double, double, double, String, double)> notes) {}

  static void buzz({bool strong = false}) {}
}
