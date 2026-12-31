import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../games/help_ladder.dart';
import '../learning/glossary.dart';
import '../strings.dart';
import 'read_aloud_button.dart';
import 'reading_now.dart';
import 'speaker.dart';

/// A line a learner reads: the word being read aloud lights up as it is said, and the words of school
/// mathematics are marked and can be tapped to see what they mean.
///
/// It is still one piece of text, so screen readers and searches see the same words as before.
class ReadingText extends StatefulWidget {
  const ReadingText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  State<ReadingText> createState() => _ReadingTextState();
}

class _ReadingTextState extends State<ReadingText> {
  late List<(int, int, GlossaryEntry)> _words;
  final _taps = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void didUpdateWidget(ReadingText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _find();
    }
  }

  void _find() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
    _words = glossaryIn(widget.text);
    for (final (_, _, entry) in _words) {
      _taps.add(TapGestureRecognizer()..onTap = () => showMeaning(context, entry));
    }
  }

  @override
  void dispose() {
    for (final tap in _taps) {
      tap.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: readingNow,
      builder: (context, reading, _) {
        final text = widget.text;
        final lit = reading != null && reading.text == text && reading.end > reading.start ? reading : null;

        // Every place where the look changes: the edges of the marked words and of the word being said.
        final cuts = <int>{0, text.length};
        for (final (start, end, _) in _words) {
          cuts
            ..add(start)
            ..add(end);
        }
        if (lit != null) {
          cuts
            ..add(lit.start.clamp(0, text.length))
            ..add(lit.end.clamp(0, text.length));
        }
        final points = cuts.toList()..sort();

        final spans = <TextSpan>[];
        for (var i = 0; i + 1 < points.length; i++) {
          final (a, b) = (points[i], points[i + 1]);
          if (a == b) {
            continue;
          }
          final word = _words.indexWhere((w) => w.$1 <= a && b <= w.$2);
          final said = lit != null && lit.start <= a && b <= lit.end;
          spans.add(TextSpan(
            text: text.substring(a, b),
            recognizer: word >= 0 ? _taps[word] : null,
            style: TextStyle(
              color: word >= 0 ? scheme.primary : null,
              decoration: word >= 0 ? TextDecoration.underline : null,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: scheme.primary,
              backgroundColor: said ? const Color(0x66FFD84D) : null,
            ),
          ));
        }
        return Text.rich(TextSpan(children: spans), style: widget.style, textAlign: widget.textAlign);
      },
    );
  }
}

/// What a word of school mathematics means: its picture, its meaning in everyday words, and an example.
Future<void> showMeaning(BuildContext context, GlossaryEntry entry) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        final theme = Theme.of(sheet);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: ExcludeSemantics(child: WordPicture(entry))),
                const SizedBox(height: 4),
                Text(entry.term, key: const ValueKey('meaning-term'), style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Text(entry.meaning, style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${Strings.meaningExample} ${entry.example}', style: theme.textTheme.bodyLarge),
                ),
                if (Speaker.available)
                  Center(
                    child: ReadAloudButton(
                      lines: [
                        SpokenLine(entry.term, 'he-IL'),
                        SpokenLine(entry.meaning, 'he-IL'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
