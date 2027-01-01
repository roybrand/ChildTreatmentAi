import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../strings.dart';
import '../widgets/sfx.dart';
import 'landscape.dart';
import 'look.dart';
import 'mascot.dart';

/// Where each class sits on the tree, as parts of its width and height, from the lowest class up.
const _perches = [
  Offset(0.84, 0.72),
  Offset(0.57, 0.68),
  Offset(0.21, 0.73),
  Offset(0.14, 0.48),
  Offset(0.42, 0.47),
  Offset(0.84, 0.44),
  Offset(0.58, 0.23),
];

Offset _perch(int i, int count) {
  final along = count <= 1 ? 4.0 : i * (_perches.length - 1) / (count - 1);
  final low = along.floor().clamp(0, _perches.length - 2);
  return Offset.lerp(_perches[low], _perches[low + 1], along - low)!;
}

/// The classes as fruit on a big tree. The learner's own class is chosen to begin with, and the friend sits
/// on the class that is chosen. Choosing another sends the friend there, one jump for each class on the way.
/// Every class is open: nothing is locked, and nothing shows how far anyone has come.
class ClassTree extends StatefulWidget {
  const ClassTree({
    super.key,
    required this.look,
    required this.clock,
    required this.pointer,
    required this.classes,
    required this.chosen,
    required this.own,
    required this.onChoose,
  });

  final Look look;
  final ValueNotifier<double> clock;
  final ValueNotifier<Offset> pointer;

  /// The name of each class, from the lowest up.
  final List<String> classes;
  final int chosen;

  /// The learner's own class.
  final int own;
  final ValueChanged<int> onChoose;

  @override
  State<ClassTree> createState() => _ClassTreeState();
}

class _ClassTreeState extends State<ClassTree> with SingleTickerProviderStateMixin {
  late final _jump = AnimationController(vsync: this, value: 1)
    ..addListener(_landed)
    ..addStatusListener((status) {
      // At rest the friend is drawn as gladly sitting, not as landing.
      if (status.isCompleted && mounted) {
        setState(() {});
      }
    });

  // The classes the friend passes on its way, the first being where it set off.
  late List<int> _way = [widget.chosen];
  int _steps = 0;

  // What the friend says when it is touched. Null: nothing.
  int? _says;

  @override
  void didUpdateWidget(ClassTree old) {
    super.didUpdateWidget(old);
    if (old.chosen != widget.chosen || old.classes.length != widget.classes.length) {
      _says = null;
      final from = _way.last.clamp(0, widget.classes.length - 1);
      final to = widget.chosen;
      final step = to >= from ? 1 : -1;
      _way = [for (var i = from; i != to; i += step) i, to];
      _steps = 0;
      if (_way.length < 2 || MediaQuery.of(context).disableAnimations) {
        _way = [to];
        _jump.value = 1;
      } else {
        _jump.duration = Duration(milliseconds: math.min(1500, 260 + 230 * (_way.length - 1)));
        _jump.forward(from: 0);
      }
    }
  }

  void _landed() {
    final done = (_jump.value * (_way.length - 1)).floor();
    if (done > _steps) {
      _steps = done;
      Sfx.nail(_way[done.clamp(0, _way.length - 1)]);
    }
  }

  @override
  void dispose() {
    _jump.dispose();
    super.dispose();
  }

  void _touched() {
    Sfx.pop();
    setState(() => _says = ((_says ?? -1) + 1) % Strings.friendSays.length);
    if (!MediaQuery.of(context).disableAnimations) {
      _way = [widget.chosen, widget.chosen];
      _steps = 0;
      _jump
        ..duration = const Duration(milliseconds: 520)
        ..forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        final count = widget.classes.length;
        final fruit = math.min(size.width * 0.175, size.height * 0.15).clamp(52.0, 88.0);
        final friend = fruit * 1.12;
        Offset at(int i) => _perch(i, count).scale(size.width, size.height);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: TreePainter(widget.look, widget.clock, spots: [for (var i = 0; i < count; i++) at(i)], chosen: widget.chosen, fruit: fruit),
                ),
              ),
            ),
            for (var i = 0; i < count; i++)
              Positioned(
                left: at(i).dx - fruit * 0.65,
                top: at(i).dy - fruit * 0.65,
                width: fruit * 1.3,
                child: _Fruit(
                  key: ValueKey('class-$i'),
                  look: widget.look,
                  name: widget.classes[i],
                  size: fruit,
                  chosen: i == widget.chosen,
                  own: i == widget.own,
                  onTap: () {
                    Sfx.pick();
                    widget.onChoose(i);
                  },
                ),
              ),
            // The friend, above the fruit it sits on, or on its way.
            AnimatedBuilder(
              animation: _jump,
              builder: (context, _) {
                final legs = _way.length - 1;
                final along = _jump.value * legs;
                final leg = along.floor().clamp(0, math.max<int>(0, legs - 1));
                final part = legs == 0 ? 1.0 : (along - leg).clamp(0.0, 1.0);
                final from = at(math.min(_way[leg], count - 1)), to = at(math.min(_way[math.min<int>(leg + 1, legs)], count - 1));
                final high = math.sin(part * math.pi);
                final spot = Offset.lerp(from, to, Curves.easeInOut.transform(part))! - Offset(0, high * fruit * 0.75);
                final moving = _jump.isAnimating;
                return Positioned(
                  left: spot.dx - friend / 2,
                  top: spot.dy - fruit * 0.38 - friend * 1.25,
                  width: friend,
                  height: friend * 1.25,
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      key: const ValueKey('friend'),
                      onTap: _touched,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: MascotPainter(widget.look, widget.clock, pointer: widget.pointer, stretch: moving ? high * 1.2 - 0.25 : 0, glad: moving),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            if (_says != null)
              Positioned(
                left: (at(widget.chosen).dx - 95).clamp(0.0, math.max(0.0, size.width - 190)),
                top: math.max(0, at(widget.chosen).dy - fruit * 0.38 - friend * 1.25 - 46),
                width: 190,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))],
                      ),
                      child: Text(Strings.friendSays[_says!], textAlign: TextAlign.center, style: play(15, color: const Color(0xFF3B2A50))),
                    ),
                  ),
                ),
              ),
            // The name of the class that is open, on a sign at the foot of the tree.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(child: _Sign(widget.classes[widget.chosen], look: widget.look)),
            ),
          ],
        );
      });
}

/// One class on the tree.
class _Fruit extends StatefulWidget {
  const _Fruit({super.key, required this.look, required this.name, required this.size, required this.chosen, required this.own, required this.onTap});

  final Look look;
  final String name;
  final double size;
  final bool chosen, own;
  final VoidCallback onTap;

  @override
  State<_Fruit> createState() => _FruitState();
}

class _FruitState extends State<_Fruit> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final size = widget.size;
    // The letter of the class is enough on the fruit; the whole name is on the sign and read aloud.
    final letter = widget.name.split(' ').last;
    final color = widget.chosen ? const Color(0xFFFFB627) : widget.look.seed;
    return Semantics(
      button: true,
      selected: widget.chosen,
      label: widget.own ? '${widget.name}, ${Strings.treeOwnClass}' : widget.name,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: size * 1.3,
            child: Center(
              child: AnimatedScale(
                scale: widget.chosen ? 1.12 : (_over ? 1.1 : 1),
                duration: still ? Duration.zero : const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: size * 0.06),
                    gradient: RadialGradient(
                      center: const Alignment(-0.4, -0.55),
                      radius: 1.05,
                      colors: [Color.lerp(color, Colors.white, 0.45)!, color, Color.lerp(color, Colors.black, 0.25)!],
                      stops: const [0, 0.5, 1],
                    ),
                    boxShadow: [
                      if (widget.chosen) const BoxShadow(color: Color(0xCCFFE27A), blurRadius: 26, spreadRadius: 6),
                      const BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 5)),
                    ],
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: widget.onTap,
                      onHover: (over) => setState(() => _over = over),
                      onFocusChange: (on) => setState(() => _over = on),
                      child: Center(
                        child: Text(
                          letter,
                          textScaler: TextScaler.noScaling,
                          style: play(size * 0.5, color: widget.chosen ? const Color(0xFF4A2B00) : Colors.white, height: 1.1),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.own)
            Transform.translate(
              offset: Offset(0, -size * 0.14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))]),
                child: FittedBox(
                  child: Text(Strings.treeOwnClass, textScaler: TextScaler.noScaling, style: play(13, color: const Color(0xFF3B2A50))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign(this.name, {required this.look});

  final String name;
  final Look look;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFA8714A), Color(0xFF7E4F31)]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF5E3921), width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Text(name, style: play(24, color: Colors.white)),
      );
}

/// The tree itself: roots, trunk, a branch to every class, and a crown that moves in the wind.
class TreePainter extends CustomPainter {
  TreePainter(this.look, this.clock, {required this.spots, required this.chosen, required this.fruit}) : super(repaint: clock);

  final Look look;
  final ValueNotifier<double> clock;
  final List<Offset> spots;
  final int chosen;
  final double fruit;

  @override
  bool shouldRepaint(TreePainter old) => old.look != look || old.chosen != chosen || old.fruit != fruit || old.spots.length != spots.length || old.spots.first != spots.first;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final w = size.width, h = size.height;
    Paint fill(Color c) => Paint()..color = c;

    // The mound it stands on.
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 0.975), width: w * 0.86, height: h * 0.13), fill(Color.lerp(look.hills[2], Colors.black, 0.14)!));
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 0.96), width: w * 0.84, height: h * 0.12), fill(Color.lerp(look.hills[2], Colors.white, 0.16)!));

    // The crown is made of soft balls of leaves: dark ones behind, light ones in front.
    final centre = Offset(w * 0.5, h * 0.45);
    final balls = <(Offset, double)>[
      for (var i = 0; i < 15; i++)
        (
          centre + Offset(math.cos(i * 2 * math.pi / 15) * w * 0.37, math.sin(i * 2 * math.pi / 15) * h * 0.305),
          math.min(w, h) * (0.135 + 0.035 * scatter(i, 60)),
        ),
      for (var i = 0; i < 9; i++)
        (centre + Offset((scatter(i, 61) - 0.5) * w * 0.5, (scatter(i, 62) - 0.5) * h * 0.4), math.min(w, h) * 0.17),
    ];
    Offset wind(int i) => Offset(math.sin(t * 0.8 + i * 0.9) * 3.2, math.cos(t * 0.6 + i * 1.3) * 2.2);
    for (final (i, (at, r)) in balls.indexed) {
      canvas.drawCircle(at + wind(i) + Offset(0, r * 0.22), r * 1.06, fill(Color.lerp(look.leaves[0], Colors.black, 0.1)!));
    }
    canvas.drawOval(Rect.fromCenter(center: centre, width: w * 0.74, height: h * 0.62), fill(look.leaves[0]));
    for (final (i, (at, r)) in balls.indexed) {
      final ball = Rect.fromCircle(center: at + wind(i), radius: r);
      canvas.drawCircle(
        ball.center,
        r,
        Paint()
          ..shader = RadialGradient(center: const Alignment(-0.35, -0.6), radius: 1.1, colors: [look.leaves[2], look.leaves[1], look.leaves[0].withValues(alpha: 0.85)], stops: const [0, 0.5, 1]).createShader(ball),
      );
    }

    // The trunk, and a branch to every class.
    final dark = Color.lerp(look.trunk, Colors.black, 0.24)!;
    final top = Offset(w * 0.5, h * 0.56);
    final trunk = Path()
      ..moveTo(w * 0.36, h * 0.965)
      ..quadraticBezierTo(w * 0.455, h * 0.9, w * 0.452, h * 0.62)
      ..lineTo(w * 0.548, h * 0.62)
      ..quadraticBezierTo(w * 0.545, h * 0.9, w * 0.64, h * 0.965)
      ..quadraticBezierTo(w * 0.56, h * 0.945, w * 0.5, h * 0.975)
      ..quadraticBezierTo(w * 0.44, h * 0.945, w * 0.36, h * 0.965)
      ..close();
    for (final spot in spots) {
      final root = Offset(top.dx, math.max(top.dy, spot.dy) + h * 0.075);
      final branch = Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo((root.dx + spot.dx) / 2, root.dy - (root.dy - spot.dy) * 0.25, spot.dx, spot.dy);
      for (final (wide, color) in [(0.042, dark), (0.026, look.trunk)]) {
        canvas.drawPath(branch, Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * wide
          ..color = color);
      }
    }
    canvas.drawPath(trunk, Paint()..shader = LinearGradient(colors: [Color.lerp(look.trunk, Colors.white, 0.2)!, look.trunk, dark]).createShader(Rect.fromLTRB(w * 0.44, 0, w * 0.56, h)));
    final bark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = dark.withValues(alpha: 0.5);
    for (var i = 0; i < 4; i++) {
      final y = h * (0.7 + i * 0.05);
      canvas.drawLine(Offset(w * (0.475 + 0.02 * (i % 2)), y), Offset(w * (0.495 + 0.02 * (i % 2)), y + h * 0.018), bark);
    }

    // Tufts of leaves around each fruit, so it grows out of the tree.
    for (final (i, spot) in spots.indexed) {
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * math.pi / 5 + i;
        final at = spot + Offset.fromDirection(a, fruit * 0.5) + wind(i + k) * 0.6;
        canvas.drawCircle(at, fruit * 0.25, fill(k.isEven ? look.leaves[1] : look.leaves[2]));
      }
    }

    // What the tree carries between the classes, twinkling.
    for (var i = 0; i < 26; i++) {
      final a = scatter(i, 70) * 2 * math.pi, far = math.sqrt(scatter(i, 71));
      final at = centre + Offset(math.cos(a) * w * 0.43 * far, math.sin(a) * h * 0.36 * far) + wind(i);
      final r = fruit * (0.055 + 0.05 * scatter(i, 72));
      final shine = 0.75 + 0.25 * math.sin(t * 1.8 + i * 2.3);
      switch (look.kind) {
        case LookKind.world:
          for (var k = 0; k < 5; k++) {
            canvas.drawCircle(at + Offset.fromDirection(k * 2 * math.pi / 5, r * 0.9), r * 0.72, fill(Colors.white.withValues(alpha: 0.92)));
          }
          canvas.drawCircle(at, r * 0.55, fill(const Color(0xFFFFC23D)));
        case LookKind.meadow:
          canvas.drawCircle(at, r * 1.25, fill(const Color(0xFFFF6A5C)));
          canvas.drawCircle(at - Offset(r * 0.4, r * 0.4), r * 0.32, fill(Colors.white70));
        case LookKind.sea:
          canvas.drawCircle(at, r * 1.1, fill(const Color(0xFFFFF3E6).withValues(alpha: shine)));
          canvas.drawCircle(at - Offset(r * 0.3, r * 0.3), r * 0.35, fill(Colors.white));
        case LookKind.space:
          star(canvas, at, r * 1.7 * shine, fill(const Color(0xFFFFF3B0)), i.toDouble());
        case LookKind.candy:
          canvas.drawCircle(at, r * 1.1, fill(const [Color(0xFFFF5F8F), Color(0xFF5FB8FF), Color(0xFFFFD04A), Color(0xFF7FDB9B)][i % 4]));
          canvas.drawCircle(at - Offset(r * 0.35, r * 0.35), r * 0.3, fill(Colors.white70));
        case LookKind.snow:
          final light = const [Color(0xFFFF7A6B), Color(0xFFFFD45E), Color(0xFF6FE3A1), Color(0xFF8FB8FF)][i % 4];
          canvas.drawCircle(at, r * 2.4, fill(light.withValues(alpha: 0.28 * shine)));
          canvas.drawCircle(at, r, fill(light));
      }
    }
  }
}
