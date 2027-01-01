import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/models.dart';

part 'figure_pictures.dart';
part 'topic_pictures.dart';

/// The colours of a help picture.
class HelpColors {
  const HelpColors({required this.main, required this.second, required this.ink, required this.soft});

  factory HelpColors.of(ThemeData theme) => HelpColors(
        main: const Color(0xFFE0468F),
        second: const Color(0xFF2E8FD8),
        ink: theme.colorScheme.onSurface,
        soft: theme.colorScheme.outlineVariant,
      );

  final Color main;
  final Color second;
  final Color ink;
  final Color soft;
}

/// Draws a help picture at a place between its frames, so moving from one to the next is seen as movement. What
/// each kind shows is written at its method. Every number comes from the server; nothing is worked out here but
/// where to draw it.
class HelpPainter extends CustomPainter {
  HelpPainter(this.move, this.at, this.colors, this.text, {this.answer});

  final HelpTry move;

  /// The frame, and the way to the next one.
  final double at;
  final HelpColors colors;
  final TextStyle text;

  /// On the drawing of a question that was solved: what the question mark turned into.
  final String? answer;

  static const _gold = Color(0xFFFFC23C);

  List<int> get n => move.numbers;
  int get now => at.round();

  /// How far stage [i] has arrived, from 0 to 1.
  double _in(int i) => (at - i + 1).clamp(0.0, 1.0);

  double _between(double Function(int frame) value) {
    final low = at.floor().clamp(0, move.frames.length - 1), high = at.ceil().clamp(0, move.frames.length - 1);
    return value(low) + (value(high) - value(low)) * (at - low);
  }

  late Canvas _c;
  late Size _s;

  Paint _fill(Color color, [double alpha = 1]) => Paint()..color = color.withValues(alpha: alpha);
  Paint _line(Color color, [double width = 2.5]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width;

  void _say(String words, Offset center, {double size = 15, Color? color, bool plate = false}) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: text.copyWith(fontSize: size, color: color ?? colors.ink, fontWeight: FontWeight.w800, height: 1.1)),
      textDirection: TextDirection.ltr,
    )..layout();
    // Nothing is written outside the picture.
    final x = (center.dx - painter.width / 2).clamp(0.0, math.max(0.0, _s.width - painter.width));
    final y = (center.dy - painter.height / 2).clamp(0.0, math.max(0.0, _s.height - painter.height));
    final where = Offset(x.toDouble(), y.toDouble());
    if (plate) {
      _c.drawRRect(RRect.fromRectAndRadius((where & painter.size).inflate(4), const Radius.circular(8)), _fill(Colors.white, 0.92));
    }
    painter.paint(_c, where);
    painter.dispose();
  }

  static String _short(double v) => (v - v.round()).abs() < 0.01 ? '${v.round()}' : v.toStringAsFixed(1);
  static String _minus(int v) => v < 0 ? '−${-v}' : '$v';

  void _box(Rect rect, Color color, {double alpha = 1, double round = 6, bool edge = true}) {
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(math.min(round, rect.shortestSide / 3)));
    _c.drawRRect(shape, _fill(color, alpha));
    if (edge) {
      _c.drawRRect(shape, _line(Colors.white, 1.2));
    }
  }

  void _ball(Offset center, double r, Color color, [double alpha = 1]) {
    _c.drawCircle(center, r, _fill(color, alpha));
    _c.drawCircle(center + Offset(-r * 0.3, -r * 0.35), r * 0.28, _fill(Colors.white, 0.6 * alpha));
  }

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    _s = size;
    switch (move.kind) {
      case 'figure':
        _figure();
      case 'graph':
        _graph();
      case 'scales':
        _scales();
      case 'square':
        _square();
      case 'grid':
        _grid();
      case 'cut-rect':
        _cutRect();
      case 'square-cut':
        _squareCut();
      case 'factors':
        _factors();
      case 'ladder':
        _ladder();
      case 'pairs':
        _pairs();
      case 'angle':
        _angle();
      case 'parallelogram':
        _parallelogram();
      case 'midsegment':
        _midsegment();
      case 'median':
        _median();
      case 'diagonals':
        _diagonals();
      case 'deal':
        _deal();
      case 'walk':
        _walk();
      case 'corners':
        _corners();
      case 'half':
        _half();
      case 'side-squares':
        _sideSquares();
      case 'percent':
        _percent();
      case 'towers':
        _towers();
      case 'bag':
        _bag();
      case 'twins':
        _twins();
      case 'machine':
        _machine();
      case 'dots':
        _dots();
      case 'faces':
        _faces();
      case 'cuts':
        _cuts();
      case 'parts':
        _parts();
      case 'layers':
        _layers();
      case 'groups':
        _groups();
      case 'two-fractions':
        _twoFractions();
      default:
        drawTopic();
    }
  }

  /// A line or a curve, and a point that moves along it. Numbers: the first x, and then y for each x from there.
  void _graph() {
    final ys = n.skip(1).toList();
    final low = math.min(0, ys.reduce(math.min)).toDouble(), high = math.max(1, ys.reduce(math.max)).toDouble();
    const left = 30.0, bottom = 26.0, top = 22.0;
    double px(double x) => left + (x - n[0] + 0.5) / ys.length * (_s.width - left - 8);
    double py(double y) => top + (high - y) / (high - low) * (_s.height - top - bottom);
    // The curve through the first three points is the whole curve: it is a line or a parabola.
    final second = (ys[2] - 2 * ys[1] + ys[0]) / 2, first = ys[1] - ys[0] - second;
    double y(double i) => ys[0] + first * i + second * i * i;

    for (var i = 0; i < ys.length; i++) {
      final x = px(n[0] + i.toDouble());
      _c.drawLine(Offset(x, top - 8), Offset(x, _s.height - bottom), _line(colors.soft.withValues(alpha: 0.5), 1));
      _say(_minus(n[0] + i), Offset(x, _s.height - 11), size: 14, color: i == now ? colors.main : colors.ink);
    }
    _c.drawLine(Offset(left - 6, py(0)), Offset(_s.width - 4, py(0)), _line(colors.ink, 2));
    _say('0', Offset(left - 16, py(0)), size: 14);
    _say('y', const Offset(left - 14, 8), size: 14, color: colors.second);
    _say('x', Offset(10, _s.height - 11), size: 14, color: colors.main);

    final curve = Path();
    for (var i = 0; i <= 80; i++) {
      final along = (ys.length - 1) * i / 80;
      final point = Offset(px(n[0] + along), py(y(along)));
      i == 0 ? curve.moveTo(point.dx, point.dy) : curve.lineTo(point.dx, point.dy);
    }
    _c.drawPath(curve, _line(colors.second, 4));

    final here = Offset(px(n[0] + at), py(y(at)));
    for (var d = here.dy; d < _s.height - bottom; d += 8) {
      _c.drawLine(Offset(here.dx, d), Offset(here.dx, math.min(d + 4, _s.height - bottom)), _line(colors.main, 2));
    }
    _ball(here, 11, colors.main);
    _say(_minus(ys[now]), here + Offset(here.dx > _s.width - 60 ? -26 : 26, -8), size: 16, color: colors.main, plate: true);
  }

  /// Scales whose heavier side goes down. The weights are written in the frames.
  void _scales() {
    final most = move.frames.map((f) => (f.left! - f.right!).abs()).reduce(math.max);
    final lean = _between((i) {
      final d = move.frames[i].left! - move.frames[i].right!;
      return d == 0 ? 0 : -d.sign * (0.09 + 0.2 * d.abs() / most);
    });
    final frame = move.frames[now];
    final even = frame.left == frame.right && (at - now).abs() < 0.05;
    final middle = Offset(_s.width / 2, 40);
    _c.drawLine(middle, Offset(middle.dx, _s.height - 14), _line(colors.ink, 6));
    _c.drawLine(Offset(middle.dx - 46, _s.height - 12), Offset(middle.dx + 46, _s.height - 12), _line(colors.ink, 8));
    final arm = math.min(_s.width * 0.32, 130.0);
    for (final (side, weight, color) in [(-1, frame.left!, colors.main), (1, frame.right!, colors.second)]) {
      final end = middle + Offset(side * arm * math.cos(lean), side * arm * math.sin(lean));
      _c.drawLine(middle, end, _line(colors.ink, 6));
      final pan = end + const Offset(0, 74);
      _c.drawLine(end, pan + const Offset(-40, 0), _line(colors.soft, 2));
      _c.drawLine(end, pan + const Offset(40, 0), _line(colors.soft, 2));
      _box(Rect.fromCenter(center: pan + const Offset(0, -22), width: 58, height: 42), color, round: 10);
      _say(_minus(weight), pan + const Offset(0, -22), size: 21, color: Colors.white);
      _c.drawLine(pan + const Offset(-46, 0), pan + const Offset(46, 0), _line(even ? _gold : colors.ink, 6));
    }
    _ball(middle, 11, even ? _gold : colors.ink);
  }

  /// A square that grows, made of small ones.
  void _square() {
    final cell = math.min(_s.width, _s.height - 6) / move.frames.length;
    final side = now + 1;
    final from = Offset((_s.width - cell * side) / 2, (_s.height - cell * side) / 2);
    final right = side * side == n[0];
    for (var i = 0; i < side; i++) {
      for (var j = 0; j < side; j++) {
        _box(Rect.fromLTWH(from.dx + i * cell, from.dy + j * cell, cell - 1, cell - 1), right ? _gold : colors.main, round: 3, edge: false);
      }
    }
    _say('$side', Offset(from.dx - 14, _s.height / 2), size: 17);
  }

  /// Rows of Numbers[0], added one at a time.
  void _grid() {
    final rows = move.frames.length - 1;
    final cell = math.min((_s.width - 34) / n[0], (_s.height - 4) / rows);
    final left = (_s.width - cell * n[0]) / 2;
    for (var row = 0; row < rows; row++) {
      final here = _in(row + 1);
      for (var i = 0; i < n[0]; i++) {
        final rect = Rect.fromLTWH(left + i * cell, 2 + row * cell, cell - 1.5, cell - 1.5);
        _box(rect, colors.soft, alpha: 0.25, round: 5, edge: false);
        if (here > 0) {
          _box(rect.deflate(rect.width * (1 - here) / 2), row == move.goal - 1 && now == move.goal ? _gold : (row.isEven ? colors.main : colors.second), round: 5, edge: false);
        }
      }
      if (here > 0.6) {
        _say('${row + 1}', Offset(left - 14, 2 + (row + 0.5) * cell), size: math.min(14, cell * 0.8));
      }
    }
  }

  /// A rectangle cut in two. Numbers: the two widths and the height as drawn. Labels: what they are.
  void _cutRect() {
    final gap = 22 * _in(1);
    final unit = (_s.width - 70 - gap) / (n[0] + n[1]);
    final height = math.min(_s.height - 56, 130.0);
    var x = 40.0;
    for (var i = 0; i < 2; i++) {
      final rect = Rect.fromLTWH(x, 36, unit * n[i], height);
      final on = _in(i + 1);
      _box(rect, Color.lerp(colors.soft, i == 0 ? colors.second : colors.main, on)!, alpha: 0.35 + 0.65 * on, round: 10);
      _say(move.labels[i], Offset(rect.center.dx, 20), size: 18, color: i == 0 ? colors.second : colors.main);
      if (on > 0.5) {
        _say('${move.labels[2]}·${move.labels[i]}', rect.center, size: math.min(20, rect.width / 3), color: Colors.white);
      }
      x += rect.width + gap;
    }
    _say(move.labels[2], Offset(20, 36 + height / 2), size: 18);
  }

  /// (x + a)², cut into its four pieces.
  void _squareCut() {
    final gap = 12 * _in(1);
    const long = 3.0, short = 1.7;
    final unit = (_s.height - 34 - gap) / (long + short);
    final left = (_s.width - (long + short) * unit - gap) / 2 + 8;
    final a = '${n[0]}';
    final pieces = [
      (0.0, 0.0, long, long, 'x²', colors.second),
      (long, 0.0, short, long, '$a·x', colors.main),
      (0.0, long, long, short, '$a·x', colors.main),
      (long, long, short, short, '${n[0] * n[0]}', _gold),
    ];
    for (final (i, (x, y, w, h, name, color)) in pieces.indexed) {
      final on = _in(i + 1);
      final rect = Rect.fromLTWH(left + x * unit + (x > 0 ? gap : 0), 28 + y * unit + (y > 0 ? gap : 0), w * unit, h * unit);
      _box(rect, Color.lerp(colors.soft, color, on)!, alpha: 0.35 + 0.65 * on, round: 8);
      if (on > 0.5) {
        _say(name, rect.center, size: 17, color: color == _gold ? Colors.black : Colors.white);
      }
    }
    for (final (word, along, color) in [('x', long / 2 * unit, colors.second), (a, (long + short / 2) * unit + gap, colors.main)]) {
      _say(word, Offset(left + along, 13), size: 17, color: color);
      _say(word, Offset(left - 18, 28 + along), size: 17, color: color);
    }
  }

  /// Two rows of the same factor that become one. Numbers: the factor, and how many are in each row.
  void _factors() {
    final [a, m, k] = n;
    final step = math.min(44.0, (_s.width - 12) / (m + k));
    final left = (_s.width - step * (m + k)) / 2;
    Offset top(int i) => Offset(left + (i + 0.5) * step, _s.height * 0.3);
    Offset low(int i) => Offset(left + (i + 0.5) * step, _s.height * 0.74);
    _c.drawLine(Offset(left, _s.height * 0.3), Offset(left + step * (m + at), _s.height * 0.3), _line(colors.soft, 3));
    for (var i = 0; i < m + k; i++) {
      final moved = i < m ? 0.0 : (at - (i - m)).clamp(0.0, 1.0);
      final center = i < m ? top(i) : Offset.lerp(low(i - m), top(i), moved)!;
      _ball(center, step * 0.42, i < m ? colors.second : colors.main);
      _say('$a', center, size: step * 0.45, color: Colors.white);
    }
    for (var i = 0; i < m + now; i++) {
      _say('${i + 1}', top(i) + Offset(0, -step * 0.42 - 11), size: math.min(13, step * 0.4));
    }
  }

  /// Steps going down, each with its line of mathematics.
  void _ladder() {
    final count = move.frames.length;
    final high = _s.height / count;
    for (var i = 0; i < count; i++) {
      final on = i == 0 ? 1.0 : _in(i);
      final rect = Rect.fromLTWH(6 + (_s.width - 172) * i / (count - 1), i * high + 2, 160, high - 4);
      _box(rect, i == now ? colors.main : colors.second, alpha: on * (i == now ? 1 : 0.75), round: 8);
      if (on > 0.5) {
        _say(move.frames[i].math!, rect.center, size: math.min(18, high * 0.62), color: Colors.white);
      }
    }
  }

  /// Everything two draws can bring. Numbers: how many are red, and how many there are.
  void _pairs() {
    final [red, all] = n;
    final cell = (_s.height - 6) / (all + 1);
    final left = (_s.width - cell * (all + 1)) / 2;
    Rect where(int i, int j) => Rect.fromLTWH(left + i * cell, 3 + j * cell, cell - 3, cell - 3);
    for (var i = 1; i <= all; i++) {
      _ball(where(i, 0).center, cell * 0.32, i <= red ? const Color(0xFFE5383B) : colors.soft);
      _ball(where(0, i).center, cell * 0.32, i <= red ? const Color(0xFFE5383B) : colors.soft);
      for (var j = 1; j <= all; j++) {
        final first = i <= red ? _in(1) : 0.0, both = i <= red && j <= red ? _in(2) : 0.0;
        _box(where(i, j), Color.lerp(Color.lerp(colors.soft, const Color(0xFFF4A3A8), first), _gold, both)!, alpha: 0.35 + 0.65 * math.max(first, both), round: 5);
        if (both > 0.5) {
          _ball(where(i, j).center + Offset(-cell * 0.15, 0), cell * 0.14, const Color(0xFFE5383B));
          _ball(where(i, j).center + Offset(cell * 0.15, 0), cell * 0.14, const Color(0xFFE5383B));
        }
      }
    }
  }

  void _wedge(Offset corner, double r, double from, double sweep, Color color, String? words, {double alpha = 0.85}) {
    _c.drawArc(Rect.fromCircle(center: corner, radius: r), -from, -sweep, true, _fill(color, alpha));
    if (words != null) {
      _say(words, corner + Offset(math.cos(from + sweep / 2), -math.sin(from + sweep / 2)) * (r + 20), size: 16, color: color, plate: true);
    }
  }

  /// A straight line, and a ray that turns on it. Numbers: the angle at each frame.
  void _angle() {
    final degrees = _between((i) => n[i].toDouble());
    final turn = degrees * math.pi / 180;
    final corner = Offset(_s.width / 2, _s.height - 30);
    final long = math.min(_s.width / 2 - 12, _s.height - 44);
    _wedge(corner, 62, 0, turn, colors.main, '${degrees.round()}°');
    _wedge(corner, 62, turn, math.pi - turn, colors.second, '${180 - degrees.round()}°');
    _c.drawLine(corner - Offset(long, 0), corner + Offset(long, 0), _line(colors.ink, 5));
    _c.drawLine(corner, corner + Offset(math.cos(turn), -math.sin(turn)) * long, _line(colors.ink, 5));
    _ball(corner, 7, colors.ink);
  }

  void _parallelogram() {
    final degrees = _between((i) => n[i].toDouble());
    final turn = degrees * math.pi / 180;
    final long = _s.width * 0.42, side = math.min(_s.height - 60, _s.width * 0.28);
    final slant = Offset(math.cos(turn), -math.sin(turn)) * side;
    final from = Offset((_s.width - long - slant.dx) / 2, _s.height - 30);
    final corners = [from, from + Offset(long, 0), from + Offset(long, 0) + slant, from + slant];
    _c.drawPath(Path()..addPolygon(corners, true), _fill(_gold, 0.25));
    _wedge(corners[0], 34, 0, turn, colors.main, '${degrees.round()}°');
    _wedge(corners[1], 34, turn, math.pi - turn, colors.second, '${180 - degrees.round()}°');
    _c.drawPath(Path()..addPolygon(corners, true), _line(colors.ink, 4));
  }

  /// A line inside a triangle that moves up, always parallel to the side under it, whose length is Numbers[0].
  void _midsegment() {
    final up = at / 4;
    final a = Offset(_s.width * 0.14, _s.height - 30), b = Offset(_s.width * 0.86, _s.height - 30), top = Offset(_s.width * 0.42, 12);
    _c.drawPath(Path()..addPolygon([a, b, top], true), _fill(colors.second, 0.14));
    _c.drawPath(Path()..addPolygon([a, b, top], true), _line(colors.ink, 4));
    final middle = Offset.lerp(a, top, 0.5)!, other = Offset.lerp(b, top, 0.5)!;
    _c.drawCircle(middle, 5, _fill(colors.ink));
    _c.drawCircle(other, 5, _fill(colors.ink));
    final p = Offset.lerp(a, top, up)!, q = Offset.lerp(b, top, up)!;
    _c.drawLine(p, q, _line(colors.main, 7));
    if (up > 0.05) {
      _say(_short(n[0] * (1 - up)), Offset.lerp(p, q, 0.5)! + const Offset(0, 18), size: 18, color: colors.main, plate: true);
    }
    _say('${n[0]}', Offset(_s.width / 2, _s.height - 11), size: 17);
  }

  /// The corner of a right angle slides on half a circle. The line from it to the middle stays the same.
  void _median() {
    final r = math.min(_s.width / 2 - 20, _s.height - 52);
    final middle = Offset(_s.width / 2, _s.height - 34);
    final turn = (150 - 20 * at) * math.pi / 180;
    final corner = middle + Offset(math.cos(turn), -math.sin(turn)) * r;
    _c.drawArc(Rect.fromCircle(center: middle, radius: r), math.pi, math.pi, false, _line(colors.soft, 2));
    final a = middle - Offset(r, 0), b = middle + Offset(r, 0);
    _c.drawPath(Path()..addPolygon([a, b, corner], true), _fill(colors.second, 0.16));
    _c.drawPath(Path()..addPolygon([a, b, corner], true), _line(colors.ink, 4));
    final u = (a - corner) / (a - corner).distance * 15, v = (b - corner) / (b - corner).distance * 15;
    _c.drawPath(Path()..addPolygon([corner + u, corner + u + v, corner + v], false), _line(colors.ink, 2));
    _c.drawLine(middle, corner, _line(const Color(0xFFE5383B), 6));
    _ball(corner, 9, colors.main);
    _say('${n[0] ~/ 2}', Offset.lerp(middle, corner, 0.5)! + const Offset(20, 4), size: 18, color: const Color(0xFFE5383B), plate: true);
    _say('${n[0]}', Offset(middle.dx, _s.height - 13), size: 17);
  }

  /// A right triangle, then the same one beside it, then the second diagonal of the rectangle they make. The line
  /// from the right angle to the middle is half of that diagonal. Numbers[0] is the longest side.
  void _diagonals() {
    const red = Color(0xFFE5383B);
    final box = Rect.fromLTRB(_s.width * 0.12, 16, _s.width * 0.88, _s.height - 16);
    final (corner, right, top, far) = (box.bottomLeft, box.bottomRight, box.topLeft, box.topRight);
    final second = _in(1), whole = _in(2);
    if (second > 0) {
      _c.drawPath(Path()..addPolygon([right, far, top], true), _fill(_gold, 0.3 * second));
      _c.drawPath(Path()..addPolygon([right, far, top], true), _line(colors.soft, 3));
    }
    _c.drawPath(Path()..addPolygon([corner, right, top], true), _fill(colors.second, 0.18));
    _c.drawPath(Path()..addPolygon([corner, right, top], true), _line(colors.ink, 4));
    _c.drawPath(Path()..addPolygon([corner + const Offset(0, -15), corner + const Offset(15, -15), corner + const Offset(15, 0)], false), _line(colors.ink, 2));
    if (whole > 0) {
      _c.drawLine(box.center, Offset.lerp(box.center, far, whole)!, _line(red.withValues(alpha: 0.45), 5));
    }
    _c.drawLine(corner, box.center, _line(red, 6));
    _ball(box.center, 7, colors.main);
    _say('${n[0] ~/ 2}', Offset.lerp(corner, box.center, 0.55)! + const Offset(4, 22), size: 18, color: red, plate: true);
    _say('${n[0]}', Offset.lerp(box.center, right, 0.5)! + const Offset(12, -20), size: 18, plate: true);
  }

  /// Round after round: Numbers[0] to the upper row and Numbers[1] to the lower one.
  void _deal() {
    // Thirteen frames begin with nothing dealt. The others begin after the first round.
    final before = move.frames.length == 13 ? 0 : 1;
    final rounds = move.frames.length - 1 + before;
    final wide = (_s.width - 8) / rounds, half = _s.height / 2;
    final step = math.min(half / (math.max(n[0], n[1]) + 0.6), wide * 0.92);
    for (var row = 0; row < 2; row++) {
      final base = half * (row + 1) - 8;
      _c.drawLine(Offset(2, base), Offset(_s.width - 2, base), _line(colors.soft, 3));
      for (var i = 0; i < rounds; i++) {
        final on = (at + before - i).clamp(0.0, 1.0);
        for (var j = 0; j < n[row] && on > 0; j++) {
          _ball(Offset(4 + (i + 0.5) * wide, base - (j + 0.5) * step - 2 - 14 * (1 - on)), step * 0.42, row == 0 ? colors.main : colors.second, on);
        }
      }
    }
  }

  /// Jumps on a line of numbers. Numbers: where each frame stands.
  void _walk() {
    final low = n.reduce(math.min), high = n.reduce(math.max);
    final wide = math.max(1, high - low);
    double px(double v) => 26 + (v - low) / wide * (_s.width - 52);
    final base = _s.height * 0.68;
    _c.drawLine(Offset(4, base), Offset(_s.width - 4, base), _line(colors.ink, 4));
    final small = wide <= 40;
    final every = wide <= 12 ? 1 : 5;
    if (small) {
      for (var v = low; v <= high; v++) {
        _c.drawLine(Offset(px(v.toDouble()), base - 5), Offset(px(v.toDouble()), base + 5), _line(colors.ink, 1.5));
        if (v % every == 0) {
          _say(_minus(v), Offset(px(v.toDouble()), base + 20), size: 13, color: v == 0 ? colors.second : colors.ink);
        }
      }
    } else {
      _say('${n.first}', Offset(px(n.first.toDouble()), base + 20), size: 14);
    }
    for (var i = 1; i < n.length; i++) {
      final on = _in(i);
      if (on <= 0) {
        break;
      }
      final a = px(n[i - 1].toDouble()), b = px(n[i].toDouble());
      final rise = math.min(base - 46, 16 + (b - a).abs() * 0.5);
      final arc = Path()
        ..moveTo(a, base - 4)
        ..quadraticBezierTo((a + b) / 2, base - 4 - rise * 1.6, b, base - 4);
      for (final part in arc.computeMetrics()) {
        _c.drawPath(part.extractPath(0, part.length * on), _line(b >= a ? colors.second : const Color(0xFFE58A1F), 3));
      }
    }
    final here = _between((i) => n[i].toDouble());
    _ball(Offset(px(here), base), 10, colors.main);
    _say(_minus(n[now]), Offset(px(here), _s.height - 14), size: 20, color: colors.main, plate: true);
  }

  /// The three corners of a triangle, and the straight line they fill. Numbers: the angles, the upper one first.
  void _corners() {
    final paints = [colors.main, colors.second, const Color(0xFF2FA36B)];
    double rad(int d) => d * math.pi / 180;
    // The triangle, from its angles, with its longest side along the bottom of its half of the picture.
    final wide = _s.width * 0.42, high = _s.height - 50;
    final b = rad(n[1]), c = rad(n[2]);
    final peak = Offset(math.sin(c) * math.cos(b), -math.sin(c) * math.sin(b)) / math.sin(b + c);
    final spanLeft = math.min(0.0, peak.dx), span = math.max(1.0, peak.dx) - spanLeft;
    final size = math.min(wide / span, high / -peak.dy);
    final from = Offset(8 + (wide - span * size) / 2 - spanLeft * size, _s.height - 20);
    final right = from + Offset(size, 0), top = from + peak * size;
    _wedge(top, 24, math.pi + b, math.pi - b - c, paints[0], null);
    _wedge(from, 24, 0, b, paints[1], null);
    _wedge(right, 24, math.pi - c, c, paints[2], null);
    _c.drawPath(Path()..addPolygon([from, right, top], true), _line(colors.ink, 3));

    final middle = Offset(_s.width * 0.74, _s.height - 44);
    final r = math.min(_s.width * 0.18, 72.0);
    var start = 0.0;
    for (var i = 0; i < 3; i++) {
      final on = _in(i + 1);
      if (on > 0) {
        _wedge(middle, r, start, rad(n[i]) * on, paints[i], on > 0.9 ? '${n[i]}°' : null);
      }
      start += rad(n[i]);
    }
    _c.drawLine(middle - Offset(r + 12, 0), middle + Offset(r + 12, 0), _line(colors.ink, 4));
  }

  /// A triangle in its rectangle. Numbers: the side and the height to it.
  void _half() {
    final unit = math.min((_s.width - 60) / n[0], (_s.height - 40) / n[1]);
    final rect = Rect.fromCenter(center: Offset(_s.width / 2 + 10, _s.height / 2 - 10), width: n[0] * unit, height: n[1] * unit);
    final top = Offset(rect.left + rect.width * 0.36, rect.top);
    _c.drawRect(rect, _fill(colors.second, 0.35 * (1 - _in(2) * 0.8)));
    _c.drawPath(Path()..addPolygon([rect.bottomLeft, rect.bottomRight, top], true), _fill(colors.main, 0.55 + 0.45 * _in(2)));
    _c.drawRect(rect, _line(colors.ink, 3));
    _c.drawPath(Path()..addPolygon([rect.bottomLeft, top, rect.bottomRight], false), _line(colors.ink, 3));
    if (_in(1) > 0) {
      _c.drawLine(top, Offset.lerp(top, Offset(top.dx, rect.bottom), _in(1))!, _line(_gold, 4));
    }
    _say('${n[0]}', Offset(rect.center.dx, rect.bottom + 14), size: 17);
    _say('${n[1]}', Offset(rect.left - 16, rect.center.dy), size: 17);
  }

  /// A right triangle with a square on each side.
  void _sideSquares() {
    final [a, b, c] = n;
    final unit = math.min((_s.width - 8) / (2 * a + b), (_s.height - 8) / (a + 2 * b));
    final corner = Offset((_s.width - (2 * a + b) * unit) / 2 + a * unit, (_s.height - (a + 2 * b) * unit) / 2 + (a + b) * unit);
    final top = corner + Offset(0, -a * unit), side = corner + Offset(b * unit, 0);
    final out = Offset(a * unit, -b * unit);
    void square(List<Offset> points, Color color, double on, String words) {
      if (on <= 0) {
        return;
      }
      _c.drawPath(Path()..addPolygon(points, true), _fill(color, on * 0.9));
      if (on > 0.6) {
        _say(words, Offset.lerp(points[0], points[2], 0.5)!, size: (math.sqrt((points[0] - points[1]).distance) * 2).clamp(9, 19), color: color == _gold ? Colors.black : Colors.white);
      }
    }

    square([corner, top, top - Offset(a * unit, 0), corner - Offset(a * unit, 0)], colors.main, _in(1), '${a * a}');
    square([corner, side, side + Offset(0, b * unit), corner + Offset(0, b * unit)], colors.second, _in(2), '${b * b}');
    square([top, side, side + out, top + out], _gold, _in(3), '${c * c}');
    _c.drawPath(Path()..addPolygon([corner, top, side], true), _fill(colors.soft));
    _c.drawPath(Path()..addPolygon([corner, top, side], true), _line(colors.ink, 3));
  }

  /// A bar that is the whole, filled by steps of five in a hundred.
  void _percent() {
    final bar = Rect.fromLTWH(10, _s.height / 2 - 34, _s.width - 20, 68);
    _box(bar, colors.soft, alpha: 0.45, round: 14, edge: false);
    final part = at / 20;
    _c.save();
    _c.clipRRect(RRect.fromRectAndRadius(bar, const Radius.circular(14)));
    _c.drawRect(Rect.fromLTWH(bar.left, bar.top, bar.width * part, bar.height), _fill(colors.main));
    _c.restore();
    for (var i = 0; i <= 10; i++) {
      final x = bar.left + bar.width * i / 10;
      if (i > 0 && i < 10) {
        _c.drawLine(Offset(x, bar.top), Offset(x, bar.bottom), _line(Colors.white.withValues(alpha: x < bar.left + bar.width * part - 1 ? 0.3 : 1), 1.5));
      }
      if (i % 5 == 0) {
        _say('${i * 10}%', Offset(x, bar.top - 16), size: 14);
        if (n[0] * i % 10 == 0) {
          _say('${n[0] * i ~/ 10}', Offset(x, bar.bottom + 16), size: 14, color: colors.second);
        }
      }
    }
    if (part > 0.08) {
      _say('${now * 5}%', Offset(bar.left + bar.width * part / 2, bar.center.dy), size: 19, color: Colors.white);
    }
  }

  /// Towers of blocks. Numbers: how many towers, and their heights at each frame.
  void _towers() {
    final count = n[0];
    double height(int tower, int frame) => n[1 + frame * count + tower].toDouble();
    final most = n.skip(1).reduce(math.max);
    final wide = math.min(58.0, (_s.width - 20) / count - 10), block = math.min((_s.height - 40) / most, 20.0);
    final left = (_s.width - count * (wide + 10)) / 2;
    final level = now == move.frames.length - 1;
    for (var i = 0; i < count; i++) {
      final high = _between((f) => height(i, f));
      final x = left + i * (wide + 10) + 5;
      for (var j = 0; j < high.ceil(); j++) {
        final size = math.min(1.0, high - j);
        _box(Rect.fromLTWH(x, _s.height - 12 - (j + size) * block, wide, block * size - 1), level ? _gold : (i.isEven ? colors.main : colors.second), round: 4, edge: false);
      }
      _say('${height(i, now).round()}', Offset(x + wide / 2, _s.height - 24 - high * block), size: 16);
    }
    _c.drawLine(Offset(left, _s.height - 9), Offset(_s.width - left, _s.height - 9), _line(colors.ink, 3));
  }

  /// All the balls of a bag. Numbers: the red and the blue.
  void _bag() {
    final all = n[0] + n[1];
    final across = all <= 6 ? 3 : 4;
    final rows = (all / across).ceil();
    final step = math.min((_s.height - 16) / rows, 62.0);
    final left = (_s.width - across * step) / 2;
    _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left - 14, 2, across * step + 28, _s.height - 4), const Radius.circular(40)), _fill(colors.soft, 0.35));
    for (var i = 0; i < all; i++) {
      final center = Offset(left + (i % across + 0.5) * step, (_s.height - rows * step) / 2 + (i ~/ across + 0.5) * step);
      final red = i < n[0];
      _ball(center, step * 0.38, red ? const Color(0xFFE5383B) : colors.second, red ? 1 : 1 - 0.75 * _in(2));
      final counted = now == 1 || (now == 2 && red);
      if (counted) {
        _say('${i + 1}', center, size: step * 0.36, color: Colors.white);
      }
    }
  }

  /// A triangle and the same one, larger. Numbers: two of its sides.
  void _twins() {
    final most = move.frames.length;
    const turn = math.pi / 3;
    final unit = math.min((_s.width - 60) / (most * math.max(n[1], n[0] * 0.5)), (_s.height - 46) / (most * n[0] * math.sin(turn)));
    final from = Offset(40, _s.height - 30);
    Path shape(double times) => Path()
      ..addPolygon([from, from + Offset(n[1] * unit * times, 0), from + Offset(math.cos(turn), -math.sin(turn)) * (n[0] * unit * times)], true);
    final times = at + 1;
    _c.drawPath(shape(times), _fill(colors.main, 0.3));
    _c.drawPath(shape(times), _line(colors.main, 4));
    _c.drawPath(shape(1), _fill(colors.second, 0.7));
    _say('${n[0] * (now + 1)}', from + Offset(math.cos(turn), -math.sin(turn)) * (n[0] * unit * times / 2) + const Offset(-22, -6), size: 18, color: colors.main, plate: true);
    _say('${n[1] * (now + 1)}', from + Offset(n[1] * unit * times / 2, 17), size: 18, color: colors.main);
  }

  /// A machine: a number goes in on the left, and another comes out on the right.
  void _machine() {
    final frame = move.frames[now];
    final y = _s.height / 2;
    final body = Rect.fromCenter(center: Offset(_s.width / 2, y), width: _s.width * 0.34, height: 118);
    _c.drawLine(Offset(8, y + 34), Offset(_s.width - 8, y + 34), _line(colors.soft, 8));
    _box(body, colors.second, round: 22);
    for (final (off, r, way) in [(const Offset(-16, -8), 24.0, 1), (const Offset(20, 14), 17.0, -1)]) {
      final center = body.center + off;
      for (var i = 0; i < 8; i++) {
        final turn = i * math.pi / 4 + way * at * 0.8;
        _c.drawLine(center, center + Offset.fromDirection(turn, r + 5), _line(Colors.white, 7));
      }
      _c.drawCircle(center, r, _fill(Colors.white));
      _c.drawCircle(center, r * 0.4, _fill(colors.second));
    }
    for (final (x, value, color) in [(_s.width * 0.16, frame.left!, colors.ink), (_s.width * 0.84, frame.right!, colors.main)]) {
      _ball(Offset(x, y), 30, color);
      _say(_minus(value), Offset(x, y), size: 23, color: Colors.white);
    }
  }

  /// As many dots as Numbers says at each frame. What was taken away stays as an outline.
  void _dots() {
    final count = n[now], before = now == 0 ? 0 : n[now - 1];
    final shown = math.max(count, before);
    final across = math.max(1, math.sqrt(shown * _s.width / _s.height).ceil());
    final step = math.min(math.min(_s.width / across, _s.height / (shown / across).ceil()), 56.0);
    final rows = (shown / across).ceil();
    for (var i = 0; i < shown; i++) {
      final center = Offset((_s.width - across * step) / 2 + (i % across + 0.5) * step, (_s.height - rows * step) / 2 + (i ~/ across + 0.5) * step);
      if (i >= count) {
        _c.drawCircle(center, step * 0.38, _line(colors.soft, 2));
        continue;
      }
      _ball(center, step * 0.4, i < before ? colors.second : colors.main);
      if (move.labels.isNotEmpty) {
        _say(move.labels[0], center, size: step * 0.42, color: Colors.white);
      }
    }
  }

  /// The six sides of a box, in pairs. Numbers: its three measures.
  void _faces() {
    final [a, b, c] = n;
    final sizes = [(a, b, colors.main), (b, c, colors.second), (a, c, const Color(0xFF2FA36B))];
    final column = _s.width / 3, row = (_s.height - 24) / 2;
    final unit = math.min((column - 14) / math.max(a, b), (row - 8) / math.max(b, c));
    for (final (i, (w, h, color)) in sizes.indexed) {
      for (var k = 0; k < 2; k++) {
        final rect = Rect.fromCenter(center: Offset(column * (i + 0.5), row * (k + 0.5)), width: w * unit, height: h * unit);
        final on = _in(2 * i + k + 1);
        _c.drawRect(rect, _line(colors.soft, 2));
        if (on > 0) {
          _box(rect.deflate(rect.shortestSide * 0.4 * (1 - on)), color, alpha: on, round: 4);
          _say('${w * h}', rect.center, size: 16, color: Colors.white);
        }
      }
      _say('$w·$h', Offset(column * (i + 0.5), _s.height - 11), size: 15, color: color);
    }
  }

  void _bar(Rect bar, int parts, double filled, Color color) {
    final wide = bar.width / parts;
    for (var i = 0; i < parts; i++) {
      final rect = Rect.fromLTWH(bar.left + i * wide, bar.top, wide, bar.height).deflate(math.min(1.2, wide / 8));
      _box(rect, colors.soft, alpha: 0.4, round: 5, edge: false);
      final on = (filled - i).clamp(0.0, 1.0);
      if (on > 0) {
        _box(rect.deflate(rect.shortestSide * 0.4 * (1 - on)), color, alpha: on, round: 5, edge: false);
      }
    }
  }

  /// A bar whose parts are cut into smaller ones. Numbers: how many are filled, and how many there are.
  void _cuts() {
    final [a, b] = n;
    final bar = Rect.fromLTWH(8, _s.height / 2 - 46, _s.width - 16, 92);
    _c.drawRect(bar, _fill(colors.soft, 0.4));
    _c.drawRect(Rect.fromLTWH(bar.left, bar.top, bar.width * a / b, bar.height), _fill(colors.main));
    final each = now + 1;
    for (var i = 0; i <= b * each; i++) {
      final x = bar.left + bar.width * i / (b * each);
      final old = i % each == 0;
      _c.drawLine(Offset(x, bar.top), Offset(x, bar.bottom), _line(old ? colors.ink : Colors.white, old ? 3 : 2));
    }
    _c.drawLine(bar.topLeft, bar.topRight, _line(colors.ink, 3));
    _c.drawLine(bar.bottomLeft, bar.bottomRight, _line(colors.ink, 3));
  }

  /// Parts of one size, filled or emptied one at a time. Numbers: filled at first, parts in a whole, and 1 to add.
  void _parts() {
    final [from, whole, add] = n;
    final filled = add == 1 ? from + at : from - at;
    final bars = add == 1 && from + move.frames.length - 1 > whole ? 2 : 1;
    final high = math.min(80.0, (_s.height - 20) / bars - 14);
    for (var i = 0; i < bars; i++) {
      final top = (_s.height - bars * (high + 14)) / 2 + i * (high + 14) + 7;
      _bar(Rect.fromLTWH(8, top, _s.width - 16, high), whole, (filled - i * whole).clamp(0, whole).toDouble(), i == 0 ? colors.main : colors.second);
    }
  }

  /// A box filled layer by layer. Numbers: the cubes along the two sides of a layer.
  void _layers() {
    final [a, b] = n;
    final most = move.frames.length - 1;
    final unit = math.min((_s.width - 12) / ((a + b) * 0.87), (_s.height - 10) / ((a + b) * 0.5 + most));
    final right = Offset(0.87, 0.5) * unit, left = Offset(-0.87, 0.5) * unit, up = Offset(0, -unit);
    final back = Offset(_s.width / 2 - (a - b) * 0.87 * unit / 2, 5 + most * unit);
    void face(Offset o, Offset u, Offset v, int m, int k, Color color, double alpha) {
      _c.drawPath(Path()..addPolygon([o, o + u * m.toDouble(), o + u * m.toDouble() + v * k.toDouble(), o + v * k.toDouble()], true), _fill(color, alpha));
      for (var i = 0; i <= m; i++) {
        _c.drawLine(o + u * i.toDouble(), o + u * i.toDouble() + v * k.toDouble(), _line(Colors.white.withValues(alpha: 0.8), 1));
      }
      for (var i = 0; i <= k; i++) {
        _c.drawLine(o + v * i.toDouble(), o + v * i.toDouble() + u * m.toDouble(), _line(Colors.white.withValues(alpha: 0.8), 1));
      }
    }

    face(back, right, left, a, b, colors.soft, 0.6);
    for (var i = 0; i < most; i++) {
      final on = _in(i + 1);
      if (on <= 0) {
        break;
      }
      final color = i.isEven ? colors.main : colors.second;
      final top = back + up * (i + 1).toDouble() + Offset(0, -18 * (1 - on));
      face(top + left * b.toDouble(), right, -up, a, 1, Color.lerp(color, Colors.black, 0.18)!, on);
      face(top + right * a.toDouble(), left, -up, b, 1, Color.lerp(color, Colors.black, 0.34)!, on);
      face(top, right, left, a, b, color, on);
    }
  }

  /// Equal groups, lit one at a time. Numbers: how many groups, and how many in each.
  void _groups() {
    final [count, each] = n;
    final across = count <= 4 ? count : (count / 2).ceil();
    final rows = (count / across).ceil();
    final wide = math.min((_s.width - 6) / across, 110.0), high = math.min((_s.height - 4) / rows, 110.0);
    for (var i = 0; i < count; i++) {
      final rect = Rect.fromLTWH((_s.width - across * wide) / 2 + i % across * wide, (_s.height - rows * high) / 2 + i ~/ across * high, wide, high).deflate(4);
      final on = _in(i + 1);
      _box(rect, Color.lerp(colors.soft, _gold, on)!, alpha: 0.4 + 0.3 * on, round: 16);
      final step = math.min(rect.width, rect.height) / 3.4;
      for (var j = 0; j < each; j++) {
        final inRow = math.min(3, each - j ~/ 3 * 3);
        final center = rect.center + Offset((j % 3 - (inRow - 1) / 2) * step, (j ~/ 3 - ((each - 1) ~/ 3) / 2) * step);
        _ball(center, step * 0.38, Color.lerp(colors.ink.withValues(alpha: 0.45), colors.main, on)!);
      }
    }
  }

  /// Two bars of the same length, each with its own fraction.
  void _twoFractions() {
    final high = math.min(64.0, _s.height / 2 - 34);
    for (var i = 0; i < 2; i++) {
      final top = _s.height / 2 * i + 26;
      _say('${n[2 * i]}/${n[2 * i + 1]}', Offset(26, top - 13), size: 17, color: i == 0 ? colors.main : colors.second);
      _bar(Rect.fromLTWH(8, top, _s.width - 16, high), n[2 * i + 1], n[2 * i] * _in(i + 1), i == 0 ? colors.main : colors.second);
    }
  }

  @override
  bool shouldRepaint(HelpPainter old) => old.at != at || old.move != move || old.answer != answer || old.colors.ink != colors.ink;
}

HelpTry _still(String kind, List<int> numbers, int at, {int frames = 5, List<String> labels = const [], List<HelpFrame>? filled}) => HelpTry(
      kind: kind, numbers: numbers, labels: labels, task: '', found: '', start: at, goal: at, frames: filled ?? List.filled(frames, const HelpFrame(say: '')));

/// The words that a drawing shows better than a symbol. Each is one still of a help picture.
final Map<String, HelpTry> wordPictures = {
  'פרבולה': _still('graph', [1, 9, 4, 1, 0, 1, 4, 9], 1, frames: 7),
  'קודקוד': _still('graph', [1, 9, 4, 1, 0, 1, 4, 9], 3, frames: 7),
  'שיעור ה-x': _still('graph', [1, 1, 3, 5, 7, 9], 3),
  'שיפוע': _still('graph', [0, 1, 4, 7, 10], 2, frames: 4),
  'רדיוס': _still('circle-slices', [5], 0, frames: 3),
  'π': _still('roll', [5], 4),
  'טרפז': _still('two-trapezoids', [8, 4, 4], 0, frames: 3),
  'מעוין': _still('rhombus', [6, 10], 0, frames: 3),
  'דלתון': _still('kite', [90, 50], 0, frames: 3),
  'מנסרה': _still('prism', [3, 4, 5], 2, frames: 3),
  'גליל': _still('cylinder', [3, 5], 2, frames: 3),
  'מעטפת': _still('unroll', [3, 5], 1, frames: 3),
  'חופפים': _still('congruent', [0], 0, frames: 3),
  'מקבילים': _still('parallel', [60, 0], 1, frames: 2),
  'חוצה זווית': _still('bisect', [60], 3, frames: 4),
  'אנך אמצעי': _still('compass', [10], 3, frames: 4, labels: ['A', 'B']),
  'פונקציה': _still('machine', [], 0, filled: const [HelpFrame(say: '', left: 3, right: 6)]),
  'f(x)': _still('machine', [], 0, filled: const [HelpFrame(say: '', left: 5, right: 7)]),
  'מקבילית': _still('parallelogram', [65], 0, frames: 1),
  'הזווית הסמוכה': _still('parallelogram', [65], 0, frames: 1),
  'הזווית הצמודה': _still('angle', [100], 0, frames: 1),
  'קטע אמצעים': _still('midsegment', [12], 2),
  'תיכון': _still('median', [10], 2, frames: 7),
  'יתר': _still('side-squares', [3, 4, 5], 3, frames: 4),
  'משולשים דומים': _still('twins', [2, 3], 1, frames: 2),
  'משוואה': _still('scales', [], 0, filled: const [HelpFrame(say: '', left: 7, right: 7)]),
  'ערך מוחלט': _still('walk', [-3, -2, -1, 0], 3, frames: 4),
  'שבר': _still('parts', [3, 4, 0], 0, frames: 1),
  'הסתברות': _still('bag', [2, 4], 2, frames: 3),
  'שטח הפנים': _still('faces', [4, 3, 2], 6, frames: 7),
  'המשוואה הריבועית': _still('graph', [0, 3, 0, -1, 0, 3], 3),
};
