import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../strings.dart';
import '../widgets/errors.dart';
import '../widgets/responsive.dart';
import '../widgets/supports.dart';

/// The parent's view of how practice is going: this week at a glance, what is worth returning to,
/// and every sub-topic that was practised, with when and how it went.
///
/// It reports facts and gives no grade. The learner's own pages never show these numbers.
class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key, required this.api, required this.child});

  final ApiClient api;
  final Child child;

  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  List<SubtopicProgress>? _progress;

  // What the family confirmed in the profile as having worked. Empty when it could not be read.
  List<ProfileItem> _worked = const [];
  // Sub-topic id to its title and the title of its topic, for showing names in place of ids.
  Map<String, (String, String)> _names = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final subjects = await widget.api.curriculum();
      final progress = await widget.api.practiceProgress(widget.child.id);
      if (mounted) {
        setState(() {
          _names = {
            for (var circle = 1; circle <= WorldGuide.circles; circle++)
              'en-words-$circle': (Strings.parentWords(circle), Strings.parentWordsGroup),
            for (final subject in subjects)
              for (final grade in subject.grades)
                for (final topic in grade.topics)
                  for (final subtopic in topic.subtopics)
                    subtopic.id: (
                      subtopic.title,
                      '${Strings.subjects[subject.subject]?.$2 ?? subject.subject} · ${grade.name} · ${topic.title}',
                    ),
          };
          _progress = progress;
        });
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    }
    try {
      final items = await widget.api.profileItems(widget.child.id);
      if (mounted) {
        setState(() => _worked = [for (final i in items) if (i.confirmed && i.section == 'WhatHasWorked') i]);
      }
    } catch (_) {
      // The page works without them.
    }
  }

  static String _date(DateTime at) {
    final local = at.toLocal();
    return '${local.day}.${local.month}.${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (progress == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final triedThisWeek = progress.fold(0, (sum, p) => sum + p.triedThisWeek);
    final gotItThisWeek = progress.fold(0, (sum, p) => sum + p.gotItThisWeek);
    final practisedThisWeek = progress.where((p) => p.triedThisWeek > 0).length;
    final comeBack = progress.where((p) => p.comeBack).toList();

    // The list is as wide as the page, so the wheel scrolls it from anywhere on the page.
    return RefreshIndicator(
        onRefresh: _load,
        child: CenteredListView(
          maxWidth: ContentWidth.reading,
          children: [
            Row(
              children: [
                Expanded(child: Text(Strings.parentTitle(widget.child.nickname), style: theme.textTheme.headlineSmall)),
                IconButton(onPressed: _load, tooltip: Strings.parentRefresh, icon: const Icon(Icons.refresh)),
              ],
            ),
            const SizedBox(height: 4),
            Text(Strings.parentWhatIsKept, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            HelpsCard(nickname: widget.child.nickname, worked: _worked),
            const SizedBox(height: 8),
            if (progress.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(Strings.parentEmpty, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
              )
            else ...[
              // This week, in three plain numbers.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Strings.parentThisWeek, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 28,
                        runSpacing: 12,
                        children: [
                          _Figure('$triedThisWeek', Strings.parentTried),
                          _Figure('$gotItThisWeek', Strings.parentGotIt),
                          _Figure('$practisedThisWeek', Strings.parentSubtopics),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (comeBack.isNotEmpty)
                Card(
                  color: scheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Strings.practiceComeBackTitle, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(Strings.parentComeBackWhy, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 8),
                        for (final p in comeBack) Text('• ${_names[p.subtopicId]?.$1 ?? p.subtopicId}'),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text(Strings.parentAll, style: theme.textTheme.titleMedium),
              ),
              // Everything practised, the most recent first.
              for (final p in progress)
                Card(
                  child: ListTile(
                    title: Text(_names[p.subtopicId]?.$1 ?? p.subtopicId),
                    subtitle: Text(
                      '${_names[p.subtopicId]?.$2 ?? ''}\n'
                      '${Strings.parentLine(p.tried, p.gotIt, _date(p.lastAt))}',
                    ),
                    isThreeLine: true,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.comeBack ? scheme.tertiaryContainer : scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        p.comeBack ? Strings.practiceComeBackMark : Strings.practiceSteadyMark,
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
    );
  }
}

/// A number with what it counts under it.
class _Figure extends StatelessWidget {
  const _Figure(this.number, this.label);

  final String number;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(number, style: theme.textTheme.headlineMedium),
        Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

/// What helps the learner, for the parent to see and, if they want, to give the school: the supports that are
/// on, each said the way a teacher would do it in class, and what the family confirmed has worked.
///
/// The family chooses each line. The supports start chosen; lines from the profile start not chosen, since the
/// family wrote them for the app and not for a teacher. The summary is only copied: the app sends nothing, and
/// nothing about practice, scores, or the app itself is in it.
class HelpsCard extends StatefulWidget {
  const HelpsCard({super.key, required this.nickname, required this.worked});

  final String nickname;
  final List<ProfileItem> worked;

  /// The summary as copied: a title, one line for each chosen help, and who wrote it.
  static String summary(String nickname, List<String> lines) => [
        Strings.helpsSummaryTitle(nickname),
        '',
        for (final line in lines) '• $line',
        '',
        Strings.helpsSummaryEnd,
      ].join('\n');

  @override
  State<HelpsCard> createState() => _HelpsCardState();
}

class _HelpsCardState extends State<HelpsCard> {
  // Lines the family changed from how they start, by key: 's:' and a support, or 'p:' and a profile item.
  final _flipped = <String>{};

  bool _chosen(String key) {
    final startsChosen = !key.startsWith('p:');
    return _flipped.contains(key) ? !startsChosen : startsChosen;
  }

  Future<void> _copy(List<(String, String)> lines) async {
    final text = HelpsCard.summary(widget.nickname, [for (final (key, line) in lines) if (_chosen(key)) line]);
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(Strings.helpsCopied)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: Support.current,
      builder: (context, supports, _) {
        final lines = <(String, String)>[
          for (final support in Support.all)
            if (supports.contains(support) && Strings.supportsForSchool[support] != null)
              ('s:$support', Strings.supportsForSchool[support]!),
          for (final item in widget.worked) ('p:${item.id}', item.text),
        ];
        return Card(
          key: const ValueKey('helps'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(Strings.helpsTitle, style: theme.textTheme.titleMedium),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    lines.isEmpty ? Strings.helpsNone : Strings.helpsWhy,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                for (final (key, line) in lines)
                  CheckboxListTile(
                    key: ValueKey('help-$key'),
                    value: _chosen(key),
                    onChanged: (_) => setState(() => _flipped.contains(key) ? _flipped.remove(key) : _flipped.add(key)),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(line),
                    subtitle: key.startsWith('p:') ? const Text(Strings.helpsFromProfile) : null,
                  ),
                if (lines.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: FilledButton.tonalIcon(
                      key: const ValueKey('helps-copy'),
                      onPressed: lines.any((l) => _chosen(l.$1)) ? () => _copy(lines) : null,
                      icon: const Icon(Icons.copy),
                      label: const Text(Strings.helpsCopy),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
