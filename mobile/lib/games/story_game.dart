import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/reading_text.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';

/// How much help a story comes with. A story day begins with the most and gives a little less each time.
enum StoryHelp {
  /// The things move and are counted by themselves. The learner decides when to go on.
  watch,

  /// The learner moves the things and counts them by touch.
  together,

  /// The things are in place, to look at. Nothing is counted.
  look,
}

/// A request acted out with things on the counter, one short sentence at a time: what there is, what happens,
/// and what is asked. Only then does the mathematics appear, written from what was moved.
///
/// Things are moved by touching them, or where they go; they can be dragged too. Nothing can be put in the
/// wrong place, nothing is timed, and it can be started over. Each thing gets its number as the learner counts.
/// The last number is the learner's own finding: the answer is still given under the scene and checked by the
/// server.
class StoryGame extends StatefulWidget {
  const StoryGame({
    super.key,
    required this.story,
    required this.help,
    required this.figure,
    this.solved,
    this.onReady,
  });

  final ShopStory story;
  final StoryHelp help;

  /// Whoever tells the story.
  final Figure figure;

  /// The answer, from the server, once it is worked out.
  final String? solved;

  /// Called when the question itself is reached, so the place for the answer can be shown.
  final VoidCallback? onReady;

  @override
  State<StoryGame> createState() => _StoryGameState();
}

class _StoryGameState extends State<StoryGame> {
  /// Which of the three sentences is told, from 0.
  int _step = 0;

  /// How many things are in each holder, for a story of groups.
  late List<int> _filled = List.filled(_groups ? _first : 0, 0);

  /// Which things were taken off the shelf, for a story of taking away.
  final _taken = <int>{};

  /// What was counted, in the order it was touched: holders, or things left on the shelf.
  final _counted = <int>[];

  /// Counts the times the scene was started over, so a run of moves that was left behind stops.
  int _run = 0;

  ShopStory get _story => widget.story;
  bool get _groups => _story.kind == 'groups';
  int get _first => _story.numbers[0];
  int get _second => _story.numbers[1];
  bool get _watching => widget.help == StoryHelp.watch;
  bool get _looking => widget.help == StoryHelp.look;

  bool get _moved => _groups ? _filled.every((n) => n == _second) : _taken.length == _second;
  List<int> get _left => [for (var i = 0; i < _first; i++) if (!_taken.contains(i)) i];
  bool get _allCounted => _counted.length == (_groups ? _first : _first - _second);

  @override
  void initState() {
    super.initState();
    if (_looking || widget.solved != null) {
      _settle();
    } else {
      _tell();
    }
  }

  @override
  void didUpdateWidget(StoryGame old) {
    super.didUpdateWidget(old);
    if (widget.solved != null && old.solved == null) {
      _run++;
      _settle();
    }
  }

  /// Everything where it ends up.
  void _settle() {
    _step = 2;
    _filled = List.filled(_groups ? _first : 0, _second);
    for (var i = _first - 1; !_groups && _taken.length < _second; i--) {
      _taken.add(i);
    }
  }

  /// Reads the sentence aloud when that help is on. The button beside it reads it to anyone.
  void _tell() {
    if (Support.on(Support.readAloud)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          readLines([SpokenLine(_spoken(_story.lines[_step]), 'he-IL')], context: context);
        }
      });
    }
  }

  /// The voice names most pictures by itself. A coin is too new a picture for some voices.
  String _spoken(String line) => spokenSays(line.replaceAll('🪙', 'מטבעות'));

  void _next() {
    setState(() => _step++);
    _tell();
    if (_step == 2) {
      widget.onReady?.call();
    }
    if (_watching) {
      _play();
    }
  }

  /// The moves of this sentence, one by one. Used only while watching.
  Future<void> _play() async {
    final (run, step) = (_run, _step);
    bool going() => mounted && run == _run && step == _step && widget.solved == null;
    bool done() => _step == 1 ? _moved : _allCounted;
    await Future<void>.delayed(const Duration(milliseconds: 900));
    while (going() && !done()) {
      if (_step == 1) {
        _groups ? _put(_filled.indexWhere((n) => n < _second)) : _take(_left.last);
      } else {
        _count(_groups ? _counted.length : _left[_counted.length]);
      }
      await Future<void>.delayed(Duration(milliseconds: _step == 1 ? 550 : (_groups ? 1300 : 650)));
    }
  }

  void _again() {
    setState(() {
      _run++;
      _step = 0;
      _filled = List.filled(_groups ? _first : 0, 0);
      _taken.clear();
      _counted.clear();
    });
    _tell();
  }

  void _put(int holder) {
    if (holder < 0 || _filled[holder] >= _second) {
      return Sfx.tip();
    }
    setState(() => _filled[holder]++);
    Sfx.drop();
  }

  void _take(int item) {
    if (_moved || _taken.contains(item)) {
      return;
    }
    setState(() => _taken.add(item));
    Sfx.pick();
  }

  void _count(int which) {
    if (_counted.contains(which)) {
      return;
    }
    setState(() => _counted.add(which));
    Sfx.tick();
  }

  /// What the learner can touch now. While watching or looking, nothing.
  bool get _hands => widget.help == StoryHelp.together && widget.solved == null;

  String? get _hint => widget.solved != null || _looking || _step == 0
      ? null
      : _step == 1
          ? (_moved ? Strings.storyMoved : (_watching ? Strings.storyWatch : (_groups ? Strings.storyFill(_second) : Strings.storyTake(_second))))
          : _allCounted
              ? Strings.storyCounted
              : (_watching ? Strings.storyWatchCount : (_groups ? Strings.storyCountGroups : Strings.storyCountLeft));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final solved = widget.solved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // One sentence at a time, large. With less help the whole request is read above the scene instead.
        if (!_looking && solved == null) ...[
          Row(
            children: [
              ExcludeSemantics(child: Cartoon(figure: widget.figure, mood: Mood.asking, size: 72)),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  key: ValueKey('story-line-$_step'),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(18)),
                  child: ReadingText(_story.lines[_step], style: theme.textTheme.headlineSmall?.copyWith(height: 1.4)),
                ),
              ),
            ],
          ),
          Center(child: ReadAloudButton(lines: [SpokenLine(_spoken(_story.lines[_step]), 'he-IL')])),
          const SizedBox(height: 10),
        ],
        // The picture keeps its size with larger text, so everything stays in its place.
        MediaQuery.withNoTextScaling(child: _groups ? _holders(context) : _shelf(context)),
        if (_hint case final hint?) ...[
          const SizedBox(height: 10),
          Text(hint, key: const ValueKey('story-hint'), style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        ],
        // The mathematics, once there is something it says.
        if (_step == 2) ...[
          const SizedBox(height: 10),
          Center(
            child: Container(
              key: const ValueKey('story-math'),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: scheme.primary, width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    _groups ? Strings.storyGroupsOf(_first, _second) : Strings.storyMinus(_first, _second),
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    solved == null ? _story.math : '${_story.math} = $solved',
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (solved == null && !_looking) ...[
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              if (_step == 0 || (_step == 1 && _moved))
                FilledButton(
                  key: const ValueKey('story-next'),
                  onPressed: _next,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                  child: const Text(Strings.storyNext),
                ),
              if (_step > 0)
                TextButton.icon(
                  key: const ValueKey('story-again'),
                  onPressed: _again,
                  icon: const Icon(Icons.replay),
                  label: const Text(Strings.storyAgain),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// One of the things, with its number once it was counted.
  Widget _thing(BuildContext context, double size, {int? number}) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Text(_story.item, style: TextStyle(fontSize: size * 0.66)),
          if (number != null)
            Positioned(
              bottom: -7,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(9)),
                child: Text(
                  '$number',
                  style: TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w800, color: scheme.onPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  BoxDecoration _box(BuildContext context, {bool lit = false}) {
    final scheme = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: lit ? scheme.primary : scheme.outlineVariant, width: lit ? 3 : 1.5),
    );
  }

  // ---- Equal groups ----

  Widget _holders(BuildContext context) {
    final waiting = _filled.fold(0, (left, n) => left + _second - n);
    return LayoutBuilder(builder: (context, box) {
      const gap = 10.0;
      final across = _first <= 3 ? _first : (_first == 4 ? 2 : 3);
      final width = (box.maxWidth - gap * (across - 1)) / across;
      return Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: gap,
            runSpacing: gap,
            children: [for (var i = 0; i < _first; i++) _holder(context, i, width.floorToDouble().clamp(0, 170))],
          ),
          if (_step == 1 && waiting > 0) ...[
            const SizedBox(height: 14),
            Wrap(
              key: const ValueKey('story-tray'),
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < waiting; i++)
                  if (_hands)
                    Draggable<int>(
                      data: i,
                      feedback: Material(color: Colors.transparent, child: _thing(context, 56)),
                      childWhenDragging: Opacity(opacity: 0.25, child: _thing(context, 40)),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _put(_filled.indexWhere((n) => n < _second)),
                        child: _thing(context, 40),
                      ),
                    )
                  else
                    _thing(context, 40),
              ],
            ),
          ],
        ],
      );
    });
  }

  Widget _holder(BuildContext context, int i, double width) {
    final full = _filled[i] == _second;
    final order = _counted.indexOf(i);
    final counting = _step == 2;
    final open = _hands && (_step == 1 ? !full : counting && order < 0);
    // Three in a row inside, so a group is seen at a glance.
    final size = ((width - 20) / 3).clamp(20.0, 40.0);
    return DragTarget<int>(
      onWillAcceptWithDetails: (_) => _hands && _step == 1 && !full,
      onAcceptWithDetails: (_) => _put(i),
      builder: (context, over, _) => Semantics(
        button: open,
        label: Strings.storyHolder(i + 1, _filled[i]),
        child: GestureDetector(
          key: ValueKey('story-holder-$i'),
          behavior: HitTestBehavior.opaque,
          onTap: open ? () => counting ? _count(i) : _put(i) : null,
          child: Container(
            width: width,
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
            decoration: _box(context, lit: over.isNotEmpty || open || order >= 0),
            child: ExcludeSemantics(
              child: Column(
                children: [
                  Text(_story.holder, style: const TextStyle(fontSize: 34)),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: size * (_second > 3 ? 2 : 1) + 18,
                    child: Directionality(
                      // Counting goes from the left, like the numbers on a line.
                      textDirection: TextDirection.ltr,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        runSpacing: 9,
                        children: [
                          for (var j = 0; j < _filled[i]; j++)
                            _thing(context, size, number: order < 0 ? null : order * _second + j + 1),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---- Taking away ----

  Widget _shelf(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canTake = _hands && _step == 1 && !_moved;
    final canCount = _hands && _step == 2;

    Widget onShelf(int i) {
      final gone = _taken.contains(i);
      final order = _counted.indexOf(i);
      // The empty place stays, so what was taken can still be seen.
      final thing = gone
          ? Center(
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: scheme.outlineVariant, width: 2)),
              ),
            )
          : _thing(context, 46, number: order < 0 ? null : order + 1);
      final touch = GestureDetector(
        key: ValueKey('story-item-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: gone ? null : (canTake ? () => _take(i) : (canCount && order < 0 ? () => _count(i) : null)),
        child: SizedBox(width: 52, height: 60, child: Center(child: thing)),
      );
      return canTake && !gone
          ? Draggable<int>(
              data: i,
              feedback: Material(color: Colors.transparent, child: _thing(context, 60)),
              childWhenDragging: const SizedBox(width: 52, height: 60),
              child: touch,
            )
          : touch;
    }

    return Column(
      children: [
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: Strings.storyShelf(_first - _taken.length),
          child: Container(
            key: const ValueKey('story-shelf'),
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
            decoration: _box(context, lit: canTake || canCount),
            child: Column(
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Wrap(alignment: WrapAlignment.center, children: [for (var i = 0; i < _first; i++) onShelf(i)]),
                ),
                Container(
                  height: 9,
                  decoration: BoxDecoration(color: const Color(0xFFB07B4A), borderRadius: BorderRadius.circular(4)),
                ),
              ],
            ),
          ),
        ),
        if (_step > 0) ...[
          const SizedBox(height: 10),
          DragTarget<int>(
            onWillAcceptWithDetails: (_) => canTake,
            onAcceptWithDetails: (d) => _take(d.data),
            builder: (context, over, _) => Semantics(
              label: Strings.storyBasket(_taken.length),
              child: Container(
                key: const ValueKey('story-basket'),
                constraints: const BoxConstraints(minHeight: 60, minWidth: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: _box(context, lit: over.isNotEmpty),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(_story.holder, style: const TextStyle(fontSize: 34)),
                    const SizedBox(width: 8),
                    for (var i = 0; i < _taken.length; i++) Opacity(opacity: 0.75, child: _thing(context, 36)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
