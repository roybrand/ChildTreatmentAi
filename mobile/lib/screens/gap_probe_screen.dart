import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/responsive.dart';
import '../widgets/speaker.dart';
import '../widgets/trail.dart';
import '../widgets/visuals.dart';

/// Finding where to start on a sub-topic that is hard.
///
/// A few short questions on what the sub-topic builds on, going further back only where an answer did not
/// hold. It is a map, not a test: no question is marked, nothing is counted aloud, "not clear to me yet" is
/// a fine answer, and the end is a path with what the learner already has beside it.
///
/// Pops with the sub-topic to practise first, or null.
class GapProbeScreen extends StatefulWidget {
  const GapProbeScreen({
    super.key,
    required this.api,
    required this.child,
    required this.target,
    required this.subtopics,
    this.trail = const [],
  });

  /// The way back to the place in the tree the search started from. Its own name is added at the end.
  final List<Crumb> trail;

  final ApiClient api;
  final Child child;

  /// The sub-topic the learner finds hard.
  final Subtopic target;

  /// Every sub-topic by id, to name the ones on the path.
  final Map<String, Subtopic> subtopics;

  @override
  State<GapProbeScreen> createState() => _GapProbeScreenState();
}

class _GapProbeScreenState extends State<GapProbeScreen> {
  final _answer = TextEditingController();

  // The answers so far: the sub-topic, and whether the learner got it on their own.
  final _answers = <(String, bool)>[];
  bool _started = false;
  bool _busy = false;
  GapProbeStep? _step;

  int _missesInRow = 0;
  bool _offered = false;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    setState(() => _busy = true);
    try {
      final step = await widget.api.gapProbe(widget.child.id, widget.target.id, _answers);
      if (mounted) {
        setState(() {
          _step = step;
          _answer.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// Takes an answer without telling the learner how it went, and moves to the next question.
  Future<void> _answered({String? text}) async {
    final step = _step!;
    final question = step.question!;
    final subtopicId = step.subtopicId!;
    setState(() => _busy = true);

    var gotIt = false;
    if (text != null && text.trim().isNotEmpty) {
      try {
        gotIt = (await widget.api.checkAnswer(question.id, text.trim())).same;
      } catch (e) {
        if (mounted) {
          showError(context, e);
          setState(() => _busy = false);
        }
        return;
      }
    }
    _answers.add((subtopicId, gotIt));
    _missesInRow = gotIt ? 0 : _missesInRow + 1;
    // Kept like any other practice, quietly: a failed save must not interrupt the learner.
    widget.api.recordPractice(widget.child.id, subtopicId, gotIt: gotIt).catchError((_) {});

    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (_missesInRow >= 2 && !_offered) {
      _offered = true;
      final choice = await offerPause(context);
      if (!mounted) {
        return;
      }
      if (choice == PauseChoice.stopForToday) {
        Navigator.of(context).pop();
        return;
      }
      if (choice == PauseChoice.breather) {
        await CalmBreakScreen.open(context);
        if (!mounted) {
          return;
        }
      }
    }
    await _ask();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final step = _step;

    Widget body;
    if (!_started) {
      body = _Centered(
        children: [
          Text(widget.target.title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(Strings.startIntro, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5), textAlign: TextAlign.center),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () {
              setState(() => _started = true);
              _ask();
            },
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16)),
            child: const Text(Strings.startBegin),
          ),
        ],
      );
    } else if (step == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (step.done) {
      body = _result(context, step);
    } else {
      body = _question(context, step);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(Strings.startTitle),
        bottom: widget.trail.isEmpty ? null : TrailBar(widget.trail),
        actions: [
          IconButton(
            key: const ValueKey('calm-break'),
            tooltip: Strings.breakLabel,
            icon: const Icon(Icons.self_improvement),
            onPressed: () => CalmBreakScreen.open(context),
          ),
          const CrisisButton(),
        ],
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _question(BuildContext context, GapProbeStep step) {
    final theme = Theme.of(context);
    final question = step.question!;
    final english = step.subtopicId!.startsWith('en');

    return _Centered(
      children: [
        Text(Strings.startAsking, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 12),
        Text(question.ask.text, style: theme.textTheme.titleLarge?.copyWith(height: 1.5), textAlign: TextAlign.center),
        if (question.picture case final picture?) ...[
          const SizedBox(height: 14),
          Center(child: QuestionPicture(picture)),
        ],
        if (question.ask.math != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              question.ask.math!,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
          ),
        ],
        ReadAloudButton(lines: spokenQuestion(question.ask.text, question.ask.math, question.choices, english: english)),
        const SizedBox(height: 16),
        if (question.choices.isNotEmpty)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < question.choices.length; i++)
                ActionChip(
                  label: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Text(question.choices[i], style: theme.textTheme.titleLarge),
                  ),
                  onPressed: _busy ? null : () => _answered(text: '$i'),
                ),
            ],
          )
        else ...[
          TextField(
            controller: _answer,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
            decoration: InputDecoration(
              hintText: Strings.practiceAnswerHint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
            ),
            onSubmitted: (value) => _busy ? null : _answered(text: value),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : () => _answered(text: _answer.text),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            child: const Text(Strings.lessonNext),
          ),
        ],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _busy ? null : () => _answered(),
          icon: const Icon(Icons.help_outline),
          label: const Text(Strings.practiceNotSure),
        ),
      ],
    );
  }

  Widget _result(BuildContext context, GapProbeStep step) {
    final theme = Theme.of(context);
    String title(String id) => widget.subtopics[id]?.title ?? id;

    if (step.path.isEmpty) {
      return _Centered(
        children: [
          Text('✅', style: theme.textTheme.displayMedium),
          const SizedBox(height: 8),
          Text(Strings.startReadyTitle, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(Strings.startReady, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (widget.target.hasQuestions)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(widget.target),
              child: const Text(Strings.practiceGo),
            ),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.startClose)),
        ],
      );
    }

    final first = widget.subtopics[step.path.first];
    return _Centered(
      children: [
        Text(Strings.startPathTitle, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          Strings.startPathIntro(widget.target.title),
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < step.path.length; i++)
          Card(
            color: i == 0 ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHigh,
            child: ListTile(
              leading: CircleAvatar(child: Text('${i + 1}')),
              title: Text(title(step.path[i])),
              subtitle: i == 0 ? const Text(Strings.startFirst) : null,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${Strings.startTarget} ${widget.target.title}',
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
        if (step.held.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(Strings.startHeldTitle, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final id in step.held)
                Chip(avatar: const Icon(Icons.check, size: 18), label: Text(title(id))),
            ],
          ),
        ],
        const SizedBox(height: 24),
        if (first != null && first.hasQuestions)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(first),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            child: const Text(Strings.startPractise),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.startClose)),
      ],
    );
  }
}

/// A calm single column, centred, that scrolls when the screen is small.
class _Centered extends StatelessWidget {
  const _Centered({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
        child: CenteredListView(
          maxWidth: 560,
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: children,
        ),
      );
}
