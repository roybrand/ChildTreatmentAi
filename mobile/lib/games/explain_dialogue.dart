import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/reading_text.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/speaker.dart';
import '../widgets/visuals.dart';
import 'motion.dart';

/// Who speaks in an explanation: a figure of the cast, and a name when the person belongs to the world.
class Voice {
  const Voice({required this.figure, this.name});

  final Figure figure;
  final String? name;
}

/// A solution told as a short conversation between two people of the learner's world.
///
/// One of them is curious and asks what a learner might ask: "how do we start?", "and why that?". The other
/// answers with the steps code worked out, one at a time, each with its line of mathematics written out on a
/// board as it is said. The learner sets the pace by asking for the next step. Asking is shown as normal and
/// welcome, which is the point of having someone ask it.
///
/// The steps and the answer are exact, from the server. The curious lines are fixed, written by people, and
/// fit a boy and a girl alike.
class ExplainDialogue extends StatelessWidget {
  const ExplainDialogue({
    super.key,
    required this.steps,
    required this.answer,
    required this.revealed,
    required this.onNext,
    required this.asker,
    required this.helper,
    this.picture,
    this.english = false,
    this.onStuck,
  });

  final List<MathLine> steps;

  /// The answer, as the learner would write it.
  final String answer;

  /// How many steps are told so far, from 1.
  final int revealed;
  final VoidCallback onNext;

  final Voice asker;
  final Voice helper;

  /// A picture of the problem. When the steps say which place of it they tell, each new place is drawn under its own
  /// step. Otherwise it is shown once, after the first step, which says what it is a picture of. The words under it
  /// hold the answer, so they wait for the last step.
  final SolutionPicture? picture;
  final bool english;

  /// Opens other kinds of help, when there are any. It is offered all along, and saying it is as welcome as asking.
  final VoidCallback? onStuck;

  bool get _done => revealed >= steps.length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final beats = <Widget>[];
    // Each line arrives once, when it is first shown; the helper answers a moment after the question.
    const answerAfter = Duration(milliseconds: 550);

    beats.add(_Line(key: const ValueKey('ask-0'), voice: asker, text: Strings.explainAskFirst, asks: true));
    for (var i = 0; i < steps.length && i < revealed; i++) {
      if (i > 0) {
        beats.add(_Line(
          key: ValueKey('ask-$i'),
          voice: asker,
          text: Strings.explainAskMore[(i - 1) % Strings.explainAskMore.length],
          asks: true,
        ));
      }
      beats.add(_Line(
        key: ValueKey('step-$i'),
        voice: helper,
        after: answerAfter,
        label: steps.length > 1 ? Strings.practiceStepNumber(i + 1, steps.length) : null,
        text: steps[i].text,
        math: steps[i].math,
      ));
      final follows = steps.first.at != null;
      final before = i == 0 ? null : steps[i - 1].at, here = steps[i].at;
      if (picture != null && (follows ? here != null && here != before : i == 0)) {
        final lastOne = !follows || steps.skip(i + 1).every((s) => s.at == null || s.at == here);
        beats.add(ArriveAfter(
          key: ValueKey(follows ? 'picture-$i' : 'picture'),
          after: answerAfter * 2,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Center(child: picture!.part(from: before ?? 0, to: here, told: lastOne && _done)),
          ),
        ));
      }
    }
    if (_done) {
      beats
        ..add(_Line(key: const ValueKey('ask-answer'), voice: asker, text: Strings.explainAskAnswer, asks: true))
        ..add(_Line(
          key: const ValueKey('answer'),
          voice: helper,
          after: answerAfter,
          text: Strings.practiceTheAnswer(answer),
          strong: true,
        ));
      // The conversation does not end by declaring that all is clear, since for the one who reads it may not be.
      if (onStuck != null) {
        beats
          ..add(_Line(key: const ValueKey('still'), voice: asker, after: answerAfter * 2, text: Strings.explainStill, asks: true))
          ..add(_Line(key: const ValueKey('still-answer'), voice: helper, after: answerAfter * 3, text: Strings.explainStillAnswer));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...beats,
        const SizedBox(height: 6),
        if (!_done)
          Center(
            child: FilledButton.tonalIcon(
              onPressed: onNext,
              icon: const Icon(Icons.forum_outlined),
              label: const Text(Strings.practiceNextStep),
            ),
          ),
        if (onStuck != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: OutlinedButton.icon(
                key: const ValueKey('explain-stuck'),
                onPressed: onStuck,
                icon: const Text('🤔', style: TextStyle(fontSize: 18)),
                label: const Text(Strings.helpStuck),
              ),
            ),
          ),
        Center(
          child: ReadAloudButton(
            lines: [
              for (final step in steps.take(revealed)) ...spokenLine(step.text, step.math, english: english),
            ],
          ),
        ),
      ],
    );
  }
}

/// One line of the conversation: a small portrait, and a bubble with what is said. The curious one speaks
/// from the start side, the one who explains from the other, so the two read as a conversation.
class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.voice,
    required this.text,
    this.math,
    this.label,
    this.asks = false,
    this.strong = false,
    this.after = Duration.zero,
  });

  final Voice voice;
  final String text;
  final String? math;
  final String? label;
  final bool asks;
  final bool strong;
  final Duration after;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final portrait = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: scheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: asks ? scheme.tertiary : scheme.primary, width: 2),
          ),
          child: ClipOval(child: Cartoon(figure: voice.figure, mood: strong ? Mood.happy : Mood.asking, size: 46)),
        ),
        if (voice.name != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(voice.name!, style: theme.textTheme.labelSmall),
          ),
      ],
    );

    final bubble = Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: asks ? scheme.tertiaryContainer : (strong ? scheme.primaryContainer : scheme.surface),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: asks ? scheme.tertiary.withValues(alpha: 0.4) : scheme.outlineVariant),
          boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (label != null)
              Text(label!, style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary)),
            ReadingText(
              text,
              style: (strong ? theme.textTheme.titleLarge : theme.textTheme.bodyLarge)?.copyWith(height: 1.45),
            ),
            if (math != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                // Written out as it is said, as on a board.
                child: WriteOnText(
                  math!,
                  style: theme.textTheme.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return ArriveAfter(
      after: after,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          // The curious one on the start side, the one who explains on the end side.
          textDirection: asks ? null : (Directionality.of(context) == TextDirection.rtl ? TextDirection.ltr : TextDirection.rtl),
          children: [
            portrait,
            const SizedBox(width: 8),
            bubble,
            const SizedBox(width: 36),
          ],
        ),
      ),
    );
  }
}
