import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../strings.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/responsive.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';

/// "How I like to learn": the learner, or a parent, turns on what helps. Every choice can be changed at any
/// time, and none of them says anything about the learner, only about how the app behaves.
class SupportsScreen extends StatefulWidget {
  const SupportsScreen({super.key, required this.api, required this.child});

  final ApiClient api;
  final Child child;

  @override
  State<SupportsScreen> createState() => _SupportsScreenState();
}

class _SupportsScreenState extends State<SupportsScreen> {
  bool _saving = false;

  Future<void> _setGrade(int grade) async {
    setState(() => _saving = true);
    try {
      final saved = await widget.api.setGrade(widget.child.id, grade);
      Support.corrected.value = (saved.id, saved.grade);
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // The lines marked as true in this visit. They are not saved: only the helps they switch on are.
  final _marked = <int>{};

  /// Marks a line as true and switches on the helps that fit it, saying which.
  Future<void> _mark(int index) async {
    final (_, helps) = Strings.suggestions[index];
    setState(() => _marked.add(index));
    final shown = helps.where(_offered).toList();
    final added = shown.where((h) => !Support.current.value.contains(h)).toList();
    if (added.isEmpty) {
      return;
    }
    await _save({...Support.current.value, ...added});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(Strings.suggestTurnedOn(added.map((h) => Strings.supports[h]!.$2).join(', '))),
      ));
    }
  }

  /// A help is offered only where it can work: reading aloud needs a voice, the font needs to be in the app.
  static bool _offered(String support) =>
      (support != Support.readAloud || Speaker.available) && (support != Support.readableFont || readableFontBundled);

  Future<void> _toggle(String support, bool on) async {
    final after = {...Support.current.value};
    on ? after.add(support) : after.remove(support);
    await _save(after);
  }

  Future<void> _save(Set<String> after) async {
    final before = Support.current.value;
    // Shown at once; put back if the server could not keep it.
    Support.current.value = after;
    setState(() => _saving = true);
    try {
      final saved = await widget.api.setSupports(widget.child.id, after);
      Support.current.value = saved.supports;
    } catch (e) {
      Support.current.value = before;
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(Strings.supportsTitle), actions: const [CrisisButton()]),
      body: ValueListenableBuilder(
        valueListenable: Support.current,
        builder: (context, supports, _) => CenteredListView(
          maxWidth: ContentWidth.form,
          children: [
            Text(Strings.supportsIntro, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            // Suggestions from what is true about the learning, for a learner or parent unsure what to choose.
            Text(Strings.suggestTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(Strings.suggestIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < Strings.suggestions.length; i++)
                  if (Strings.suggestions[i].$2.any(_offered))
                    FilterChip(
                      key: ValueKey('suggest-$i'),
                      label: Text(Strings.suggestions[i].$1),
                      selected: _marked.contains(i),
                      onSelected: _saving || _marked.contains(i) ? null : (_) => _mark(i),
                    ),
              ],
            ),
            const SizedBox(height: 20),
            Text(Strings.supportsChooseTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final support in Support.all)
              if (_offered(support))
                Card(
                  child: SwitchListTile(
                    key: ValueKey('support-$support'),
                    secondary: Text(Strings.supports[support]!.$1, style: const TextStyle(fontSize: 28)),
                    title: Text(Strings.supports[support]!.$2, style: theme.textTheme.titleMedium),
                    subtitle: Text(Strings.supports[support]!.$3),
                    value: supports.contains(support),
                    onChanged: _saving ? null : (on) => _toggle(support, on),
                  ),
                ),
            const SizedBox(height: 20),
            Text(Strings.gradeTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(Strings.gradeWhy, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final MapEntry(key: grade, value: letter) in Strings.gradeLetters.entries)
                  ChoiceChip(
                    key: ValueKey('grade-$grade'),
                    label: Text(letter),
                    selected: Support.gradeOf(widget.child) == grade,
                    onSelected: _saving ? null : (_) => _setGrade(grade),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              Strings.supportsWhy,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
