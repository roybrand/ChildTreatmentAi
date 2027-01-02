import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/reading_text.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';
import '../widgets/visuals.dart';
import 'explain_dialogue.dart';
import 'help_ladder.dart';

/// What is learned inside a game of making: a set of rounds on one sub-topic, answered by playing.
///
/// A set starts with an explanation. A round that was missed says what the answer that was hit really is, and
/// the learner goes on until it lands. Nothing is counted against anyone: a round is done when it is understood.
class PlayLearning extends ChangeNotifier {
  PlayLearning(this.api, this.childId, this.game);

  final ApiClient api;
  final String childId;

  /// arena, studio, lab or sky.
  final String game;

  String subject = 'math';
  PlaySet? set;
  bool loading = false;

  /// The explanation before the rounds is open.
  bool teaching = false;

  /// The solution of this round is open.
  bool explaining = false;

  late List<PlayRound> _rounds;
  int _easier = 0;
  int turn = 0;
  bool solved = false;
  bool finished = false;

  /// The answers of this round that were already met.
  final gone = <int>{};
  bool _helped = false;

  /// The answer was seen, or something else was practised than the topic asks. Such a round says nothing about it.
  bool _shown = false;
  String? hint;

  /// How many rounds were done in this visit. The treats open along the way.
  int done = 0;

  bool _closed = false;

  int get turns => _rounds.length;
  PlayRound? get round => set == null || teaching || finished ? null : _rounds[turn];

  /// Something is being asked now, on the pitch or on the hand.
  bool get asking => round != null && !solved;

  /// Another sub-topic comes than the one before, or the [topic] that was chosen. [easier]: one that it builds on.
  Future<void> load({String? subject, bool easier = false, String? topic}) async {
    if (loading) {
      return;
    }
    final before = subject == null || subject == this.subject ? set?.subtopicId : null;
    loading = true;
    this.subject = subject ?? this.subject;
    _changed();
    try {
      final next = await api.playSet(childId, game, this.subject, not: easier || topic != null ? null : before, before: easier ? before : null, topic: easier ? null : topic);
      set = next;
      _rounds = [...next.rounds];
      _easier = 0;
      turn = 0;
      finished = false;
      teaching = true;
      _clear();
    } catch (_) {
      // The game can be played without a set, and another try is one touch away.
    } finally {
      loading = false;
      _changed();
    }
  }

  void _clear() {
    solved = false;
    explaining = false;
    _helped = false;
    _shown = false;
    hint = null;
    gone.clear();
  }

  void start() {
    teaching = false;
    _changed();
  }

  /// This was not it. [why] says what it is.
  void miss(int answer, String? why) {
    gone.add(answer);
    _helped = true;
    hint = why;
    _changed();
  }

  /// This round was learned from, so it is not recorded as known or as not known.
  void show() => _shown = true;

  /// Something true to say on the way, such as the name of the finger that was painted.
  void say(String? words) {
    hint = words;
    _changed();
  }

  void solve() {
    if (solved) {
      return;
    }
    solved = true;
    hint = null;
    done++;
    final id = set!.subtopicId;
    if (id != null && !_shown) {
      api.recordPractice(childId, id, gotIt: !_helped).catchError((_) {});
    }
    // After one that took help comes one of the same kind with smaller numbers.
    final easier = set!.easier;
    if (_helped && _easier < easier.length && turn + 1 < _rounds.length) {
      _rounds[turn + 1] = easier[_easier++];
    }
    _changed();
  }

  /// Everything was tried and it is still not clear. The sub-topic comes back another day, and now comes an easier one.
  Future<void> ease() {
    final id = set?.subtopicId;
    if (id != null) {
      api.recordPractice(childId, id, gotIt: false).catchError((_) {});
    }
    return load(easier: true);
  }

  void explain(bool open) {
    explaining = open;
    _helped |= open;
    _changed();
  }

  /// This is asked too, right after what is asked now.
  void also(PlayRound round) => _rounds.insert(turn + 1, round);

  void next() {
    if (turn + 1 < _rounds.length) {
      turn++;
      _clear();
    } else {
      finished = true;
    }
    _changed();
  }

  void _changed() {
    if (!_closed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

final _hebrew = RegExp('[א-ת]');

/// What a round says, for the voice: its Hebrew in Hebrew, and its English in English.
List<SpokenLine> playLines(PlayRound round, {required bool english}) => spokenLine(round.text, round.math, english: english);

/// A line of mathematics or of English, from the left. A Hebrew one, or a picture, keeps its own way.
class PlayLine extends StatelessWidget {
  const PlayLine(this.text, {super.key, this.size = 26, this.color});

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => FittedBox(
        // Mathematics is read in one line, so where there is little room it gets smaller.
        fit: BoxFit.scaleDown,
        child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: _hebrew.hasMatch(text) ? TextDirection.rtl : TextDirection.ltr,
        style: TextStyle(color: color, fontSize: text.length > 24 ? size * 0.78 : size, fontWeight: FontWeight.w800, height: 1.25),
      ));
}

/// The question of the round, over the game: what is asked, what was learned from a miss, and the way on.
class PlayBanner extends StatelessWidget {
  const PlayBanner({super.key, required this.play, required this.tint, required this.accent, this.how, this.below, this.instead, this.ask, this.onNext, this.next});

  final PlayLearning play;
  final Color tint;
  final Color accent;

  /// How to answer here, such as painting as many nails.
  final String? how;

  /// What the game asks for in place of the question, such as putting its words in order.
  final String? ask;

  /// Buttons of the game itself.
  final Widget? below;

  /// What the game asks for after a round that was solved, in place of the button to the next one.
  final String? instead;

  /// The way on after a round that was solved, and its words, when the game has its own.
  final VoidCallback? onNext;
  final String? next;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) => _panel(context, box.biggest));

  /// [room] is how big it may be. The help and the way on have to be seen too, beside the picture or under it.
  Widget _panel(BuildContext context, Size room) {
    final round = play.round;
    const white = Colors.white;
    // Once it is solved, the answer stands where the question mark was.
    final picture = play.loading || round == null || (play.solved ? round.picture?.kind != 'figure' : ask != null) ? null : round.picture;
    final answer = play.solved ? round?.answers.where((a) => a.right).firstOrNull?.text : null;
    final wide = room.width > 480;
    final inside = wide ? null : picture;
    return Container(
      key: const ValueKey('play-banner'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: play.solved ? const Color(0xFFFFD36B) : accent.withValues(alpha: 0.7), width: 1.6),
        boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 18)],
      ),
      child: _Aside(
        picture: wide && picture != null ? QuestionPicture(picture, height: (room.height - 38).clamp(96.0, 180.0), plate: true, answer: answer) : null,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (play.loading)
              const Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)))
            else if (round == null) ...[
              // Without a set there are only the two ways into one, so the game under them stays in reach.
              if (play.finished)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(Strings.playSetDone(play.set!.title),
                      key: const ValueKey('play-set-done'), textAlign: TextAlign.center, style: const TextStyle(color: white, fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (i, subject) in playSubjects.indexed)
                    FilledButton(
                      key: ValueKey('play-more-$subject'),
                      onPressed: () => play.load(subject: subject),
                      child: Text(play.finished ? Strings.playMore[i] : Strings.playSubjects[i]),
                    ),
                ],
              ),
            ] else ...[
              if (play.solved) ...[
                // What was found, written out whole: this is the line to remember.
                Semantics(
                  liveRegion: true,
                  child: Column(
                    key: const ValueKey('play-solved'),
                    children: [
                      _Beside(
                        low: room.height < 300,
                        picture: inside,
                        answer: answer,
                        words: [
                          Text('✨ ${round.steps.last.text}', textAlign: TextAlign.center, style: const TextStyle(color: white, fontSize: 16)),
                          if (round.steps.last.math case final math?) PlayLine(math, color: const Color(0xFFFFE08A)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (instead case final instead?)
                  Text(instead, key: const ValueKey('play-instead'), textAlign: TextAlign.center, style: const TextStyle(color: white, fontSize: 17, fontWeight: FontWeight.w800))
                else FilledButton.icon(
                  key: const ValueKey('play-next'),
                  onPressed: onNext ?? play.next,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(play.turn + 1 < play.turns ? next ?? Strings.playNext : Strings.playFinish),
                ),
              ] else ...[
                _Beside(
                  low: room.height < 300,
                  picture: inside,
                  words: [
                    Text(ask ?? round.text, textAlign: TextAlign.center, style: const TextStyle(color: white, fontSize: 16, height: 1.3)),
                    if (round.math case final math? when ask == null) PlayLine(math, color: white),
                  ],
                ),
                if (how case final how?) Text(how, textAlign: TextAlign.center, style: TextStyle(color: Color.lerp(accent, white, 0.6), fontSize: 14)),
                if (play.hint case final hint?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _Seen(
                      key: ValueKey(hint),
                      child: Text('💡 $hint', key: const ValueKey('play-hint'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFE9A8), fontSize: 16, height: 1.35)),
                    ),
                  ),
                ?below,
              ],
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
                  // Where we are in the set, as small lights.
                  Semantics(
                      label: Strings.playTurn(play.turn + 1, play.turns),
                      child: Wrap(
                        spacing: 5,
                        children: [
                          for (var i = 0; i < play.turns; i++)
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: i < play.turn || (i == play.turn && play.solved) ? const Color(0xFFFFD36B) : const Color(0x40FFFFFF)),
                            ),
                        ],
                      ),
                    ),
                  if (Speaker.available)
                    IconButton(
                      tooltip: Strings.readAloud,
                      onPressed: () => readLines(ask != null && !play.solved ? [SpokenLine(ask!, 'he-IL')] : playLines(round, english: play.subject == 'english'), context: context),
                      icon: const Icon(Icons.volume_up_outlined, color: white),
                    ),
                  if (!play.solved)
                    TextButton.icon(
                      key: const ValueKey('play-how'),
                      onPressed: () => play.explain(true),
                      icon: const Icon(Icons.lightbulb_outline),
                      label: Text(play.subject == 'english' ? Strings.playHelp : Strings.shopHow),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}

/// Something new to read: it is told to a screen reader, and scrolled to when the banner is too small for all.
class _Seen extends StatefulWidget {
  const _Seen({super.key, required this.child});

  final Widget child;

  @override
  State<_Seen> createState() => _SeenState();
}

class _SeenState extends State<_Seen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Semantics(liveRegion: true, child: widget.child);
}

const playSubjects = ['math', 'english'];

/// The explanation: before a set, one worked example or the words of the game; and in a round, its solution.
class PlayExplain extends StatefulWidget {
  const PlayExplain({super.key, required this.play, required this.world, this.onLater});

  final PlayLearning play;
  final LessonWorld? world;

  /// The learner would rather make things first.
  final VoidCallback? onLater;

  @override
  State<PlayExplain> createState() => _PlayExplainState();
}

class _PlayExplainState extends State<PlayExplain> {
  int _revealed = 1;

  PlayLearning get play => widget.play;

  @override
  void initState() {
    super.initState();
    if (Support.on(Support.readAloud)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && play.teaching) {
          final teach = play.set!.teach;
          readLines([SpokenLine(play.set!.title, 'he-IL'), ...spokenLine(teach.text, teach.math, english: play.subject == 'english')], context: context);
        }
      });
    }
  }

  Future<void> _stuck(String helpId) async {
    final end = await showHelp(context, api: play.api, questionId: helpId, example: play.game == 'lab', canEase: true);
    if (!mounted) {
      return;
    }
    switch (end) {
      case HelpEnd.easier:
        await play.ease();
      case HelpEnd.goOn:
        play.teaching ? play.start() : play.explain(false);
      case null:
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final set = play.set!;
    final teaching = play.teaching;
    final english = play.subject == 'english';
    final (text, math, steps, visual) = teaching
        ? (set.teach.text, set.teach.math, set.teach.steps, set.teach.visual)
        : (play.round!.text, play.round!.math, play.round!.steps, play.round!.visual);
    final words = teaching && set.teach.words;
    final place = widget.world?.world ?? '';
    final helpId = teaching ? set.teach.helpId : play.round!.helpId;
    final told = words || _revealed >= steps.length;

    return Card(
      key: const ValueKey('play-explain'),
      margin: EdgeInsets.zero,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (teaching) ...[
              // In the sky the topic was chosen on the map of missions.
              if (play.game != 'sky') ...[
                Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final (i, subject) in playSubjects.indexed)
                    ChoiceChip(
                      key: ValueKey('play-subject-$subject'),
                      label: Text(Strings.playSubjects[i]),
                      selected: play.subject == subject,
                      onSelected: play.loading ? null : (_) {
                        Sfx.tick();
                        if (play.subject != subject) {
                          play.load(subject: subject);
                        }
                      },
                    ),
                ],
              ),
                // The topic came by chance, so another is always one touch away.
                Center(
                  child: TextButton.icon(
                    key: const ValueKey('play-other'),
                    onPressed: play.loading ? null : () {
                      Sfx.tick();
                      play.load();
                    },
                    icon: const Icon(Icons.shuffle),
                    label: const Text(Strings.playOther),
                  ),
                ),
              ],
              Text(set.title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(words ? Strings.playWords : Strings.playExample, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 10),
            ],
            if (words)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, word) in steps.indexed)
                    // A touch says the word.
                    ActionChip(
                      key: ValueKey('play-word-$i'),
                      avatar: Speaker.available ? const Icon(Icons.volume_up_outlined, size: 18) : null,
                      label: Column(
                        children: [
                          Text(word.math!, textDirection: TextDirection.ltr, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                          Text(word.text, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                      onPressed: () => readLines([SpokenLine(word.math!, 'en-US')], context: context),
                    ),
                ],
              )
            else ...[
              ReadingText(text, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.4)),
              if ((teaching ? set.teach.picture : play.round!.picture) case final picture?) Center(child: QuestionPicture(picture)),
              if (math != null) PlayLine(math, size: 28, color: theme.colorScheme.primary),
              const SizedBox(height: 10),
              ExplainDialogue(
                steps: steps,
                answer: _answer(steps),
                revealed: _revealed,
                onNext: () => setState(() => _revealed++),
                asker: Voice(figure: figureOf(place, 3, '👧')),
                helper: Voice(figure: figureOf(place, 0, '👩')),
                picture: visual == null ? null : SolutionPicture(visual: visual, world: widget.world),
                english: english,
                onStuck: helpId == null || play.loading ? null : () => _stuck(helpId),
              ),
            ],
          ],
        ),
            ),
          ),
          // The way on is always in view, however long the explanation is.
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
              FilledButton.icon(
                key: const ValueKey('play-start'),
                // The way on is open from the start. It is only drawn stronger once everything was told.
                onPressed: play.loading ? null : () => teaching ? play.start() : play.explain(false),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                  backgroundColor: told ? null : theme.colorScheme.secondary,
                ),
                icon: Icon(teaching ? Icons.play_arrow : Icons.check),
                label: Text(teaching ? Strings.playStart : Strings.playGotIt),
              ),
              if (teaching && widget.onLater != null)
                TextButton(key: const ValueKey('play-later'), onPressed: widget.onLater, child: const Text(Strings.playLater)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _answer(List<MathLine> steps) {
    final right = play.teaching ? play.set!.teach.answer : play.round!.answers.where((a) => a.right).firstOrNull?.text;
    return right ?? steps.last.math ?? steps.last.text;
  }
}

/// A picture on a side of its own, where there is room for that.
class _Aside extends StatelessWidget {
  const _Aside({required this.picture, required this.child});

  final Widget? picture;
  final Widget child;

  @override
  Widget build(BuildContext context) => picture == null ? child : Row(children: [Expanded(child: child), const SizedBox(width: 12), picture!]);
}

/// Words on a narrow panel with their picture: under them, or beside them where the panel is low.
class _Beside extends StatelessWidget {
  const _Beside({required this.low, required this.words, this.picture, this.answer});

  final bool low;
  final List<Widget> words;
  final SolutionVisual? picture;
  final String? answer;

  @override
  Widget build(BuildContext context) {
    final text = Column(mainAxisSize: MainAxisSize.min, children: words);
    final picture = this.picture;
    return picture == null
        ? text
        : LayoutBuilder(
            builder: (context, box) => low && box.maxWidth > 280
                ? Row(children: [Expanded(child: text), const SizedBox(width: 8), QuestionPicture(picture, height: box.maxWidth < 330 ? 92 : 116, plate: true, answer: answer)])
                : Column(mainAxisSize: MainAxisSize.min, children: [text, const SizedBox(height: 6), QuestionPicture(picture, height: answer == null ? 160 : 136, plate: true, answer: answer)]),
          );
  }
}
