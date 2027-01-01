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
    // On a small drawing the words are smaller too, but never too small to read.
    final k = (_s.height / 150).clamp(0.78, 1.0);
    final side = 24 * k, above = 16 * k;
    // Every line that is drawn, as points close to each other, so that no word is written over one.
    final drawn = <Offset>[];
    void trace(Offset a, Offset b) {
      final many = math.max(1, ((b - a).distance / 4).ceil());
      for (var i = 0; i <= many; i++) {
        drawn.add(Offset.lerp(a, b, i / many)!);
      }
    }

    final by = math.min((_s.width - 2 * side) / math.max(1, right - left), (_s.height - 2 * above) / math.max(1, low - top));
    final from = Offset((_s.width - (right - left) * by) / 2 - left * by, (_s.height - (low - top) * by) / 2 - top * by);
    Offset at(num x, num y) => from + Offset(x * by, y * by);
    Color colour(int i) => switch (i) { 0 => colors.main, 1 => colors.second, 2 => HelpPainter._gold, _ => colors.ink };

    // The words are written last, over everything else.
    for (final p in parts.where((p) => p[0] != 2)) {
      switch (p[0]) {
        case 0:
          final corners = [for (var i = 3; i < p.length; i += 2) at(p[i], p[i + 1])];
          _shape(corners, colour(p[1]), alpha: p[1] > 2 ? 0 : 0.3);
          for (var i = 0; i < corners.length; i++) {
            trace(corners[i], corners[(i + 1) % corners.length]);
          }
        case 1:
          final (a, b) = (at(p[2], p[3]), at(p[4], p[5]));
          trace(a, b);
          if (p[1] == 2) {
            _dashed(a, b, colors.ink, 2);
          } else {
            _c.drawLine(a, b, _line(p[1] == 1 ? colors.main : colors.ink, p[1] == 1 ? 4 : 3));
          }
        case 3:
          final (centre, r) = (at(p[1], p[2]), p[5] * by);
          final (start, turn) = (p[3] * math.pi / 180, (p[4] - p[3]) * math.pi / 180);
          _c.drawArc(Rect.fromCircle(center: centre, radius: r), start, turn, false, _line(colour(p[6]), 3.5 * k));
          for (var i = 0; i <= 8; i++) {
            drawn.add(centre + Offset.fromDirection(start + turn * i / 8, r));
          }
        case 4:
          final (a, b) = (p[3] * math.pi / 180, p[4] * math.pi / 180);
          final (one, other) = (Offset(math.cos(a), math.sin(a)) * 11 * k, Offset(math.cos(b), math.sin(b)) * 11 * k);
          final corner = at(p[1], p[2]);
          trace(corner + one, corner + one + other);
          trace(corner + other, corner + one + other);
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
    // What is known first, and then what is looked for, each in the nearest place that is free.
    final taken = <Rect>[];
    for (final asked in const [0, 1]) {
      for (final p in parts.where((p) => p[0] == 2 && (p[4] == 1 ? 1 : 0) == asked && p[3] < move.labels.length)) {
        final words = move.labels[p[3]], anchor = at(p[1], p[2]);
        final shown = asked == 1 && answer != null ? words.replaceFirst('?', answer!) : words;
        final painter = asked == 1 ? _badgeText(shown, k) : _plainText(shown, 16 * k);
        final size = asked == 1 ? Size(painter.width + 14 * k, painter.height + 6 * k) : painter.size;
        // A number of degrees belongs to an arc, and may stand on either side of it.
        final arcs = [
          if (words.contains('°'))
            for (final a in parts.where((a) => a[0] == 3)) at(a[1], a[2]) + Offset.fromDirection((a[3] + a[4]) / 2 * math.pi / 180, a[5] * by),
        ]..sort((a, b) => (a - anchor).distance.compareTo((b - anchor).distance));
        final mark = arcs.firstOrNull ?? anchor;
        final middle = _free(anchor, mark, size, drawn, taken);
        final box = Rect.fromCenter(center: middle, width: size.width, height: size.height);
        taken.add(box);
        if ((words.contains('°') || words.length > 3) && (middle - anchor).distance > 10 * k) {
          // It had to move, so a thin line shows what it belongs to.
          final near = Offset(mark.dx.clamp(box.left, box.right).toDouble(), mark.dy.clamp(box.top, box.bottom).toDouble());
          if ((near - mark).distance > 7) {
            _c.drawLine(near, mark, _line(colors.ink.withValues(alpha: 0.55), 1.4));
            _c.drawCircle(mark, 2.2, _fill(colors.ink));
          }
        }
        if (asked == 1) {
          final badge = RRect.fromRectAndRadius(box, Radius.circular(10 * k));
          _c.drawRRect(badge, _fill(answer == null ? HelpPainter._gold : _good));
          _c.drawRRect(badge, _line(Colors.white, 2));
        }
        painter.paint(_c, middle - Offset(painter.width / 2, painter.height / 2));
        painter.dispose();
      }
    }
  }

  /// The place nearest to [anchor], or to the [mark] it belongs to, where something of this size covers no line and no other word, inside the picture.
  Offset _free(Offset anchor, Offset mark, Size size, List<Offset> drawn, List<Rect> taken) {
    Offset inside(Offset p) => Offset(p.dx.clamp(size.width / 2 + 1, math.max(size.width / 2 + 1, _s.width - size.width / 2 - 1)).toDouble(),
        p.dy.clamp(size.height / 2 + 1, math.max(size.height / 2 + 1, _s.height - size.height / 2 - 1)).toDouble());
    var best = inside(anchor), least = double.infinity;
    for (var far = 0.0; far <= 64; far += 4) {
      for (var i = 0; i < (far == 0 ? 1 : 32); i++) {
        final place = inside((i.isEven ? anchor : mark) + Offset.fromDirection(i * math.pi / 16, far));
        final box = Rect.fromCenter(center: place, width: size.width, height: size.height);
        var cost = math.min((place - anchor).distance, (place - mark).distance);
        for (final t in taken) {
          final both = box.inflate(1.5).intersect(t);
          if (both.width > 0 && both.height > 0) {
            cost += 400 + both.width * both.height;
          }
        }
        cost += 9 * drawn.where(box.inflate(0.5).contains).length;
        if (cost < least) {
          (best, least) = (place, cost);
        }
      }
      if (least <= far) {
        break;
      }
    }
    return best;
  }

  TextPainter _plainText(String words, double size) => TextPainter(
        text: TextSpan(text: words, style: text.copyWith(fontSize: size, color: colors.ink, fontWeight: FontWeight.w800, height: 1.1)),
        textDirection: TextDirection.ltr,
      )..layout();

  /// What is looked for, on a badge that stands out. It turns green when it is found.
  TextPainter _badgeText(String words, double k) {
    final space = words.indexOf(' ');
    final hebrew = RegExp('[\u0590-\u05FF]').hasMatch(words);
    // After a Hebrew word comes mathematics, which is written from left to right.
    final shown = space > 0 && !RegExp('[\u0590-\u05FF]').hasMatch(words.substring(space)) && hebrew
        ? '${words.substring(0, space)} \u2066${words.substring(space + 1)}\u2069'
        : words;
    return TextPainter(
      text: TextSpan(
          text: shown, style: text.copyWith(fontSize: (words.length > 12 ? 13 : 17) * k, color: answer == null ? const Color(0xFF3A2600) : Colors.white, fontWeight: FontWeight.w900, height: 1.1)),
      textDirection: hebrew ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
  }
}
