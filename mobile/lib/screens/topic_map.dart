import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';

/// The order the areas of a subject are shown in. An area a subject does not have is skipped.
const curriculumDomains = ['number', 'algebra', 'geometry', 'vocabulary', 'grammar', 'reading', 'listening', 'writing'];

/// What needs quiet and room. It is for practice, and not for the middle of a game.
const practiceOnlyDomains = {'reading', 'listening', 'writing'};
const domainSymbols = {'algebra': '🔤', 'number': '🔢', 'geometry': '📐', 'grammar': '✏️', 'vocabulary': '💬', 'reading': '📖', 'listening': '👂', 'writing': '✍️'};

/// The id of a topic on the home page: its subject, class, and place in the class, by their place in the lists.
String topicId(int subject, int grade, int topic) => '$subject/$grade/$topic';

/// The map of the home page as a tree: the subject, the class, then each area with its topics.
///
/// It sits beside the page on a wide screen and opens from the top of the page on a phone. Choosing a topic
/// takes the learner to it, and the topic in view is marked, so the map also says where they are.
class TopicMap extends StatelessWidget {
  const TopicMap({
    super.key,
    required this.subjects,
    required this.subject,
    required this.grade,
    required this.inView,
    required this.comeBack,
    required this.ownGrade,
    required this.onClass,
    required this.onTopic,
    this.controller,
  });

  final List<CurriculumSubject> subjects;

  /// The open subject and class, by their place in the lists.
  final int subject;
  final int grade;

  /// The topic on screen now, or null.
  final String? inView;

  /// The topics with a sub-topic that is worth coming back to.
  final Set<String> comeBack;

  /// The learner's own class in a subject, which a subject opens on.
  final int Function(int subject) ownGrade;

  final void Function(int subject, int grade) onClass;
  final ValueChanged<String> onTopic;

  /// For the map inside a sheet that is dragged.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final topics = subjects[subject].grades[grade].topics;

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(Strings.mapTitle, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 12),
        // The subject.
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var s = 0; s < subjects.length; s++)
              ChoiceChip(
                avatar: Text(Strings.subjects[subjects[s].subject]?.$1 ?? '📘'),
                label: Text(Strings.subjects[subjects[s].subject]?.$2 ?? subjects[s].subject),
                selected: s == subject,
                showCheckmark: false,
                onSelected: (_) => onClass(s, ownGrade(s)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // The class.
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var g = 0; g < subjects[subject].grades.length; g++)
              ChoiceChip(
                label: Text(subjects[subject].grades[g].name),
                selected: g == grade,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onClass(subject, g),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(),
        // The areas, each with its topics.
        for (final domain in curriculumDomains)
          if (topics.any((t) => t.domain == domain)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
              child: Row(
                children: [
                  Text(domainSymbols[domain]!, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(
                    Strings.practiceDomains[domain]!,
                    style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            for (var t = 0; t < topics.length; t++)
              if (topics[t].domain == domain)
                ListTile(
                  key: ValueKey('map-${topicId(subject, grade, t)}'),
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  selected: inView == topicId(subject, grade, t),
                  selectedTileColor: scheme.primaryContainer,
                  selectedColor: scheme.onPrimaryContainer,
                  contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 8),
                  title: Text(topics[t].title, style: theme.textTheme.bodyMedium),
                  // A quiet sign that something here is worth coming back to. Never a count.
                  trailing: comeBack.contains(topicId(subject, grade, t))
                      ? Icon(Icons.replay, size: 16, color: scheme.tertiary)
                      : null,
                  onTap: () => onTopic(topicId(subject, grade, t)),
                ),
          ],
      ],
    );
  }
}
