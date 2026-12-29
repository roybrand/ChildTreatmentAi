import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'reading_now.dart';

/// Speaks with the browser's voices.
///
/// A line is spoken only by a voice of its own language. A browser with no Hebrew voice says nothing for a
/// Hebrew line, instead of reading Hebrew and its numbers in an English voice, which is worse than silence.
/// A voice on the computer is preferred. Some browsers, such as Edge, also offer voices that run on the
/// browser maker's servers; one of those is used only when there is no voice on the computer for the language.
class Speaker {
  const Speaker._();

  static bool get available => true;

  static List<web.SpeechSynthesisVoice> _voices() {
    try {
      return web.window.speechSynthesis.getVoices().toDart;
    } catch (_) {
      return const [];
    }
  }

  /// A voice for a language tag such as he-IL. Hebrew is also tagged "iw" by some systems.
  static web.SpeechSynthesisVoice? _voiceFor(String language) {
    final wanted = language.split('-').first.toLowerCase();
    final names = wanted == 'he' ? const ['he', 'iw'] : [wanted];
    final matching = _voices().where((v) => names.contains(v.lang.toLowerCase().split(RegExp('[-_]')).first)).toList();
    if (matching.isEmpty) {
      return null;
    }
    return matching.firstWhere((v) => v.localService, orElse: () => matching.first);
  }

  /// True when the browser has a voice for [language]. The browser reads its voices in the background when
  /// the page opens, so the first ask may wait a moment for them.
  static Future<bool> hasVoice(String language) async {
    for (var attempt = 0; attempt < 5 && _voices().isEmpty; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return _voiceFor(language) != null;
  }

  /// Speaks after anything already being said, a little slower than usual.
  /// [language] is a BCP 47 tag such as he-IL or en-US.
  static void speak(String text, {String language = 'he-IL'}) {
    final voice = _voiceFor(language);
    if (text.trim().isEmpty || voice == null) {
      return;
    }
    final utterance = web.SpeechSynthesisUtterance(text)
      ..lang = voice.lang
      ..voice = voice
      ..rate = 0.85;
    // The word being said, so the text on screen can light it up. Not every voice reports words; with one
    // that does not, the line simply stays as it is.
    utterance.onboundary = ((web.SpeechSynthesisEvent e) {
      if (e.name == 'word') {
        readingNow.value = wordAt(text, e.charIndex, e.charLength);
      }
    }).toJS;
    // A block body, so the function returns nothing: a function given to JavaScript may only return JS types.
    utterance.onstart = ((web.Event _) {
      readingNow.value = wordAt(text, 0);
    }).toJS;
    utterance.onend = ((web.Event _) {
      if (readingNow.value?.text == text) {
        readingNow.value = null;
      }
    }).toJS;
    web.window.speechSynthesis.speak(utterance);
  }

  static void stop() {
    web.window.speechSynthesis.cancel();
    readingNow.value = null;
  }
}
