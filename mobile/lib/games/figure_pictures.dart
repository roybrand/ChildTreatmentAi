part of 'help_pictures.dart';

/// The drawing of a question: any shape, to scale, as a list of simple parts that the server worked out from the
/// question's own numbers. The parts are listed in Figures.cs. Places are in hundredths, with y going down.
extension _FigurePictures on HelpPainter {
  static const _good = Color(0xFF1E9E5A);

  void _figure() {
    final parts = <List<int>>[];
    for (var i = 0; i < n.length;) {
      final long = switch (n[i]) { 0 => i + 2 < n.length ? 3 + 2 * n[i + 2] : n.length, 1 => 6, 2 => 5, 3 => 7, 4 => 5, 5 => 6, 6 => 6, _ => n.length };
      // A part that this version of the app does not know ends the drawing.
      if (i + long > n.length || n[i] > 6) {
        break;
      }
      parts.add(n.sublist(i, i + long));
      i += long;
    }

    // Everything fits in, with room for the words at the edges.
    var (left, top, right, low) = (double.infinity, double.infinity, double.negativeInfinity, double.negativeInfinity);
    void reach(num x, num y) {
      (left, right) = (math.min(left, x.toDouble()), math.max(right, x.toDouble()));
      (top, low) = (math.min(top, y.toDouble()), math.max(low, y.toDouble()));
    }

    for (final p in parts) {
      switch (p[0]) {
        case 0:
          for (var i = 3; i < p.length; i += 2) {
            reach(p[i], p[i + 1]);
          }
        case 1:
          reach(p[2], p[3]);
          reach(p[4], p[5]);
        case 2:
          reach(p[1], p[2]);
        case 3:
          for (var i = 0; i <= 8; i++) {
            final a = (p[3] + (p[4] - p[3]) * i / 8) * math.pi / 180;
            reach(p[1] + math.cos(a) * p[5], p[2] + math.sin(a) * p[5]);
          }
        case 5:
          reach(p[1] - p[3], p[2] - p[4]);
          reach(p[1] + p[3], p[2] + p[4]);
      }
    }
    if (!left.isFinite) {
      return;
    }
    const side = 20.0, above = 14.0;
    final by = math.min((_s.width - 2 * side) / math.max(1, right - left), (_s.height - 2 * above) / math.max(1, low - top));
    final from = Offset((_s.width - (right - left) * by) / 2 - left * by, (_s.height - (low - top) * by) / 2 - top * by);
    Offset at(num x, num y) => from + Offset(x * by, y * by);
    Color colour(int i) => switch (i) { 0 => colors.main, 1 => colors.second, 2 => HelpPainter._gold, _ => colors.ink };

    // The words are written last, over everything else.
    for (final p in parts.where((p) => p[0] != 2)) {
      switch (p[0]) {
        case 0:
          _shape([for (var i = 3; i < p.length; i += 2) at(p[i], p[i + 1])], colour(p[1]), alpha: p[1] > 2 ? 0 : 0.3);
        case 1:
          final (a, b) = (at(p[2], p[3]), at(p[4], p[5]));
          if (p[1] == 2) {
            _dashed(a, b, colors.ink, 2);
          } else {
            _c.drawLine(a, b, _line(p[1] == 1 ? colors.main : colors.ink, p[1] == 1 ? 4 : 3));
          }
        case 3:
          final (centre, r) = (at(p[1], p[2]), p[5] * by);
          final (start, turn) = (p[3] * math.pi / 180, (p[4] - p[3]) * math.pi / 180);
          _c.drawArc(Rect.fromCircle(center: centre, radius: r), start, turn, false, _line(colour(p[6]), 3.5));
        case 4:
          final (a, b) = (p[3] * math.pi / 180, p[4] * math.pi / 180);
          final (one, other) = (Offset(math.cos(a), math.sin(a)) * 11, Offset(math.cos(b), math.sin(b)) * 11);
          final corner = at(p[1], p[2]);
          _c.drawPath(
              Path()
                ..moveTo(corner.dx + one.dx, corner.dy + one.dy)
                ..relativeLineTo(other.dx, other.dy)
                ..lineTo(corner.dx + other.dx, corner.dy + other.dy),
              _line(colors.ink, 2));
        case 5:
          final oval = Rect.fromCenter(center: at(p[1], p[2]), width: 2 * p[3] * by, height: 2 * p[4] * by);
          if (p[3] == p[4] && p[3] < 100) {
            _ball(oval.center, oval.width / 2, colour(p[5]));
          } else {
            if (p[5] < 3) {
              _c.drawOval(oval, _fill(colour(p[5]), 0.3));
            }
            _c.drawOval(oval, _line(colour(p[5]), 3));
          }
        case 6:
          final (a, b) = (at(p[1], p[2]), at(p[3], p[4]));
          final way = (b - a) / math.max(1, (b - a).distance);
          final over = Offset(-way.dy, way.dx) * 6;
          for (var i = 0; i < p[5]; i++) {
            final middle = (a + b) / 2 + way * (5.0 * (i - (p[5] - 1) / 2));
            _c.drawLine(middle - over, middle + over, _line(colors.ink, 2.2));
          }
      }
    }
    for (final p in parts.where((p) => p[0] == 2)) {
      if (p[3] >= move.labels.length) {
        continue;
      }
      final words = move.labels[p[3]];
      if (p[4] == 1) {
        _asked(answer == null ? words : words.replaceFirst('?', answer!), at(p[1], p[2]));
      } else {
        _say(words, at(p[1], p[2]), size: 16);
      }
    }
  }

  /// What is looked for, on a badge that stands out. It turns green when it is found.
  void _asked(String words, Offset centre) {
    final space = words.indexOf(' ');
    final hebrew = RegExp('[\u0590-\u05FF]').hasMatch(words);
    // After a Hebrew word comes mathematics, which is written from left to right.
    final shown = space > 0 && !RegExp('[\u0590-\u05FF]').hasMatch(words.substring(space)) && hebrew
        ? '${words.substring(0, space)} \u2066${words.substring(space + 1)}\u2069'
        : words;
    final painter = TextPainter(
      text: TextSpan(
          text: shown, style: text.copyWith(fontSize: words.length > 12 ? 13 : 17, color: answer == null ? const Color(0xFF3A2600) : Colors.white, fontWeight: FontWeight.w900, height: 1.1)),
      textDirection: hebrew ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    final wide = painter.width + 14, high = painter.height + 6;
    final middle = Offset(centre.dx.clamp(wide / 2 + 1, math.max(wide / 2 + 1, _s.width - wide / 2 - 1)).toDouble(),
        centre.dy.clamp(high / 2 + 1, math.max(high / 2 + 1, _s.height - high / 2 - 1)).toDouble());
    final badge = RRect.fromRectAndRadius(Rect.fromCenter(center: middle, width: wide, height: high), const Radius.circular(10));
    _c.drawRRect(badge, _fill(answer == null ? HelpPainter._gold : _good));
    _c.drawRRect(badge, _line(Colors.white, 2));
    painter.paint(_c, middle - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }
}
