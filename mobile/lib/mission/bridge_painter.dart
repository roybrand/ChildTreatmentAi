import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart' show scatter;
import '../home/look.dart';
import '../quest/quest_painter.dart' show paintQuestHero;
import 'bridge.dart';

const plankRed = Color(0xFFD9363E), plankBlue = Color(0xFF2468C9), plankGreen = Color(0xFF1E8449), plankWood = Color(0xFFF2B452);

/// Where everything is. The bridge, and every plank on the table, are of one scale and begin at the same place, so a
/// part on the table can be seen to be as long as the same part of the bridge.
class BridgePlan {
  BridgePlan(this.size, this.step);

  final Size size;
  final BridgeStep step;

  bool get table => step == BridgeStep.compare;
  double get left => size.width * 0.14;
  double get unit => size.width * 0.72 / BridgeMission.whole;
  double get thick => (size.height * 0.085).clamp(22.0, 52.0);
  double get road => size.height * (_bench ? 0.36 : 0.5);
  double get hero => math.min(size.height * 0.2, size.width * 0.13);
  double get benchTop => size.height * 0.62;
  bool get _bench => step == BridgeStep.repair || step == BridgeStep.clue;

  /// The three planks of the note, tied up, so that only their colour is seen: how long they are, the note says.
  static const tied = [BridgeMission.green, BridgeMission.red, BridgeMission.blue];
  Rect bundle(int plank) => Rect.fromCenter(center: Offset(size.width * (0.25 + 0.25 * tied.indexOf(plank)), benchTop + (size.height - benchTop) * 0.52), width: math.min(size.width * 0.17, 130), height: (size.height - benchTop) * 0.56);

  /// Where each plank of the note belongs.
  Rect spot(int plank) => from(plank == BridgeMission.red ? 0 : plank == BridgeMission.blue ? 8 : 12, plank);

  Rect _part(double from, double top, double parts) => Rect.fromLTWH(left + from * unit, top, parts * unit, thick);

  Rect onBridge(List<int> laid, int index) => _part(laid.take(index).fold(0, (a, b) => a + b).toDouble(), road, laid[index].toDouble());
  Rect from(int start, int parts) => _part(start.toDouble(), road, parts.toDouble());
  Rect onBench(int saw, int index) => _part(index * BridgeMission.whole / saw, benchTop + size.height * 0.055, BridgeMission.whole / saw);

  /// The two planks of the comparison, and below them the place where one part of each is laid.
  Rect row(int part, [int index = 0]) => _part((index * part).toDouble(), size.height * (part == BridgeMission.blue ? 0.1 : 0.29), part.toDouble());
  Rect side(int part) => _part(0, size.height * 0.56 + (part == BridgeMission.blue ? 0 : thick + 3), part.toDouble());
}

Color plankColor(int index, int kept, int part) =>
    index >= kept ? plankWood : const {BridgeMission.red: plankRed, BridgeMission.blue: plankBlue, BridgeMission.green: plankGreen}[part]!;

/// One plank with its fraction on it, one number over the other as it is written at school.
void paintPlank(Canvas canvas, Rect r, int part, Color color, {bool label = true}) {
  final box = RRect.fromRectAndRadius(Rect.fromLTRB(r.left + 1, r.top, r.right - 1, r.bottom), Radius.circular(math.min(6, r.width / 4)));
  canvas.drawRRect(box.shift(const Offset(0, 4)), Paint()..color = Color.lerp(color, Colors.black, 0.45)!);
  canvas.drawRRect(box, Paint()..color = color);
  final grain = Paint()
    ..color = Colors.white.withValues(alpha: 0.22)
    ..strokeWidth = 1.5;
  canvas.drawLine(Offset(r.left + 5, r.top + 4), Offset(r.right - 5, r.top + 4), grain);
  if (label) {
    paintFraction(canvas, part, r.center, math.min(r.height * 0.46, r.width * 0.72), color == plankWood ? const Color(0xFF3A2200) : Colors.white);
  }
}

void paintFraction(Canvas canvas, int part, Offset at, double size, Color color) {
  TextPainter words(String s) => TextPainter(text: TextSpan(text: s, style: play(size, color: color, height: 1)), textDirection: TextDirection.ltr)..layout();
  // In the smallest whole numbers, so 12 parts of 16 are 3 of 4.
  final shared = part.gcd(BridgeMission.whole), down = BridgeMission.whole ~/ shared;
  if (down == 1) {
    final one = words('1');
    return one.paint(canvas, at - Offset(one.width / 2, one.height / 2));
  }
  final over = words('${part ~/ shared}'), under = words('$down');
  final half = math.max(over.width, under.width) / 2 + 1;
  over.paint(canvas, at - Offset(over.width / 2, over.height - size * 0.02));
  under.paint(canvas, at - Offset(under.width / 2, -size * 0.02 - 1));
  canvas.drawLine(at - Offset(half, 0), at + Offset(half, 0), Paint()
    ..color = color
    ..strokeWidth = math.max(1.2, size * 0.09));
}

/// Where Pip walks: from one place to another, in sixteenths of the bridge.
class Walk {
  const Walk(this.from, this.to, this.since);

  final double from, to, since;

  double at(double now) {
    final gone = (now - since) * 5.5, far = to - from;
    return gone >= far.abs() ? to : from + gone * far.sign;
  }

  static const home = -1.5, koko = 17.8, beside = 15.1;

  /// Where the one who runs waits, in front of Pip.
  static const ready = -0.9;
}

class BridgePainter extends CustomPainter {
  BridgePainter({required this.mission, required this.clock, required this.walk, required this.moves, this.moved, this.movedAt = 0, this.cue = false}) : super(repaint: clock);

  final BridgeMission mission;
  final ValueNotifier<double> clock;
  final Walk walk;
  final bool moves;

  /// The plank that was touched last, which drops into its place, and when that was.
  final String? moved;
  final double movedAt;

  /// Whether a hint is open, so the thing it speaks of is marked too.
  final bool cue;

  static final _pip = Look.of(LookKind.candy), _koko = Look.of(LookKind.meadow);

  late Canvas _c;
  late BridgePlan _p;
  double get _t => clock.value;

  Paint _fill(Color c) => Paint()..color = c;
  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w;

  double _drop(String key) => !moves || key != moved ? 0 : (1 - Curves.bounceOut.transform(((_t - movedAt) / 0.55).clamp(0.0, 1.0))) * -_p.size.height * 0.16;

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    _p = BridgePlan(size, mission.step);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (_p.table) {
      _table();
    } else {
      _river();
    }
    canvas.restore();
  }

  void _hero(Look look, Offset feet, {bool left = false, bool moving = false, double hop = 0, bool builder = false, bool caped = false}) {
    _c.save();
    _c.translate(feet.dx, feet.dy - hop);
    _c.scale(left ? -_p.hero : _p.hero, _p.hero);
    paintQuestHero(_c, look, _t, plain: !caped, moving: moving, run: moving ? _t * 11 : 0);
    if (builder) {
      // The helmet of a builder.
      _c.drawArc(const Rect.fromLTRB(-0.36, -1.24, 0.38, -0.56), math.pi, math.pi, true, _fill(const Color(0xFFFFC928)));
      _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.42, -0.95, 0.54, -0.87), const Radius.circular(0.04)), _fill(const Color(0xFFE0A100)));
    }
    _c.restore();
  }

  void _river() {
    final size = _p.size, w = size.width, h = size.height, road = _p.road, end = _p.left + _p.unit * BridgeMission.whole;
    _c.drawRect(Offset.zero & size, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7CCBF4), Color(0xFFE2F6FF)]).createShader(Offset.zero & size));
    for (var i = 0; i < 4; i++) {
      final x = (w * scatter(i) + _t * (4 + 3 * i)) % (w + 120) - 60, y = h * (0.05 + 0.13 * scatter(i, 2));
      for (final (dx, r) in const [(-20.0, 10.0), (-4.0, 15.0), (14.0, 11.0)]) {
        _c.drawCircle(Offset(x + dx, y), r, _fill(Colors.white.withValues(alpha: 0.75)));
      }
    }
    // Hills far away, and the kingdom behind the other side.
    _c.drawOval(Rect.fromCenter(center: Offset(w * 0.3, road + h * 0.12), width: w * 0.9, height: h * 0.42), _fill(const Color(0xFFBFE3C4)));
    _c.drawOval(Rect.fromCenter(center: Offset(w * 0.85, road + h * 0.12), width: w * 0.7, height: h * 0.5), _fill(const Color(0xFFA9D8B2)));
    // The river.
    final top = road + _p.thick + h * 0.09;
    _c.drawRect(Rect.fromLTRB(0, top, w, h), _fill(const Color(0xFF2F9BD6)));
    for (var k = 0; k < 4; k++) {
      final y = top + 10 + k * h * 0.075;
      final wave = Path()..moveTo(0, y);
      for (var x = 0.0; x <= w; x += 12) {
        wave.lineTo(x, y + math.sin(x * 0.045 + _t * 1.6 + k * 1.9) * 3);
      }
      _c.drawPath(wave, _line(Colors.white.withValues(alpha: 0.35), 2));
    }
    // The two banks.
    for (final r in [Rect.fromLTRB(-20, road, _p.left, h), Rect.fromLTRB(end, road, w + 20, h)]) {
      _c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), _fill(const Color(0xFF8C5E3C)));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.top, r.right, r.top + 14), const Radius.circular(8)), _fill(const Color(0xFF4FAE67)));
    }
    // A rope from side to side, which carries the planks.
    final rope = _line(const Color(0xFF7A5230), 3);
    _c.drawLine(Offset(_p.left, road + _p.thick + 5), Offset(end, road + _p.thick + 5), rope);

    final step = mission.step, clue = step == BridgeStep.clue, tell = step == BridgeStep.tell;
    final laid = clue ? const <int>[] : tell ? mission.laid.take(mission.kept).toList() : mission.laid;
    if (clue) {
      _note();
    }
    for (var i = 0; i < laid.length; i++) {
      paintPlank(_c, _p.onBridge(laid, i).translate(0, _drop('laid-$i')), laid[i], plankColor(i, mission.kept, laid[i]));
    }
    if (mission.step == BridgeStep.take && cue) {
      _mark(_p.onBridge(laid, laid.length - 1));
    }
    if (tell) {
      _gap(_p.from(12, BridgeMission.missing));
    } else if (!clue && mission.gap > 0) {
      _gap(_p.from(mission.length, mission.gap));
    }
    final over = mission.over;
    if (over != null) {
      // It lies on the other side, and the part that is too much is seen.
      final r = _p.from(mission.length, over).translate(0, -_p.thick - 4 + _drop('over'));
      paintPlank(_c, r, over, plankWood, label: false);
      paintFraction(_c, over, Offset(r.left + mission.gap * _p.unit / 2, r.center.dy), math.min(r.height * 0.46, mission.gap * _p.unit * 0.72), const Color(0xFF3A2200));
      final much = Rect.fromLTRB(_p.from(BridgeMission.whole, 0).left, r.top, math.min(r.right, w), r.bottom);
      _c.drawRect(much, _fill(const Color(0x66FF6B3D)));
      _dashed(much, const Color(0xFFB33A12));
    }

    final crossed = mission.step == BridgeStep.crossed, there = !moves || walk.at(_t) == walk.to;
    final glad = crossed && there && moves, runs = crossed || step == BridgeStep.cross;
    if (over == null) {
      _hero(_koko, Offset(_p.left + Walk.koko * _p.unit, road), left: true, hop: glad ? math.sin(_t * 7).abs() * _p.hero * 0.22 : 0);
    }
    final x = moves ? walk.at(_t) : walk.to;
    if (runs) {
      _hero(_pip, Offset(_p.left - 2.1 * _p.unit, road), builder: true, hop: glad ? math.sin(_t * 7 + 2).abs() * _p.hero * 0.15 : 0);
    }
    _hero(runs ? Look.current : _pip, Offset(_p.left + x * _p.unit, road), builder: !runs, caped: runs, moving: !there, left: walk.to < walk.from && !there, hop: glad ? math.sin(_t * 7 + 1).abs() * _p.hero * 0.18 : 0);
    if (tell) {
      _carried();
    }
    if (runs && mission.behind > 0) {
      // How much of the bridge is behind, over the head of the one who runs.
      final size = math.max(15.0, _p.hero * 0.3), at = Offset(_p.left + x * _p.unit, road - _p.hero * 1.35 - size);
      _c.drawCircle(at, size * 1.35, _fill(Colors.white));
      _c.drawCircle(at, size * 1.35, _line(const Color(0xFF7A1FD1), 3));
      paintFraction(_c, mission.behind, at, size, const Color(0xFF2A1E5C));
    }

    if (clue) {
      _tied();
    }
    if (mission.step == BridgeStep.repair) {
      _wood(Rect.fromLTRB(0, _p.benchTop, w, h));
      for (var i = 0; i < mission.saw; i++) {
        paintPlank(_c, _p.onBench(mission.saw, i), BridgeMission.whole ~/ mission.saw, plankWood, label: mission.saw > 1);
      }
    }
  }

  /// The bridge as the note has it: three places, each with its fraction, and the planks that are in theirs.
  void _note() {
    final out = mission.misplaced;
    for (final (i, part) in const [BridgeMission.red, BridgeMission.blue, BridgeMission.green].indexed) {
      final r = _p.spot(part);
      if (mission.placed.contains(part)) {
        paintPlank(_c, r.translate(0, _drop('spot-$part')), part, plankColor(i, 3, part));
      } else {
        _c.drawRRect(RRect.fromRectAndRadius(r.deflate(1), const Radius.circular(6)), _fill(Colors.white.withValues(alpha: 0.6)));
        _dashed(r.deflate(1), const Color(0xFF6B5FA0));
        paintFraction(_c, part, r.center, math.min(r.height * 0.46, r.width * 0.72), const Color(0xFF2A1E5C));
      }
    }
    if (out case (final plank, final spot)) {
      final r = _p.spot(spot);
      paintPlank(_c, Rect.fromLTWH(r.left, r.top - _p.thick - 4, plank * _p.unit, _p.thick).translate(0, _drop('out')), plank, plankColor(0, 3, plank), label: false);
    }
  }

  void _tied() {
    _wood(Rect.fromLTRB(0, _p.benchTop, _p.size.width, _p.size.height));
    for (final plank in BridgePlan.tied) {
      if (mission.placed.contains(plank)) {
        continue;
      }
      final held = mission.held == plank, r = _p.bundle(plank).translate(0, held ? -5 : 0), color = plankColor(0, 3, plank);
      for (var i = 0; i < 3; i++) {
        final one = Rect.fromLTWH(r.left, r.top + i * r.height / 3, r.width, r.height / 3 - 2);
        _c.drawRRect(RRect.fromRectAndRadius(one, const Radius.circular(5)), _fill(i == 1 ? Color.lerp(color, Colors.black, 0.15)! : color));
      }
      for (final x in [0.25, 0.75]) {
        _c.drawLine(Offset(r.left + r.width * x, r.top - 1), Offset(r.left + r.width * x, r.bottom), _line(const Color(0xFFE8D3A8), 4));
      }
      if (held) {
        _mark(r);
      }
    }
  }

  /// The new wood in Pip's hands, or where he put it.
  void _carried() {
    final (how, by) = mission.did ?? ('', 0);
    final top = _p.road - _p.thick - 4;
    final (double from, double y) = switch (how) {
      'on' => (by == BridgeMission.red ? 2 : 8, top),
      'under' => (by == BridgeMission.red ? 2 : 8, _p.road + _p.thick + _p.size.height * 0.1 + (moves ? 4 * math.sin(_t * 2) : 0)),
      'next' => (-BridgeMission.missing.toDouble(), top + 6),
      _ => (-2.9, _p.road - _p.hero * 1.3 - _p.thick),
    };
    var x = from;
    for (final n in mission.added) {
      paintPlank(_c, Rect.fromLTWH(_p.left + x * _p.unit, y + _drop('did'), n * _p.unit, _p.thick), n, plankWood);
      x += n;
    }
  }

  /// What is missing: an outline of its full length.
  void _gap(Rect r) {
    _c.drawRRect(RRect.fromRectAndRadius(r.deflate(1), const Radius.circular(6)), _fill(Colors.white.withValues(alpha: 0.5)));
    _dashed(r.deflate(1), const Color(0xFF7A1FD1));
    final words = TextPainter(text: TextSpan(text: '?', style: play(math.min(r.height * 0.8, r.width), color: const Color(0xFF7A1FD1), height: 1)), textDirection: TextDirection.ltr)..layout();
    words.paint(_c, r.center - Offset(words.width / 2, words.height / 2));
  }

  void _dashed(Rect r, Color color) {
    final pen = _line(color, 2.5), path = Path()..addRect(r);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        _c.drawPath(m.extractPath(d, math.min(d + 5, m.length)), pen);
      }
    }
  }

  void _mark(Rect r) => _c.drawRRect(RRect.fromRectAndRadius(r.inflate(4), const Radius.circular(9)), _line(const Color(0xFFFFC53D), 4));

  void _wood(Rect r) {
    _c.drawRect(r, _fill(const Color(0xFF5B3A23)));
    _c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + 6), _fill(const Color(0xFF7D5535)));
  }

  /// The builder's table: two planks of one length, and under them one part of each, side by side.
  void _table() {
    final size = _p.size;
    _wood(Offset.zero & size);
    for (final part in const [BridgeMission.blue, BridgeMission.green]) {
      final color = part == BridgeMission.blue ? plankBlue : plankGreen, many = BridgeMission.whole ~/ part;
      if (mission.cut.contains(part)) {
        for (var i = mission.beside.contains(part) ? 1 : 0; i < many; i++) {
          paintPlank(_c, _p.row(part, i), part, color);
        }
      } else {
        final first = _p.row(part), all = Rect.fromLTRB(first.left, first.top, _p.row(part, many - 1).right, first.bottom);
        paintPlank(_c, all, BridgeMission.whole, color, label: false);
        for (var i = 1; i < many; i++) {
          final x = _p.row(part, i).left;
          for (var y = all.top + 3; y < all.bottom - 3; y += 7) {
            _c.drawLine(Offset(x, y), Offset(x, y + 3), _line(Colors.white, 2));
          }
        }
      }
      if (mission.beside.contains(part)) {
        // The place it came from stays open.
        _dashed(_p.row(part).deflate(2), Colors.white54);
        paintPlank(_c, _p.side(part).translate(0, _drop('side-$part')), part, color);
      } else if (mission.cut.length == 2) {
        _dashed(_p.side(part).deflate(2), Colors.white70);
      }
    }
    if (mission.beside.length == 2) {
      // One line down from the end of the short one shows how much longer the other is.
      final short = _p.side(BridgeMission.green), long = _p.side(BridgeMission.blue);
      _dashed(Rect.fromLTRB(short.right, short.top, long.right, short.bottom), const Color(0xFFFFD166));
      if (mission.learned || cue) {
        _mark(long);
      }
    }
    _hero(_pip, Offset(size.width * 0.78, size.height * 0.95), left: true, builder: true, hop: mission.learned && moves ? math.sin(_t * 7).abs() * _p.hero * 0.15 : 0);
  }

  @override
  bool shouldRepaint(BridgePainter old) => true;
}
