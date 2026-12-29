import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import 'demo_steps.dart';
import 'motion.dart';

/// Wrapping a gift, on a grid of unit squares. With two [sizes] it is the lid of a box, and the paper is
/// pulled over it by its corner. With three it is a whole box, unfolded into its six sides, and the roll of
/// paper covers each side it passes over.
///
/// The game shows what is being covered, side by side with the numbers of the question, and never says the
/// answer: that is typed or chosen under it, and checked by the server. The paper can be moved with a button
/// too, for a learner who finds dragging hard. When [solved], the ribbon goes on.
class GiftGame extends StatefulWidget {
  const GiftGame({
    super.key,
    required this.sizes,
    this.squares = false,
    this.solved = false,
    this.world,
    this.onShown,
  });

  /// Columns and rows of a lid, or length, height, and depth of a box.
  final List<int> sizes;

  /// True when the question counts squares of paper, and not square centimetres.
  final bool squares;

  /// True once the answer fits. The gift is then covered, tied, and done.
  final bool solved;
  final LessonWorld? world;

  /// Called when the learner asked to be shown how.
  final VoidCallback? onShown;

  /// Whether the numbers make a picture this game can draw.
  static bool fits(SolutionVisual? game) =>
      game != null &&
      game.kind == 'wrap' &&
      (game.numbers.length == 2 || game.numbers.length == 3) &&
      game.numbers.every((n) => n >= 1 && n <= 20);

  @override
  State<GiftGame> createState() => _GiftGameState();
}

/// One side of the box, or the lid: where it is on the sheet, in squares, and which side is opposite it.
class _Face {
  const _Face(this.x, this.y, this.cols, this.rows, this.pair);

  final int x;
  final int y;
  final int cols;
  final int rows;
  final int pair;

  bool holds(Offset at) => at.dx >= x && at.dx < x + cols && at.dy >= y && at.dy < y + rows;
}

class _GiftGameState extends State<GiftGame> {
  // How far the paper reaches over the lid, in squares.
  int _cols = 0;
  int _rows = 0;

  // The sides of the box that are covered.
  final _covered = <int>{};

  // Where the roll of paper is held, in squares.
  Offset _roll = Offset.zero;

  bool _playing = false;
  bool _shown = false;
  int _demoStep = 0;

  static const _hold = 44.0;

  bool get _isBox => widget.sizes.length == 3;

  late final List<_Face> _faces = _unfold();

  List<_Face> _unfold() {
    final n = widget.sizes;
    if (!_isBox) {
      return [_Face(0, 0, n[0], n[1], 0)];
    }
    final (a, b, c) = (n[0], n[1], n[2]);
    // Opposite sides follow each other, so covering in order covers pair after pair.
    return [
      _Face(c, c, a, b, 0),
      _Face(2 * c + a, c, a, b, 0),
      _Face(0, c, c, b, 1),
      _Face(c + a, c, c, b, 1),
      _Face(c, 0, a, c, 2),
      _Face(c, c + b, a, c, 2),
    ];
  }

  int get _sheetCols => _faces.map((f) => f.x + f.cols).reduce(math.max);
  int get _sheetRows => _faces.map((f) => f.y + f.rows).reduce(math.max);

  bool get _done =>
      widget.solved || (_isBox ? _covered.length == _faces.length : _cols == _sheetCols && _rows == _sheetRows);

  /// The paper follows the hand: over the lid up to where it is, or over the side of the box under it.
  void _moveRoll(Offset to) {
    final at = Offset(to.dx.clamp(0, _sheetCols.toDouble()), to.dy.clamp(0, _sheetRows.toDouble()));
    setState(() {
      _roll = at;
      if (_isBox) {
        final under = _faces.indexWhere((f) => f.holds(at));
        if (under >= 0 && _covered.add(under)) {
          Sfx.tick();
        }
      } else {
        final (cols, rows) = (at.dx.round(), at.dy.round());
        if (cols != _cols || rows != _rows) {
          _cols = cols;
          _rows = rows;
          Sfx.tick();
        }
      }
    });
  }

  /// One more row of the lid, or one more side of the box.
  void _more() {
    if (_done) {
      return;
    }
    setState(() {
      if (_isBox) {
        final next = [for (var i = 0; i < _faces.length; i++) i].firstWhere((i) => !_covered.contains(i));
        _covered.add(next);
        final f = _faces[next];
        _roll = Offset(f.x + f.cols / 2, f.y + f.rows / 2);
      } else {
        // A row that is only partly covered is finished first.
        if (_cols == _sheetCols || _rows == 0) {
          _rows = math.min(_rows + 1, _sheetRows);
        }
        _cols = _sheetCols;
        _roll = Offset(_cols.toDouble(), _rows.toDouble());
      }
    });
    Sfx.tick();
  }

  Future<bool> _beat() async {
    await Future<void>.delayed(const Duration(milliseconds: 750));
    return mounted && _playing;
  }

  /// Covers the gift step by step, from the start. The answer is still the learner's. It counts as being shown.
  Future<void> _showMe() async {
    if (_playing) {
      return;
    }
    setState(() {
      _playing = true;
      _shown = true;
      _demoStep = 1;
      _cols = 0;
      _rows = 0;
      _covered.clear();
      _roll = Offset.zero;
    });
    widget.onShown?.call();
    // The first row, or the first pair of sides; then all the others; then what to do with the numbers.
    for (var i = 0; i < (_isBox ? 2 : 1); i++) {
      if (!await _beat()) {
        return;
      }
      _more();
    }
    if (!await _beat()) {
      return;
    }
    setState(() => _demoStep = 2);
    while (!_done) {
      if (!await _beat()) {
        return;
      }
      _more();
    }
    if (!await _beat()) {
      return;
    }
    setState(() {
      _demoStep = 3;
      _playing = false;
    });
  }

  @override
  void didUpdateWidget(GiftGame old) {
    super.didUpdateWidget(old);
    if (widget.solved && !old.solved) {
      setState(() => _playing = false);
    }
  }

  Color get _paper => widget.world == null ? const Color(0xFFE58FB9) : Color(widget.world!.ingredientA.color);

  String get _hint => widget.solved
      ? Strings.giftDone
      : _done
          ? (widget.squares ? Strings.giftAskSquares : Strings.giftAskArea)
          : (_isBox ? Strings.giftDragBox : Strings.giftDragLid);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_hint, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        // The picture keeps its size with larger text, so the squares and their numbers stay in line.
        MediaQuery.withNoTextScaling(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                if (_isBox) _folded(),
                LayoutBuilder(builder: (context, box) => Center(child: _sheet(box.maxWidth))),
              ],
            ),
          ),
        ),
        if (!widget.solved) ...[
          if (!_isBox && _rows > 0 && _cols > 0)
            Text(
              Strings.giftCovered(_rows, _cols),
              key: const ValueKey('gift-covered'),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (!_done && !_playing)
                FilledButton.tonalIcon(
                  key: const ValueKey('gift-more'),
                  onPressed: _more,
                  icon: const Icon(Icons.add),
                  label: Text(_isBox ? Strings.giftMoreSide : Strings.giftMoreRow),
                ),
              TextButton.icon(
                key: const ValueKey('gift-show'),
                onPressed: _playing ? () => setState(() => _playing = false) : _showMe,
                icon: Icon(_playing ? Icons.pan_tool_alt_outlined : Icons.play_circle_outline),
                label: Text(_playing ? Strings.demoStop : (_shown ? Strings.demoAgain : Strings.giftShow)),
              ),
            ],
          ),
          if (_shown) ...[
            const SizedBox(height: 8),
            DemoSteps(
              steps: _isBox
                  ? const [Strings.giftShowPair, Strings.giftShowSides, Strings.giftShowAdd]
                  : [Strings.giftShowRow(_sheetCols), Strings.giftShowRows(_sheetRows), Strings.giftShowTimes],
              current: _demoStep,
            ),
          ],
        ],
      ],
    );
  }

  /// The box as it will be, folded, with the length of each edge. It is tied once the answer fits.
  Widget _folded() {
    final still = MediaQuery.of(context).disableAnimations;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.solved ? 1 : 0),
      duration: still ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, tied, _) => CustomPaint(
        key: const ValueKey('gift-box'),
        size: const Size(220, 124),
        painter: _BoxPainter(
          sizes: widget.sizes,
          paper: _done ? _paper : const Color(0xFFDDB585),
          tied: tied.clamp(0, 1.2).toDouble(),
          text: Theme.of(context).textTheme.labelLarge ?? const TextStyle(),
        ),
      ),
    );
  }

  /// The lid or the unfolded box, with the paper on it and the roll to hold.
  Widget _sheet(double width) {
    // Room around the sheet for the hand, and for the lengths along its edges.
    const margin = 30.0;
    final square = math.min(math.min((width - 2 * margin) / _sheetCols, 250 / _sheetRows), 28.0);
    final size = Size(square * _sheetCols, square * _sheetRows);
    final still = MediaQuery.of(context).disableAnimations;
    final held = _roll * square + const Offset(margin, margin);
    final edge = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface);
    String length(int n) => widget.squares ? '$n' : Strings.giftLength(n);

    return Semantics(
      label: _isBox ? Strings.giftDragBox : Strings.giftDragLid,
      child: SizedBox(
        width: size.width + 2 * margin,
        height: size.height + 2 * margin,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, face) in _faces.indexed)
              Positioned(
                key: ValueKey('face-$i'),
                left: margin + face.x * square,
                top: margin + face.y * square,
                width: face.cols * square,
                height: face.rows * square,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // A touch covers too: up to the square touched, or the whole side.
                  onTapUp: widget.solved || _playing
                      ? null
                      : (d) => _moveRoll(_isBox
                          ? Offset(face.x + face.cols / 2, face.y + face.rows / 2)
                          : Offset((d.localPosition.dx / square).ceilToDouble(), (d.localPosition.dy / square).ceilToDouble())),
                  child: TweenAnimationBuilder<Offset>(
                    tween: Tween(
                      end: widget.solved || _covered.contains(i)
                          ? Offset(face.cols.toDouble(), face.rows.toDouble())
                          : _isBox
                              ? Offset(0, face.rows.toDouble())
                              : Offset(_cols.toDouble(), _rows.toDouble()),
                    ),
                    duration: still ? Duration.zero : const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    builder: (context, reach, _) => CustomPaint(
                      painter: _FacePainter(
                        cols: face.cols,
                        rows: face.rows,
                        reach: reach,
                        paper: Color.lerp(_paper, Colors.white, face.pair * 0.22)!,
                        lit: _demoStep == 1 && _playing && face.pair == 0,
                      ),
                      child: _isBox
                          ? Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  color: Colors.white70,
                                  child: Text(
                                    '${face.cols}·${face.rows}',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87),
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            if (!_isBox) ...[
              Positioned(
                left: margin,
                width: size.width,
                top: margin + size.height + 6,
                child: Text(length(_sheetCols), style: edge, textAlign: TextAlign.center, textDirection: TextDirection.rtl),
              ),
              // On the left, away from the corner where the finished paper is held.
              Positioned(
                right: margin + size.width + 6,
                top: margin,
                height: size.height,
                child: Center(
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Text(length(_sheetRows), style: edge, textDirection: TextDirection.rtl),
                  ),
                ),
              ),
            ],
            if (widget.solved && !_isBox)
              Positioned(
                left: margin,
                top: margin,
                width: size.width,
                height: size.height,
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: still ? Duration.zero : const Duration(milliseconds: 800),
                    curve: Curves.easeInOut,
                    builder: (context, t, child) => CustomPaint(painter: _RibbonPainter(t), child: child),
                    child: const Center(
                      child: ArriveAfter(
                        after: Duration(milliseconds: 600),
                        child: Text('🎀', key: ValueKey('gift-bow'), style: TextStyle(fontSize: 46)),
                      ),
                    ),
                  ),
                ),
              ),
            if (!widget.solved && !_playing)
              Positioned(
                left: held.dx - _hold / 2,
                top: held.dy - _hold / 2,
                width: _hold,
                height: _hold,
                // Taken at once, so pulling the paper down does not scroll the page. The rest of the picture
                // still scrolls it.
                child: RawGestureDetector(
                  key: const ValueKey('gift-roll'),
                  gestures: {
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(EagerGestureRecognizer.new, (_) {}),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerMove: (e) => _moveRoll(_roll + e.localDelta / square),
                    child: Bob(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: Color.lerp(_paper, Colors.black, 0.25)!, width: 3),
                          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 2))],
                        ),
                        child: const Center(child: Text('✋', style: TextStyle(fontSize: 20))),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A side in unit squares: cardboard, with paper on it as far as it reaches. The squares show through the
/// paper, so what is covered can always be counted.
class _FacePainter extends CustomPainter {
  const _FacePainter({required this.cols, required this.rows, required this.reach, required this.paper, required this.lit});

  final int cols;
  final int rows;

  /// How many columns and rows the paper covers.
  final Offset reach;
  final Color paper;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final square = size.width / cols;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEBD3B0));
    final covered = Rect.fromLTWH(0, 0, reach.dx * square, reach.dy * square).intersect(Offset.zero & size);
    if (covered.width > 0 && covered.height > 0) {
      canvas.drawRect(covered, Paint()..color = paper);
    }
    final line = Paint()..strokeWidth = 1;
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.75);
    for (var x = 0; x < cols; x++) {
      for (var y = 0; y < rows; y++) {
        final cell = Rect.fromLTWH(x * square, y * square, square, square);
        final under = covered.contains(cell.center);
        canvas.drawRect(
          cell,
          line
            ..style = PaintingStyle.stroke
            ..color = under ? Colors.white.withValues(alpha: 0.8) : const Color(0x66946B3C),
        );
        if (under) {
          canvas.drawCircle(cell.center, square * 0.13, dot);
        }
      }
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lit ? 4 : 2
        ..color = lit ? const Color(0xFFFFB300) : const Color(0xFF8A6238),
    );
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.reach != reach || old.paper != paper || old.lit != lit;
}

/// A ribbon laid across the lid both ways, [t] of its length.
class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final ribbon = Paint()..color = const Color(0xFFFFC93C);
    final wide = math.min(size.shortestSide * 0.16, 16.0);
    canvas.drawRect(Rect.fromCenter(center: size.center(Offset.zero), width: size.width * t, height: wide), ribbon);
    canvas.drawRect(Rect.fromCenter(center: size.center(Offset.zero), width: wide, height: size.height * t), ribbon);
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.t != t;
}

/// The folded box, seen from its front corner, with its three lengths. [tied] puts the ribbon and bow on.
class _BoxPainter extends CustomPainter {
  const _BoxPainter({required this.sizes, required this.paper, required this.tied, required this.text});

  final List<int> sizes;
  final Color paper;
  final double tied;

  /// The app's own lettering: text drawn on a canvas does not take it by itself.
  final TextStyle text;

  @override
  void paint(Canvas canvas, Size size) {
    final (a, b, c) = (sizes[0].toDouble(), sizes[1].toDouble(), sizes[2].toDouble());
    // The depth goes up and to the right, drawn at half its length.
    final unit = math.min((size.width - 90) / (a + c / 2), (size.height - 44) / (b + c / 2));
    final deep = Offset(c * unit / 2, -c * unit / 2);
    final front = Rect.fromLTWH(
      (size.width - a * unit - deep.dx) / 2,
      size.height - 20 - b * unit,
      a * unit,
      b * unit,
    );
    Path quad(List<Offset> p) => Path()..addPolygon(p, true);
    final top = quad([front.topLeft, front.topLeft + deep, front.topRight + deep, front.topRight]);
    final side = quad([front.topRight, front.topRight + deep, front.bottomRight + deep, front.bottomRight]);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(paper, Colors.black, 0.45)!;
    for (final (path, shade) in [(top, 0.35), (side, -0.18), (Path()..addRect(front), 0.0)]) {
      canvas.drawPath(
        path,
        Paint()..color = shade >= 0 ? Color.lerp(paper, Colors.white, shade)! : Color.lerp(paper, Colors.black, -shade)!,
      );
      canvas.drawPath(path, line);
    }

    if (tied > 0) {
      final ribbon = Paint()..color = const Color(0xFFFFC93C);
      final half = math.min(front.width * 0.07, 7.0);
      final x = front.center.dx;
      canvas.drawRect(Rect.fromLTRB(x - half, front.top, x + half, front.top + front.height * math.min(tied, 1)), ribbon);
      canvas.drawPath(
        quad([Offset(x - half, front.top), Offset(x - half, front.top) + deep, Offset(x + half, front.top) + deep, Offset(x + half, front.top)]),
        ribbon,
      );
      final bow = TextPainter(
        text: TextSpan(text: '🎀', style: text.copyWith(fontSize: 34 * tied)),
        textDirection: TextDirection.ltr,
      )..layout();
      bow.paint(canvas, Offset(x + deep.dx / 2 - bow.width / 2, front.top + deep.dy / 2 - bow.height * 0.6));
    }

    void label(int n, Offset at) {
      final length = TextPainter(
        text: TextSpan(
          text: Strings.giftLength(n),
          style: text.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      length.paint(canvas, at - Offset(length.width / 2, length.height / 2));
    }

    label(sizes[0], Offset(front.center.dx, front.bottom + 10));
    label(sizes[1], Offset(front.left - 24, front.center.dy));
    label(sizes[2], front.bottomRight + deep / 2 + const Offset(24, 6));
  }

  @override
  bool shouldRepaint(_BoxPainter old) => old.paper != paper || old.tied != tied || old.text != text || !listEquals(old.sizes, sizes);
}
