import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart' show Clocked, scatter, star;
import '../home/look.dart';
import '../strings.dart';
import '../widgets/crisis_button.dart';
import 'quest_book.dart';

/// What stands in the kingdom, each from the light with its number. The first ones come quickly, so the first evening
/// already has something to show. What was built stays.
const kingdomAt = [1, 4, 8, 13, 19, 26, 34, 44, 56, 70, 86, 104];

/// How many things were built with [lights].
int kingdomBuilt(int lights) => kingdomAt.where((n) => n <= lights).length;

/// The land that the learner's answers brought back to light. It starts as a dark valley. Every answer that was found
/// in the adventure is one light in it, for good.
class KingdomPainter extends CustomPainter {
  KingdomPainter({required this.lights, required this.clock, this.fresh = false, this.bridge}) : super(repaint: clock);

  final int lights;
  final ValueNotifier<double> clock;

  /// What was built last is seen being built, a moment after the picture appears.
  final bool fresh;

  /// The bridge that was repaired in the mission, plank by plank, in sixteenths.
  final List<int>? bridge;

  static const _wide = 400.0, _high = 220.0;

  @override
  bool shouldRepaint(KingdomPainter old) => old.lights != lights || old.clock != clock || old.fresh != fresh || old.bridge != bridge;

  late Canvas _c;
  late double _t, _day;

  Paint _f(Color c) => Paint()..color = c;
  Paint _l(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// A colour of the land: by night, and when the light is back.
  Color _lit(Color c) => Color.lerp(Color.lerp(c, const Color(0xFF241B52), 0.72)!, c, _day)!;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    _c = canvas;
    _t = clock.value;
    // The day breaks little by little.
    _day = math.sqrt((lights / 104).clamp(0.0, 1.0));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final k = math.max(size.width / _wide, size.height / _high);
    canvas.translate((size.width - _wide * k) / 2, size.height - _high * k);
    canvas.scale(k);
    _sky();
    _land();
    final built = kingdomBuilt(lights);
    // From the back of the valley to its front.
    for (final i in const [11, 9, 10, 7, 4, 6, 8, 2, 1, 5, 3, 0]) {
      if (i < built) {
        final (x, y) = _places[i];
        final up = fresh && i == built - 1 ? Curves.easeOutBack.transform(((_t - 8.6) / 1.1).clamp(0.0, 1.0)) : 1.0;
        _c.save();
        _c.translate(x, y);
        _c.scale(up);
        _draw(i);
        _c.restore();
      }
    }
    if (bridge case final planks?) {
      _repaired(planks);
    }
    _lanterns();
    canvas.restore();
  }

  static const _places = <(double, double)>[(206, 204), (122, 176), (66, 190), (262, 196), (322, 150), (160, 186), (40, 148), (226, 148), (350, 192), (106, 138), (200, 128), (282, 126)];

  /// The bridge of the mission, over the river, with the same planks and in the same colours. It is seen by night too.
  void _repaired(List<int> planks) {
    const left = 240.0, y = 168.0, unit = 76 / 16;
    var x = left;
    _c.drawLine(const Offset(left - 3, y + 7), const Offset(left + 79, y + 7), _l(_lit(const Color(0xFF7A5230)), 2));
    for (final (i, n) in planks.indexed) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x + 0.5, y, n * unit - 1, 7), const Radius.circular(1.5));
      _c.drawRRect(r, _f(Color.lerp(i == 0 ? const Color(0xFFD9363E) : i == 1 ? const Color(0xFF2468C9) : const Color(0xFFF2B452), Colors.black, 0.3 * (1 - _day))!));
      x += n * unit;
    }
    for (final side in const [left - 2, left + 78]) {
      _c.drawLine(Offset(side, y + 9), Offset(side, y - 11), _l(_lit(const Color(0xFF8A5A3B)), 3));
      _c.drawCircle(Offset(side, y - 13), 7, _f(const Color(0xFFFFC94D).withValues(alpha: 0.3)));
      _c.drawCircle(Offset(side, y - 13), 2.6, _f(const Color(0xFFFFE27A)));
    }
  }

  void _sky() {
    const box = Rect.fromLTWH(-200, -300, _wide + 400, _high + 300);
    _c.drawRect(
        box,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
            Color.lerp(const Color(0xFF0E0A33), const Color(0xFF4FB4F2), _day)!,
            Color.lerp(const Color(0xFF3A2A78), const Color(0xFFFFE3C4), _day)!,
          ]).createShader(const Rect.fromLTWH(0, 0, _wide, 150)));
    for (var i = 0; i < 40; i++) {
      _c.drawCircle(Offset(scatter(i, 1) * _wide, scatter(i, 2) * 100), 0.5 + scatter(i, 3), _f(Colors.white.withValues(alpha: (1 - _day) * (0.5 + 0.4 * math.sin(_t * 2 + i)))));
    }
    final sun = Offset(330, 92 - 52 * _day);
    for (var i = 3; i > 0; i--) {
      _c.drawCircle(sun, 12 + i * 8.0, _f(const Color(0xFFFFE27A).withValues(alpha: 0.05 + 0.1 * _day)));
    }
    _c.drawCircle(sun, 13, _f(Color.lerp(const Color(0xFFC9C2EE), const Color(0xFFFFD23C), _day)!));
  }

  void _land() {
    Path hill(double base, double high, double step, double from) {
      final p = Path()..moveTo(-200, 300);
      for (var x = -200.0; x <= _wide + 200; x += 8) {
        p.lineTo(x, base - high * math.sin(x / step + from));
      }
      return p
        ..lineTo(_wide + 200, 300)
        ..close();
    }

    _c.drawPath(hill(118, 16, 60, 0.4), _f(_lit(const Color(0xFF8CC9A1))));
    _c.drawPath(hill(140, 10, 74, 2.2), _f(_lit(const Color(0xFF6CC071))));
    _c.drawPath(hill(168, 7, 90, 4.1), _f(_lit(const Color(0xFF58B158))));
    // The river, down to where whoever looks stands.
    final river = Path()
      ..moveTo(244, 134)
      ..cubicTo(200, 150, 300, 166, 268, 186)
      ..cubicTo(256, 200, 236, 210, 232, 240)
      ..lineTo(292, 240)
      ..cubicTo(292, 212, 306, 200, 306, 186)
      ..cubicTo(316, 164, 226, 150, 250, 134)
      ..close();
    _c.drawPath(river, _f(_lit(const Color(0xFF58B8EE))));
    for (var i = 0; i < 5; i++) {
      final y = 150 + i * 14.0 + (_t * 5) % 14;
      _c.drawLine(Offset(268 + math.sin(i * 2) * 8, y), Offset(276 + math.sin(i * 2) * 8, y), _l(Colors.white.withValues(alpha: 0.2 + 0.4 * _day), 1.4));
    }
  }

  /// A window is always warm: somebody is home.
  void _window(Rect r) {
    _c.drawRect(r.inflate(3), _f(const Color(0xFFFFC94D).withValues(alpha: 0.25 * (1 - _day * 0.7))));
    _c.drawRect(r, _f(const Color(0xFFFFDE7A)));
  }

  void _house(Color wall, Color roof, double w, double h) {
    _c.drawRect(Rect.fromLTWH(-w / 2, -h, w, h), _f(_lit(wall)));
    _c.drawPath(Path()..addPolygon([Offset(-w * 0.62, -h), Offset(0, -h - w * 0.55), Offset(w * 0.62, -h)], true), _f(_lit(roof)));
    _c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(-w * 0.1, -h * 0.55, w * 0.22, h * 0.55), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)), _f(_lit(const Color(0xFF8A5A3B))));
    _window(Rect.fromLTWH(-w * 0.38, -h * 0.7, w * 0.18, h * 0.28));
    _window(Rect.fromLTWH(w * 0.22, -h * 0.7, w * 0.18, h * 0.28));
  }

  void _tree(double x, double y, double s, Color leaf) {
    _c.drawLine(Offset(x, y), Offset(x, y - 10 * s), _l(_lit(const Color(0xFF8A5A3B)), 3 * s));
    for (final (dx, dy, r) in const [(-5.0, -13.0, 6.0), (5.0, -13.0, 6.0), (0.0, -19.0, 7.0)]) {
      _c.drawCircle(Offset(x + dx * s, y + dy * s), r * s, _f(_lit(leaf)));
    }
  }

  void _draw(int i) {
    switch (i) {
      case 0: // A fire to sit around.
        for (var k = 3; k > 0; k--) {
          _c.drawCircle(const Offset(0, -5), k * 9.0 + math.sin(_t * 7) * 1.5, _f(const Color(0xFFFFA53D).withValues(alpha: 0.13)));
        }
        _c.drawLine(const Offset(-8, 0), const Offset(8, -3), _l(const Color(0xFF7A4A2B), 3.5));
        _c.drawLine(const Offset(8, 0), const Offset(-8, -3), _l(const Color(0xFF8A5A3B), 3.5));
        for (final (w, h, color) in const [(6.0, 17.0, Color(0xFFFF7A2E)), (3.6, 11.0, Color(0xFFFFD34D))]) {
          final tip = math.sin(_t * 9) * 2;
          _c.drawPath(
              Path()
                ..moveTo(-w, -3)
                ..quadraticBezierTo(-w, -h * 0.6, tip, -h)
                ..quadraticBezierTo(w, -h * 0.6, w, -3)
                ..close(),
              _f(color));
        }
      case 1:
        _house(const Color(0xFFFFE6C4), const Color(0xFFE8604C), 34, 22);
      case 2: // An orchard.
        for (final (x, y, s) in const [(-20.0, -4.0, 0.9), (0.0, 0.0, 1.1), (20.0, -3.0, 0.95)]) {
          _tree(x, y, s, const Color(0xFF3FA34D));
          for (var k = 0; k < 4; k++) {
            _c.drawCircle(Offset(x - 6 + k * 4, y - (12 + (k % 2) * 6) * s), 1.5, _f(const Color(0xFFFF4D5E)));
          }
        }
      case 3: // A bridge over the river.
        _c.drawArc(const Rect.fromLTWH(-28, -14, 64, 26), math.pi, math.pi, false, _l(_lit(const Color(0xFFB77B4D)), 7));
        for (var k = 0; k <= 4; k++) {
          final x = -24.0 + k * 14, y = -1 - 12 * math.sin(math.pi * (k + 0.3) / 4.6);
          _c.drawLine(Offset(x, y), Offset(x, y - 9), _l(_lit(const Color(0xFF8A5A3B)), 2));
        }
        _c.drawArc(const Rect.fromLTWH(-28, -23, 64, 26), math.pi, math.pi, false, _l(_lit(const Color(0xFF8A5A3B)), 2));
      case 4: // A windmill.
        _c.drawPath(Path()..addPolygon(const [Offset(-11, 0), Offset(-7, -34), Offset(7, -34), Offset(11, 0)], true), _f(_lit(const Color(0xFFFFF4E0))));
        _c.drawPath(Path()..addPolygon(const [Offset(-9, -34), Offset(0, -44), Offset(9, -34)], true), _f(_lit(const Color(0xFF7A5AC8))));
        _window(const Rect.fromLTWH(-2.5, -20, 5, 6));
        for (var k = 0; k < 4; k++) {
          final way = Offset.fromDirection(_t * 0.8 + k * math.pi / 2);
          _c.drawLine(const Offset(0, -34), const Offset(0, -34) + way * 22, _l(_lit(const Color(0xFF8A5A3B)), 1.6));
          _c.drawLine(const Offset(0, -34) + way * 8, const Offset(0, -34) + way * 21, _l(_lit(const Color(0xFFFF8FB3)), 6));
        }
      case 5:
        _house(const Color(0xFFD6F0FF), const Color(0xFF3D7BD9), 30, 20);
      case 6: // A wood.
        for (var k = 0; k < 6; k++) {
          _tree(-26 + k * 11.0, scatter(k, 9) * 6, 0.8 + 0.3 * scatter(k, 8), k.isEven ? const Color(0xFF2E8F5A) : const Color(0xFF5DBB4B));
        }
      case 7: // A lighthouse over the hills.
        _c.drawPath(Path()..addPolygon(const [Offset(-8, 0), Offset(-5, -44), Offset(5, -44), Offset(8, 0)], true), _f(_lit(Colors.white)));
        for (final y in const [-10.0, -25.0]) {
          _c.drawRect(Rect.fromLTWH(-7.2, y - 7, 14.4, 7), _f(_lit(const Color(0xFFFF5A6E))));
        }
        final swing = math.sin(_t * 0.6) * 0.5;
        _c.drawPath(Path()..addPolygon([const Offset(0, -49), Offset.fromDirection(math.pi + swing - 0.14, 120) + const Offset(0, -49), Offset.fromDirection(math.pi + swing + 0.14, 120) + const Offset(0, -49)], true), _f(const Color(0xFFFFF0A8).withValues(alpha: 0.25)));
        _c.drawRect(const Rect.fromLTWH(-5, -53, 10, 9), _f(const Color(0xFFFFE27A)));
        _c.drawPath(Path()..addPolygon(const [Offset(-7, -53), Offset(0, -61), Offset(7, -53)], true), _f(_lit(const Color(0xFFFF5A6E))));
      case 8: // A playground with a wheel.
        for (var k = 0; k < 8; k++) {
          final p = const Offset(0, -30) + Offset.fromDirection(_t * 0.4 + k * math.pi / 4, 24);
          _c.drawLine(const Offset(0, -30), p, _l(_lit(const Color(0xFFD9D3F5)), 1.4));
          _c.drawCircle(p + const Offset(0, 3), 4.2, _f(HSLColor.fromAHSL(1, k * 45.0, 0.85, 0.62).toColor()));
        }
        _c.drawCircle(const Offset(0, -30), 24, _l(_lit(const Color(0xFF9C8BE0)), 2.4));
        _c.drawLine(const Offset(0, -30), const Offset(-13, 0), _l(_lit(const Color(0xFF6A55B8)), 3));
        _c.drawLine(const Offset(0, -30), const Offset(13, 0), _l(_lit(const Color(0xFF6A55B8)), 3));
      case 9: // A village on the hill.
        for (final (x, wall, roof) in const [(-20.0, Color(0xFFFFD9E6), Color(0xFFC2477F)), (2.0, Color(0xFFFFF0C2), Color(0xFFE08A2E)), (23.0, Color(0xFFD9F5DC), Color(0xFF2F9E77))]) {
          _c.save();
          _c.translate(x, scatter(x.round(), 4) * 4);
          _house(wall, roof, 18, 12);
          _c.restore();
        }
      case 10: // A rainbow over all of it.
        for (var k = 0; k < 6; k++) {
          _c.drawArc(Rect.fromCircle(center: const Offset(0, 14), radius: 120 - k * 4.5), math.pi, math.pi, false, _l(HSLColor.fromAHSL(0.6, k * 52.0, 0.95, 0.66).toColor(), 4.6)..strokeCap = StrokeCap.butt);
        }
      case 11: // The castle.
        final stone = _lit(const Color(0xFFF1E9FF)), roof = _lit(const Color(0xFF8A4DE0));
        for (final (x, w, h) in const [(-26.0, 13.0, 34.0), (26.0, 13.0, 34.0), (0.0, 18.0, 52.0)]) {
          _c.drawRect(Rect.fromLTWH(x - w / 2, -h, w, h), _f(stone));
          _c.drawPath(Path()..addPolygon([Offset(x - w * 0.7, -h), Offset(x, -h - w * 1.3), Offset(x + w * 0.7, -h)], true), _f(roof));
          _window(Rect.fromLTWH(x - 2, -h + 6, 4, 7));
          final top = Offset(x, -h - w * 1.3);
          _c.drawLine(top, top + const Offset(0, -8), _l(_lit(const Color(0xFF6A55B8)), 1.2));
          _c.drawPath(Path()..addPolygon([top + const Offset(0, -8), top + Offset(8, -6 + math.sin(_t * 5 + x)), top + const Offset(0, -3)], true), _f(const Color(0xFFFFC53D)));
        }
        _c.drawRect(const Rect.fromLTWH(-22, -22, 44, 22), _f(Color.lerp(stone, const Color(0xFF6A55B8), 0.12)!));
        _c.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(-6, -14, 12, 14), topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), _f(_lit(const Color(0xFF6B4226))));
    }
  }

  /// One small light in the air for every answer, as many as can be told apart.
  void _lanterns() {
    for (var i = 0; i < math.min(lights, 150); i++) {
      final p = Offset(8 + scatter(i, 21) * (_wide - 16) + math.sin(_t * 0.5 + i) * 4, 18 + scatter(i, 22) * 170 + math.cos(_t * 0.7 + i * 2) * 4);
      final glow = 0.55 + 0.35 * math.sin(_t * 2 + i * 1.7);
      _c.drawCircle(p, 4.2, _f(const Color(0xFFFFE27A).withValues(alpha: 0.18 * glow)));
      i % 9 == 0 ? star(_c, p, 2.6, _f(const Color(0xFFFFF0A8).withValues(alpha: glow)), _t * 0.5) : _c.drawCircle(p, 1.3, _f(const Color(0xFFFFF6CF).withValues(alpha: glow)));
    }
  }
}

/// The kingdom in a frame. What was built last rises when it is first seen.
class KingdomView extends StatefulWidget {
  const KingdomView({super.key, required this.lights, this.before, this.height = 190});

  final int lights;

  /// How many lights there were before this game: with more built since, it is seen being built.
  final int? before;
  final double height;

  @override
  State<KingdomView> createState() => _KingdomViewState();
}

class _KingdomViewState extends State<KingdomView> with SingleTickerProviderStateMixin, Clocked {
  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: Strings.kingdomSeen(widget.lights, kingdomBuilt(widget.lights)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: RepaintBoundary(child: CustomPaint(painter: KingdomPainter(lights: widget.lights, clock: clock, bridge: QuestBook.bridge.value, fresh: moves && widget.before != null && kingdomBuilt(widget.before!) < kingdomBuilt(widget.lights)))),
          ),
        ),
      );
}

/// The whole kingdom on a page of its own.
class KingdomScreen extends StatelessWidget {
  const KingdomScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF1C1147),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: Text(Strings.kingdomTitle, style: play(22, color: Colors.white)),
          actions: [Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.dark(), textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Colors.white))), child: const CrisisButton())],
        ),
        body: SafeArea(
          child: ValueListenableBuilder(
            valueListenable: QuestBook.lights,
            builder: (context, lights, _) => LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      children: [
                        KingdomView(key: const ValueKey('kingdom'), lights: lights, height: math.min(box.maxHeight * 0.7, math.min(box.maxWidth, 1000) * 0.62)),
                        const SizedBox(height: 14),
                        Text(lights == 0 ? Strings.kingdomDark : Strings.kingdomLights(lights), textAlign: TextAlign.center, style: play(24, color: const Color(0xFFFFE27A))),
                        const SizedBox(height: 4),
                        const Text(Strings.kingdomKept, textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFDCE3FF), fontSize: 16, height: 1.35)),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final name in Strings.kingdomThings.take(kingdomBuilt(lights)))
                              Chip(label: Text(name, style: play(15, color: const Color(0xFF2A1700))), backgroundColor: const Color(0xFFFFE9A8), side: BorderSide.none),
                            if (QuestBook.bridge.value != null) Chip(label: Text(Strings.bridgeThing, style: play(15, color: const Color(0xFF2A1700))), backgroundColor: const Color(0xFFFFE9A8), side: BorderSide.none),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
