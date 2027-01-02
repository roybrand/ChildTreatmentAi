import 'dart:io' show Platform;

import 'package:flutter_tts/flutter_tts.dart';

import 'reading_now.dart';

/// Speaks with the phone's own text-to-speech voices. Nothing is sent anywhere: the voice runs on the device.
///
/// A line is spoken only when the phone has a voice for its language. A phone with no Hebrew voice
/// says nothing for a Hebrew line, which is better than reading Hebrew in a voice that cannot.
class Speaker {
  const Speaker._();

  static final FlutterTts _tts = FlutterTts();
  static bool _ready = false;

  // Lines wait their turn, one after another. Stopping bumps the generation so that waiting lines are dropped.
  static Future<void> _queue = Future<void>.value();
  static int _generation = 0;

  /// Only phones: the plugin is not set up for the other platforms here.
  static bool get available => Platform.isAndroid || Platform.isIOS;

  /// Speaks after anything already being said, a little slower than usual.
  /// [language] is a BCP 47 tag such as he-IL or en-US.
  /// [voice] is 1 for the woman in a conversation, and is told apart by its pitch.
  static void speak(String text, {String language = 'he-IL', bool slowly = false, int voice = 0}) {
    if (!available || text.trim().isEmpty) {
      return;
    }
    final generation = _generation;
    _queue = _queue.then((_) async {
      if (generation != _generation) {
        return;
      }
      try {
        if (!_ready) {
          await _tts.awaitSpeakCompletion(true);
          // The word being said, so the text on screen can light it up.
          _tts.setProgressHandler((text, start, end, word) => readingNow.value = ReadingAt(text, start, end));
          _tts.setCompletionHandler(() => readingNow.value = null);
          _ready = true;
        }
        final has = await _tts.isLanguageAvailable(language);
        // Android answers true, iOS answers 1.
        if (has != true && has != 1) {
          return;
        }
        await _tts.setLanguage(language);
        await _tts.setSpeechRate(slowly ? 0.28 : 0.45);
        await _tts.setPitch(voice == 1 ? 1.35 : 1);
        await _tts.speak(text);
      } catch (_) {
        // A voice that fails must never interrupt the learner.
      }
    });
  }

  /// True when the phone has a voice for [language], such as he-IL.
  static Future<bool> hasVoice(String language) async {
    if (!available) {
      return false;
    }
    try {
      final voice = await _tts.isLanguageAvailable(language);
      return voice == true || voice == 1;
    } catch (_) {
      return false;
    }
  }

  static void stop() {
    if (!available) {
      return;
    }
    _generation++;
    readingNow.value = null;
    _tts.stop().catchError((_) {});
  }
}
