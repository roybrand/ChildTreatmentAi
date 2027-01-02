/// Reading a question aloud, for a learner who finds reading hard. Where the platform cannot speak,
/// [Speaker.available] is false and the button is not shown.
///
/// On the web it uses the browser's voices, and on a phone the flutter_tts plugin. Either way a line is read
/// only by a voice of its own language.
library;

export 'speaker_stub.dart'
    if (dart.library.js_interop) 'speaker_web.dart'
    if (dart.library.io) 'speaker_native.dart';

/// One thing to say, and the language to say it in.
class SpokenLine {
  const SpokenLine(this.text, this.language);

  final String text;

  /// A BCP 47 tag such as he-IL or en-US.
  final String language;

  @override
  bool operator ==(Object other) => other is SpokenLine && other.text == text && other.language == language;

  @override
  int get hashCode => Object.hash(text, language);
}

/// The language of what is listened to.
const listeningLanguage = 'en-US';

final _speaks = RegExp(r'^([A-Z][a-z]+): ');
final _sentenceEnd = RegExp(r'(?<=[.!?])\s+');

/// The women of the conversations. Each conversation is between one of them and a man, so their voices differ.
const _women = {'Anna', 'Ruth', 'Emma', 'Lily', 'Maya'};

/// What is listened to, sentence by sentence, with the voice that says each: 1 for a woman in a conversation, and 0.
/// The name before what someone says is for the written words, and is not said. Short pieces also keep a browser
/// from falling silent in the middle of a long text.
List<({String text, int voice})> heardParts(String heard) {
  return [
    for (final line in heard.split('\n'))
      ...() {
        final name = _speaks.firstMatch(line);
        final voice = _women.contains(name?[1]) ? 1 : 0;
        return [for (final part in line.substring(name?.end ?? 0).split(_sentenceEnd)) (text: part, voice: voice)];
      }(),
  ];
}

final _hebrew = RegExp('[א-ת]');
final _letterMissing = RegExp(r'(^|[A-Za-z ])_([A-Za-z ]|$)');
final _speakable = RegExp('[A-Za-z0-9א-ת]');

/// A sentence and its line of mathematics, said in the right language. An English sentence is said in English.
List<SpokenLine> spokenLine(String text, String? math, {required bool english}) => [
      if (text.trim().isNotEmpty) SpokenLine(text, 'he-IL'),
      // A line that is only a picture, such as an emoji, has nothing to say.
      // A word with a missing letter can not be said without giving the letter away.
      if (math != null && _speakable.hasMatch(math) && !(english && _letterMissing.hasMatch(math)))
        english && !_hebrew.hasMatch(math)
            ? SpokenLine(math.replaceAll('___', 'blank'), 'en-US')
            : SpokenLine(spokenMath(math), 'he-IL'),
    ];

/// A whole question: what is asked, and the choices when there are some.
List<SpokenLine> spokenQuestion(String text, String? math, List<String> choices, {required bool english}) => [
      ...spokenLine(text, math, english: english),
      for (final choice in choices)
        if (_speakable.hasMatch(choice))
          SpokenLine(choice, _hebrew.hasMatch(choice) || !english ? 'he-IL' : 'en-US'),
    ];

/// What someone in the shop says, for the voice. The mathematics inside the sentence, which is marked to be
/// written from the left, is said in words, and a blank in it is named.
String spokenSays(String says) => says
    .replaceAllMapped(RegExp('\u2066([^\u2069]*)\u2069'), (m) => spokenMath(m[1]!.replaceAll('__·', 'מספר חסר כפול ')))
    .replaceAll('·', ' כפול ');

/// What a line of mathematics sounds like in Hebrew. Fractions are said as "a over b", which is how
/// they are first read; the signs are named so that nothing is left as a symbol.
String spokenMath(String math) {
  const words = {
    '\n': ', ',
    '·': ' כפול ',
    ':': ' חלקי ',
    '/': ' חלקי ',
    '+': ' ועוד ',
    '−': ' פחות ',
    '-': ' פחות ',
    '=': ' שווה ',
    '>': ' גדול מ ',
    '<': ' קטן מ ',
    '%': ' אחוז ',
    '²': ' בריבוע ',
    '³': ' בשלישית ',
    '√': ' שורש של ',
    '≥': ' גדול או שווה ל ',
    '≤': ' קטן או שווה ל ',
    '≠': ' לא שווה ל ',
    'π': ' פאי ',
    '□': ' המספר החסר ',
    '°': ' מעלות ',
    'x': ' איקס ',
    'y': ' וואי ',
  };
  // "3·x" is said the way a teacher says it, "3 איקס", and not "3 times x".
  final said = math.replaceAllMapped(RegExp(r'(\d)\s*·\s*([a-z])'), (m) => '${m[1]} ${m[2]}');
  final spoken = StringBuffer();
  for (final rune in said.runes) {
    final char = String.fromCharCode(rune);
    spoken.write(words[char] ?? char);
  }
  return spoken.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
