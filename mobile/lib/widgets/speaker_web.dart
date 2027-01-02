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
  /// Names of women's voices on Windows, on a Mac and in Edge. A browser does not say which voice is whose.
  static final _woman = RegExp('Zira|Aria|Jenny|Michelle|Samantha|Susan|Hazel|Female');

  /// [second]: another voice than the first one, when there is another, and a woman's when one is known.
  static web.SpeechSynthesisVoice? _voiceFor(String language, {bool second = false}) {
    final wanted = language.split('-').first.toLowerCase();
    final names = wanted == 'he' ? const ['he', 'iw'] : [wanted];
    final matching = _voices().where((v) => names.contains(v.lang.toLowerCase().split(RegExp('[-_]')).first)).toList();
    if (matching.isEmpty) {
      return null;
    }
    final first = matching.firstWhere((v) => v.localService, orElse: () => matching.first);
    if (!second) {
      return first;
    }
    final others = matching.where((v) => v.name != first.name && v.localService == first.localService);
    return others.where((v) => _woman.hasMatch(v.name)).firstOrNull ?? others.firstOrNull ?? first;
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
  /// [voice] is 1 for the woman in a conversation.
  static void speak(String text, {String language = 'he-IL', bool slowly = false, int voice = 0}) {
    final chosen = _voiceFor(language, second: voice == 1);
    if (text.trim().isEmpty || chosen == null) {
      return;
    }
    final utterance = web.SpeechSynthesisUtterance(text)
      ..lang = chosen.lang
      ..voice = chosen
      // With one voice only, its pitch tells the two apart.
      ..pitch = voice == 1 && chosen.name == _voiceFor(language)?.name ? 1.35 : 1
      ..rate = slowly ? 0.55 : 0.85;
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
