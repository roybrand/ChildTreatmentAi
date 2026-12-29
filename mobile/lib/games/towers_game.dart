import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import 'answer_choices.dart';
import 'demo_steps.dart';
import 'motion.dart';

/// The mean as levelling: one tower of blocks per day, and the learner moves blocks from tall towers to short
/// ones until every tower is the same height. Nothing is added or lost, so the level they reach is the mean.
///
/// A block is lifted with one tap and put down with another, which works by touch and by mouse. When the
/// towers are level, their height is sent to the server through [onLevel], which checks it.
class TowersGame extends StatefulWidget {
  const TowersGame({
    super.key,
    required this.heights,
    required this.onLevel,
    this.answers = const [],
    this.onShown,
    this.onSolved,
    this.world,
    this.item,
    this.solved = false,
  });

  /// True when the answer was given some other way, for example typed under a practice question.
  /// The days then level before the learner's eyes, as if it had been chosen here.
  final bool solved;

  final List<int> heights;

  /// Checks the level height, or a number the learner chose. True when it is the mean, which the level
  /// height always is.
  final Future<bool> Function(String answer) onLevel;

  /// Numbers the learner can answer with at any time, without moving anything. Empty for none.
  final List<String> answers;
  final VoidCallback? onShown;
  final VoidCallback? onSolved;
  final LessonWorld? world;

  /// The picture of one single thing, from the learner's world. Without one, a plain block is drawn.
  final String? item;

  @override
  State<TowersGame> createState() => _TowersGameState();
}

class _TowersGameState extends State<TowersGame> {
  late final List<int> _heights = [...widget.heights];

  // The tower a block was lifted from, while it is held.
  int? _held;
  bool _solved = false;
  bool _shown = false;
  bool _checking = false;

  // True once a thing has been moved from one day to another.
  bool _moved = false;

  int get _total => widget.heights.fold(0, (sum, h) => sum + h);
  int get _mean => _total ~/ widget.heights.length;
  int get _tallest => widget.heights.reduce((a, b) => a > b ? a : b);

  bool get _level => _held == null && _heights.every((h) => h == _heights.first);

  Future<void> _tap(int tower) async {
    if (_solved || _checking || _playing) {
      return;
    }
    if (_held == null) {
      if (_heights[tower] == 0) {
        return;
      }
      setState(() {
        _heights[tower]--;
        _held = tower;
        _arriving.remove('$tower-${_heights[tower]}');
      });
      Sfx.pick();
      return;
    }
    // A tower never grows past the tallest one at the start, so the game always fits the screen.
    if (_heights[tower] >= _tallest) {
      return;
    }
    final from = _held!;
    setState(() {
      _heights[tower]++;
      _held = null;
      _moved = true;
      // Put back on its own day it simply drops; to another day it flies.
      if (from != tower) {
        _fly(from, tower);
      }
    });
    Sfx.drop();
    if (_level) {
      await _check();
    }
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final same = await widget.onLevel('${_heights.first}');
    if (!mounted) {
      return;
    }
    setState(() {
      _checking = false;
      _solved = same;
    });
    if (same) {
      Sfx.success();
      widget.onSolved?.call();
    }
  }

  // While "show me" plays: which of its steps it is on, from 1.
  bool _playing = false;
  int _demoStep = 0;

  Future<bool> _beat() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return mounted && _playing;
  }

  /// Moves one block at a time, from the tallest tower to the shortest, until they are level, with each step
  /// named as it happens. It counts as being shown.
  Future<void> _showMe() async {
    if (_playing) {
      return;
    }
    setState(() {
      // A block in the learner's hand goes back where it came from first.
      if (_held != null) {
        _heights[_held!]++;
        _held = null;
      }
      _playing = true;
      _shown = true;
      _demoStep = 1;
    });
    widget.onShown?.call();

    var moves = 0;
    while (!_heights.every((h) => h == _heights.first)) {
      if (!await _beat()) {
        return;
      }
      final tallest = _heights.indexOf(_heights.reduce((a, b) => a > b ? a : b));
      final shortest = _heights.indexOf(_heights.reduce((a, b) => a < b ? a : b));
      setState(() {
        _heights[tallest]--;
        _held = tallest;
        _arriving.remove('$tallest-${_heights[tallest]}');
      });
      Sfx.pick();
      if (!await _beat()) {
        // Stopped with a block in the air: it goes back.
        setState(() {
          _heights[tallest]++;
          _held = null;
        });
        return;
      }
      setState(() {
        _heights[shortest]++;
        _held = null;
        _fly(tallest, shortest);
        if (++moves == 1) {
          _demoStep = 2;
        }
      });
      Sfx.drop();
    }
    if (!await _beat()) {
      return;
    }
    setState(() {
      _demoStep = 3;
      _playing = false;
    });
    await _check();
  }

  void _stopDemo() => setState(() => _playing = false);

  // The last number chosen that was not the mean.
  String? _notYet;

  /// The days level before the learner's eyes: things fly from the busiest days to the quietest, one after
  /// another, so the number is seen to be the level. Call inside setState.
  void _levelAll() {
    _playing = false;
    if (_held != null) {
      _heights[_held!]++;
      _held = null;
    }
    var move = 0;
    while (!_heights.every((h) => h == _heights.first)) {
      final tallest = _heights.indexOf(_heights.reduce((a, b) => a > b ? a : b));
      final shortest = _heights.indexOf(_heights.reduce((a, b) => a < b ? a : b));
      _heights[tallest]--;
      _arriving.remove('$tallest-${_heights[tallest]}');
      _heights[shortest]++;
      _fly(tallest, shortest, delay: const Duration(milliseconds: 160) * move++);
    }
    _solved = true;
  }

  @override
  void didUpdateWidget(TowersGame old) {
    super.didUpdateWidget(old);
    if (widget.solved && !_solved) {
      setState(_levelAll);
    }
  }

  /// A number chosen without levelling. When it is the mean, the towers level to show why.
  Future<void> _choose(String answer) async {
    if (_solved || _checking || _playing) {
      return;
    }
    setState(() => _checking = true);
    final same = await widget.onLevel(answer);
    if (!mounted) {
      return;
    }
    setState(() {
      _checking = false;
      _notYet = same ? null : answer;
      if (same) {
        _levelAll();
      }
    });
    if (same) {
      Sfx.success();
      widget.onSolved?.call();
    }
  }

  // Things in the air, and when each new thing on a day appears, by "day-place": as its flight lands.
  final _flights = <Flight>[];
  final _arriving = <String, Duration>{};

  // The size of the days' area as last drawn, and its direction, to know where things fly from and to.
  double _width = 300;
  bool _rtl = true;

  static const _block = 24.0;
  static const _labels = 46.0;
  static const _gap = 6.0;
  static const _flight = Duration(milliseconds: 560);

  double get _height => _block * (_tallest + 2) + 72;

  /// The middle of day [i], across. In Hebrew the first day is on the right.
  double _x(int i) {
    final w = _width / _heights.length;
    return _rtl ? _width - (i + 0.5) * w : (i + 0.5) * w;
  }

  /// The middle of place [k] on a day's pile, from 0 at the bottom.
  double _y(int k) => _height - _labels - _gap - (k + 0.5) * _block;

  /// A thing flies from above day [from] to the top of day [to], and appears there when it lands.
  void _fly(int from, int to, {Duration delay = Duration.zero}) {
    final place = _heights[to] - 1;
    _flights.add(Flight(
      from: Offset(_x(from), _y(_heights[from]) - 6),
      to: Offset(_x(to), _y(place)),
      delay: delay,
      duration: _flight,
      lift: 46,
      size: _block * 1.4,
      child: _Block(color: _colour, size: _block, item: widget.item, lifted: true),
    ));
    _arriving['$to-$place'] = delay + _flight;
  }

  Color get _colour => widget.world == null ? const Color(0xFFE58FB9) : Color(widget.world!.ingredientA.color);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final a = _colour;
    final still = MediaQuery.of(context).disableAnimations;
    const block = _block;
    _rtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // What a mean is, in one sentence, before anything is moved: what the game is for.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.lightbulb_outline, color: scheme.onTertiaryContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Strings.towersIdea,
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.onTertiaryContainer),
                ),
              ),
            ],
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            _solved ? Strings.towersLevel(_mean) : (_held == null ? Strings.towersPick : Strings.towersDrop),
            key: ValueKey('$_solved$_held'),
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
        // Once something has moved: the total stays, which is why the level reached is the mean.
        if (_moved && !_solved)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              Strings.towersNothingLost,
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 12),
        // The days keep their size with larger text, so the piles and the flights between them line up.
        MediaQuery.withNoTextScaling(child: SizedBox(
          height: _height,
          child: LayoutBuilder(
            builder: (context, box) {
              _width = box.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < _heights.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: Strings.towerLabel(i + 1, _heights[i]),
                            child: GestureDetector(
                              key: ValueKey('tower-$i'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _tap(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  // The thing held up, bobbing above the day it came from.
                                  SizedBox(
                                    height: block + 10,
                                    child: _held == i
                                        ? Bob(
                                            lively: true,
                                            child: ArriveAfter(
                                              child: _Block(color: a, size: block, lifted: true, item: widget.item),
                                            ),
                                          )
                                        : null,
                                  ),
                                  for (var k = 0; k < _heights[i]; k++)
                                    _arriving.containsKey('$i-$k')
                                        ? ArriveAfter(
                                            key: ValueKey('block-$i-$k'),
                                            after: _arriving['$i-$k']!,
                                            child: _Block(color: a, size: block, glow: _solved, item: widget.item, drop: false),
                                          )
                                        : _Block(
                                            key: ValueKey('block-$i-$k'),
                                            color: a,
                                            size: block,
                                            glow: _solved,
                                            item: widget.item,
                                          ),
                                  const SizedBox(height: _gap),
                                  // The day and its number, at a fixed height, so the flights know where piles start.
                                  SizedBox(
                                    height: _labels,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(Strings.towersDay(i + 1), style: theme.textTheme.labelMedium),
                                          Text('${_heights[i]}', key: ValueKey('height-$i'), style: theme.textTheme.titleMedium),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Once level: the mean drawn as a line across every day, at the height they all reached.
                  if (_solved)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _height - _labels - _gap - _mean * block - 2,
                      child: IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: still ? Duration.zero : const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, t, _) => Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: FractionallySizedBox(
                                  widthFactor: t,
                                  child: CustomPaint(size: const Size.fromHeight(3), painter: _Dashes(scheme.primary)),
                                ),
                              ),
                              PositionedDirectional(
                                start: 0,
                                top: -30,
                                child: Opacity(
                                  opacity: t,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      Strings.towersMeanLine(_mean),
                                      style: theme.textTheme.labelLarge?.copyWith(color: scheme.onPrimary),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: FlightLayer(
                      flights: _flights,
                      onLanded: (flight) => setState(() => _flights.remove(flight)),
                    ),
                  ),
                ],
              );
            },
          ),
        )),
        // The steps of the demonstration, each lit while it is played.
        if (_shown) ...[
          const SizedBox(height: 10),
          DemoSteps(
            steps: [Strings.towersDemoMove, Strings.towersDemoAgain, Strings.towersDemoLevel(_mean)],
            current: _demoStep,
          ),
          if (_solved)
            Text(
              Strings.towersShowMe(_total, widget.heights.length),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
        ],
        if (_playing)
          Center(
            child: TextButton.icon(
              onPressed: _stopDemo,
              icon: const Icon(Icons.pan_tool_alt_outlined),
              label: const Text(Strings.demoStop),
            ),
          ),
        if (_solved)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.primary, width: 2),
                ),
                // Written out as on a board: all the days together, shared between the days, is the mean.
                child: WriteOnText(
                  '(${widget.heights.join(' + ')}) : ${widget.heights.length} = $_mean',
                  key: const ValueKey('mean-sum'),
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
          ),
        // The answer can be given at any time. The days are there to help, not a gate to pass first.
        if (!_solved && widget.answers.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(Strings.towersAnswerAnyTime, style: theme.textTheme.titleSmall, textAlign: TextAlign.center),
          ),
          AnswerChoices(
            answers: widget.answers,
            notYet: _notYet,
            onChoose: _checking || _playing ? null : _choose,
          ),
          if (_notYet != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${Strings.episodeNotYet} ${Strings.towersUseDays}',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
        ],
        if (!_playing && !_solved)
          Center(
            child: TextButton.icon(
              onPressed: _showMe,
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(_shown ? Strings.demoAgain : Strings.practiceShowHow),
            ),
          ),
      ],
    );
  }
}

/// One thing sold that day, stacked on the day's pile: the world's thing when there is one, a block when not.
/// It drops into place when it appears.
class _Block extends StatelessWidget {
  const _Block({
    super.key,
    required this.color,
    required this.size,
    this.lifted = false,
    this.glow = false,
    this.item,
    this.drop = true,
  });

  final Color color;
  final double size;
  final bool lifted;
  final bool glow;
  final String? item;

  /// False when something else already animates its arrival.
  final bool drop;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: lifted || !drop ? 0 : -14, end: 0),
        duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 240),
        curve: Curves.bounceOut,
        builder: (context, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: size * 1.6,
          height: size - 2,
          margin: const EdgeInsets.only(top: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            // With the world's thing, a soft slot of its colour holds it; without, the block is the colour.
            color: item == null ? color : Color.alphaBlend(color.withValues(alpha: glow ? 0.35 : 0.16), Colors.white),
            borderRadius: BorderRadius.circular(item == null ? 5 : 9),
            border: Border.all(color: item == null ? Colors.black26 : color.withValues(alpha: 0.5)),
            boxShadow: [
              if (lifted) const BoxShadow(color: Colors.black38, blurRadius: 10, offset: Offset(0, 6)),
              if (glow) BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 12),
            ],
          ),
          child: item == null ? null : Text(item!, style: TextStyle(fontSize: size * 0.68, height: 1)),
        ),
      );
}

/// A dashed line, for the level of the mean across the days.
class _Dashes extends CustomPainter {
  _Dashes(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < size.width; x += 14) {
      canvas.drawLine(Offset(x, size.height / 2), Offset((x + 8).clamp(0, size.width), size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
