import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/balance_game.dart';
import '../games/motion.dart';
import '../games/tools_sheet.dart';
import '../games/towers_game.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/cartoon.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/my_place.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/responsive.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';
import '../widgets/trail.dart';

/// An episode: a short story in the learner's world, a few minutes long, told as hands-on games.
///
/// It opens with someone from the world asking for help, goes through a few games, and ends with something
/// new in the learner's own place. Each answer is checked by the server and recorded like any practice
/// question. Nothing is marked wrong, nothing is timed, and the learner can stop at any point.
class EpisodeScreen extends StatefulWidget {
  const EpisodeScreen({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    this.guide,
    this.trail = const [],
  });

  final ApiClient api;
  final Child child;
  final LessonWorld? world;
  final WorldGuide? guide;

  /// The way back to the home page.
  final List<Crumb> trail;

  /// The scrolling page of the episode, for tests.
  static const listKey = ValueKey('episode-list');

  @override
  State<EpisodeScreen> createState() => _EpisodeScreenState();
}

class _EpisodeScreenState extends State<EpisodeScreen> {
  Episode? _episode;

  // -1 is the opening, then one stage per step, and the last is the end.
  int _stage = -1;
  bool _solved = false;
  bool _shown = false;

  // The notebook step, shown as a balance at the learner's asking.
  bool _asBalance = false;

  // How many things the learner's place holds after this episode. Null until the server says.
  int? _built;
  final _done = <String>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _episode = null;
      _stage = -1;
      _built = null;
      _done.clear();
      _reset();
    });
    try {
      final episode = await widget.api.episode(widget.child.id);
      if (mounted) {
        setState(() => _episode = episode);
        _read(episode.intro);
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
        Navigator.of(context).pop();
      }
    }
  }

  void _reset() {
    _solved = false;
    _shown = false;
    _asBalance = false;
    // Each stage starts at its top.
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  EpisodeStep get _step => _episode!.steps[_stage];

  Future<bool> _check(String answer) async {
    try {
      return (await widget.api.checkAnswer(_step.question.id, answer)).same;
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
      return false;
    }
  }

  void _stepSolved() {
    final step = _step;
    setState(() {
      _solved = true;
      _done.add(step.kind);
    });
    // Bring the way on into view, under what was just solved.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) {
        return;
      }
      final end = _scroll.position.maxScrollExtent;
      MediaQuery.of(context).disableAnimations
          ? _scroll.jumpTo(end)
          : _scroll.animateTo(end, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    });
    // Recorded quietly, like practice: got on their own unless they asked to be shown.
    widget.api.recordPractice(widget.child.id, step.subtopicId, gotIt: !_shown).catchError((_) {});
  }

  /// Reads a line of the story aloud, when the learner chose to have everything read.
  void _read(String text) {
    if (Support.on(Support.readAloud)) {
      readLines([SpokenLine(text, 'he-IL')], context: context);
    }
  }

  Future<void> _next() async {
    final steps = _episode!.steps.length;
    if (_stage + 1 < steps) {
      setState(() {
        _stage++;
        _reset();
      });
      _read(_step.say);
      return;
    }
    setState(() => _stage = steps);
    _read(_episode!.outro);
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    Sfx.fanfare();
    try {
      final built = await widget.api.episodeDone(widget.child.id, _episode!.id);
      if (mounted) {
        setState(() => _built = built);
      }
    } catch (_) {
      // The end is shown anyway; the place is read again on the home page.
    }
  }

  /// The person of the world who speaks at this stage. The people take turns.
  (String face, Figure? figure, String? name) _speaker() {
    final world = widget.world;
    final people = widget.guide?.people ?? const <GuidePerson>[];
    final turn = _stage < 0 ? 0 : _stage;
    if (people.isEmpty) {
      return (world?.customer ?? '🙂', figureFor(world?.world ?? ''), null);
    }
    final person = people[turn % people.length];
    return (
      person.emoji,
      figureOf(world?.world ?? '', turn % people.length, person.emoji),
      Strings.personCaption(person.name, person.role),
    );
  }

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final episode = _episode;
    // The app's theme, scroll bars included, in the colours of the learner's world.
    final stage = Theme.of(context).copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: world == null ? const Color(0xFF3F7D7B) : Color(world.ingredientA.color),
        brightness: Brightness.light,
      ),
    );

    return Theme(
      data: stage,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final List<Widget> children;
          if (episode == null) {
            children = [
              const SizedBox(height: 80),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 16),
              Text(Strings.episodeLoading, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            ];
          } else if (_stage < 0) {
            children = _opening(context, episode);
          } else if (_stage < episode.steps.length) {
            children = _game(context);
          } else {
            children = _end(context, episode);
          }

          return Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: Text(episode?.title ?? Strings.episodeCardTitle),
              bottom: episode == null ? null : _PathBar(steps: episode.steps, stage: _stage, trail: widget.trail),
              actions: [
                IconButton(
                  tooltip: Sfx.muted ? Strings.soundOn : Strings.soundOff,
                  icon: Icon(Sfx.muted ? Icons.volume_off_outlined : Icons.volume_up_outlined),
                  onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
                ),
                IconButton(
                  key: const ValueKey('calm-break'),
                  tooltip: Strings.breakLabel,
                  icon: const Icon(Icons.self_improvement),
                  onPressed: () => CalmBreakScreen.open(context),
                ),
                const CrisisButton(),
              ],
            ),
            body: Scene(
              world: world,
              child: SafeArea(
                child: CenteredListView(
                  key: EpisodeScreen.listKey,
                  controller: _scroll,
                  maxWidth: 600,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: children,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _opening(BuildContext context, Episode episode) {
    final theme = Theme.of(context);
    final (face, figure, name) = _speaker();
    return [
      Text(widget.world?.emoji ?? '✨', style: const TextStyle(fontSize: 56), textAlign: TextAlign.center),
      Text(episode.title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Character(face: face, figure: figure, name: name, says: episode.intro),
      Center(child: ReadAloudButton(lines: [SpokenLine(episode.intro, 'he-IL')])),
      const SizedBox(height: 20),
      Text(Strings.episodePath, style: theme.textTheme.labelLarge, textAlign: TextAlign.center),
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final step in episode.steps)
            Chip(
              avatar: Text(Strings.episodeSteps[step.kind]?.$1 ?? '⭐'),
              label: Text(Strings.episodeSteps[step.kind]?.$2 ?? step.kind),
            ),
        ],
      ),
      const SizedBox(height: 28),
      Center(
        child: FilledButton(
          onPressed: () {
            Sfx.pick();
            _next();
          },
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 18)),
          child: Text(Strings.episodeStart, style: theme.textTheme.titleMedium),
        ),
      ),
    ];
  }

  List<Widget> _game(BuildContext context) {
    final step = _step;
    final game = step.question.game;
    final (face, figure, name) = _speaker();

    Widget balance() => BalanceGame(
          key: ValueKey('balance-${step.question.id}'),
          boxes: game!.numbers[0],
          loose: game.numbers[1],
          across: game.numbers[2],
          answers: step.answers,
          onAnswer: _check,
          onShown: () => _shown = true,
          onSolved: _stepSolved,
          world: widget.world,
          item: _episode!.itemEmoji,
        );

    final Widget play = switch (step.kind) {
      'balance' when game != null && game.numbers.length == 3 => balance(),
      'towers' when game != null && game.numbers.isNotEmpty => TowersGame(
          key: ValueKey('towers-${step.question.id}'),
          heights: game.numbers,
          answers: step.answers,
          onLevel: _check,
          onShown: () => _shown = true,
          onSolved: _stepSolved,
          world: widget.world,
          item: _episode!.itemEmoji,
        ),
      'notebook' when _asBalance && game != null && game.numbers.length == 3 => balance(),
      _ => _Notebook(
          key: ValueKey('notebook-${step.question.id}'),
          question: step.question,
          answers: step.answers,
          onAnswer: _check,
          onSolved: _stepSolved,
          onBalance: game == null
              ? null
              : () => setState(() {
                    _asBalance = true;
                    _shown = true;
                  }),
        ),
    };

    return [
      if (_solved) Burst(symbols: widget.world?.decor ?? '✨'),
      Character(
        face: face,
        figure: figure,
        name: name,
        size: 84,
        // The question stays where it is, also once it is answered. The cheer has a bubble of its own.
        says: step.say,
        lively: _solved,
      ),
      Center(child: ReadAloudButton(lines: [SpokenLine(step.say, 'he-IL')])),
      if (Support.on(Support.tools))
        Center(
          child: OutlinedButton.icon(
            key: const ValueKey('open-tools'),
            onPressed: () => openTools(context),
            icon: const Text('🧮', style: TextStyle(fontSize: 18)),
            label: const Text(Strings.toolsOpen),
          ),
        ),
      // What each picture in the game stands for: one thing of the story.
      if (step.kind != 'notebook' || _asBalance)
        Center(
          child: Chip(
            avatar: Text(_episode!.itemEmoji),
            label: Text(Strings.itemLegend('', _episode!.itemName).trim()),
          ),
        ),
      const SizedBox(height: 12),
      play,
      if (_solved) ...[
        CheerBanner(
          key: const ValueKey('cheer'),
          text: Strings.practiceCheers[step.question.id.hashCode.abs() % Strings.practiceCheers.length],
          symbol: widget.world?.emoji ?? '✨',
        ),
        const SizedBox(height: 12),
        Center(
          child: FilledButton.icon(
            onPressed: _next,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
            icon: const Icon(Icons.arrow_forward),
            label: const Text(Strings.episodeNext),
          ),
        ),
      ],
    ];
  }

  List<Widget> _end(BuildContext context, Episode episode) {
    final theme = Theme.of(context);
    final (face, figure, name) = _speaker();
    return [
      Burst(symbols: widget.world?.decor ?? '✨'),
      Character(face: face, figure: figure, name: name, says: episode.outro, lively: true),
      const SizedBox(height: 20),
      if (_built != null) ...[
        Text(Strings.placeGrew, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 10),
        MyPlace(built: _built!, world: widget.world, fresh: true),
        const SizedBox(height: 8),
        Text(
          Strings.placeForever,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
      const SizedBox(height: 20),
      Text(Strings.whatYouDid, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
      const SizedBox(height: 6),
      for (final kind in _done.toSet())
        Text(Strings.episodeDid[kind] ?? kind, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
      const SizedBox(height: 28),
      Center(
        child: FilledButton(
          onPressed: _load,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
          child: const Text(Strings.episodeAnother),
        ),
      ),
      const SizedBox(height: 6),
      Center(
        child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.episodeEnough)),
      ),
    ];
  }
}

/// The notebook step: the same kind of equation, written as in class, answered by choosing a number.
class _Notebook extends StatefulWidget {
  const _Notebook({
    super.key,
    required this.question,
    required this.answers,
    required this.onAnswer,
    required this.onSolved,
    this.onBalance,
  });

  final PracticeQuestion question;
  final List<String> answers;
  final Future<bool> Function(String answer) onAnswer;
  final VoidCallback onSolved;

  /// Shows the same equation as a balance, when the learner asks.
  final VoidCallback? onBalance;

  @override
  State<_Notebook> createState() => _NotebookState();
}

class _NotebookState extends State<_Notebook> {
  bool _busy = false;
  bool _solved = false;
  String? _notYet;

  Future<void> _choose(String answer) async {
    if (_busy || _solved) {
      return;
    }
    setState(() => _busy = true);
    final same = await widget.onAnswer(answer);
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _solved = same;
      _notYet = same ? null : answer;
      _right = same ? answer : null;
    });
    if (same) {
      Sfx.success();
      widget.onSolved();
    }
  }

  // The answer that fitted, written into the notebook.
  String? _right;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A page of a notebook: light, lined, with the equation written on it.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDF6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFB9D2EA)),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, 6))],
          ),
          child: Text(
            _solved ? '${widget.question.ask.math}\nx = $_right' : widget.question.ask.math ?? '',
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(color: const Color(0xFF1F2A44), height: 1.6),
          ),
        ),
        const SizedBox(height: 18),
        if (!_solved)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final answer in widget.answers)
                ActionChip(
                  label: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(answer, style: theme.textTheme.headlineSmall),
                  ),
                  backgroundColor: _notYet == answer ? scheme.surfaceContainerLow : null,
                  onPressed: _busy ? null : () => _choose(answer),
                ),
            ],
          ),
        if (_notYet != null && !_solved)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(Strings.episodeNotYet, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
          ),
        if (!_solved && widget.onBalance != null)
          Center(
            child: TextButton.icon(
              onPressed: widget.onBalance,
              icon: const Icon(Icons.balance),
              label: const Text(Strings.notebookBalance),
            ),
          ),
      ],
    );
  }
}

/// The way through the episode, under its bar: one mark per step, the current one lit. It is a path, not
/// a score: it counts nothing and nothing on it can be lost. Under it, the way back home.
class _PathBar extends StatelessWidget implements PreferredSizeWidget {
  const _PathBar({required this.steps, required this.stage, required this.trail});

  final List<EpisodeStep> steps;
  final int stage;
  final List<Crumb> trail;

  @override
  Size get preferredSize => Size.fromHeight(trail.isEmpty ? 48 : 92);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        if (trail.isNotEmpty) TrailBar(trail),
        SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 22,
                    height: 2,
                    color: i <= stage ? scheme.primary : scheme.outlineVariant,
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: i == stage ? 40 : 32,
                  height: i == stage ? 40 : 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < stage ? scheme.primaryContainer : scheme.surface.withValues(alpha: 0.6),
                    border: Border.all(color: i <= stage ? scheme.primary : scheme.outlineVariant, width: i == stage ? 3 : 1.5),
                  ),
                  child: Text(
                    i < stage ? '✓' : (Strings.episodeSteps[steps[i].kind]?.$1 ?? '⭐'),
                    style: TextStyle(fontSize: i == stage ? 18 : 15, color: scheme.onPrimaryContainer),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
