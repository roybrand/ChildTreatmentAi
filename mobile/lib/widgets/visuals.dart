import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../games/help_pictures.dart';
import '../strings.dart';
import 'scene.dart';

/// The picture of a solution. What it shows comes from the server as numbers, worked out by code
/// together with the answer; this only draws them, in the colours and shapes of the learner's world.
class SolutionPicture extends StatelessWidget {
  const SolutionPicture({super.key, required this.visual, required this.world, this.from = 0, this.to, this.told = true});

  final SolutionVisual visual;
  final LessonWorld? world;

  /// The places a moving picture goes between: one step of it, or all of it.
  final int from;
  final int? to;

  /// Whether the words under a moving picture are shown. They hold the answer, so they wait for the end of the explanation.
  final bool told;

  SolutionPicture part({int from = 0, int? to, required bool told}) =>
      SolutionPicture(visual: visual, world: world, from: from, to: to, told: told);

  @override
  Widget build(BuildContext context) =>
      // A picture keeps its size with larger text, so its parts still line up with their labels.
      MediaQuery.withClampedTextScaling(maxScaleFactor: 1.1, child: _picture());

  Widget _picture() {
    final n = visual.numbers;
    if (visual.caption case final caption?) {
      return _Moving(kind: visual.kind, numbers: n, labels: visual.labels, from: from, goal: to ?? visual.at, frames: visual.frames, caption: told ? caption : null);
    }
    return switch (visual.kind) {
      'shelves' when n.length == 3 => _Shelves(
          first: n[0],
          second: n[1],
          perGroup: n[2],
          // The two sides are named by the question: two products, or two kinds of one.
          firstName: visual.labels.length == 2 ? visual.labels[0] : Strings.shelfFirst,
          secondName: visual.labels.length == 2 ? visual.labels[1] : Strings.shelfSecond,
          world: world,
        ),
      'percent' when n.length == 3 => _Percent(percent: n[0], whole: n[1], part: n[2], world: world),
      'square' when n.length == 1 => _Area(square: true, a: n[0], b: n[0], world: world),
      'rectangle' when n.length == 2 => _Area(square: false, a: n[0], b: n[1], world: world),
      'rows' when n.length == 2 => _Rows(rows: n[0], each: n[1], world: world),
      'share' when n.length == 2 && n[1] > 0 => _Share(total: n[0], groups: n[1], world: world),
      'groups' when n.length == 3 && n[1] > 0 => _Groups(total: n[0], groups: n[1], lit: n[2], world: world),
      'fraction-split' when n.length == 3 => _FractionSplit(top: n[0], bottom: n[1], by: n[2], world: world),
      'fraction-compare' when n.length == 4 => _FractionCompare(numbers: n, world: world),
      'fraction-add' when n.length == 4 => _FractionAdd(first: n[0], second: n[1], parts: n[2], add: n[3] == 1, world: world),
      'thermometer' when n.length == 2 => _Thermometer(start: n[0], change: n[1], world: world),
      'grid' when n.length == 2 => _Grid(across: n[0], down: n[1], world: world),
      'triangle' when n.length == 2 => _Triangle(base: n[0], height: n[1], world: world),
      'graph' when n.length > 3 => _Moving.graph(n, told),
      'roots' when n.length > 4 => _Moving(kind: 'graph', numbers: [0, ...n.skip(2)], goal: n[1], caption: told ? Strings.rootsCaption(n[0], n[1]) : null),
      'factors' when n.length == 3 => _Moving(kind: 'factors', numbers: n, goal: n[2], caption: told ? Strings.factorsCaption(n[0], n[1], n[2]) : null),
      'pairs' when n.length == 2 => _Moving(kind: 'pairs', numbers: n, goal: 2, caption: told ? Strings.pairsCaption(n[0], n[1]) : null),
      // From a rectangle, whose angles are all 90 degrees, to this one.
      'parallelogram' when n.length == 1 => _Moving(kind: 'parallelogram', numbers: [90, n[0]], goal: 1, caption: told ? Strings.besideCaption(n[0]) : null),
      'midsegment' when n.length == 1 => _Moving(kind: 'midsegment', numbers: n, goal: 2, caption: told ? Strings.midsegmentCaption(n[0]) : null),
      'diagonals' when n.length == 1 => _Moving(kind: 'diagonals', numbers: n, goal: 2, caption: told ? Strings.diagonalsCaption(n[0]) : null),
      // A picture this version of the app does not know how to draw is left out.
      _ => const SizedBox.shrink(),
    };
  }
}

/// What has to be seen to answer a question. It stands still, and a screen reader says it in words.
class QuestionPicture extends StatelessWidget {
  const QuestionPicture(this.picture, {super.key, this.height = 220, this.plate = false, this.answer, this.at, this.width});

  final SolutionVisual picture;
  final double height;

  /// Without it, the width goes by the height.
  final double? width;

  /// On a light plate, over a dark game.
  final bool plate;

  /// Once it was solved: what takes the place of the question mark, in a drawing that has one.
  final String? answer;

  /// The place in a picture that moves, when whoever shows it also moves it.
  final double? at;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = HelpColors.of(theme);
    final move = HelpTry(
        kind: picture.kind, numbers: picture.numbers, labels: picture.labels, task: '', found: '', start: 0, goal: 0, frames: List.filled(picture.frames, const HelpFrame(say: '')));
    final drawing = SizedBox(
      width: width ?? math.min(320, height * 1.45),
      height: height,
      child: CustomPaint(painter: HelpPainter(move, at ?? picture.at.toDouble(), plate ? HelpColors(main: colors.main, second: colors.second, ink: const Color(0xFF2A2140), soft: const Color(0xFFB9B3CC)) : colors, DefaultTextStyle.of(context).style, answer: answer)),
    );
    return Semantics(
      image: true,
      label: answer == null ? picture.caption : '${picture.caption} ${Strings.pictureAnswer(answer!)}',
      excludeSemantics: true,
      child: plate
          ? Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFFDFBFF), borderRadius: BorderRadius.circular(18)),
              child: drawing,
            )
          : drawing,
    );
  }
}

Color _a(LessonWorld? world) => world == null ? const Color(0xFFE85D9A) : Color(world.ingredientA.color);
Color _b(LessonWorld? world) => world == null ? const Color(0xFF6C4AB6) : Color(world.ingredientB.color);

/// Runs once from 0 to 1 when the picture appears, so its pieces can arrive one after another.
class _Arrive extends StatefulWidget {
  const _Arrive({required this.builder});

  final Widget Function(BuildContext context, double t) builder;

  @override
  State<_Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<_Arrive> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    if (Scene.animate) {
      _run.forward();
    } else {
      _run.value = 1;
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _run, builder: (context, _) => widget.builder(context, _run.value));
}

/// How far piece [index] of [count] has arrived at time [t]: each starts a little after the one before.
double _arrived(double t, int index, int count) {
  final start = count <= 1 ? 0.0 : index / count * 0.75;
  return Curves.easeOutBack.transform(((t - start) / 0.25).clamp(0.0, 1.0));
}

/// A picture of the help, moving once by itself from its first frame to [goal], where it stays.
class _Moving extends StatelessWidget {
  const _Moving({required this.kind, required this.numbers, required this.goal, required this.caption, this.labels = const [], this.frames, this.from = 0});

  /// A parabola, and a point that slides down it and stops at the lowest place.
  factory _Moving.graph(List<int> n, bool told) {
    final ys = n.skip(1).toList();
    final lowest = ys.reduce(math.min), goal = ys.indexOf(lowest);
    return _Moving(kind: 'graph', numbers: n, goal: goal, caption: told ? Strings.graphCaption(n[0] + goal, lowest) : null);
  }

  final String kind;
  final List<int> numbers;
  final int goal;
  final List<String> labels;
  final int? frames;
  final int from;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final move = HelpTry(kind: kind, numbers: numbers, labels: labels, task: '', found: '', start: 0, goal: goal, frames: List.filled(frames ?? goal + 1, const HelpFrame(say: '')));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            width: 320,
            // Two rows of small balls need less room than a shape.
            height: kind == 'factors' ? 130 : 230,
            child: _Arrive(
              builder: (context, t) =>
                  CustomPaint(painter: HelpPainter(move, from + (goal - from) * Curves.easeInOut.transform(t), HelpColors.of(theme), DefaultTextStyle.of(context).style)),
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 8),
          Text(caption!, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        ],
      ],
    );
  }
}

/// Two shelves, filled in rounds: each round puts a few things on the first shelf and a few on the
/// second, as the ratio says. The rounds arrive one after another, on both shelves together, so the
/// learner sees the dealing out. [perGroup] is the number of rounds.
class _Shelves extends StatelessWidget {
  const _Shelves({
    required this.first,
    required this.second,
    required this.perGroup,
    required this.firstName,
    required this.secondName,
    required this.world,
  });

  final String firstName;
  final String secondName;
  final int first;
  final int second;
  final int perGroup;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final capped = world == null || world!.container == 'bottle' || world!.container == 'flask';
    final rounds = perGroup;

    Widget shelf(String name, int perRound, Color color) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              Strings.shelfLabel(name, perRound, rounds, perRound * rounds),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            _Arrive(
              builder: (context, t) => Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  for (var round = 0; round < rounds; round++)
                    Transform.scale(
                      // Round by round, and the same round lands on both shelves at the same moment.
                      scale: _arrived(t, round, rounds),
                      alignment: Alignment.bottomCenter,
                      child: _Group(count: perRound, label: '${round + 1}', color: color, capped: capped),
                    ),
                ],
              ),
            ),
            // The plank the things stand on.
            Container(
              height: 12,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFC9955B), Color(0xFF8A5A2B)],
                ),
                borderRadius: BorderRadius.circular(4),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4))],
              ),
            ),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        shelf(firstName, first, _a(world)),
        const SizedBox(height: 22),
        shelf(secondName, second, _b(world)),
        const SizedBox(height: 12),
        Text(
          Strings.shelvesCaption(first, firstName, second, secondName),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// What one round puts on a shelf: a small tray of things, with the number of the round above it.
class _Group extends StatelessWidget {
  const _Group({required this.count, required this.label, required this.color, required this.capped});

  final int count;
  final String label;
  final Color color;
  final bool capped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Up to six in a row, so a group of twelve is two rows and stays compact.
    final perRow = count <= 6 ? count : (count / 2).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.fromLTRB(5, 5, 5, 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var row = 0; row * perRow < count; row++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = row * perRow; i < count && i < (row + 1) * perRow; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.5),
                          child: _Item(color: color, capped: capped),
                        ),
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

/// One thing on the shelf: a small bottle with a cap, or a jar where the world's things are not bottles.
class _Item extends StatelessWidget {
  const _Item({required this.color, required this.capped});

  final Color color;
  final bool capped;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (capped)
          Container(
            width: 6,
            height: 9,
            decoration: BoxDecoration(
              color: const Color(0xFF2B2230),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
            ),
          ),
        Container(
          width: 13,
          height: capped ? 17 : 20,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color.lerp(color, Colors.white, 0.35)!, color, Color.lerp(color, Colors.black, 0.18)!],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}

/// A hundred squares, with the percent of them filled, and under it what that is of the whole.
class _Percent extends StatelessWidget {
  const _Percent({required this.percent, required this.whole, required this.part, required this.world});

  final int percent;
  final int whole;
  final int part;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        _Arrive(
          builder: (context, t) => Wrap(
            spacing: 3,
            runSpacing: 3,
            alignment: WrapAlignment.center,
            children: [
              for (var row = 0; row < 5; row++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = row * 20; i < (row + 1) * 20; i++)
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          // The squares fill in order, up to the percent.
                          color: i < percent * t ? _a(world) : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          Strings.percentCaption(percent, whole, part),
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// An expression as an area, cut into pieces that arrive one after another.
///
/// square: (x + a)² is a square with side x + a, cut into x², two rectangles of x by a, and a².
/// rectangle: a·(x + b) is a rectangle a high and x + b long, cut into a by x and a by b.
/// The length x is drawn long and a number short, so the picture reads as "a long side and a bit more".
class _Area extends StatelessWidget {
  const _Area({required this.square, required this.a, required this.b, required this.world});

  final bool square;
  final int a;
  final int b;
  final LessonWorld? world;

  static const _x = 128.0;
  static double _side(int n) => (18 + n * 5).clamp(24, 72).toDouble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colourA = _a(world);
    final colourB = _b(world);
    final colourC = scheme.tertiary;

    // The pieces, in the order they arrive: width, height, label, colour, and whether it holds an x.
    final across = square ? [(_x, 'x'), (_side(a), '$a')] : [(_x, 'x'), (_side(b), '$b')];
    final down = square ? [(_x, 'x'), (_side(a), '$a')] : [(_side(a), '$a')];
    final pieces = square
        ? [
            ['x²', colourA, false],
            ['${a}x', colourB, true],
            ['${a}x', colourB, true],
            ['${a * a}', colourC, false],
          ]
        : [
            ['${a}x', colourA, false],
            ['${a * b}', colourC, true],
          ];

    Widget piece(int index, double width, double height, double t) {
      final shown = _arrived(t, index, pieces.length);
      final p = pieces[index];
      // Once all have arrived, the pieces that make the answer glow.
      final glow = t > 0.92 && (p[2] as bool);
      return SizedBox(
        width: width,
        height: height,
        child: Transform.scale(
          scale: shown,
          child: Container(
            margin: const EdgeInsets.all(1.5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (p[1] as Color).withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: glow ? Colors.white : Colors.black26, width: glow ? 3 : 1),
              boxShadow: [if (glow) BoxShadow(color: (p[1] as Color).withValues(alpha: 0.8), blurRadius: 16)],
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: FittedBox(
                child: Text(
                  p[0] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget sideLabel(String text, double length, {bool vertical = false}) => SizedBox(
          width: vertical ? 22 : length,
          height: vertical ? length : 22,
          child: Center(child: Text(text, style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary))),
        );

    return _Arrive(
      builder: (context, t) {
        var index = 0;
        final rows = <Widget>[
          for (final (height, _) in down)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (final (width, _) in across) piece(index++, width, height, t)],
            ),
        ];
        final width = across.fold(0.0, (sum, s) => sum + s.$1);
        final height = down.fold(0.0, (sum, s) => sum + s.$1);

        return Column(
          children: [
            // Mathematics reads left to right, so the picture does too.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 22),
                      for (final (length, text) in down) sideLabel(text, length, vertical: true),
                    ],
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(children: [for (final (length, text) in across) sideLabel(text, length)]),
                      // The outline of the whole shape first, then the pieces fill it.
                      Container(
                        width: width + 4,
                        height: height + 4,
                        decoration: BoxDecoration(
                          border: Border.all(color: scheme.outline, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: rows),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Opacity(
              opacity: ((t - 0.85) / 0.15).clamp(0.0, 1.0),
              child: Text(
                square ? Strings.squareCaption(a) : Strings.rectangleCaption(a, b),
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---- Pictures for the foundations: times tables, sharing, fractions, signed numbers, and areas ----

/// The caption under a picture: it fades in once the picture has settled.
Widget _caption(BuildContext context, String text, double t, {double from = 0.8}) => Opacity(
      opacity: ((t - from) / (1 - from)).clamp(0.0, 1.0),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
      ),
    );

/// One round thing of a picture, in a colour, popping in as [shown] goes from 0 to 1.
Widget _dot(Color color, double size, double shown, {bool lit = false}) => Transform.scale(
      scale: shown,
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: lit ? Colors.white : Colors.black26, width: lit ? 2 : 1),
          boxShadow: [if (lit) BoxShadow(color: color.withValues(alpha: 0.8), blurRadius: 8)],
        ),
      ),
    );

/// A times table as rows: the rows arrive one by one, each with the running total beside it, and the
/// last row lit, since the steps add "one more group" to a product already known.
class _Rows extends StatelessWidget {
  const _Rows({required this.rows, required this.each, required this.world});

  final int rows;
  final int each;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Arrive(
      builder: (context, t) => Column(
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                for (var r = 0; r < rows; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < each; i++)
                        _dot(r == rows - 1 ? _b(world) : _a(world), 16, _arrived(t * 0.85, r, rows)),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 44,
                        child: Opacity(
                          opacity: _arrived(t * 0.85, r, rows).clamp(0.0, 1.0),
                          child: Text('= ${each * (r + 1)}', style: theme.textTheme.labelLarge),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          _caption(context, Strings.rowsCaption(rows, each), t),
        ],
      ),
    );
  }
}

/// Division as dealing out: a heap at the top, and round after round one thing goes to each group,
/// until the heap is empty and every group holds the same.
class _Share extends StatelessWidget {
  const _Share({required this.total, required this.groups, required this.world});

  final int total;
  final int groups;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final each = total ~/ groups;
    return _Arrive(
      builder: (context, t) {
        final dealt = (total * Curves.easeInOut.transform((t / 0.85).clamp(0.0, 1.0))).floor();
        return Column(
          children: [
            // The heap, getting smaller.
            Wrap(
              alignment: WrapAlignment.center,
              children: [for (var i = 0; i < total - dealt; i++) _dot(_b(world), 12, 1)],
            ),
            const SizedBox(height: 10),
            Icon(Icons.south, color: scheme.outline),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var g = 0; g < groups; g++)
                  Container(
                    width: 34,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      border: Border.all(color: _a(world), width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Thing i of the deal goes to group i mod groups.
                        for (var k = 0; k < each; k++)
                          SizedBox(height: 15, child: k * groups + g < dealt ? _dot(_b(world), 12, 1) : null),
                      ],
                    ),
                  ),
              ],
            ),
            _caption(context, Strings.shareCaption(total, groups), t),
          ],
        );
      },
    );
  }
}

/// A fraction of an amount: everything in equal groups, then the groups asked about light up.
class _Groups extends StatelessWidget {
  const _Groups({required this.total, required this.groups, required this.lit, required this.world});

  final int total;
  final int groups;
  final int lit;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final each = total ~/ groups;
    return _Arrive(
      builder: (context, t) {
        final lighting = ((t - 0.55) / 0.3).clamp(0.0, 1.0);
        return Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var g = 0; g < groups; g++)
                  Transform.scale(
                    scale: _arrived(t * 0.55, g, groups),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 50,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: g < lit && lighting > 0 ? _a(world).withValues(alpha: 0.25 * lighting) : null,
                        border: Border.all(color: g < lit && lighting > 0 ? _a(world) : Colors.black26, width: 2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        children: [for (var i = 0; i < each; i++) _dot(g < lit ? _a(world) : _b(world), 10, 1, lit: g < lit && lighting >= 1)],
                      ),
                    ),
                  ),
              ],
            ),
            _caption(context, Strings.groupsCaption(lit, groups, each), t),
          ],
        );
      },
    );
  }
}

/// A bar cut into [parts] equal cells, the first [filled] coloured. Cells fill one by one as [t] runs.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.parts,
    required this.filled,
    required this.color,
    required this.t,
    this.extra = 0,
    this.extraColor,
    this.extraT = 1,
    this.taken = 0,
    this.takenT = 0,
    this.glow = false,
    this.width = 280,
  });

  final int parts;
  final int filled;
  final Color color;
  final double t;

  /// Cells after the filled ones, in another colour, arriving as [extraT] runs.
  final int extra;
  final Color? extraColor;
  final double extraT;

  /// The last [taken] of the filled cells fade back to empty as [takenT] runs.
  final int taken;
  final double takenT;
  final bool glow;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cell = width / parts;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: scheme.outline, width: 2),
          boxShadow: [if (glow) BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 14)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < parts; i++)
              () {
                double fill;
                Color c = color;
                if (i < filled) {
                  fill = _arrived(t, i, filled);
                  if (i >= filled - taken) {
                    fill *= 1 - takenT;
                  }
                } else if (i < filled + extra) {
                  fill = _arrived(extraT, i - filled, extra);
                  c = extraColor ?? color;
                } else {
                  fill = 0;
                }
                return Container(
                  width: cell,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color.lerp(scheme.surface, c, fill.clamp(0.0, 1.0)),
                    border: Border(right: i < parts - 1 ? BorderSide(color: scheme.outlineVariant) : BorderSide.none),
                  ),
                );
              }(),
          ],
        ),
      ),
    );
  }
}

/// Equal fractions: a bar, then the same bar with every part cut into smaller ones. The coloured share is
/// the same length in both, which is what "equal" means.
class _FractionSplit extends StatelessWidget {
  const _FractionSplit({required this.top, required this.bottom, required this.by, required this.world});

  final int top;
  final int bottom;
  final int by;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(builder: (context, box) {
      final room = _room(box, 280, 8);
      return _Arrive(
      builder: (context, t) => Column(
        children: [
          Text('$top/$bottom', textDirection: TextDirection.ltr, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          _Bar(parts: bottom, filled: top, color: _a(world), t: (t / 0.4).clamp(0.0, 1.0), width: room),
          const SizedBox(height: 12),
          Opacity(
            opacity: ((t - 0.4) / 0.15).clamp(0.0, 1.0),
            child: Column(
              children: [
                Text('${top * by}/${bottom * by}', textDirection: TextDirection.ltr, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                _Bar(parts: bottom * by, filled: top * by, color: _a(world), t: ((t - 0.45) / 0.4).clamp(0.0, 1.0), width: room),
              ],
            ),
          ),
          _caption(context, Strings.splitCaption(top, bottom, by), t),
        ],
      ),
    );
    });
  }
}

/// Two fractions as two bars of the same length, one above the other. The bigger coloured share glows.
class _FractionCompare extends StatelessWidget {
  const _FractionCompare({required this.numbers, required this.world});

  final List<int> numbers;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (a, b, c, d) = (numbers[0], numbers[1], numbers[2], numbers[3]);
    final firstBigger = a * d > c * b;
    return LayoutBuilder(builder: (context, box) {
      final room = _room(box, 240, 56);
      return _Arrive(
      builder: (context, t) {
        final glow = t > 0.8;
        Widget line(int n, int p, Color color, double tt, bool big) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 48, child: Text('$n/$p', style: theme.textTheme.titleLarge)),
                    _Bar(parts: p, filled: n, color: color, t: tt, glow: glow && big, width: room),
                  ],
                ),
              ),
            );
        return Column(
          children: [
            line(a, b, _a(world), (t / 0.4).clamp(0.0, 1.0), firstBigger),
            line(c, d, _b(world), ((t - 0.35) / 0.4).clamp(0.0, 1.0), !firstBigger),
            _caption(context, Strings.compareCaption(firstBigger ? '$a/$b' : '$c/$d'), t),
          ],
        );
      },
    );
    });
  }
}

/// Adding or taking away fractions with the same parts, on one bar: the first is coloured, then the second
/// is added after it in another colour, or taken off its end.
class _FractionAdd extends StatelessWidget {
  const _FractionAdd({
    required this.first,
    required this.second,
    required this.parts,
    required this.add,
    required this.world,
  });

  final int first;
  final int second;
  final int parts;
  final bool add;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A sum above one whole needs a second bar.
    final bars = add && first + second > parts ? 2 : 1;
    return LayoutBuilder(builder: (context, box) {
      final room = _room(box, 280, 8);
      return _Arrive(
      builder: (context, t) {
        final firstT = (t / 0.35).clamp(0.0, 1.0);
        final secondT = ((t - 0.4) / 0.4).clamp(0.0, 1.0);
        final total = add ? first + second : first - second;
        return Column(
          children: [
            Text(
              add ? '$first/$parts + $second/$parts' : '$first/$parts − $second/$parts',
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            for (var bar = 0; bar < bars; bar++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: bar == 0
                    ? _Bar(
                        parts: parts,
                        filled: first,
                        color: _a(world),
                        t: firstT,
                        extra: add ? (second < parts - first ? second : parts - first) : 0,
                        extraColor: _b(world),
                        extraT: secondT,
                        taken: add ? 0 : second,
                        takenT: secondT,
                        width: room,
                      )
                    : _Bar(
                        parts: parts,
                        filled: 0,
                        color: _b(world),
                        t: 1,
                        extra: first + second - parts,
                        extraColor: _b(world),
                        extraT: secondT,
                        width: room,
                      ),
              ),
            _caption(context, Strings.addCaption(total, parts, add), t),
          ],
        );
      },
    );
    });
  }
}

/// Signed numbers on a thermometer: a column of degrees with zero marked, and the level rising from the
/// start, one degree at a time, to where it ends.
class _Thermometer extends StatelessWidget {
  const _Thermometer({required this.start, required this.change, required this.world});

  final int start;
  final int change;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final end = start + change;
    final low = (start < end ? start : end) - 1;
    final high = (start > end ? start : end) + 1;
    final steps = high - low;
    const height = 300.0;
    final tick = height / steps;
    // Labels every degree when there is room, else every few.
    final every = steps <= 16 ? 1 : (steps <= 32 ? 2 : 5);

    return _Arrive(
      builder: (context, t) {
        final rise = Curves.easeInOut.transform(((t - 0.15) / 0.7).clamp(0.0, 1.0));
        final level = start + change * rise;
        final shownStep = (change * rise).floor();
        double y(num v) => height - (v - low) * tick;
        return Column(
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                height: height + 16,
                width: 200,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // The tube.
                    Positioned(
                      left: 86,
                      top: 0,
                      width: 28,
                      height: height + 8,
                      child: Container(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: scheme.outline),
                        ),
                      ),
                    ),
                    // The level, from the bottom up to where it is now. Below zero it is blue, above it red.
                    Positioned(
                      left: 92,
                      width: 16,
                      top: y(level),
                      bottom: 16 - 8,
                      child: Container(
                        decoration: BoxDecoration(
                          color: level < 0 ? const Color(0xFF4A90D9) : const Color(0xFFE5534B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    for (var v = low; v <= high; v++)
                      if (v % every == 0 || v == 0 || v == start || v == end)
                        Positioned(
                          left: 120,
                          top: y(v) - 9,
                          child: Text(
                            '$v',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: v == 0 || v == start || v == end ? FontWeight.bold : FontWeight.normal,
                              color: v == 0 ? scheme.primary : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    for (var v = low; v <= high; v++)
                      Positioned(
                        left: v == 0 ? 72 : 78,
                        top: y(v),
                        width: v == 0 ? 56 : 8,
                        height: v == 0 ? 2 : 1,
                        child: Container(color: v == 0 ? scheme.primary : scheme.outline),
                      ),
                    // Where it started, and how far it has gone.
                    Positioned(
                      left: 0,
                      top: y(start) - 10,
                      child: Text('$start →', style: theme.textTheme.labelLarge),
                    ),
                    if (rise > 0)
                      Positioned(
                        left: 0,
                        top: y(level) - 10,
                        child: Text(
                          '+${shownStep.clamp(0, change)}',
                          style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _caption(context, Strings.thermometerCaption(start, change), t),
          ],
        );
      },
    );
  }
}

/// Area as unit squares: a rectangle filled row by row, so "length times width" is counted, not recited.
class _Grid extends StatelessWidget {
  const _Grid({required this.across, required this.down, required this.world});

  final int across;
  final int down;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = (_room(box, 280, 50) / across - 1).clamp(6.0, 22.0);
      return _Arrive(
      builder: (context, t) => Column(
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                for (var r = 0; r < down; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < across; c++)
                        Container(
                          width: size,
                          height: size,
                          margin: const EdgeInsets.all(0.5),
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              Colors.white,
                              r.isEven ? _a(world) : _b(world),
                              _arrived(t * 0.85, r, down).clamp(0.0, 1.0),
                            ),
                            border: Border.all(color: Colors.black12),
                          ),
                        ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 40,
                        child: Opacity(
                          opacity: _arrived(t * 0.85, r, down).clamp(0.0, 1.0),
                          child: Text('${across * (r + 1)}', style: Theme.of(context).textTheme.labelSmall),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          _caption(context, Strings.gridCaption(across, down), t),
        ],
      ),
    );
    });
  }
}

/// A triangle as half of the rectangle around it: the rectangle is drawn, the triangle fills in, and then
/// the two pieces left over light up together, the other half.
class _Triangle extends StatelessWidget {
  const _Triangle({required this.base, required this.height, required this.world});

  final int base;
  final int height;
  final LessonWorld? world;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = (260 / base).clamp(6.0, 40.0) < (200 / height).clamp(6.0, 40.0)
        ? (260 / base).clamp(6.0, 40.0)
        : (200 / height).clamp(6.0, 40.0);
    final w = base * scale;
    final h = height * scale;
    return _Arrive(
      builder: (context, t) => Column(
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('$height', style: theme.textTheme.titleMedium),
                const SizedBox(width: 6),
                Column(
                  children: [
                    CustomPaint(
                      size: Size(w, h),
                      painter: _TrianglePainter(
                        t: t,
                        triangle: _a(world),
                        rest: _b(world),
                        outline: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('$base', style: theme.textTheme.titleMedium),
                  ],
                ),
              ],
            ),
          ),
          Opacity(
            opacity: ((t - 0.6) / 0.2).clamp(0.0, 1.0),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(Strings.triangleHalf, style: theme.textTheme.labelLarge?.copyWith(color: _b(world))),
            ),
          ),
          _caption(context, Strings.triangleCaption(base, height), t),
        ],
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  _TrianglePainter({required this.t, required this.triangle, required this.rest, required this.outline});

  final double t;
  final Color triangle;
  final Color rest;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final apex = Offset(size.width / 2, 0);
    final tri = Path()
      ..moveTo(0, size.height)
      ..lineTo(apex.dx, apex.dy)
      ..lineTo(size.width, size.height)
      ..close();
    final left = Path()
      ..moveTo(0, 0)
      ..lineTo(apex.dx, 0)
      ..lineTo(0, size.height)
      ..close();
    final right = Path()
      ..moveTo(apex.dx, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();

    // The rectangle around it, drawn first.
    final drawn = (t / 0.25).clamp(0.0, 1.0);
    canvas.drawRect(rect, Paint()..color = outline.withValues(alpha: 0.08 * drawn));
    canvas.drawRect(
      rect,
      Paint()
        ..color = outline.withValues(alpha: drawn)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // The triangle fills in.
    final filled = ((t - 0.25) / 0.3).clamp(0.0, 1.0);
    canvas.drawPath(tri, Paint()..color = triangle.withValues(alpha: 0.8 * filled));
    // The two leftover pieces light up together: the other half.
    final other = ((t - 0.6) / 0.25).clamp(0.0, 1.0);
    final paint = Paint()..color = rest.withValues(alpha: 0.55 * other);
    canvas
      ..drawPath(left, paint)
      ..drawPath(right, paint);
    // The height, dashed, from the apex down.
    final dash = Paint()
      ..color = outline
      ..strokeWidth = 1.5;
    for (var y = 0.0; y < size.height * filled; y += 8) {
      canvas.drawLine(Offset(apex.dx, y), Offset(apex.dx, (y + 4).clamp(0, size.height)), dash);
    }
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.t != t;
}

/// The width a picture may take: its ideal width, or less on a narrow screen, keeping [reserve] for labels.
double _room(BoxConstraints box, double ideal, double reserve) {
  if (!box.maxWidth.isFinite) {
    return ideal;
  }
  final room = box.maxWidth - reserve;
  return room < ideal ? room : ideal;
}
