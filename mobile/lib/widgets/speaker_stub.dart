/// Where nothing can speak: the tests, and the phone until a text-to-speech plugin is added.
class Speaker {
  const Speaker._();

  static bool get available => false;

  /// True when there is a voice for [language], such as he-IL.
  static Future<bool> hasVoice(String language) async => false;

  /// [language] is a BCP 47 tag such as he-IL or en-US.
  static void speak(String text, {String language = 'he-IL', bool slowly = false, int voice = 0}) {}

  static void stop() {}
}
