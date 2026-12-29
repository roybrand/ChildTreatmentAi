import 'package:flutter/foundation.dart';

/// What is being read aloud right now: the line, and where in it the word being said starts and ends.
/// Null when nothing is being read. The text on screen lights up the word, so the eye follows the voice.
class ReadingAt {
  const ReadingAt(this.text, this.start, this.end);

  final String text;
  final int start;
  final int end;
}

final readingNow = ValueNotifier<ReadingAt?>(null);

/// The word that holds [index] in [text]: from the space before it to the space after it.
ReadingAt wordAt(String text, int index, [int length = 0]) {
  if (index < 0 || index >= text.length) {
    return ReadingAt(text, 0, 0);
  }
  var start = index;
  while (start > 0 && text[start - 1] != ' ') {
    start--;
  }
  var end = length > 0 ? index + length : index;
  while (end < text.length && text[end] != ' ') {
    end++;
  }
  return ReadingAt(text, start, end);
}
