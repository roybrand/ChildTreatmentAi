import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/sfx.dart';
import 'demo_steps.dart';

/// The kick at the end of a day with the team. The ball lies on a straight line. The learner turns the kick
/// until its angle with the right side of the line is the one asked for, and sees the other angle open up on
/// the left. The two always fill the half turn over the line, which is the whole idea of adjacent angles.
///
/// The game shows the angle on the right, as it is turned, and only a question mark on the left: that answer
/// is typed or chosen under it and checked by the server. It can be turned with buttons too. When [solved],
/// the ball flies along the line of the kick.
class ShotGame extends StatefulWidget {
  const ShotGame({super.key, required this.angle, required this.ball, this.solved = false, this.world, this.onShown});

  /// The angle to turn to, in degrees from the right side of the line.
  final int angle;
  final String ball;
  final bool solved;
  final LessonWorld? world;

  /// Called when the learner asked to be shown how.
  final VoidCallback? onShown;

  static bool fits(SolutionVisual? game) =>
      game != null && game.kind == 'aim' && game.numbers.length == 1 && game.numbers[0] > 0 && game.numbers[0] < 180;

  @override
  State<ShotGame> createState() => _ShotGameState();
}

class _ShotGameState extends State<ShotGame> with SingleTickerProviderStateMixin {
  // Straight up, and never the answer: a kick of 90 degrees is not asked for.
  int _turned = 90;
  bool _playing = false;
  bool _shown = false;
  int _demoStep = 0;
  late final _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  static const _step = 5;

  bool get _aimed => widget.solved || _turned == widget.angle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.solved && _fly.value == 0) {
      _finish();
    }
  }

  @override
  void didUpdateWidget(ShotGame old) {
    super.didUpdateWidget(old);
    if (widget.solved && !old.solved) {
      _finish();
    }
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  void _finish() {
    _playing = false;
    _turned = widget.angle;
    MediaQuery.of(context).disableAnimations ? _fly.value = 1 : _fly.forward(from: 0);
  }

  /// Turns the kick. Near the angle asked for it settles on it, so a steady hand is not part of the question.
  void _turnTo(double degrees) {
    var to = degrees.round().clamp(1, 179);
    if ((to - widget.angle).abs() <= 2) {
      to = widget.angle;
    }
    if (to != _turned) {
      setState(() => _turned = to);
      to == widget.angle ? Sfx.pick() : Sfx.tick();
    }
  }

  /// One step with a button. It stops at the angle asked for and does not jump over it.
  void _nudge(int by) {
    final to = _turned + by;
    final crosses = (widget.angle - _turned) * (widget.angle - to) < 0;
    _turnTo((crosses ? widget.angle : to).toDouble());
  }

  void _toward(Offset at, Size size) {
    final from = at - _ShotPainter.spot(size);
    if (from.distance > 8) {
      _turnTo(math.atan2(math.max(0, -from.dy), from.dx) * 180 / math.pi);
    }
  }

  Future<bool> _beat(int milliseconds) async {
    await Future<void>.delayed(Duration(milliseconds: milliseconds));
    return mounted && _playing;
  }

  /// Turns to the angle and says what is left. The subtraction stays with the learner. It counts as being shown.
  Future<void> _showMe() async {
    if (_playing) {
      return;
    }
    setState(() {
      _playing = true;
      _shown = true;
      _demoStep = 1;
      _turned = 90;
    });
    widget.onShown?.call();
    if (!await _beat(1200)) {
      return;
    }
    setState(() => _demoStep = 2);
    while (_turned != widget.angle) {
      if (!await _beat(90)) {
        return;
      }
      _nudge(widget.angle > _turned ? _step : -_step);
    }
    if (!await _beat(900)) {
      return;
    }
    setState(() {
      _demoStep = 3;
      _playing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.world == null ? theme.colorScheme.primary : Color(widget.world!.ingredientA.color);
    final hint = widget.solved ? Strings.shotDone : (_aimed ? Strings.shotAsk : Strings.shotTurn(widget.angle));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(hint, key: const ValueKey('shot-hint'), style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        MediaQuery.withNoTextScaling(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, box) {
                final size = Size(box.maxWidth, math.min(250, box.maxWidth * 0.62));
                final paint = AnimatedBuilder(
                  animation: _fly,
                  builder: (context, _) => CustomPaint(
                    size: size,
                    painter: _ShotPainter(
                      turned: _turned,
                      aimed: _aimed,
                      left: widget.solved ? '${180 - widget.angle}°' : '?',
                      fly: Curves.easeIn.transform(_fly.value),
                      color: color,
                      ball: widget.ball,
                      text: theme.textTheme.titleMedium ?? const TextStyle(),
                    ),
                  ),
                );
                return Semantics(
                  label: Strings.shotTurn(widget.angle),
                  value: '$_turned°',
                  child: RawGestureDetector(
                    key: const ValueKey('shot-pitch'),
                    // Turning wins over scrolling the page, from the first touch on the pitch.
                    gestures: widget.solved || _playing
                        ? const {}
                        : {
                            _Eager: GestureRecognizerFactoryWithHandlers<_Eager>(
                              _Eager.new,
                              (g) => g
                                ..onStart = ((d) => _toward(d.localPosition, size))
                                ..onUpdate = ((d) => _toward(d.localPosition, size)),
                            ),
                          },
                    child: ClipRRect(borderRadius: BorderRadius.circular(16), child: paint),
                  ),
                );
              },
            ),
          ),
        ),
        if (!widget.solved) ...[
          const SizedBox(height: 8),
          if (!_playing)
            // The buttons are on the side they turn to, in every language.
            Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  key: const ValueKey('shot-left'),
                  tooltip: Strings.shotLeft,
                  onPressed: _turned >= 179 ? null : () => _nudge(_step),
                  icon: const Icon(Icons.rotate_left),
                ),
                const SizedBox(width: 24),
                IconButton.filledTonal(
                  key: const ValueKey('shot-right'),
                  tooltip: Strings.shotRight,
                  onPressed: _turned <= 1 ? null : () => _nudge(-_step),
                  icon: const Icon(Icons.rotate_right),
                ),
              ],
            ),
          Center(
            child: TextButton.icon(
              key: const ValueKey('shot-show'),
              onPressed: _playing ? () => setState(() => _playing = false) : _showMe,
              icon: Icon(_playing ? Icons.pan_tool_alt_outlined : Icons.play_circle_outline),
              label: Text(_playing ? Strings.demoStop : (_shown ? Strings.demoAgain : Strings.giftShow)),
            ),
          ),
          if (_shown)
            DemoSteps(
              steps: [Strings.shotShowLine, Strings.shotShowTurn(widget.angle), Strings.shotShowLeft],
              current: _demoStep,
            ),
        ],
      ],
    );
  }
}

/// A drag that is taken at once, so the page under the pitch does not scroll.
class _Eager extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  String get debugDescription => 'turning the kick';
}

class _ShotPainter extends CustomPainter {
  const _ShotPainter({
    required this.turned,
    required this.aimed,
    required this.left,
    required this.fly,
    required this.color,
    required this.ball,
    required this.text,
  });

  final int turned;
  final bool aimed;

  /// What is written in the left angle: a question mark, until it is worked out.
  final String left;
  final double fly;
  final Color color;
  final String ball;
  final TextStyle text;

  static Offset spot(Size size) => Offset(size.width / 2, size.height - 34);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 10; i++) {
      canvas.drawRect(
        Rect.fromLTWH(size.width * i / 10, 0, size.width / 10 + 1, size.height),
        Paint()..color = i.isEven ? const Color(0xFF58B368) : const Color(0xFF4EA55E),
      );
    }
    final at = spot(size);
    final radians = turned * math.pi / 180;
    final way = Offset(math.cos(radians), -math.sin(radians));
    final arc = Rect.fromCircle(center: at, radius: 62);

    // The two angles, side by side, filling the half turn over the line.
    canvas.drawArc(arc, 0, -radians, true, Paint()..color = const Color(0xFFFFE082).withValues(alpha: 0.95));
    canvas.drawArc(arc, -radians, -(math.pi - radians), true, Paint()..color = Colors.white.withValues(alpha: 0.75));

    canvas.drawLine(
      Offset(10, at.dy),
      Offset(size.width - 10, at.dy),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    // The kick: an arrow to the edge of the pitch.
    final reach = [
      if (way.dx.abs() > 0.01) ((way.dx > 0 ? size.width - at.dx : at.dx) - 22) / way.dx.abs(),
      if (way.dy < -0.01) (at.dy - 18) / -way.dy,
    ].reduce(math.min);
    final end = at + way * reach;
    final arrow = Paint()
      ..color = aimed ? Color.lerp(color, Colors.black, 0.25)! : const Color(0xFF37474F)
      ..strokeWidth = aimed ? 6 : 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(at, end, arrow);
    for (final side in [-0.45, 0.45]) {
      final back = Offset(math.cos(radians + math.pi + side), -math.sin(radians + math.pi + side));
      canvas.drawLine(end, end + back * 17, arrow);
    }

    // The sizes, outside the arcs when an angle is narrow, so no number covers the arrow.
    void write(String words, double degrees, double wide) {
      final painter = TextPainter(
        text: TextSpan(text: words, style: text.copyWith(color: const Color(0xFF1B2A1E), fontWeight: FontWeight.w800, fontSize: 19)),
        textDirection: TextDirection.ltr,
      )..layout();
      final far = wide < 45 ? 94.0 : 40.0;
      final angle = degrees * math.pi / 180;
      final middle = at + Offset(math.cos(angle), -math.sin(angle)) * far;
      if (wide < 45) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: middle, width: painter.width + 12, height: painter.height + 2),
            const Radius.circular(8),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
      }
      painter.paint(canvas, middle - Offset(painter.width / 2, painter.height / 2));
    }

    write('$turned°', turned / 2, turned.toDouble());
    write(left, turned + (180 - turned) / 2, (180 - turned).toDouble());

    final ballAt = Offset.lerp(at, end, fly)!;
    final drawn = TextPainter(
      text: TextSpan(text: ball, style: text.copyWith(fontSize: 26)),
      textDirection: TextDirection.ltr,
    )..layout();
    drawn.paint(canvas, ballAt - Offset(drawn.width / 2, drawn.height / 2));
  }

  @override
  bool shouldRepaint(_ShotPainter old) =>
      old.turned != turned || old.aimed != aimed || old.fly != fly || old.left != left || old.color != color;
}
