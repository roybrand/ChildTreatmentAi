import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../learning/glossary.dart';
import '../strings.dart';
import '../widgets/errors.dart';
import '../widgets/listen_panel.dart';
import '../widgets/passage.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/reading_text.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';
import '../widgets/visuals.dart';
import '../widgets/write_box.dart';
import 'help_pictures.dart';

final _hebrew = RegExp('[א-ת]');

/// How the learner left the help.
enum HelpEnd {
  /// It is clear now, or clear enough to go on.
  goOn,

  /// Not today. Something easier is wanted.
  easier,
}

/// There is help for the questions of mathematics. The id of each begins with its class.
bool hasHelp(String questionId) => RegExp(r'^(g|en)\d').hasMatch(questionId);

/// Opens other kinds of help for a question whose solution did not make it clear. Null when it was just closed.
///
/// [example]: the help is about another question with the same idea, since the one that was asked is not of the bank.
/// [canEase]: the place it was opened from can go on to an easier topic.
Future<HelpEnd?> showHelp(
  BuildContext context, {
  required ApiClient api,
  required String questionId,
  bool example = false,
  bool canEase = false,
}) =>
    showDialog<HelpEnd>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _HelpWindow(api: api, questionId: questionId, example: example, canEase: canEase),
    );

enum _Way { words, move, more, small, similar }

class _HelpWindow extends StatefulWidget {
  const _HelpWindow({required this.api, required this.questionId, required this.example, required this.canEase});

  final ApiClient api;
  final String questionId;
  final bool example;
  final bool canEase;

  @override
  State<_HelpWindow> createState() => _HelpWindowState();
}

class _HelpWindowState extends State<_HelpWindow> {
  Help? _help;
  bool _failed = false;
  late List<GlossaryEntry> _words;
  late List<_Way> _ways;
  int _at = 0;

  /// The similar question was answered.
  bool _solved = false;

  /// Everything was tried, and it still is not clear.
  bool _rest = false;

  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final (help, check) = await (widget.api.help(widget.questionId), widget.api.checkAnswer(widget.questionId, '')).wait;
      if (!mounted) {
        return;
      }
      _words = helpWords(help.ask.text, help.ask.math, [for (final step in check.steps) step.text]);
      setState(() {
        _help = help;
        _ways = [
          if (_words.isNotEmpty) _Way.words,
          if (help.move != null) _Way.move,
          if (help.more.isNotEmpty) _Way.more,
          if (help.small != null) _Way.small,
          _Way.similar,
        ];
      });
      _read();
    } catch (_) {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  /// For a learner who hears the text, what this way begins with.
  void _read() {
    if (!Support.on(Support.readAloud)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        readLines(_lines(), context: context);
      }
    });
  }

  bool get _english => widget.questionId.startsWith('en');

  List<SpokenLine> _lines() {
    final help = _help!;
    if (_rest) {
      return const [SpokenLine(Strings.helpRest, 'he-IL')];
    }
    return switch (_ways[_at]) {
      _Way.words => [
          for (final word in _words) ...[SpokenLine(word.term, 'he-IL'), SpokenLine(word.meaning, 'he-IL')],
        ],
      _Way.move => [SpokenLine(help.move!.task, 'he-IL')],
      _Way.more => [for (final line in help.more) ...spokenLine(line.text, line.math, english: _english)],
      _Way.small => spokenLine(help.small!.text, help.small!.math, english: false),
      _Way.similar => spokenLine(help.similar.ask.text, help.similar.ask.math, english: _english),
    };
  }

  void _go(int way) {
    setState(() {
      _rest = way >= _ways.length;
      _at = _rest ? _at : way;
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    _read();
  }

  static const _names = {
    _Way.words: ('📖', Strings.helpWords),
    _Way.move: ('👆', Strings.helpMove),
    _Way.more: ('💬', Strings.helpMore),
    _Way.small: ('🪜', Strings.helpSmall),
    _Way.similar: ('🎯', Strings.helpSimilar),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final help = _help;
    return Dialog(
      key: const ValueKey('help'),
      insetPadding: const EdgeInsets.all(12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 8, 6, 0),
              child: Row(
                children: [
                  Expanded(child: Text(Strings.helpTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
                  IconButton(
                    key: const ValueKey('help-close'),
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: help == null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: _failed
                            ? Column(children: [
                                const Text(Strings.helpNone, textAlign: TextAlign.center),
                                const SizedBox(height: 10),
                                IconButton.filledTonal(key: const ValueKey('help-again'), onPressed: _load, icon: const Icon(Icons.refresh)),
                              ])
                            : const Center(child: CircularProgressIndicator()),
                      )
                    : _rest
                        ? _restCard(theme)
                        : _way(theme, help),
              ),
            ),
            if (help != null && !_rest) _bottom(),
          ],
        ),
      ),
    );
  }

  Widget _way(ThemeData theme, Help help) {
    final way = _ways[_at];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Each way of helping is one touch away, in any order.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (i, w) in _ways.indexed)
              ChoiceChip(
                key: ValueKey('help-way-${w.name}'),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                label: Text('${_names[w]!.$1} ${_names[w]!.$2}'),
                selected: i == _at,
                onSelected: (_) => _go(i),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (way != _Way.similar) ...[
          if (widget.example) Text(Strings.helpExample, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          _Asked(help.ask),
          if (help.heard case final heard?) Padding(padding: const EdgeInsets.only(bottom: 12), child: ListenPanel(heard)),
        ],
        KeyedSubtree(
          key: ValueKey(way),
          child: switch (way) {
            _Way.words => _WordCards(_words),
            _Way.move => MovePicture(move: help.move!),
            _Way.more => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final line in help.more) ...[
                    ReadingText(line.text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                    if (line.math case final math?) _Math(math),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            _Way.small => _SmallQuestion(help.small!),
            _Way.similar => _SimilarQuestion(api: widget.api, question: help.similar, onSolved: () => setState(() => _solved = true)),
          },
        ),
        Center(child: ReadAloudButton(lines: _lines())),
      ],
    );
  }

  Widget _restCard(ThemeData theme) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ExcludeSemantics(child: Text('🌱', textAlign: TextAlign.center, style: TextStyle(fontSize: 52))),
          Text(Strings.helpRestTitle, key: const ValueKey('help-rest'), textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(Strings.helpRest, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              if (widget.canEase)
                FilledButton(key: const ValueKey('help-easier'), onPressed: () => Navigator.pop(context, HelpEnd.easier), style: _big, child: const Text(Strings.helpEasier)),
              FilledButton.tonal(key: const ValueKey('help-go-on'), onPressed: () => Navigator.pop(context, HelpEnd.goOn), style: _big, child: const Text(Strings.helpDone)),
            ],
          ),
        ],
      );

  Widget _bottom() => Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              key: const ValueKey('help-got-it'),
              onPressed: () => Navigator.pop(context, HelpEnd.goOn),
              style: _big,
              icon: const Icon(Icons.check),
              label: Text(_solved ? Strings.helpDone : Strings.helpGotIt),
            ),
            if (!_solved)
              OutlinedButton.icon(
                key: const ValueKey('help-still'),
                onPressed: () => _go(_at + 1),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16)),
                icon: const Text('🤔', style: TextStyle(fontSize: 18)),
                label: Text(_at + 1 < _ways.length ? '${Strings.helpStuck}, ${Strings.helpNext}' : Strings.helpStuck),
              ),
          ],
        ),
      );

  static final _big = FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16));
}

/// The question the help is about, kept in sight.
class _Asked extends StatelessWidget {
  const _Asked(this.ask);

  final MathLine ask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          ReadingText(ask.text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          if (ask.math case final math?)
            isPassage(math) ? Passage(math) : Text(math, textDirection: TextDirection.ltr, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Three words in a row: English, and not a sum.
final _sentence = RegExp(r'[A-Za-z]{2,}[^A-Za-z]+[A-Za-z]+[^A-Za-z]+[A-Za-z]{2,}');

class _Math extends StatelessWidget {
  const _Math(this.math, {super.key});

  final String math;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
      // A long line gets smaller, and is not broken in the middle of a sum. A text and a sentence are read in lines.
      child: isPassage(math) ? Passage(math) : _sentence.hasMatch(math) ? Text(math, textDirection: TextDirection.ltr, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)) : FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(math, textDirection: TextDirection.ltr, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

/// The hard words, each with a picture and one plain sentence.
class _WordCards extends StatelessWidget {
  const _WordCards(this.words);

  final List<GlossaryEntry> words;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(Strings.helpWordsWhy, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        for (final (i, word) in words.indexed)
          Container(
            key: ValueKey('help-word-$i'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(18)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: WordPicture(word)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(word.term, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary)),
                      Text(word.meaning, style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
                      const SizedBox(height: 4),
                      Text('${Strings.meaningExample} ${word.example}', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A word as a drawing, or as its symbol when a drawing would say no more.
class WordPicture extends StatelessWidget {
  const WordPicture(this.word, {super.key});

  final GlossaryEntry word;

  @override
  Widget build(BuildContext context) {
    final drawn = wordPictures[word.term];
    if (drawn == null) {
      return SizedBox(width: 60, child: Center(child: Text(word.emoji, style: const TextStyle(fontSize: 34))));
    }
    // Drawn large and shown small, so its writing keeps its place.
    return SizedBox(
      width: 116,
      height: 92,
      child: FittedBox(
        child: SizedBox(
          width: 230,
          height: 182,
          child: CustomPaint(painter: HelpPainter(drawn, drawn.start.toDouble(), HelpColors.of(Theme.of(context)), DefaultTextStyle.of(context).style)),
        ),
      ),
    );
  }
}

/// A picture that is moved by a slider, by dragging on it, or with two buttons, until the idea shows itself.
class MovePicture extends StatefulWidget {
  const MovePicture({super.key, required this.move, this.onFound});

  final HelpTry move;

  /// Called once, when the learner stops where the idea shows itself.
  final VoidCallback? onFound;

  @override
  State<MovePicture> createState() => _MovePictureState();
}

class _MovePictureState extends State<MovePicture> {
  late int _at = widget.move.start;
  bool _found = false;
  double _drag = 0;

  int get _last => widget.move.frames.length - 1;

  void _to(int at) {
    final next = at.clamp(0, _last);
    if (next == _at) {
      return;
    }
    Sfx.tick();
    setState(() => _at = next);
  }

  /// It counts as found when the learner stops there, and not when the slider only passes by.
  void _settle() {
    if (_at == widget.move.goal && !_found) {
      Sfx.unlock();
      setState(() => _found = true);
      widget.onFound?.call();
    }
  }

  void _step(int by) {
    _to(_at + by);
    _settle();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final move = widget.move;
    final frame = move.frames[_at];
    final still = MediaQuery.of(context).disableAnimations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReadingText('👆 ${move.task}', textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.4)),
        const SizedBox(height: 8),
        // Numbers grow to the right here, also on a page that reads from the right.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    key: const ValueKey('help-picture'),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) => _drag = _at.toDouble(),
                    onHorizontalDragUpdate: (d) {
                      _drag += d.delta.dx / box.maxWidth * (_last + 1);
                      _to(_drag.round());
                    },
                    onHorizontalDragEnd: (_) => _settle(),
                    child: Container(
                      height: 226,
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _found ? const Color(0xFFFFC23C) : theme.colorScheme.outlineVariant, width: _found ? 3 : 1),
                      ),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: _at.toDouble()),
                        duration: still ? Duration.zero : const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        builder: (context, at, _) =>
                            CustomPaint(size: Size.infinite, painter: HelpPainter(move, at, HelpColors.of(theme), DefaultTextStyle.of(context).style)),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  IconButton.filledTonal(key: const ValueKey('help-back'), tooltip: Strings.helpBack, onPressed: _at == 0 ? null : () => _step(-1), icon: const Icon(Icons.remove)),
                  Expanded(
                    child: Slider(
                      key: const ValueKey('help-slider'),
                      value: _at.toDouble(),
                      max: _last.toDouble(),
                      divisions: _last,
                      semanticFormatterCallback: (v) => move.frames[v.round()].say,
                      onChanged: (v) => _to(v.round()),
                      onChangeEnd: (_) => _settle(),
                    ),
                  ),
                  IconButton.filledTonal(key: const ValueKey('help-forward'), tooltip: Strings.helpForward, onPressed: _at == _last ? null : () => _step(1), icon: const Icon(Icons.add)),
                ],
              ),
            ],
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (frame.math case final math?) _Math(math, key: const ValueKey('help-math')),
              Text(frame.say, key: const ValueKey('help-say'), textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              if (_found)
                Container(
                  key: const ValueKey('help-found'),
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(16)),
                  child: ReadingText('✨ ${move.found}', textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.45)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Answers to choose from, as large buttons.
class _Options extends StatelessWidget {
  const _Options({required this.options, required this.gone, required this.right, required this.onChosen});

  final List<String> options;
  final Set<int> gone;
  final int? right;
  final void Function(int index)? onChosen;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          for (final (i, option) in options.indexed)
            FilledButton.tonal(
              key: ValueKey('help-option-$i'),
              onPressed: onChosen == null || right != null || gone.contains(i) ? null : () => onChosen!(i),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                disabledBackgroundColor: right == i ? Theme.of(context).colorScheme.primaryContainer : null,
                disabledForegroundColor: right == i ? Theme.of(context).colorScheme.onPrimaryContainer : null,
              ),
              child: Text(_hebrew.hasMatch(option) ? option : option.replaceAll('-', '−'), textDirection: _hebrew.hasMatch(option) ? TextDirection.rtl : TextDirection.ltr, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
        ],
      );
}

/// A smaller question. After any choice comes the reason, since it is here to explain and not to check.
class _SmallQuestion extends StatefulWidget {
  const _SmallQuestion(this.small);

  final HelpSmall small;

  @override
  State<_SmallQuestion> createState() => _SmallQuestionState();
}

class _SmallQuestionState extends State<_SmallQuestion> {
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = widget.small;
    final right = small.options.indexOf(small.answer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 20),
        Text(Strings.helpSmallWhy, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        ReadingText(small.text, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.4)),
        if (small.math case final math?) _Math(math),
        const SizedBox(height: 10),
        _Options(
          options: small.options,
          gone: const {},
          right: _chosen == null ? null : right,
          onChosen: (i) {
            i == right ? Sfx.unlock() : Sfx.tick();
            setState(() => _chosen = i);
          },
        ),
        if (_chosen != null)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                key: const ValueKey('help-why'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_chosen == right ? Strings.helpYes : Strings.helpNotThis, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  ReadingText(small.why.text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
                  if (small.why.math case final math?) _Math(math),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A question like the one that was asked, checked by the server as any other.
class _SimilarQuestion extends StatefulWidget {
  const _SimilarQuestion({required this.api, required this.question, required this.onSolved});

  final ApiClient api;
  final PracticeQuestion question;
  final VoidCallback onSolved;

  @override
  State<_SimilarQuestion> createState() => _SimilarQuestionState();
}

class _SimilarQuestionState extends State<_SimilarQuestion> {
  final _gone = <int>{};
  int? _right;
  bool _busy = false;
  String? _hint;

  Future<void> _choose(int index) => _send(index, widget.question.choices.isNotEmpty ? '$index' : widget.question.options[index]);

  /// [index]: the place of what was chosen. What was written has one place, which stays open to another try.
  Future<void> _send(int index, String answer) async {
    final question = widget.question;
    setState(() => _busy = true);
    try {
      // One of the choices is sent as its place. A number is sent as it is.
      final check = await widget.api.checkAnswer(question.id, answer);
      if (!mounted) {
        return;
      }
      setState(() {
        if (check.same) {
          _right = index;
          _hint = null;
        } else {
          _gone.add(index);
          _hint = check.hint ?? check.steps.first.text;
        }
      });
      if (check.same) {
        Sfx.unlock();
        widget.onSolved();
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = widget.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(Strings.helpSimilarWhy, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        ReadingText(question.ask.text, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.4)),
        if (question.picture case final picture?) Center(child: QuestionPicture(picture)),
        if (question.heard case final heard?) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: ListenPanel(heard)),
        if (question.ask.math case final math?) _Math(math),
        const SizedBox(height: 10),
        if (question.write case final write?)
          WriteBox(key: ValueKey('help-write-${question.id}'), task: write, solved: _right != null, busy: _busy, onSubmit: (text) => _send(0, text))
        else
        _Options(options: question.choices.isNotEmpty ? question.choices : question.options, gone: _gone, right: _right, onChosen: _busy ? null : _choose),
        if (_right != null || _hint != null)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _right != null
                  ? Text('🎉 ${Strings.helpSolved}', key: const ValueKey('help-solved'), textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))
                  : ReadingText('${Strings.helpAnother}\n💡 $_hint', textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
            ),
          ),
      ],
    );
  }
}
