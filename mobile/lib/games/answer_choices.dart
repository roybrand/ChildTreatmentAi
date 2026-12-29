import 'package:flutter/material.dart';

/// The numbers a learner can answer with, as large buttons. A number already tried is shown softer, never
/// crossed out or marked red.
class AnswerChoices extends StatelessWidget {
  const AnswerChoices({super.key, required this.answers, required this.onChoose, this.notYet});

  final List<String> answers;

  /// Null while the choices wait, for example while a demonstration plays.
  final ValueChanged<String>? onChoose;

  /// The last number tried that did not fit.
  final String? notYet;

  @override
  Widget build(BuildContext context) {
    if (answers.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        for (final answer in answers)
          ActionChip(
            key: ValueKey('answer-$answer'),
            label: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text(answer, style: theme.textTheme.headlineSmall),
            ),
            elevation: notYet == answer ? 0 : 2,
            backgroundColor: notYet == answer ? scheme.surfaceContainerLow : scheme.surface,
            side: BorderSide(color: notYet == answer ? scheme.outlineVariant : scheme.primary, width: 1.5),
            onPressed: onChoose == null ? null : () => onChoose!(answer),
          ),
      ],
    );
  }
}
