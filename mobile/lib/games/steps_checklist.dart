import 'package:flutter/material.dart';

import '../strings.dart';
import '../widgets/reading_text.dart';

/// The steps of the method as boxes to tick while working, for a learner who knows the way but loses their
/// place in it. The lines come from the server and hold no numbers of the question, so ticking solves nothing.
/// Ticks are not sent or kept: they are the learner's own pencil marks.
class StepsChecklist extends StatefulWidget {
  const StepsChecklist({super.key, required this.steps});

  final List<String> steps;

  @override
  State<StepsChecklist> createState() => _StepsChecklistState();
}

class _StepsChecklistState extends State<StepsChecklist> {
  late final _done = List<bool>.filled(widget.steps.length, false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // The next step to do is marked, so the eye finds its place again after looking away.
    final next = _done.indexOf(false);
    return Card(
      key: const ValueKey('steps-checklist'),
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text('✅ ${Strings.checklistTitle}', style: theme.textTheme.titleMedium),
            ),
            for (var i = 0; i < widget.steps.length; i++)
              CheckboxListTile(
                key: ValueKey('checklist-$i'),
                value: _done[i],
                onChanged: (on) => setState(() => _done[i] = on ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                selected: i == next,
                title: ReadingText(
                  '${i + 1}. ${widget.steps[i]}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: _done[i] ? scheme.onSurfaceVariant : null,
                    fontWeight: i == next ? FontWeight.w600 : null,
                  ),
                ),
              ),
            if (next == -1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(Strings.checklistAllDone, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
  }
}
