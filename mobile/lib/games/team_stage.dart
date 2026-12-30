import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/scene.dart';

/// The learner's team, drawn in code in the colours of their world: a stand that fills with people as the
/// day goes on, floodlights, a pitch with a goal, and the bench where the next ones wait. Whoever asks
/// walks onto the pitch; when it is worked out, the ball flies into the goal and the stand jumps.
///
/// There is no score. The lamps on the board light up for each one who was helped, and none ever goes out.
/// With less motion asked for, everything is in place at once.
class TeamStage extends StatefulWidget {
  const TeamStage({
    super.key,
    required this.world,
    required this.ball,
    required this.turn,
    required this.total,
    required this.helped,
    required this.figure,
    required this.waiting,
    required this.served,
    this.fromBench = false,
  });

  final LessonWorld? world;
  final String ball;

  /// Which one of the day this is, from 0, and how many there are.
  final int turn;
  final int total;

  /// How many were helped so far. The stand fills with it.
  final int helped;

  /// Whoever is on the pitch. Null at the end of the day.
  final Figure? figure;

  /// Those still on the bench.
  final List<Figure> waiting;

  /// True once what was asked is worked out: the ball goes in.
  final bool served;

  /// True for someone of the team, who comes from the bench and not from the stand.
  final bool fromBench;

  static const height = 340.0;

  @override
  State<TeamStage> createState() => _TeamStageState();
}

class _TeamStageState extends State<TeamStage> with TickerProviderStateMixin {
  late final _walk = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  late final _kick = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  // The people in the stand sway, and the flags with them. Runs only where motion is welcome.
  late final _life = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  bool get _still => !Scene.animate || MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still) {
      _walk.value = 1;
      _kick.value = widget.served ? 1 : 0;
      _life.stop();
    } else {
      if (_walk.status == AnimationStatus.dismissed) {
        _walk.forward();
      }
      if (!_life.isAnimating) {
        _life.repeat();
      }
    }
  }

  @override
  void didUpdateWidget(TeamStage old) {
    super.didUpdateWidget(old);
    if (old.turn != widget.turn) {
      _kick.value = 0;
      _still ? _walk.value = 1 : _walk.forward(from: 0);
    }
    if (widget.served && !old.served) {
      _still ? _kick.value = 1 : _kick.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _walk.dispose();
    _kick.dispose();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final a = world == null ? const Color(0xFF3F7D7B) : Color(world.ingredientA.color);
    final b = world == null ? Colors.white : Color(world.ingredientB.color);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: TeamStage.height,
        // A picture: the same way round in every language, and not larger with larger text.
        child: ExcludeSemantics(
          child: MediaQuery.withNoTextScaling(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: LayoutBuilder(
                builder: (context, box) => AnimatedBuilder(
                  animation: Listenable.merge([_walk, _kick, _life]),
                  builder: (context, _) => _picture(box.maxWidth, a, b),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _picture(double w, Color a, Color b) {
    const h = TeamStage.height;
    final life = _life.isAnimating ? _life.value : 0.0;
    final kick = Curves.easeInOut.transform(_kick.value);
    final walk = Curves.easeOutCubic.transform(_walk.value);
    // The ball waits by whoever asks, and lands in the goal.
    final from = Offset(w * 0.36, h - 40);
    final to = Offset(w * 0.16, h - 88);
    final at = Offset.lerp(from, to, kick)! - Offset(0, math.sin(kick * math.pi) * 60);
    final start = widget.fromBench ? w * 1.1 : -w * 0.2;
    final personX = start + (w * 0.54 - start) * walk;
    final step = _walk.isAnimating ? math.sin(walk * math.pi * 6).abs() * 7 : 0.0;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _StadiumPainter(
              a: a,
              b: b,
              filled: (widget.helped + 1) / (widget.total + 1),
              life: life,
              cheering: _kick.value > 0.6,
              net: _kick.value > 0.75 ? 1 : 0,
            ),
          ),
        ),
        // The board, with a lamp for each one of the day.
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2A38),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: a, width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.ball, style: const TextStyle(fontSize: 18)),
                  for (var i = 0; i < widget.total; i++)
                    Container(
                      width: 13,
                      height: 13,
                      margin: const EdgeInsets.only(left: 7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < widget.helped ? const Color(0xFFFFD54F) : const Color(0xFF46586B),
                        boxShadow: i < widget.helped ? const [BoxShadow(color: Color(0xAAFFD54F), blurRadius: 8)] : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // Those who wait, on the bench.
        for (final (i, figure) in widget.waiting.take(3).indexed)
          Positioned(
            left: w * 0.72 + i * 34,
            top: h - 146,
            child: Cartoon(figure: figure, size: 44),
          ),
        if (widget.figure case final figure?)
          Positioned(
            left: personX - 62,
            top: h - 146 - step,
            child: Cartoon(figure: figure, mood: widget.served ? Mood.happy : Mood.asking, size: 124),
          ),
        Positioned(
          left: at.dx - 17,
          top: at.dy - 17,
          child: Transform.rotate(
            angle: -kick * math.pi * 3,
            child: Text(widget.ball, style: const TextStyle(fontSize: 28)),
          ),
        ),
      ],
    );
  }
}

class _StadiumPainter extends CustomPainter {
  const _StadiumPainter({
    required this.a,
    required this.b,
    required this.filled,
    required this.life,
    required this.cheering,
    required this.net,
  });

  final Color a;
  final Color b;

  /// How much of the stand is full, from 0 to 1.
  final double filled;
  final double life;
  final bool cheering;

  /// How far the net is pushed back by the ball.
  final double net;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final grass = h * 0.52;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(a, const Color(0xFF9FD8FF), 0.75)!, const Color(0xFFEAF6FF)],
        ).createShader(Offset.zero & size),
    );

    // The stand: steps of seats, and people who fill it as the day goes on.
    const rows = 5;
    const top = 62.0;
    final depth = (grass - top) / rows;
    const seat = 19.0;
    final count = (w / seat).ceil();
    const skins = [Color(0xFFF2C9A5), Color(0xFFD9A074), Color(0xFFA9714B), Color(0xFF7A4B2E)];
    for (var r = 0; r < rows; r++) {
      final y = top + r * depth;
      canvas.drawRect(Rect.fromLTWH(0, y, w, depth), Paint()..color = Color.lerp(a, const Color(0xFF33404F), 0.45 + r * 0.06)!);
      canvas.drawRect(Rect.fromLTWH(0, y, w, 2), Paint()..color = Colors.white.withValues(alpha: 0.25));
      for (var i = 0; i < count; i++) {
        // Which seats fill first is mixed, and always the same.
        final place = ((i * 37 + r * 61) % 97) / 97;
        final x = i * seat + (r.isOdd ? seat / 2 : 0) + 6;
        if (place > filled) {
          canvas.drawCircle(Offset(x, y + depth * 0.62), 3, Paint()..color = Colors.white.withValues(alpha: 0.18));
          continue;
        }
        final jump = math.sin((life + place) * 2 * math.pi).abs() * (cheering ? 7 : 1.5);
        final head = Offset(x, y + depth * 0.45 - jump);
        final shirt = (i + r).isEven ? a : Color.lerp(b, Colors.white, 0.35)!;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: head + const Offset(0, 9), width: 11, height: 10), const Radius.circular(4)),
          Paint()..color = shirt,
        );
        canvas.drawCircle(head, 4.6, Paint()..color = skins[(i * 5 + r) % skins.length]);
        if (cheering && (i + r) % 3 == 0) {
          final arm = Paint()
            ..color = shirt
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(head + const Offset(-5, 6), head + const Offset(-8, -4), arm);
          canvas.drawLine(head + const Offset(5, 6), head + const Offset(8, -4), arm);
        }
      }
    }

    // Floodlights at both sides.
    for (final x in [16.0, w - 16]) {
      canvas.drawRect(Rect.fromLTWH(x - 2.5, 26, 5, grass - 26), Paint()..color = const Color(0xFF5D6B78));
      canvas.drawCircle(Offset(x, 26), 24, Paint()..color = const Color(0x55FFF3B0));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 26), width: 26, height: 15), const Radius.circular(3)),
        Paint()..color = const Color(0xFFFFF3B0),
      );
    }

    // The fence, the grass in stripes, and its lines.
    canvas.drawRect(Rect.fromLTWH(0, grass - 8, w, 8), Paint()..color = Colors.white);
    for (var i = 0; i < 8; i++) {
      canvas.drawRect(
        Rect.fromLTWH(w * i / 8, grass, w / 8 + 1, h - grass),
        Paint()..color = i.isEven ? const Color(0xFF58B368) : const Color(0xFF4EA55E),
      );
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawLine(Offset(0, h - 24), Offset(w, h - 24), line);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.54, h - 24), width: 150, height: 34), line);

    // The bench.
    final wood = Paint()..color = const Color(0xFFB07B4A);
    canvas.drawRect(Rect.fromLTWH(w * 0.71, h - 103, w * 0.27, 7), wood);
    canvas.drawRect(Rect.fromLTWH(w * 0.73, h - 97, 5, 16), wood);
    canvas.drawRect(Rect.fromLTWH(w * 0.95, h - 97, 5, 16), wood);

    // The goal, with its net pushed back when the ball is in.
    final goal = Rect.fromLTRB(w * 0.05, h - 138, w * 0.27, h - 58);
    final thread = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var i = 0; i <= 7; i++) {
      final x = goal.left + goal.width * i / 7;
      canvas.drawLine(Offset(x, goal.top), Offset(x - 6 * net, goal.bottom), thread);
      final y = goal.top + goal.height * i / 7;
      canvas.drawLine(Offset(goal.left, y), Offset(goal.right, y + 5 * net), thread);
    }
    final post = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(goal.left, goal.bottom)
        ..lineTo(goal.left, goal.top)
        ..lineTo(goal.right, goal.top)
        ..lineTo(goal.right, goal.bottom),
      post,
    );
  }

  @override
  bool shouldRepaint(_StadiumPainter old) =>
      old.life != life || old.filled != filled || old.cheering != cheering || old.net != net || old.a != a || old.b != b;
}

/// The way to the team from the home page, beside the shop: a strip of pitch and the words over it.
class TeamDoorCard extends StatelessWidget {
  const TeamDoorCard({super.key, required this.world, required this.onOpen});

  final LessonWorld? world;
  final VoidCallback onOpen;

  /// The balls a world may show, as on the server.
  static const balls = ['⚽', '🏀', '🏐', '🎾', '🏈', '⚾', '🏉', '🏓'];

  /// Whether the learner's world is about a ball game, so the team comes before the shop.
  static bool sporty(LessonWorld? world) => world != null && balls.any((b) => '${world.emoji}${world.decor}'.contains(b));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = world == null ? const Color(0xFF3F7D7B) : Color(world!.ingredientA.color);
    const ink = Color(0xFF12381C);
    final ball = balls.firstWhere((b) => '${world?.emoji}${world?.decor}'.contains(b), orElse: () => '⚽');
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      color: const Color(0xFFDDF3E0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🏟️ ${Strings.teamTitle}',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: ink),
                    ),
                    const SizedBox(height: 4),
                    Text(Strings.teamCardBody, style: theme.textTheme.bodyMedium?.copyWith(color: ink)),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const ValueKey('team-open'),
                      onPressed: onOpen,
                      style: FilledButton.styleFrom(
                        backgroundColor: a,
                        foregroundColor:
                            ThemeData.estimateBrightnessForColor(a) == Brightness.dark ? Colors.white : Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                      icon: const Icon(Icons.stadium_outlined),
                      label: const Text(Strings.teamOpen),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(child: Bob(child: Text(ball, style: const TextStyle(fontSize: 52)))),
            ],
          ),
        ),
      ),
    );
  }
}
