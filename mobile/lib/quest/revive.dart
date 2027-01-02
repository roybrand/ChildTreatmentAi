import 'package:flutter/material.dart';

import '../api/models.dart';
import '../games/play_learning.dart';
import '../home/look.dart';
import '../strings.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/speaker.dart';
import '../widgets/visuals.dart';
import 'world.dart';

/// No hearts are left, and one question fills them again. It always ends well: an answer that is not it says what it
/// is and costs nothing, and whoever asks to see the way gets the hearts too.
class Revive {
  Revive(this.round);

  final PlayRound round;

  /// The answers that were already met.
  final gone = <int>{};
  String? hint;

  /// The way was asked for and is shown.
  bool shown = false;
  bool solved = false;

  bool get full => solved || shown;

  /// What to ask: smaller numbers on the same topic when there are some, and otherwise something that was already
  /// asked. Never what is asked on the road right now, since this card shows the way. [times]: how many came before.
  static PlayRound? pick(PlaySet set, {required PlayRound? now, required List<PlayRound> before, int times = 0}) {
    for (final from in [set.easier, before, set.rounds.reversed.toList()]) {
      final fit = [for (final r in from) if (!identical(r, now) && r.answers.any((a) => a.right)) r];
      if (fit.isNotEmpty) {
        return fit[times % fit.length];
      }
    }
    return null;
  }

  /// True when this answer is the one.
  bool choose(int i) {
    if (full || i >= round.answers.length || gone.contains(i)) {
      return false;
    }
    final answer = round.answers[i];
    if (answer.right) {
      solved = true;
      hint = null;
      return true;
    }
    gone.add(i);
    hint = answer.hint;
    return false;
  }
}

/// The card of a [Revive].
class ReviveCard extends StatelessWidget {
  const ReviveCard({super.key, required this.revive, required this.english, required this.keys, required this.seen, required this.onChoose, required this.onShow, required this.onGo, this.hearts = World.fullHearts, this.ask = Strings.reviveAsk});

  final Revive revive;
  final bool english;

  /// The answers can be chosen with the numbers of the keyboard.
  final bool keys;

  /// The question drawn with its answer, once the hearts are full. Null when it has no drawing.
  final Widget? seen;
  final ValueChanged<int> onChoose;
  final VoidCallback onShow, onGo;

  /// How many hearts there are in this game, and what one answer does.
  final int hearts;
  final String ask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    final round = revive.round, full = revive.full;
    return Card(
      key: const ValueKey('quest-revive'),
      margin: EdgeInsets.zero,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < hearts; i++)
                          AnimatedScale(
                            scale: full ? 1.15 : 0.9,
                            duration: Duration(milliseconds: 260 + 160 * i),
                            curve: Curves.easeOutBack,
                            child: Icon(full ? Icons.favorite : Icons.favorite_border, size: 34, color: const Color(0xFFFF4D6D)),
                          ),
                      ],
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    child: Text(full ? Strings.reviveFull : ask, textAlign: TextAlign.center, style: play(21, color: scheme.primary)),
                  ),
                  const SizedBox(height: 8),
                  Text(round.text, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.35)),
                  if (round.math case final math?) PlayLine(math, size: 28, color: scheme.onSurface),
                  if (full && seen != null)
                    Padding(padding: const EdgeInsets.only(top: 6), child: seen)
                  else if (round.picture case final picture?)
                    Padding(padding: const EdgeInsets.only(top: 6), child: QuestionPicture(picture, height: 150, plate: true)),
                  if (full)
                    // Who found it sees it whole. Who asked for the way sees all of it.
                    for (final step in revive.shown ? round.steps : [round.steps.last])
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(children: [
                          Text(step.text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                          if (step.math case final math?) PlayLine(math, size: 22, color: scheme.primary),
                        ]),
                      )
                  else ...[
                    if (revive.hint case final hint?)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Semantics(liveRegion: true, child: Text('💡 $hint', key: const ValueKey('revive-hint'), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge)),
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      // The first number is on the left, as on the keyboard.
                      textDirection: TextDirection.ltr,
                      children: [
                        for (final (i, a) in round.answers.indexed)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FilledButton(
                                key: ValueKey('revive-answer-$i'),
                                onPressed: revive.gone.contains(i) ? null : () => onChoose(i),
                                style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
                                child: PlayLine(a.text, size: 21),
                              ),
                              if (keys) ExcludeSemantics(child: Text('${i + 1}', style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant))),
                            ],
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
            child: full
                ? FilledButton.icon(
                    key: const ValueKey('revive-go'),
                    autofocus: true,
                    onPressed: onGo,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16), textStyle: play(19)),
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text(Strings.reviveGo),
                  )
                : Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (Speaker.available)
                        IconButton(
                          tooltip: Strings.readAloud,
                          onPressed: () => readLines(playLines(round, english: english), context: context),
                          icon: const Icon(Icons.volume_up_outlined),
                        ),
                      TextButton.icon(
                        key: const ValueKey('revive-how'),
                        onPressed: onShow,
                        icon: const Icon(Icons.lightbulb_outline),
                        label: Text(english ? Strings.playHelp : Strings.shopHow),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
