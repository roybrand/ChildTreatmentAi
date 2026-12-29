import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import 'answer_choices.dart';
import 'demo_steps.dart';
import 'motion.dart';

/// An equation as a balance: [boxes] closed boxes and [loose] single things on one pan, [across] single
/// things on the other, and the pans level. The learner takes the same off both sides, then shares what is
/// left into one group per box, and says how many are in a box.
///
/// Every move is the learner's, and every move is seen: a thing taken off flies away with a "−1", the pans
/// tip when one side is lighter, things dealt fly one by one into their groups, and the equation under the
/// pans lights up as it changes. When the answer fits, the boxes open and show what is inside.
/// The answer is checked by the server, through [onAnswer].
class BalanceGame extends StatefulWidget {
  const BalanceGame({
    super.key,
    required this.boxes,
    required this.loose,
    required this.across,
    required this.answers,
    required this.onAnswer,
    this.onShown,
    this.onSolved,
    this.world,
    this.item,
    this.solved = false,
  });

  /// True when the answer was given some other way, for example typed under a practice question.
  /// The boxes then open, as if it had been chosen here.
  final bool solved;

  final int boxes;
  final int loose;
  final int across;

  /// The numbers to choose the answer from.
  final List<String> answers;

  /// Checks an answer. True when it fits.
  final Future<bool> Function(String answer) onAnswer;

  /// Called when the learner asked to be shown how.
  final VoidCallback? onShown;

  final VoidCallback? onSolved;
  final LessonWorld? world;

  /// The picture of one single thing, from the learner's world. Without one, a plain dot is drawn.
  final String? item;

  @override
  State<BalanceGame> createState() => _BalanceGameState();
}

enum _Phase { remove, deal, answer, solved }

class _BalanceGameState extends State<BalanceGame> {
  int _offBox = 0; // single things taken off the side with the boxes
  int _offAcross = 0; // single things taken off the other side
  int _rounds = 0; // rounds dealt into groups, one thing per group each round
  bool _solved = false;
  bool _busy = false;
  bool _shown = false;
  String? _notYet;

  // While "show me" plays the moves one by one: which of its three steps it is on, from 1.
  bool _playing = false;
  int _demoStep = 0;

  // Things in the air, and how wide the balance was last drawn, to know where they fly from and to.
  final _flights = <Flight>[];
  double _width = 360;

  static const _flight = Duration(milliseconds: 520);
  static const _stagger = Duration(milliseconds: 110);

  int get _value => (widget.across - widget.loose) ~/ widget.boxes;

  /// Positive when the side with the boxes is heavier.
  int get _tip => _offAcross - _offBox;

  /// What is still in the heap on the other side, not yet dealt into groups.
  int get _heap => widget.across - _offAcross - _rounds * widget.boxes;

  _Phase get _phase {
    if (_solved) return _Phase.solved;
    if (_offBox < widget.loose || _tip != 0) return _Phase.remove;
    if (_heap > 0) return _Phase.deal;
    return _Phase.answer;
  }

  Color get _a => widget.world == null ? const Color(0xFFE58FB9) : Color(widget.world!.ingredientA.color);
  Color get _b => widget.world == null ? const Color(0xFF9FE3D9) : Color(widget.world!.ingredientB.color);

  // Where the ends of the beam are when the pans are level.
  double get _half => math.min(_width * 0.36, 170.0);
  Offset get _leftEnd => Offset(_width / 2 - _half, _pivotY);
  Offset get _rightEnd => Offset(_width / 2 + _half, _pivotY);
  double get _tray => _pivotY + _string;

  /// A thing taken off a pan flies up and away, and a "−1" rises where it was.
  void _flyOff(Offset from, Offset to) {
    _flights
      ..add(Flight(from: from, to: to, fade: true, lift: 30, child: _thing(_b, 22, widget.item)))
      ..add(Flight(
        from: from + const Offset(0, -8),
        to: from + const Offset(0, -64),
        fade: true,
        lift: 0,
        size: 44,
        duration: const Duration(milliseconds: 800),
        child: Text('−1', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _a)),
      ));
  }

  void _takeFromBoxSide({bool byDemo = false}) {
    if ((_playing && !byDemo) || _phase != _Phase.remove || _offBox >= widget.loose || _tip < 0) {
      return;
    }
    setState(() {
      _offBox++;
      _flyOff(Offset(_leftEnd.dx + 34, _tray - 18), Offset(_leftEnd.dx - 110, -30));
    });
    _tip == 0 ? Sfx.pick() : Sfx.tip();
  }

  void _takeFromOtherSide({bool byDemo = false}) {
    if ((_playing && !byDemo) || _phase != _Phase.remove || _tip > 0 || _offAcross >= widget.loose) {
      return;
    }
    setState(() {
      _offAcross++;
      _flyOff(Offset(_rightEnd.dx, _tray - 40), Offset(_rightEnd.dx + 110, -30));
    });
    _tip == 0 ? Sfx.pick() : Sfx.tip();
  }

  // The width of one group under the other pan, and where the centre of group [g] is.
  static const _groupWidth = 29.0;
  double _groupX(int g) => _rightEnd.dx - widget.boxes * _groupWidth / 2 + _groupWidth * g + _groupWidth / 2;

  /// One round: a thing flies from the heap into each group, one after another.
  void _deal({bool byDemo = false}) {
    if ((_playing && !byDemo) || _phase != _Phase.deal) {
      return;
    }
    setState(() {
      _rounds++;
      final heap = Offset(_rightEnd.dx, _tray - 34 - _rounds * 17);
      for (var g = 0; g < widget.boxes; g++) {
        _flights.add(Flight(
          from: heap,
          to: Offset(_groupX(g), _tray - 4 - (_rounds - 0.5) * 17),
          delay: _stagger * g,
          duration: _flight,
          lift: 40,
          size: 20,
          child: _thing(_b, 16, widget.item),
        ));
      }
    });
    Sfx.tick();
  }

  @override
  void didUpdateWidget(BalanceGame old) {
    super.didUpdateWidget(old);
    if (widget.solved && !_solved) {
      setState(() {
        _solved = true;
        _playing = false;
      });
    }
  }

  /// One beat of the demonstration. False when the learner stopped it, or left.
  Future<bool> _beat() async {
    await Future<void>.delayed(const Duration(milliseconds: 750));
    return mounted && _playing;
  }

  /// Plays the moves one at a time, from wherever the learner is, with each step named as it happens:
  /// the same off both sides, then the rest into groups, then one group counted. The answer is still the
  /// learner's to choose. It counts as being shown.
  Future<void> _showMe() async {
    if (_playing) {
      return;
    }
    setState(() {
      _playing = true;
      _shown = true;
      _demoStep = 1;
    });
    widget.onShown?.call();

    while (_phase == _Phase.remove) {
      if (!await _beat()) {
        return;
      }
      // One off the side with the boxes, then one off the other, so the pans tip and level again.
      _tip < 0 ? _takeFromOtherSide(byDemo: true) : _takeFromBoxSide(byDemo: true);
    }
    if (!await _beat()) {
      return;
    }
    setState(() => _demoStep = 2);
    while (_phase == _Phase.deal) {
      if (!await _beat()) {
        return;
      }
      _deal(byDemo: true);
    }
    if (!await _beat()) {
      return;
    }
    setState(() {
      _demoStep = 3;
      _playing = false;
    });
  }

  /// Stops the demonstration where it is, so the learner carries on from there.
  void _stopDemo() => setState(() => _playing = false);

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
    });
    if (same) {
      Sfx.success();
      widget.onSolved?.call();
    }
  }

  String get _hint => switch (_phase) {
        _Phase.remove => _tip == 0 ? Strings.balanceRemove : Strings.balanceTipped,
        _Phase.deal => Strings.balanceDeal,
        _Phase.answer => Strings.balanceAsk,
        _Phase.solved => Strings.balanceSolved(_value),
      };

  /// The equation as it stands now, written as in class.
  String get _equation {
    final boxSide = widget.loose - _offBox;
    final other = widget.across - _offAcross;
    final left = boxSide == 0 ? '${widget.boxes}·x' : '${widget.boxes}·x + $boxSide';
    if (_solved) {
      return 'x = $_value';
    }
    if (_phase == _Phase.answer) {
      return '$left = $other   →   x = $other : ${widget.boxes}';
    }
    return '$left = $other';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final still = MediaQuery.of(context).disableAnimations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            _hint,
            key: ValueKey(_hint),
            style: theme.textTheme.titleMedium?.copyWith(color: _tip != 0 ? scheme.tertiary : scheme.onSurface),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        // The pans read left to right, like the equation under them. Their things keep their size with
        // larger text, so the pans always hold them.
        MediaQuery.withNoTextScaling(child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            height: 250,
            child: LayoutBuilder(
              builder: (context, box) {
                _width = box.maxWidth;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: _tip.clamp(-1, 1).toDouble() * 0.11),
                        duration: still ? Duration.zero : const Duration(milliseconds: 700),
                        curve: Curves.elasticOut,
                        builder: (context, angle, _) => _scale(box.maxWidth, angle, scheme),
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
          ),
        )),
        const SizedBox(height: 8),
        // The same thing, as it is written in class. It changes with every move, and lights up when it does.
        Center(
          child: Flash(
            value: _equation,
            color: _a,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _solved ? scheme.primary : scheme.outlineVariant, width: _solved ? 2 : 1),
              ),
              child: Text(
                _equation,
                textDirection: TextDirection.ltr,
                style: (_solved ? theme.textTheme.headlineSmall : theme.textTheme.titleLarge)
                    ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_phase == _Phase.deal)
          Center(
            child: FilledButton.icon(
              key: const ValueKey('deal'),
              onPressed: _playing ? null : _deal,
              icon: const Icon(Icons.call_split),
              label: const Text(Strings.balanceDealButton),
            ),
          ),
        // The answer can be given at any time. The balance is there to help, not a gate to pass first.
        if (!_solved) ...[
          if (_phase != _Phase.answer)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: Text(Strings.balanceAnswerAnyTime, style: theme.textTheme.titleSmall, textAlign: TextAlign.center),
            ),
          AnswerChoices(
            answers: widget.answers,
            notYet: _notYet,
            onChoose: _busy || _playing ? null : _choose,
          ),
        ],
        if (_notYet != null && !_solved)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _phase == _Phase.remove ? '${Strings.episodeNotYet} ${Strings.balanceUseScale}' : Strings.episodeNotYet,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        // The steps of the demonstration, each lit while it is played, and ticked once done.
        if (_shown && !_solved) ...[
          const SizedBox(height: 12),
          DemoSteps(
            steps: [
              Strings.balanceShowRemove(widget.loose),
              Strings.balanceShowDeal(widget.boxes),
              Strings.balanceShowCount,
            ],
            current: _demoStep,
          ),
        ],
        if (_playing)
          Center(
            child: TextButton.icon(
              onPressed: _stopDemo,
              icon: const Icon(Icons.pan_tool_alt_outlined),
              label: const Text(Strings.demoStop),
            ),
          )
        else if (!_solved && _phase != _Phase.answer)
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

  static const _panWidth = 150.0;
  static const _panHeight = 112.0;
  static const _string = 118.0;
  static const _pivotY = 34.0;

  Widget _scale(double width, double angle, ColorScheme scheme) {
    final centre = width / 2;
    final half = math.min(width * 0.36, 170.0);
    // A positive angle lowers the side with the boxes, which is on the left.
    final leftEnd = Offset(centre - half * math.cos(angle), _pivotY + half * math.sin(angle));
    final rightEnd = Offset(centre + half * math.cos(angle), _pivotY - half * math.sin(angle));

    Widget pan(Offset end, Widget content, Key key, VoidCallback onTap, String label) => Positioned(
          left: end.dx - _panWidth / 2,
          top: end.dy + _string - _panHeight,
          width: _panWidth,
          height: _panHeight + 10,
          child: Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              key: key,
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Column(
                children: [
                  Expanded(child: Align(alignment: Alignment.bottomCenter, child: content)),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ScalePainter(
              leftEnd: leftEnd,
              rightEnd: rightEnd,
              pivot: Offset(centre, _pivotY),
              panHalf: _panWidth / 2,
              string: _string,
              color: scheme.outline,
              beam: scheme.onSurfaceVariant,
            ),
          ),
        ),
        pan(
          leftEnd,
          _boxSide(),
          const ValueKey('pan-left'),
          _takeFromBoxSide,
          '${Strings.balanceBoxes}: ${widget.boxes}, ${Strings.balanceUnits}: ${widget.loose - _offBox}',
        ),
        // Before the first move, a hand bobs over a pan, so it is plain that the pans can be pressed.
        if (_offBox == 0 && _offAcross == 0 && !_playing && !_solved)
          Positioned(
            left: leftEnd.dx - 16,
            top: leftEnd.dy + _string - _panHeight - 34,
            child: IgnorePointer(
              child: Semantics(
                label: Strings.tapHere,
                child: const Bob(lively: true, child: Text('👇', style: TextStyle(fontSize: 28))),
              ),
            ),
          ),
        pan(
          rightEnd,
          _otherSide(),
          const ValueKey('pan-right'),
          _takeFromOtherSide,
          '${Strings.balanceUnits}: ${widget.across - _offAcross}',
        ),
      ],
    );
  }

  Widget _boxSide() {
    final left = widget.loose - _offBox;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var i = 0; i < widget.boxes; i++)
          _Box(
            color: _a,
            value: _solved ? _value : null,
            lit: _demoStep == 3 && i == 0 && !_solved,
            item: widget.item,
            // The boxes open one after another.
            delay: _stagger * i,
          ),
        for (var i = 0; i < left; i++) _Unit(color: _b, item: widget.item, key: ValueKey('box-side-$i')),
      ],
    );
  }

  Widget _otherSide() => Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (_heap > 0)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 3,
              runSpacing: 3,
              children: [
                for (var i = 0; i < _heap; i++) _Unit(color: _b, item: widget.item, small: _heap > 14),
              ],
            ),
          if (_rounds > 0) ...[
            const SizedBox(height: 4),
            // One group per box, outlined in the box colour, filled one round at a time.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var g = 0; g < widget.boxes; g++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: _groupWidth - 4,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      // The group counted in the last step, and every group once solved, lit like its box.
                      color: _solved ? _a.withValues(alpha: 0.18) : null,
                      border: Border.all(color: _a, width: (_demoStep == 3 && g == 0) || _solved ? 3 : 2),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        if ((_demoStep == 3 && g == 0) || _solved) BoxShadow(color: _a.withValues(alpha: 0.6), blurRadius: 12),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < _rounds; i++)
                          Padding(
                            padding: const EdgeInsets.all(1),
                            // A thing dealt appears when the one flying to it lands. It animates once, when
                            // it first appears; later rounds leave it be.
                            child: ArriveAfter(
                              key: ValueKey('group-$g-$i'),
                              after: _stagger * g + _flight,
                              child: _Unit(color: _b, item: widget.item, small: true, pop: false),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      );
}

/// A closed box of the world's thing, with an unknown number inside. When the answer fits, its lid flips
/// open, what is inside rises out of it, and the number shows.
class _Box extends StatelessWidget {
  const _Box({required this.color, this.value, this.lit = false, this.item, this.delay = Duration.zero});

  final Color color;
  final int? value;
  final String? item;
  final Duration delay;

  /// Lit while the demonstration counts the group that weighs the same as this box.
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final open = value != null;
    final still = MediaQuery.of(context).disableAnimations;
    final body = AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          if (open || lit) BoxShadow(color: color.withValues(alpha: 0.8), blurRadius: 14),
        ],
        border: Border.all(color: lit ? Colors.white : Colors.black26, width: lit ? 3 : 1),
      ),
      // A ribbon across the box, so it reads as a packed box and not a block.
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: 5, color: Colors.white.withValues(alpha: 0.55)),
          Text(
            value?.toString() ?? '?',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
              shadows: [Shadow(color: Colors.black45, blurRadius: 3)],
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      width: 38,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 0, right: 0, bottom: 0, child: body),
          if (!open && item != null)
            // What the box holds, on its label.
            Positioned(
              top: -6,
              right: -6,
              child: ExcludeSemantics(child: Text(item!, style: const TextStyle(fontSize: 16))),
            ),
          if (open)
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: still ? Duration.zero : delay + const Duration(milliseconds: 1300),
                builder: (context, t, _) {
                  final total = delay.inMilliseconds + 1300;
                  final start = delay.inMilliseconds / total;
                  final lid = Interval(start, start + (1 - start) * 0.3, curve: Curves.easeOutBack).transform(t);
                  final shown = math.min(value!, 5);
                  return ExcludeSemantics(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // The lid flips back on its hinge.
                        Positioned(
                          left: -2,
                          right: -2,
                          top: 2,
                          child: Transform.rotate(
                            angle: -1.9 * lid,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              height: 7,
                              decoration: BoxDecoration(
                                color: Color.alphaBlend(Colors.black26, color),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                        // What was inside rises out in a fan, one after another.
                        for (var k = 0; k < shown; k++)
                          () {
                            final rise = Interval(
                              (start + (1 - start) * (0.25 + 0.1 * k)).clamp(0.0, 0.9),
                              (start + (1 - start) * (0.65 + 0.07 * k)).clamp(0.1, 1.0),
                              curve: Curves.easeOutBack,
                            ).transform(t);
                            return Positioned(
                              left: 12 + (k - (shown - 1) / 2) * 12 * rise,
                              top: 6 - 30 * rise,
                              child: Opacity(
                                opacity: rise.clamp(0.0, 1.0),
                                child: item == null
                                    ? Container(
                                        width: 12,
                                        height: 12,
                                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                      )
                                    : Text(item!, style: const TextStyle(fontSize: 13)),
                              ),
                            );
                          }(),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// One single thing, drawn as the world's thing when there is one. It pops in when it appears.
class _Unit extends StatelessWidget {
  const _Unit({super.key, required this.color, this.small = false, this.item, this.pop = true});

  final Color color;
  final bool small;
  final String? item;

  /// False when something else already animates its arrival.
  final bool pop;

  @override
  Widget build(BuildContext context) {
    final size = small ? 15.0 : 20.0;
    if (!pop) {
      return _thing(color, size, item);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: _thing(color, size, item),
    );
  }
}

Widget _thing(Color color, double size, String? item) => item == null
    ? Container(
        width: size * 0.8,
        height: size * 0.8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.black38)),
      )
    : SizedBox(
        width: size,
        height: size,
        child: Center(child: Text(item, style: TextStyle(fontSize: size * 0.82, height: 1))),
      );

/// The stand, the beam, and the strings of the balance.
class _ScalePainter extends CustomPainter {
  _ScalePainter({
    required this.leftEnd,
    required this.rightEnd,
    required this.pivot,
    required this.panHalf,
    required this.string,
    required this.color,
    required this.beam,
  });

  final Offset leftEnd;
  final Offset rightEnd;
  final Offset pivot;
  final double panHalf;
  final double string;
  final Color color;
  final Color beam;

  @override
  void paint(Canvas canvas, Size size) {
    final stand = Paint()..color = beam.withValues(alpha: 0.7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(pivot.dx - 4, pivot.dy, 8, size.height - pivot.dy - 14), const Radius.circular(4)),
      stand,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pivot.dx, size.height - 10), width: 90, height: 12), const Radius.circular(6)),
      stand,
    );
    final strings = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (final end in [leftEnd, rightEnd]) {
      canvas.drawLine(end, end + Offset(-panHalf + 6, string), strings);
      canvas.drawLine(end, end + Offset(panHalf - 6, string), strings);
    }
    canvas.drawLine(
      leftEnd,
      rightEnd,
      Paint()
        ..color = beam
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(pivot, 8, Paint()..color = beam);
  }

  @override
  bool shouldRepaint(_ScalePainter old) => old.leftEnd != leftEnd || old.rightEnd != rightEnd || old.color != color;
}
