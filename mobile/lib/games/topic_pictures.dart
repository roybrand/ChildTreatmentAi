part of 'help_pictures.dart';

/// The pictures of the topics that are more than one sum: shapes that are cut and moved, solids that open,
/// a graph that tells a story. They are drawn like the others, from the numbers alone.
extension _TopicPictures on HelpPainter {
  static const _red = Color(0xFFE23E57), _blue = Color(0xFF2E7BF6), _gold = HelpPainter._gold;

  void drawTopic() {
    switch (move.kind) {
      case 'hundred':
        _hundred();
      case 'fraction-area':
        _fractionArea();
      case 'plane':
        _plane();
      case 'to-rectangle':
        _toRectangle();
      case 'two-trapezoids':
        _twoTrapezoids();
      case 'roll':
        _roll();
      case 'circle-slices':
        _circleSlices();
      case 'two-angles':
        _twoAngles();
      case 'parallel':
        _parallel();
      case 'prism':
        _prism();
      case 'net':
        _net();
      case 'story-graph':
        _storyGraph();
      case 'try-line':
        _tryLine();
      case 'congruent':
        _congruent();
      case 'bars':
        _bars();
      case 'cylinder':
        _cylinder();
      case 'unroll':
        _unroll();
      case 'tile-square':
        _tileSquare();
      case 'given':
        _given();
      case 'tiles-rect':
        _tilesRect();
      case 'trick':
        _trick();
      case 'kite':
        _kite();
      case 'compass':
        _compass();
      case 'bisect':
        _bisect();
      case 'trapezoid-mid':
        _trapezoidMid();
      case 'rhombus':
        _rhombus();
    }
  }

  void _shape(List<Offset> points, Color color, {double alpha = 0.55, double edge = 3, Color? line}) {
    final path = Path()..addPolygon(points, true);
    if (alpha > 0) {
      _c.drawPath(path, _fill(color, alpha));
    }
    _c.drawPath(path, _line(line ?? color, edge));
  }

  void _dashed(Offset a, Offset b, Color color, [double width = 2.5]) {
    final long = (b - a).distance;
    for (var d = 0.0; d < long; d += 10) {
      _c.drawLine(Offset.lerp(a, b, d / long)!, Offset.lerp(a, b, math.min(1, (d + 5) / long))!, _line(color, width));
    }
  }

  static Offset _turn(Offset p, double by) => Offset(p.dx * math.cos(by) - p.dy * math.sin(by), p.dx * math.sin(by) + p.dy * math.cos(by));

  /// A direction on the screen, where y goes down and angles are still counted upwards.
  static Offset _way(double degrees) => Offset(math.cos(degrees * math.pi / 180), -math.sin(degrees * math.pi / 180));

  /// Hundred cells, a column being a tenth. Two numbers in two squares, or both of them in one.
  void _hundred() {
    final one = n[2] == 1;
    final side = math.min(_s.height - 30, one ? _s.width - 20 : (_s.width - 30) / 2);
    for (var k = 0; k < (one ? 1 : 2); k++) {
      final left = one ? (_s.width - side) / 2 : _s.width / 2 + (k == 0 ? -side - 8 : 8);
      final cell = side / 10;
      for (var i = 0; i < 100; i++) {
        final rect = Rect.fromLTWH(left + (i ~/ 10) * cell, 26 + (i % 10) * cell, cell - 1.2, cell - 1.2);
        _c.drawRect(rect, _fill(colors.soft, 0.4));
        final second = one ? i >= n[0] : k == 1;
        final place = one ? (second ? i - n[0] : i) : i;
        final many = second ? n[1] : n[0];
        if (place < many && _in(second ? 2 : 1) * many > place) {
          _c.drawRect(rect, _fill(second ? colors.second : colors.main));
        }
      }
      for (var i = 1; i < 10; i++) {
        _c.drawLine(Offset(left + i * cell - 0.6, 26), Offset(left + i * cell - 0.6, 26 + side), _line(colors.ink.withValues(alpha: 0.5), 1));
      }
      if (!one && _in(k + 1) > 0.5) {
        _say(_hundredth(n[k]), Offset(left + side / 2, 11), size: 18, color: k == 0 ? colors.main : colors.second);
      }
    }
    if (one && at > 0.5) {
      _say(at > 1.5 ? '${_hundredth(n[0])} + ${_hundredth(n[1])}' : _hundredth(n[0]), Offset(_s.width / 2, 11), size: 18, color: at > 1.5 ? colors.ink : colors.main);
    }
  }

  static String _hundredth(int v) => '${v ~/ 100}.${v % 10 == 0 ? '${v % 100 ~/ 10}' : '${v % 100}'.padLeft(2, '0')}';

  /// A fraction of a fraction: columns first, and then rows across them.
  void _fractionArea() {
    final [a, b, c, d] = n;
    final side = math.min(_s.height - 30, 200.0);
    final box = Rect.fromLTWH((_s.width - side) / 2, 24, side, side);
    _c.drawRect(box, _fill(colors.soft, 0.35));
    _c.drawRect(Rect.fromLTWH(box.left, box.top, side * a / b * _in(1), side), _fill(colors.main, 0.45));
    _c.drawRect(Rect.fromLTWH(box.left, box.top, side * a / b, side * c / d * _in(2)), _fill(_gold, _in(2)));
    for (var i = 1; i < b; i++) {
      _c.drawLine(Offset(box.left + side * i / b, box.top), Offset(box.left + side * i / b, box.top + side * _in(1)), _line(colors.main, 2.5));
    }
    for (var i = 1; i < d; i++) {
      _c.drawLine(Offset(box.left, box.top + side * i / d), Offset(box.left + side * _in(2), box.top + side * i / d), _line(colors.second, 2.5));
    }
    _c.drawRect(box, _line(colors.ink, 3));
    if (_in(1) > 0.5) {
      _say('$a/$b', Offset(box.left + side * a / b / 2, 11), size: 17, color: colors.main);
    }
    if (_in(2) > 0.5) {
      _say('$c/$d', Offset(box.left - 24, box.top + side * c / d / 2), size: 17, color: colors.second);
    }
  }

  /// The two axes, and a walk to a point: along x first and then along y. A still has the point and no walk.
  void _plane() {
    const far = 6;
    final cell = math.min(_s.width, _s.height) / (2 * far + 1);
    final zero = Offset(_s.width / 2, _s.height / 2);
    Offset spot(num x, num y) => zero + Offset(x * cell, -y * cell);
    for (var i = -far; i <= far; i++) {
      _c.drawLine(spot(i, -far), spot(i, far), _line(colors.soft.withValues(alpha: 0.5), 1));
      _c.drawLine(spot(-far, i), spot(far, i), _line(colors.soft.withValues(alpha: 0.5), 1));
    }
    _c.drawLine(spot(-far, 0), spot(far, 0), _line(colors.main, 2.5));
    _c.drawLine(spot(0, -far), spot(0, far), _line(colors.second, 2.5));
    _say('x', spot(far, 0) + const Offset(-2, -11), size: 15, color: colors.main);
    _say('y', spot(0, far) + const Offset(12, 4), size: 15, color: colors.second);
    for (var i = -far + 1; i < far; i++) {
      if (i != 0) {
        _say(_minusOf(i), spot(i, 0) + const Offset(0, 9), size: 11);
        _say(_minusOf(i), spot(0, i) + const Offset(-9, 0), size: 11);
      }
    }
    final still = move.frames.length == 1;
    final x = n[0] * (still ? 1 : _in(1)), y = n[1] * (still ? 1 : _in(2));
    if (!still) {
      _c.drawLine(zero, spot(x, 0), _line(colors.main, 6));
      _c.drawLine(spot(x, 0), spot(x, y), _line(colors.second, 6));
    }
    _ball(spot(x, y), 9, _gold);
    _c.drawCircle(spot(x, y), 9, _line(colors.ink, 2));
  }

  static String _minusOf(int v) => v < 0 ? '−${-v}' : '$v';

  /// A parallelogram whose slanted end is cut off and put on the other side.
  void _toRectangle() {
    final [b, h] = n;
    final unit = math.min((_s.width - 90) / (b + h * 0.5), (_s.height - 60) / h);
    final w = b * unit, high = h * unit, slant = high * 0.5;
    final left = (_s.width - w - slant) / 2, top = (_s.height - high) / 2 - 8;
    final away = Offset(w * _in(2), -14 * math.sin(_in(2) * math.pi));
    final cut = _in(1);
    final body = [Offset(left + slant, top), Offset(left + slant + w, top), Offset(left + w, top + high), Offset(left + slant, top + high)];
    final end = [Offset(left + slant, top), Offset(left + slant, top + high), Offset(left, top + high)];
    _shape(body, colors.second, edge: cut > 0 ? 3 : 0.01);
    _shape([for (final p in end) p + away], Color.lerp(colors.second, colors.main, cut)!, edge: cut > 0 ? 3 : 0.01);
    if (cut == 0) {
      _shape([body[0], body[1], body[2], end[2]], colors.second, alpha: 0);
    }
    _dashed(body[0], end[1], colors.ink);
    _say('$h', Offset(left + slant + 14, top + high / 2), size: 17, plate: true);
    final low = top + high + 16;
    _say('$b', Offset(at > 1.5 ? left + slant + w / 2 : left + w / 2, low), size: 17);
  }

  /// A trapezoid, and another like it upside down beside it: together a parallelogram.
  void _twoTrapezoids() {
    final [bottom, top, h] = n;
    final unit = math.min((_s.width - 60) / (bottom + top + 1), (_s.height - 66) / h);
    final high = h * unit, left = (_s.width - (bottom + top) * unit) / 2, y = (_s.height - high) / 2;
    final slant = (bottom - top) * unit / 2;
    final one = [Offset(left + slant, y), Offset(left + slant + top * unit, y), Offset(left + bottom * unit, y + high), Offset(left, y + high)];
    final two = [Offset(left + slant + top * unit, y), Offset(left + slant + (top + bottom) * unit, y), Offset(left + (bottom + top) * unit, y + high), Offset(left + bottom * unit, y + high)];
    final on = _in(1);
    if (on > 0) {
      // It turns over on its way in.
      final middle = (two[0] + two[2]) / 2;
      _shape([for (final p in two) middle + _turn(p - middle, (1 - on) * math.pi) + Offset((1 - on) * 60, 0)], colors.main, alpha: 0.55 * on * (1 - 0.6 * _in(2)), edge: 3 * on, line: colors.main.withValues(alpha: on));
    }
    _shape(one, colors.second, alpha: 0.6 + 0.3 * _in(2));
    _say('$bottom', Offset(left + bottom * unit / 2, y + high + 15), size: 17, color: colors.second);
    _say('$top', Offset(left + bottom * unit / 2, y - 14), size: 17, color: colors.second);
    if (on > 0.7) {
      _say('$top', Offset((two[2].dx + two[3].dx) / 2, y + high + 15), size: 17, color: colors.main);
      _say('$bottom', Offset((two[0].dx + two[1].dx) / 2, y - 14), size: 17, color: colors.main);
    }
    _dashed(Offset(one[0].dx, y), Offset(one[0].dx, y + high), colors.ink);
    _say('$h', Offset(one[0].dx + 13, y + high / 2), size: 16, plate: true);
  }

  /// A wheel that rolls once around, and the diameters it passes.
  void _roll() {
    const around = math.pi;
    final d = math.min((_s.width - 50) / (around + 1), _s.height * 0.42);
    final left = (_s.width - d * (around + 1)) / 2 + d / 2, ground = _s.height * 0.68;
    final gone = math.min(at, 3) + (at > 3 ? (at - 3) * (around - 3) : 0);
    final center = Offset(left + gone * d, ground - d / 2);
    _c.drawLine(Offset(left - d / 2, ground), Offset(left + d * (around + 0.5), ground), _line(colors.soft, 3));
    _c.drawLine(Offset(left, ground), Offset(left + gone * d, ground), _line(_gold, 7));
    for (var i = 0; i < 3; i++) {
      final shown = (gone - i).clamp(0.0, 1.0);
      if (shown > 0) {
        final y = ground + 16;
        _c.drawLine(Offset(left + i * d + 2, y), Offset(left + (i + shown) * d - 2, y), _line(i.isEven ? colors.main : colors.second, 5));
        if (shown == 1) {
          _say('${2 * n[0]}', Offset(left + (i + 0.5) * d, y + 15), size: 15);
        }
      }
    }
    _c.drawCircle(center, d / 2, _fill(colors.second, 0.3));
    _c.drawCircle(center, d / 2 - 2, _line(colors.second, 5));
    final spin = gone * 2;
    _c.drawLine(center - Offset(math.sin(spin), -math.cos(spin)) * (d / 2 - 4), center + Offset(math.sin(spin), -math.cos(spin)) * (d / 2 - 4), _line(colors.main, 3));
    _ball(center + Offset(-math.sin(spin), math.cos(spin)) * (d / 2 - 3), 6, _gold);
    _say('${2 * n[0]}', center, size: 16, plate: true);
  }

  /// A circle cut into thin slices that settle into a row, nearly a rectangle.
  void _circleSlices() {
    const slices = 16;
    final to = _in(2), open = _in(1);
    final r = math.min(_s.height * 0.4, _s.width / 7.2 * 2) * (1 - 0.12 * to);
    final center = Offset(_s.width / 2, _s.height / 2);
    const wide = 2 * math.pi / slices;
    final step = r * math.sin(wide / 2);
    for (var i = 0; i < slices; i++) {
      final up = i.isEven;
      // In the circle the tip is in the middle; in the row it points up and down in turn.
      final turnFrom = (i + 0.5) * wide, turnTo = up ? math.pi / 2 : -math.pi / 2;
      final tipFrom = center + Offset(math.cos(turnFrom), math.sin(turnFrom)) * 5 * open;
      final tipTo = Offset(center.dx + (i - (slices - 1) / 2) * step, center.dy + (up ? -r / 2 : r / 2));
      final tip = Offset.lerp(tipFrom, tipTo, to)!;
      var by = turnTo - turnFrom;
      while (by > math.pi) {
        by -= 2 * math.pi;
      }
      while (by < -math.pi) {
        by += 2 * math.pi;
      }
      final turn = turnFrom + by * to;
      final slice = Path()
        ..moveTo(tip.dx, tip.dy)
        ..arcTo(Rect.fromCircle(center: tip, radius: r), turn - wide / 2, wide, false)
        ..close();
      _c.drawPath(slice, _fill(open > 0 && !up ? Color.lerp(colors.second, colors.main, open)! : colors.second, 0.8));
      if (open > 0) {
        _c.drawPath(slice, _line(Colors.white, 1));
      }
    }
    if (to < 0.5) {
      _c.drawLine(center, center + Offset(r, 0), _line(colors.ink, 3));
      _say('${n[0]}', center + Offset(r / 2, -12), size: 17, plate: true);
    } else {
      final half = step * slices / 2;
      _say('${n[0]}', Offset(center.dx - half - 16, center.dy), size: 17);
      _say('${n[0]}·π', Offset(center.dx, center.dy + r / 2 + 18), size: 17);
    }
  }

  void _corner(Offset corner, double degrees, double arm, Color color, String name, double opened) {
    final other = corner + _way(degrees) * arm;
    final r = math.min(arm * 0.7, 30.0) + 8 * opened;
    _c.drawPath(
      Path()
        ..moveTo(corner.dx, corner.dy)
        ..arcTo(Rect.fromCircle(center: corner, radius: r), 0, -degrees * math.pi / 180, false)
        ..close(),
      _fill(color, 0.35 + 0.45 * opened),
    );
    _c.drawLine(corner, corner + Offset(arm, 0), _line(colors.ink, 4));
    _c.drawLine(corner, other, _line(colors.ink, 4));
    _say(name, corner + const Offset(0, 22), size: 20, color: color);
    if (opened > 0.5) {
      _say('${degrees.round()}°', corner + _way(degrees / 2) * (r + 16), size: 16, plate: true);
    }
  }

  /// Two angles, whose lines are of other lengths than their openings. Numbers: angle and arm, twice.
  void _twoAngles() {
    final still = move.frames.length == 1;
    final unit = math.min(1.0, math.min((_s.width / 2 - 22) / math.max(n[1], n[3]), (_s.height - 50) / math.max(n[1], n[3])));
    for (var k = 0; k < 2; k++) {
      final angle = n[2 * k].toDouble(), arm = n[2 * k + 1] * unit;
      // An open angle needs room on its other side too.
      final back = math.max(0.0, -_way(angle).dx) * arm;
      final middle = _s.width * (k == 0 ? 0.26 : 0.74);
      final corner = Offset(middle - (arm - back) / 2, _s.height - 46);
      _corner(corner, angle, arm, k == 0 ? colors.main : colors.second, move.labels.length > k ? move.labels[k] : '', still ? 0 : _in(1));
    }
  }

  /// Two parallel lines and one across them. Numbers: the angle, and what is asked about it.
  void _parallel() {
    final angle = n[0].toDouble(), kind = n[1];
    final still = move.frames.length == 1;
    final up = Offset(_s.width / 2 + 34 / math.tan(angle * math.pi / 180) * 1.0, _s.height * 0.32);
    final down = Offset(_s.width / 2 - 34 / math.tan(angle * math.pi / 180) * 1.0, _s.height * 0.72);
    // The crossing points lie on one line at the angle itself.
    final tilt = (down.dy - up.dy) / 2 / math.tan(angle * math.pi / 180);
    final a = Offset(_s.width / 2 + tilt, up.dy), b = Offset(_s.width / 2 - tilt, down.dy);
    void wedge(Offset corner, double from, double sweep, Color color, String words) {
      _c.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy)
          ..arcTo(Rect.fromCircle(center: corner, radius: 30), -from * math.pi / 180, -sweep * math.pi / 180, false)
          ..close(),
        _fill(color, 0.75),
      );
      _say(words, corner + _way(from + sweep / 2) * 47, size: 16, plate: true);
    }

    final name = '${n[0]}°';
    wedge(a, 0, angle, colors.second, name);
    final asked = switch (kind) { 1 => (180.0, angle), 2 => (angle, 180 - angle), _ => (0.0, angle) };
    if (still) {
      wedge(b, asked.$1, asked.$2, colors.main, '?');
    } else {
      final down = _in(1), last = _in(2);
      if (down > 0) {
        final here = Offset.lerp(a, b, down)!;
        if (kind == 1 && move.frames.length > 2) {
          wedge(here, 180 * last, angle, Color.lerp(colors.second, colors.main, down)!, name);
        } else {
          wedge(here, 0, angle, Color.lerp(colors.second, colors.main, kind == 2 ? 0 : down)!, name);
        }
      }
      if (kind == 2 && last > 0) {
        wedge(b, angle, (180 - angle) * last, colors.main, last == 1 ? '${180 - n[0]}°' : '');
      }
    }
    for (final y in [a.dy, b.dy]) {
      _c.drawLine(Offset(16, y), Offset(_s.width - 16, y), _line(colors.ink, 4));
      // The little arrows that say: parallel.
      _c.drawPath(Path()..addPolygon([Offset(_s.width - 48, y - 6), Offset(_s.width - 38, y), Offset(_s.width - 48, y + 6)], false), _line(colors.ink, 3));
    }
    final way = _way(angle);
    _c.drawLine(a + way * math.min(56, a.dy / way.dy.abs() - 2), b - way * math.min(56, (_s.height - b.dy) / way.dy.abs() - 2), _line(colors.ink, 4));
  }

  /// A prism that is filled from its triangle up. Numbers: the two sides at the right angle, and the height.
  void _prism() {
    final [a, b, h] = n;
    final unit = math.min(math.min((_s.width - 90) / (a + b * 0.45), (_s.height - 40) / (h + b * 0.4)), 30.0);
    final wide = a + b * 0.45;
    final base = Offset((_s.width - wide * unit) / 2, _s.height - 24);
    final corner = base, along = base + Offset(a * unit, 0), back = base + Offset(b * unit * 0.45, -b * unit * 0.4);
    final full = at <= 1 ? _in(1) : 1 + (h - 1) * _in(2);
    final up = Offset(0, -full * unit), top = Offset(0, -h * unit);
    final soft = colors.soft;
    for (final p in [corner, along, back]) {
      _c.drawLine(p, p + top, _line(soft, 1.5));
    }
    _shape([corner + top, along + top, back + top], soft, alpha: 0, edge: 1.5);
    _dashed(corner, back, colors.ink, 1.5);
    if (full > 0) {
      _shape([corner, along, along + up, corner + up], colors.second, alpha: 0.75, edge: 2, line: Colors.white);
      for (var k = 1; k <= full; k++) {
        _c.drawLine(corner + Offset(0, -k * unit), along + Offset(0, -k * unit), _line(Colors.white70, 1.5));
      }
    }
    _shape([corner + up, along + up, back + up], colors.main, alpha: 0.85, edge: 2, line: Colors.white);
    _say('$a', Offset((corner.dx + along.dx) / 2, base.dy + 13), size: 16);
    _say('$h', corner + top / 2 - const Offset(16, 0), size: 16);
    _say('$b', (corner + back) / 2 + up + const Offset(-10, -9), size: 15, plate: true);
  }

  /// The box of a prism, opened flat: its faces come one by one. Numbers: the three sides, and the height.
  void _net() {
    final [a, b, c, h] = n;
    // The triangle stands on its longest side, in the middle of the three rectangles.
    final tall = a * b / c;
    final unit = math.min((_s.width - 40) / (a + b + c), (_s.height - 24) / (h + 2 * tall));
    final left = (_s.width - (a + b + c) * unit) / 2, top = (_s.height - h * unit) / 2;
    final sides = [(a, 1), (c, 3), (b, 2)];
    var x = left;
    for (final (side, stage) in sides) {
      final rect = Rect.fromLTWH(x, top, side * unit, h * unit);
      final on = _in(stage);
      _c.drawRect(rect, _line(colors.soft, 1.5));
      if (on > 0) {
        final shown = Rect.fromCenter(center: rect.center, width: rect.width * on, height: rect.height * on);
        _c.drawRect(shown, _fill(stage == 1 ? colors.main : stage == 2 ? colors.second : const Color(0xFF8B6CFF), 0.75));
        _c.drawRect(shown, _line(Colors.white, 2));
      }
      _say('$side', Offset(rect.center.dx, rect.center.dy), size: math.min(16, rect.width * 0.7 + 5), color: on > 0.5 ? Colors.white : colors.ink);
      if (side == c && stage == 3) {
        final foot = x + a * a / c * unit;
        for (final up in const [true, false]) {
          final y = up ? rect.top : rect.bottom;
          final tip = Offset(foot, y + (up ? -1 : 1) * tall * unit);
          _shape([Offset(rect.left, y), Offset(rect.right, y), tip], _gold, alpha: 0.85 * _in(4), edge: 2, line: _in(4) > 0.5 ? Colors.white : colors.soft);
        }
      }
      x += side * unit;
    }
    _say('$h', Offset(left - 12, _s.height / 2), size: 16);
  }

  /// A graph that tells of something that happened. Labels: the names of the two axes, and the ball walks on it.
  void _storyGraph() {
    final still = move.frames.length == 1;
    final low = math.min(0, n.reduce(math.min)), high = math.max(1, n.reduce(math.max));
    const left = 36.0, bottom = 40.0, top = 22.0;
    final step = high - low > 24 ? 5 : high - low > 10 ? 2 : 1;
    double px(num x) => left + x / (n.length - 1) * (_s.width - left - 16);
    double py(num y) => top + (high - y) / (high - low) * (_s.height - top - bottom);
    for (var y = (low / step).ceil() * step; y <= high; y += step) {
      _c.drawLine(Offset(left, py(y)), Offset(_s.width - 10, py(y)), _line(colors.soft.withValues(alpha: 0.5), 1));
      _say(_minusOf(y), Offset(left - 14, py(y)), size: 12);
    }
    for (var x = 0; x < n.length; x++) {
      _c.drawLine(Offset(px(x), top), Offset(px(x), _s.height - bottom), _line(colors.soft.withValues(alpha: 0.5), 1));
      _say('$x', Offset(px(x), _s.height - bottom + 12), size: 14, color: !still && x == now ? colors.main : colors.ink);
    }
    _c.drawLine(Offset(left, py(0)), Offset(_s.width - 8, py(0)), _line(colors.ink, 2));
    _c.drawLine(Offset(left, top - 4), Offset(left, _s.height - bottom), _line(colors.ink, 2));
    _say(move.labels[0], Offset(_s.width / 2, _s.height - 9), size: 14, color: colors.main);
    _say(move.labels[1], const Offset(left, 8), size: 14, color: colors.second);
    _c.drawPath(Path()..addPolygon([for (final (x, y) in n.indexed) Offset(px(x), py(y))], false), _line(colors.second, 4.5));
    for (final (x, y) in n.indexed) {
      _c.drawCircle(Offset(px(x), py(y)), 4.5, _fill(colors.second));
    }
    if (!still) {
      final i = at.floor().clamp(0, n.length - 2);
      final here = Offset(px(at), py(n[i] + (n[i + 1] - n[i]) * (at - i)));
      _dashed(here, Offset(here.dx, _s.height - bottom), colors.main, 2);
      _dashed(here, Offset(left, here.dy), colors.second, 2);
      _ball(here, 11, colors.main);
      _say(_minusOf(n[now]), here + Offset(here.dx > _s.width - 50 ? -26 : 24, -10), size: 16, color: colors.main, plate: true);
    }
  }

  /// Numbers that are tried one by one in an inequality: those that fit turn to gold.
  void _tryLine() {
    final count = n.length - 1;
    final step = (_s.width - 20) / count;
    final y = _s.height * 0.55;
    _c.drawLine(Offset(6, y), Offset(_s.width - 6, y), _line(colors.ink, 3));
    for (var i = 0; i < count; i++) {
      final center = Offset(10 + (i + 0.5) * step, y);
      final tried = i == 0 ? 1.0 : _in(i);
      final fits = n[i + 1] == 1;
      final r = math.min(step * 0.42, 20.0);
      _c.drawCircle(center, r, _fill(tried > 0.5 ? (fits ? _gold : colors.soft) : Colors.white));
      _c.drawCircle(center, r, _line(tried > 0.5 && fits ? colors.main : colors.ink, 2));
      _say(_minusOf(n[0] + i), center, size: math.min(16, r * 0.95), color: tried > 0.5 && fits ? Colors.black : colors.ink);
      if (i == now) {
        _shape([center + Offset(0, -r - 6), center + Offset(-8, -r - 22), center + Offset(8, -r - 22)], colors.main, alpha: 1);
      }
    }
  }

  /// Two triangles with their equal parts marked, and one that goes and covers the other.
  void _congruent() {
    final kind = n[0], letters = move.labels.length == 6;
    final wide = math.min(_s.width * 0.4, 150.0), high = math.min(_s.height * 0.55, wide * 0.8);
    final one = [Offset(0, high), Offset(wide, high), Offset(wide * 0.34, 0)];
    final to = Offset(_s.width * 0.25 - wide / 2, (_s.height - high) / 2);
    final from = Offset(_s.width * 0.75 - wide / 2, (_s.height - high) / 2);
    // The second one starts a little turned, and straightens on its way.
    final gone = math.min(1.0, at / (move.frames.length - 1));
    final turn = (1 - gone) * 0.42;
    final middle = Offset(wide / 2, high / 2);
    List<Offset> two() => [for (final p in one) Offset.lerp(from, to, gone)! + middle + _turn(p - middle, turn)];
    final first = [for (final p in one) to + p], second = two();
    _shape(first, colors.second);
    _shape(second, colors.main, alpha: 0.45);
    void tick(Offset a, Offset b, int many) {
      final mid = (a + b) / 2, way = (b - a) / (b - a).distance, across = Offset(-way.dy, way.dx) * 8;
      for (var i = 0; i < many; i++) {
        final at = mid + way * (i - (many - 1) / 2) * 6;
        _c.drawLine(at - across, at + across, _line(colors.ink, 3));
      }
    }

    void corner(List<Offset> t, int i, int many) {
      final p = t[i], a = t[(i + 1) % 3] - p, b = t[(i + 2) % 3] - p;
      final from = math.atan2(a.dy, a.dx);
      var sweep = math.atan2(b.dy, b.dx) - from;
      if (sweep > math.pi) sweep -= 2 * math.pi;
      if (sweep < -math.pi) sweep += 2 * math.pi;
      for (var k = 0; k < many; k++) {
        _c.drawArc(Rect.fromCircle(center: p, radius: 20 + k * 6), from, sweep, false, _line(colors.ink, 3));
      }
    }

    for (final t in [first, if (gone < 0.98) second]) {
      if (kind == 0 || kind == 3) {
        tick(t[0], t[1], 1);
        tick(t[1], t[2], 2);
        tick(t[2], t[0], 3);
      } else if (kind == 1) {
        tick(t[0], t[1], 1);
        tick(t[2], t[0], 2);
        corner(t, 0, 1);
      } else {
        tick(t[0], t[1], 1);
        corner(t, 0, 1);
        corner(t, 1, 2);
      }
    }
    if (letters) {
      for (final (k, t) in [first, second].indexed) {
        final middle = (t[0] + t[1] + t[2]) / 3;
        for (var i = 0; i < 3; i++) {
          final out = (t[i] - middle) / (t[i] - middle).distance;
          _say(move.labels[k * 3 + i], t[i] + out * (k == 1 && gone > 0.5 ? -30 : 15), size: 17, color: k == 0 ? colors.second : colors.main);
        }
      }
    }
  }

  /// A chart of four columns. Numbers: the heights, and then which are looked at, one after another.
  void _bars() {
    final heights = n.take(4).toList(), order = n.skip(4).toList();
    final high = heights.reduce(math.max);
    const left = 30.0, top = 14.0;
    final bottom = _s.height - 30;
    final step = high > 24 ? 5 : high > 8 ? 2 : 1;
    final to = (high / step).ceil() * step;
    double py(num v) => bottom - v / to * (bottom - top);
    for (var v = 0; v <= to; v += step) {
      _c.drawLine(Offset(left, py(v)), Offset(_s.width - 4, py(v)), _line(colors.soft.withValues(alpha: 0.6), 1));
      _say('$v', Offset(left - 13, py(v)), size: 12);
    }
    final wide = (_s.width - left - 8) / 4;
    for (var i = 0; i < 4; i++) {
      final stage = order.indexOf(i) + 1;
      final on = stage > 0 && move.frames.length > 1 ? _in(stage) : 0.0;
      final bar = Rect.fromLTRB(left + i * wide + wide * 0.18, py(heights[i]), left + (i + 1) * wide - wide * 0.18, bottom);
      _box(bar, Color.lerp(i.isEven ? colors.second : colors.second.withValues(alpha: 0.75), colors.main, on)!, round: 6);
      _say(move.labels[i], Offset(bar.center.dx, bottom + 14), size: 13);
      if (on > 0.5) {
        _dashed(Offset(left, bar.top), bar.topLeft, colors.main, 2);
        _say('${heights[i]}', bar.topCenter + const Offset(0, 14), size: 17, color: Colors.white);
      }
    }
    _c.drawLine(Offset(left, bottom), Offset(_s.width - 4, bottom), _line(colors.ink, 2.5));
  }

  void _can(Offset base, double r, double high, Color color, {double alpha = 0.7}) {
    final flat = r * 0.32;
    final body = Path()
      ..moveTo(base.dx - r, base.dy - high)
      ..lineTo(base.dx - r, base.dy)
      ..arcTo(Rect.fromCenter(center: base, width: 2 * r, height: 2 * flat), math.pi, -math.pi, false)
      ..lineTo(base.dx + r, base.dy - high)
      ..close();
    _c.drawPath(body, _fill(color, alpha));
    _c.drawOval(Rect.fromCenter(center: base - Offset(0, high), width: 2 * r, height: 2 * flat), _fill(Color.lerp(color, Colors.white, 0.4)!));
  }

  /// A cylinder that fills from its circle up. Numbers: the radius and the height.
  void _cylinder() {
    final [q, h] = n;
    final unit = math.min((_s.width - 90) / (2 * q), (_s.height - 24) / (h + q * 0.64));
    final r = q * unit, flat = r * 0.32;
    final base = Offset(_s.width / 2, _s.height - 8 - flat);
    final full = at <= 1 ? _in(1) : 1 + (h - 1) * _in(2);
    _can(base, r, full * unit, colors.second);
    for (var k = 1; k < full; k++) {
      _c.drawArc(Rect.fromCenter(center: base - Offset(0, k * unit), width: 2 * r, height: 2 * flat), 0, math.pi, false, _line(Colors.white70, 1.5));
    }
    final up = Offset(0, -h * unit);
    _c.drawLine(base + Offset(-r, 0), base + Offset(-r, 0) + up, _line(colors.ink, 2));
    _c.drawLine(base + Offset(r, 0), base + Offset(r, 0) + up, _line(colors.ink, 2));
    _c.drawOval(Rect.fromCenter(center: base + up, width: 2 * r, height: 2 * flat), _line(colors.ink, 2));
    final lid = base - Offset(0, full * unit);
    _c.drawLine(lid, lid + Offset(r, 0), _line(colors.main, 3));
    _say('$q', lid + Offset(r / 2, -10), size: 15, color: colors.main, plate: true);
    _say('$h', base + up / 2 + Offset(r + 16, 0), size: 17);
  }

  /// The side of a cylinder, opened until it is a rectangle. Numbers: the radius and the height.
  void _unroll() {
    final [q, h] = n;
    final around = 2 * math.pi * q;
    final unit = math.min((_s.width - 46) / around, (_s.height - 60) / h);
    final high = math.max(h * unit, 34.0), wide = around * unit, r = q * unit;
    final open = (_in(1) * 0.55 + _in(2) * 0.45);
    final y = (_s.height - high) / 2 + 6;
    final flat = r * 0.32;
    if (open == 0) {
      _can(Offset(_s.width / 2, y + high), r, high, colors.second, alpha: 0.85);
    } else {
      // What is open lies flat, and what is not is still round.
      final left = (_s.width - wide) / 2;
      _c.drawRect(Rect.fromLTWH(left, y, wide * open, high), _fill(colors.second, 0.75));
      _c.drawRect(Rect.fromLTWH(left, y, wide * open, high), _line(colors.ink, 2));
      if (open < 1) {
        final rest = r * math.max(0.25, 1 - open);
        _can(Offset(left + wide * open, y + high), rest, high, colors.main, alpha: 0.9);
      } else {
        _say('${2 * q}·π', Offset(_s.width / 2, y + high + 18), size: 18, color: colors.main);
      }
    }
    _say('$h', Offset(open == 0 ? _s.width / 2 - r - 16 : (_s.width - wide) / 2 - 12, y + high / 2), size: 17);
    if (open == 0) {
      _c.drawOval(Rect.fromCenter(center: Offset(_s.width / 2, y), width: 2 * r, height: 2 * flat), _line(colors.main, 3));
    }
  }

  /// A square whose area is k·k·m, made of k by k squares whose area is m.
  void _tileSquare() {
    final [k, m] = n;
    final side = math.min(_s.width - 90, _s.height - 44), cell = side / k;
    final box = Rect.fromLTWH((_s.width - side) / 2, 8, side, side);
    final cut = _in(1), along = _in(2);
    _c.drawRect(box, _fill(colors.second, 0.5));
    for (var i = 0; i < k; i++) {
      for (var j = 0; j < k; j++) {
        if (cut > 0) {
          final tile = Rect.fromLTWH(box.left + i * cell, box.top + j * cell, cell, cell).deflate(2);
          _box(tile, (i + j).isEven ? colors.second : colors.main, alpha: 0.85 * cut, round: 4, edge: false);
          if (cut > 0.5) {
            _say('$m', tile.center, size: math.min(18, cell * 0.5), color: Colors.white);
          }
        }
      }
    }
    _c.drawRect(box, _line(colors.ink, 3));
    if (cut < 0.5) {
      _say('${k * k * m}', box.center, size: 26, color: Colors.white);
    }
    final y = box.bottom + 9;
    if (along > 0) {
      _c.drawLine(Offset(box.left, y), Offset(box.left + side * along, y), _line(_gold, 6));
      for (var i = 0; i < k; i++) {
        if (along * k > i + 0.6) {
          _say('√$m', Offset(box.left + (i + 0.5) * cell, y + 14), size: 15);
        }
      }
    } else {
      _say('√${k * k * m}', Offset(box.center.dx, y + 10), size: 17);
    }
  }

  /// Balls of two sizes and two colours. The small ones leave, and then only the red ones are lit.
  void _given() {
    final [bigRed, bigBlue, smallRed, smallBlue] = n;
    final most = math.max(bigRed + bigBlue, smallRed + smallBlue);
    final step = math.min(44.0, (_s.width - 16) / most);
    final gone = _in(1), lit = _in(2);
    for (final (row, red, blue, size) in [(0, bigRed, bigBlue, 0.46), (1, smallRed, smallBlue, 0.27)]) {
      final left = (_s.width - step * (red + blue)) / 2;
      final y = _s.height * (row == 0 ? 0.33 : 0.72);
      for (var i = 0; i < red + blue; i++) {
        final isRed = i < red;
        final alpha = row == 1 ? 1 - 0.82 * gone : isRed ? 1.0 : 1 - 0.55 * lit;
        final center = Offset(left + (i + 0.5) * step, y - (row == 0 && isRed ? 8 * lit : 0));
        _ball(center, step * size, isRed ? _red : _blue, alpha);
        if (row == 0 && isRed && lit > 0) {
          _c.drawCircle(center, step * size + 2, _line(_gold.withValues(alpha: lit), 3.5));
        }
      }
      if (row == 0 && gone > 0) {
        _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(math.max(2, left - 6), y - step * 0.5 - 14, math.min(_s.width - 2, left + step * (red + blue) + 6), y + step * 0.5 + 8), const Radius.circular(16)),
            _line(colors.ink.withValues(alpha: gone), 2.5));
      }
    }
  }

  /// x² with p of x on one side and q of x on the other, and the corner that is left between them.
  void _tilesRect() {
    final [p, q] = n;
    const x = 6.0;
    final across = x + math.min(q, 9) * 0.62, down = x + math.min(p, 9) * 0.62;
    final unit = math.min((_s.width - 60) / across, (_s.height - 32) / down);
    final left = (_s.width - across * unit) / 2 + 10, top = (_s.height - down * unit) / 2 + 8;
    final side = x * unit, right = (across - x) * unit, low = (down - x) * unit;
    void piece(Rect rect, Color color, String name, double on, int cutsX, int cutsY) {
      if (on <= 0) {
        _c.drawRect(rect, _line(colors.soft, 1.5));
        return;
      }
      _c.drawRect(rect, _fill(color, 0.8 * on));
      for (var i = 1; i < cutsX; i++) {
        _c.drawLine(Offset(rect.left + rect.width * i / cutsX, rect.top), Offset(rect.left + rect.width * i / cutsX, rect.bottom), _line(Colors.white70, 1));
      }
      for (var i = 1; i < cutsY; i++) {
        _c.drawLine(Offset(rect.left, rect.top + rect.height * i / cutsY), Offset(rect.right, rect.top + rect.height * i / cutsY), _line(Colors.white70, 1));
      }
      _c.drawRect(rect, _line(Colors.white, 2.5));
      if (on > 0.5) {
        _say(name, rect.center, size: 17, plate: true);
      }
    }

    piece(Rect.fromLTWH(left, top, side, side), colors.second, 'x²', 1, 1, 1);
    piece(Rect.fromLTWH(left, top + side, side, low), colors.main, '$p·x', _in(1), 1, p);
    piece(Rect.fromLTWH(left + side, top, right, side), const Color(0xFF8B6CFF), '$q·x', _in(2), q, 1);
    piece(Rect.fromLTWH(left + side, top + side, right, low), _gold, '${p * q}', _in(3), q, p);
    _say('x', Offset(left + side / 2, top - 11), size: 16);
    _say('x', Offset(left - 13, top + side / 2), size: 16);
    if (_in(1) > 0.5) {
      _say('$p', Offset(left - 14, top + side + low / 2), size: 16, color: colors.main);
    }
    if (_in(2) > 0.5) {
      _say('$q', Offset(left + side + right / 2, top - 11), size: 16, color: const Color(0xFF8B6CFF));
    }
  }

  /// A trick with a number that nobody knows: it is in a bag, and what is added is seen as coins.
  void _trick() {
    final [a, b] = n;
    final bags = now == 0 ? 1 : now < 3 ? a : now == 3 ? 1 : 0;
    final coins = now < 2 ? 0 : now == 2 ? a * b : b;
    final size = math.min(56.0, (_s.width - 20) / math.max(1, a) - 8);
    final left = (_s.width - bags * (size + 8)) / 2;
    for (var i = 0; i < bags; i++) {
      final box = Rect.fromLTWH(left + i * (size + 8) + 4, _s.height * 0.14, size, size);
      final sack = Path()
        ..moveTo(box.left + size * 0.34, box.top + size * 0.2)
        ..quadraticBezierTo(box.left - size * 0.1, box.bottom, box.left + size * 0.3, box.bottom)
        ..lineTo(box.right - size * 0.3, box.bottom)
        ..quadraticBezierTo(box.right + size * 0.1, box.bottom, box.right - size * 0.34, box.top + size * 0.2)
        ..close();
      _c.drawPath(sack, _fill(colors.second));
      _c.drawLine(box.topLeft + Offset(size * 0.26, size * 0.2), box.topRight + Offset(-size * 0.26, size * 0.2), _line(colors.main, 5));
      _say('n', box.center + Offset(0, size * 0.14), size: size * 0.42, color: Colors.white);
    }
    final row = math.min(10, math.max(1, coins));
    final r = math.min(13.0, (_s.width - 20) / row / 2.3);
    for (var i = 0; i < coins; i++) {
      final inRow = math.min(row, coins - i ~/ row * row);
      final center = Offset(_s.width / 2 + (i % row - (inRow - 1) / 2) * r * 2.3, _s.height * 0.62 + (i ~/ row) * r * 2.3);
      _ball(center, r, _gold);
    }
  }

  /// A kite that is folded along its dashed diagonal. Numbers: the angles at its two ends.
  void _kite() {
    final top = n[0] * math.pi / 360, low = n[1] * math.pi / 360;
    // The half of the width is one; the two ends are as far as their angles say.
    final up = 1 / math.tan(top), down = 1 / math.tan(low);
    final unit = math.min((_s.height - 44) / (up + down), (_s.width - 70) / 2);
    final center = Offset(_s.width / 2, (_s.height - (up + down) * unit) / 2 + up * unit);
    final a = center - Offset(0, up * unit), c = center + Offset(0, down * unit);
    final fold = math.cos(math.min(1.0, at / (move.frames.length - 1)) * math.pi);
    final b = center + Offset(unit, 0), d = center - Offset(unit * fold, 0);
    _shape([a, b, c], colors.second);
    _shape([a, d, c], colors.main);
    _dashed(a, c, colors.ink, 3);
    _say('A', a - const Offset(0, 12), size: 17);
    _say('C', c + const Offset(0, 12), size: 17);
    _say('B', b + const Offset(14, 0), size: 17, color: colors.second);
    _say('D', fold < -0.5 ? d - const Offset(20, 0) : d - const Offset(14, 0), size: 17, color: colors.main);
  }

  void _compassAt(Offset foot, Offset tip) {
    final top = (foot + tip) / 2 - Offset(0, math.max(40, (tip - foot).distance * 0.55));
    _c.drawLine(top, foot, _line(colors.ink.withValues(alpha: 0.7), 4));
    _c.drawLine(top, tip, _line(colors.ink.withValues(alpha: 0.7), 4));
    _ball(top, 6, _gold);
    _ball(tip, 4, colors.main);
  }

  /// The middle of a segment, found with a compass: an arc from each end, and a line through where they meet. The
  /// dashed lines are the opening of the compass: all of one arc is as far from its end. With a second number there is
  /// one frame more, of a point on the line that is as far from both ends.
  void _compass() {
    final half = math.min(_s.width * 0.26, _s.height * 0.42), y = _s.height / 2;
    final a = Offset(_s.width / 2 - half, y), b = Offset(_s.width / 2 + half, y);
    final r = half * 1.28;
    const wide = 1.35;
    for (final (i, p, from) in [(1, a, -wide), (2, b, math.pi + wide)]) {
      final on = _in(i);
      if (on > 0) {
        final sweep = (i == 1 ? 1 : -1) * 2 * wide * on;
        _c.drawArc(Rect.fromCircle(center: p, radius: r), from, sweep, false, _line(i == 1 ? colors.main : colors.second, 3));
        if (on < 1) {
          _compassAt(p, p + Offset(math.cos(from + sweep), math.sin(from + sweep)) * r);
        }
      }
    }
    final reach = math.sqrt(r * r - half * half), line = _in(3);
    final up = Offset(_s.width / 2, y - reach), low = Offset(_s.width / 2, y + reach);
    final point = n.length > 1 ? _in(4) : 0.0;
    final opening = 1 - point;
    for (final (i, p, color) in [(1, a, colors.main), (2, b, colors.second)]) {
      if (_in(i) == 1 && opening > 0) {
        final side = i == 1 ? 1 : -1;
        for (final to in [up, low, if (at < 2) for (final turn in [-0.3, 0.3]) p + Offset(side * math.cos(turn), math.sin(turn)) * r]) {
          _dashed(p, to, color.withValues(alpha: 0.75 * opening), 2);
        }
      }
    }
    if (point > 0) {
      final p = Offset(_s.width / 2, 12);
      _c.drawLine(up, p, _line(_gold, 5));
      _c.drawLine(a, Offset.lerp(a, p, point)!, _line(colors.main, 4));
      _c.drawLine(b, Offset.lerp(b, p, point)!, _line(colors.second, 4));
      _ball(p, 7, colors.ink);
      _say('P', p + const Offset(18, 2), size: 18);
      if (point == 1) {
        for (final (end, away) in [(a, -1), (b, 1)]) {
          _say('${n[1]}', (end + p) / 2 + Offset(16.0 * away, -8), size: 17, plate: true);
        }
      }
    }
    if (line > 0) {
      _c.drawLine(up - const Offset(0, 14), Offset.lerp(up, low, line)! + Offset(0, 14 * line), _line(_gold, 5));
      _c.drawRect(Rect.fromLTWH(_s.width / 2, y - 12, 12, 12), _line(colors.ink, 2));
    }
    _c.drawLine(a, b, _line(colors.ink, 4));
    if (_in(2) == 1) {
      _ball(up, 5, colors.ink);
      _ball(low, 5, colors.ink);
    }
    _ball(a, 6, colors.main);
    _ball(b, 6, colors.second);
    _say(move.labels[0], a - const Offset(16, 0), size: 18, color: colors.main);
    _say(move.labels[1], b + const Offset(16, 0), size: 18, color: colors.second);
  }

  /// An angle cut in two with a compass.
  void _bisect() {
    final angle = n[0].toDouble();
    final long = math.min(_s.height - 46, _s.width * 0.62);
    final corner = Offset(angle > 90 ? _s.width * 0.45 : _s.width * 0.18, _s.height - 24);
    final one = _way(0), two = _way(angle), middle = _way(angle / 2);
    final r = long * 0.42;
    final first = _in(1), arcs = _in(2), line = _in(3);
    if (line > 0) {
      _c.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy)
          ..arcTo(Rect.fromCircle(center: corner, radius: 34), 0, -angle / 2 * math.pi / 180, false)
          ..close(),
        _fill(colors.main, 0.5 * line),
      );
      _c.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy)
          ..arcTo(Rect.fromCircle(center: corner, radius: 34), -angle / 2 * math.pi / 180, -angle / 2 * math.pi / 180, false)
          ..close(),
        _fill(colors.second, 0.5 * line),
      );
    }
    _c.drawLine(corner, corner + one * long, _line(colors.ink, 4));
    _c.drawLine(corner, corner + two * long, _line(colors.ink, 4));
    if (first > 0) {
      _c.drawArc(Rect.fromCircle(center: corner, radius: r), 0.1, -(angle * math.pi / 180 + 0.2) * first, false, _line(colors.second, 3));
    }
    final p = corner + one * r, q = corner + two * r;
    final half = angle / 2 * math.pi / 180;
    final open = r * math.sin(half) * 2 * 0.85 + 8;
    final meet = corner + middle * (r * math.cos(half) + math.sqrt(math.max(0, open * open - math.pow(r * math.sin(half), 2))));
    if (arcs > 0) {
      for (final (i, from) in [p, q].indexed) {
        final to = math.atan2(meet.dy - from.dy, meet.dx - from.dx);
        _c.drawArc(Rect.fromCircle(center: from, radius: open), to - 0.4, 0.8 * arcs, false, _line(i == 0 ? colors.main : colors.second, 3));
      }
    }
    if (arcs == 1) {
      // The opening of the compass, the same from both points.
      _dashed(p, meet, colors.main, 2);
      _dashed(q, meet, colors.second, 2);
      _ball(meet, 5, colors.ink);
    }
    if (line > 0) {
      _c.drawLine(corner, corner + middle * long * line, _line(_gold, 5));
    }
    if (first == 1) {
      _ball(p, 5, colors.ink);
      _ball(q, 5, colors.ink);
    }
    _say(line > 0.5 ? '${_halfOf(n[0])}°' : '${n[0]}°', corner + _way(line > 0.5 ? angle / 4 : angle / 2) * (long * 0.86), size: 16, plate: true);
  }

  static String _halfOf(int v) => v.isEven ? '${v ~/ 2}' : '${v ~/ 2}.5';

  /// A line that goes up a trapezoid, from one base to the other, and shortens evenly. Numbers: the bases.
  void _trapezoidMid() {
    final [low, top] = n;
    final unit = (_s.width - 80) / low;
    final high = _s.height - 60, y = 28.0, middle = _s.width / 2;
    Offset edge(double up, double side) => Offset(middle + side * (low + (top - low) * up) / 2 * unit, y + high * (1 - up));
    _shape([edge(0, -1), edge(1, -1), edge(1, 1), edge(0, 1)], colors.second, alpha: 0.3);
    final up = at / (move.frames.length - 1);
    final here = low + (top - low) * up;
    _dashed(edge(0.5, -1), edge(0.5, 1), colors.ink, 1.5);
    _c.drawLine(edge(up, -1), edge(up, 1), _line(now == move.goal ? _gold : colors.main, 7));
    _say(HelpPainter._short(here), Offset(middle, y + high * (1 - up) - (up > 0.9 ? -16 : 15)), size: 18, color: colors.main, plate: true);
    _say('$low', Offset(middle, y + high + 16), size: 17);
    _say('$top', Offset(middle, y - 14), size: 17);
  }

  /// A rhombus with its diagonals, and the rectangle around it. Numbers: the diagonals.
  void _rhombus() {
    final [d, e] = n;
    final unit = math.min((_s.width - 80) / math.max(d, e), (_s.height - 40) / math.min(d, e));
    final w = math.max(d, e) * unit / 2, h = math.min(d, e) * unit / 2;
    final c = Offset(_s.width / 2, _s.height / 2 - 6);
    final box = Rect.fromCenter(center: c, width: 2 * w, height: 2 * h);
    final around = _in(1), half = _in(2);
    if (around > 0) {
      _c.drawRect(box, _fill(colors.main, 0.35 * around));
      _c.drawRect(box, _line(colors.main.withValues(alpha: around), 3));
    }
    _shape([c - Offset(0, h), c + Offset(w, 0), c + Offset(0, h), c - Offset(w, 0)], half > 0 ? _gold : colors.second, alpha: 0.75, line: colors.ink);
    _dashed(c - Offset(w, 0), c + Offset(w, 0), colors.ink);
    _dashed(c - Offset(0, h), c + Offset(0, h), colors.ink);
    _say('${math.max(d, e)}', Offset(c.dx, box.bottom + 14), size: 17);
    _say('${math.min(d, e)}', Offset(box.left - 15, c.dy), size: 17);
  }
}
