import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart';
import 'rider.dart' show rainbow;
import 'storm_art.dart' show paintFriend;

/// How many different things can stand on the island. Each keeps its number, which is what the server holds.
const islandKinds = 18;

/// After them come the friends who were freed from the storm, one for each look.
const islandAll = islandKinds + 6;

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double wide) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = wide
  ..strokeCap = StrokeCap.round
  ..color = c;

const _wood = Color(0xFF8C5E3C), _stone = Color(0xFFE9E4F2), _shade = Color(0x26000000), _gold = Color(0xFFFFCE3D);

Path _poly(List<(double, double)> points) => Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

void _box(Canvas canvas, double l, double t, double r, double b, Color c, [double round = 2]) {
  canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(round)), _fill(c));
}

/// A body with its shadow side, so flat shapes look like they stand in the sun.
void _tower(Canvas canvas, double half, double tall, Color c) {
  _box(canvas, -half, -tall, half, 0, c);
  canvas.drawRect(Rect.fromLTRB(half * 0.25, -tall, half, 0), _fill(_shade));
}

/// One thing of the island, about 100 high, standing on the middle of the canvas.
void paintPiece(Canvas canvas, int kind, double t) {
  canvas.drawOval(const Rect.fromLTRB(-36, -8, 36, 8), _fill(const Color(0x33000000)));
  if (kind >= islandKinds) {
    paintFriend(canvas, kind - islandKinds, t);
    return;
  }
  switch (kind) {
    case 0:
      _tower(canvas, 30, 42, const Color(0xFFFFE9C9));
      _box(canvas, 12, -84, 21, -60, const Color(0xFFB96A55));
      for (var i = 0; i < 3; i++) {
        final up = (t * 0.35 + i / 3) % 1;
        canvas.drawCircle(Offset(17 + math.sin(t + i) * 4, -88 - up * 26), 4 + up * 6, _fill(Colors.white.withValues(alpha: 0.7 * (1 - up))));
      }
      canvas.drawPath(_poly([(-40, -40), (0, -80), (40, -40)]), _fill(const Color(0xFFFF6F61)));
      canvas.drawPath(_poly([(0, -80), (40, -40), (10, -40)]), _fill(_shade));
      _box(canvas, -8, -26, 8, 0, const Color(0xFF5B8DEF), 7);
      for (final x in const [-20.0, 20.0]) {
        _box(canvas, x - 6, -33, x + 6, -21, const Color(0xFFFFF27A), 3);
        canvas.drawLine(Offset(x, -33), Offset(x, -21), _line(Colors.white, 1.5));
      }
    case 1:
      canvas.drawPath(_poly([(-22, 0), (-13, -66), (13, -66), (22, 0)]), _fill(_stone));
      canvas.drawPath(_poly([(5, 0), (3, -66), (13, -66), (22, 0)]), _fill(_shade));
      canvas.drawPath(_poly([(-17, -64), (0, -84), (17, -64)]), _fill(const Color(0xFF5B8DEF)));
      _box(canvas, -7, -20, 7, 0, _wood, 7);
      canvas.save();
      canvas.translate(0, -66);
      canvas.rotate(t * 0.9);
      for (var i = 0; i < 4; i++) {
        canvas.rotate(math.pi / 2);
        canvas.drawLine(Offset.zero, const Offset(0, -38), _line(_wood, 3));
        _box(canvas, 1, -38, 12, -10, const Color(0xFFFFF6E2));
        canvas.drawLine(const Offset(6, -38), const Offset(6, -10), _line(const Color(0x668C5E3C), 1.2));
      }
      canvas.drawCircle(Offset.zero, 4.5, _fill(_gold));
      canvas.restore();
    case 2:
      canvas.drawOval(const Rect.fromLTRB(-38, -18, 38, 8), _fill(const Color(0xFFC9C2DA)));
      canvas.drawOval(const Rect.fromLTRB(-33, -18, 33, 2), _fill(const Color(0xFF58C7F3)));
      _box(canvas, -5, -46, 5, -8, _stone);
      canvas.drawOval(const Rect.fromLTRB(-20, -52, 20, -40), _fill(const Color(0xFFC9C2DA)));
      canvas.drawOval(const Rect.fromLTRB(-17, -52, 17, -43), _fill(const Color(0xFF8FE0FF)));
      for (var i = 0; i < 18; i++) {
        final way = (t * 0.8 + i / 18) % 1;
        final side = (i % 6 - 2.5) / 2.5;
        final at = Offset(side * way * 30, -50 - 4 * 34 * way * (1 - way) + way * 40);
        canvas.drawCircle(at, 2.6, _fill(Color.lerp(Colors.white, const Color(0xFF7DD8FF), way)!));
      }
    case 3:
      for (var i = 0; i < 6; i++) {
        canvas.drawArc(Rect.fromCircle(center: const Offset(0, -2), radius: 62 - i * 6.5), math.pi, math.pi, false, _line(rainbow(i / 6.6), 6.8)..strokeCap = StrokeCap.butt);
      }
      for (final side in const [-1.0, 1.0]) {
        for (final (x, y, r) in const [(-11.0, 0.0, 10.0), (0.0, -6.0, 13.0), (12.0, 0.0, 10.0)]) {
          canvas.drawCircle(Offset(side * 46 + x, y - 2 + math.sin(t + side) * 1.5), r, _fill(Colors.white));
        }
      }
    case 4:
      _box(canvas, -7, -52, 7, 0, _wood, 4);
      canvas.drawLine(const Offset(4, -46), const Offset(40, -52), _line(_wood, 6));
      for (final (x, y, r, c) in const [(-18.0, -66.0, 22.0, Color(0xFF3E9B52)), (18.0, -68.0, 23.0, Color(0xFF4DB062)), (0.0, -84.0, 25.0, Color(0xFF66C26A)), (-8.0, -90.0, 12.0, Color(0xFF9CDF85))]) {
        canvas.drawCircle(Offset(x, y), r, _fill(c));
      }
      for (final (x, y) in const [(-22.0, -62.0), (12.0, -60.0), (22.0, -78.0), (-4.0, -72.0)]) {
        canvas.drawCircle(Offset(x, y), 3.6, _fill(const Color(0xFFFF5A5F)));
      }
      canvas.save();
      canvas.translate(34, -50);
      canvas.rotate(math.sin(t * 1.8) * 0.32);
      canvas.drawLine(const Offset(-6, 0), const Offset(-6, 36), _line(const Color(0xFFFFF3D0), 1.6));
      canvas.drawLine(const Offset(6, 0), const Offset(6, 36), _line(const Color(0xFFFFF3D0), 1.6));
      _box(canvas, -9, 35, 9, 39, const Color(0xFFFF7AC6));
      canvas.restore();
    case 5:
      final beam = math.sin(t * 0.9);
      canvas.drawPath(_poly([(0, -84), (beam * 90, -98), (beam * 90, -66)]), _fill(const Color(0x66FFF3A8)));
      canvas.drawPath(_poly([(-17, 0), (-10, -72), (10, -72), (17, 0)]), _fill(Colors.white));
      for (final y in const [0.0, -28.0, -56.0]) {
        final a = 17 - 7 * -y / 72, b = 17 - 7 * (-y + 14) / 72;
        canvas.drawPath(_poly([(-a, y), (-b, y - 14), (b, y - 14), (a, y)]), _fill(const Color(0xFFFF5470)));
      }
      canvas.drawPath(_poly([(4, 0), (3, -72), (10, -72), (17, 0)]), _fill(_shade));
      _box(canvas, -13, -76, 13, -71, const Color(0xFF3A4668));
      _box(canvas, -8, -91, 8, -76, const Color(0xFFFFF3A8));
      canvas.drawPath(_poly([(-12, -90), (0, -104), (12, -90)]), _fill(const Color(0xFF3A4668)));
    case 6:
      canvas.drawPath(_poly([(-38, 0), (0, -62), (38, 0)]), _fill(const Color(0xFFFFA63D)));
      for (final (a, b) in const [(-38.0, -20.0), (20.0, 38.0)]) {
        canvas.drawPath(_poly([(a, 0), (0, -62), (b, 0)]), _fill(Colors.white));
      }
      canvas.drawPath(_poly([(-11, 0), (0, -40), (11, 0)]), _fill(const Color(0xFF4A2B5E)));
      final wave = math.sin(t * 5) * 3;
      canvas.drawLine(const Offset(0, -60), const Offset(0, -82), _line(_wood, 2.5));
      canvas.drawPath(_poly([(0, -82), (20, -76 + wave), (0, -69)]), _fill(const Color(0xFF5B8DEF)));
    case 7:
      _tower(canvas, 26, 46, const Color(0xFFD9CFF2));
      for (final x in const [-32.0, 32.0]) {
        canvas.save();
        canvas.translate(x, 0);
        _tower(canvas, 11, 64, const Color(0xFFE9E2FA));
        canvas.drawPath(_poly([(-15, -62), (0, -90), (15, -62)]), _fill(const Color(0xFFB45CF0)));
        _box(canvas, -4, -52, 4, -40, const Color(0xFF5A4684), 4);
        canvas.restore();
      }
      for (final x in const [-20.0, -7.0, 7.0, 20.0]) {
        _box(canvas, x - 4.5, -54, x + 4.5, -44, const Color(0xFFD9CFF2));
      }
      _box(canvas, -10, -26, 10, 0, const Color(0xFF7A4E2E), 10);
      canvas.drawLine(const Offset(0, -52), const Offset(0, -84), _line(_wood, 2.5));
      canvas.drawPath(_poly([(0, -84), (18, -78 + math.sin(t * 5) * 3), (0, -72)]), _fill(const Color(0xFFFF5FA8)));
    case 8:
      final up = math.sin(t * 0.8) * 4;
      canvas.drawLine(const Offset(0, 0), Offset(0, -30 + up), _line(const Color(0xFFFFF3D0), 1.5));
      canvas.save();
      canvas.translate(0, up);
      for (final x in const [-9.0, 9.0]) {
        canvas.drawLine(Offset(x, -40), Offset(x * 2, -62), _line(_wood, 1.5));
      }
      _box(canvas, -10, -42, 10, -28, _wood, 4);
      final ball = Rect.fromCircle(center: const Offset(0, -84), radius: 29);
      canvas.save();
      canvas.clipPath(Path()..addOval(ball));
      for (var i = 0; i < 6; i++) {
        canvas.drawRect(Rect.fromLTWH(-29 + i * 9.7, -115, 9.8, 62), _fill(rainbow(i / 6)));
      }
      canvas.restore();
      canvas.drawCircle(const Offset(-10, -95), 8, _fill(const Color(0x66FFFFFF)));
      canvas.restore();
    case 9:
      canvas.drawLine(const Offset(0, -52), const Offset(-24, 0), _line(const Color(0xFF7D86B2), 5));
      canvas.drawLine(const Offset(0, -52), const Offset(24, 0), _line(const Color(0xFF7D86B2), 5));
      canvas.drawCircle(const Offset(0, -52), 40, _line(Colors.white, 4));
      for (var i = 0; i < 8; i++) {
        final at = const Offset(0, -52) + Offset.fromDirection(t * 0.35 + i * math.pi / 4, 40);
        canvas.drawLine(const Offset(0, -52), at, _line(const Color(0xCCFFFFFF), 1.6));
        _box(canvas, at.dx - 7, at.dy, at.dx + 7, at.dy + 10, rainbow(i / 8), 4);
        canvas.drawCircle(at, 2.4, _fill(_gold));
      }
      canvas.drawCircle(const Offset(0, -52), 6, _fill(_gold));
    case 10:
      for (final side in const [-1.0, 1.0]) {
        canvas.drawPath(_poly([(side * 12, -34), (side * 30, -4), (side * 11, -12)]), _fill(const Color(0xFFFF5470)));
      }
      canvas.drawPath(Path()
        ..moveTo(0, -98)
        ..quadraticBezierTo(24, -62, 13, -8)
        ..lineTo(-13, -8)
        ..quadraticBezierTo(-24, -62, 0, -98), _fill(Colors.white));
      canvas.drawPath(Path()
        ..moveTo(0, -98)
        ..quadraticBezierTo(24, -62, 13, -8)
        ..lineTo(4, -8)
        ..quadraticBezierTo(13, -62, 0, -98), _fill(_shade));
      canvas.drawPath(Path()
        ..moveTo(0, -98)
        ..quadraticBezierTo(10, -84, 13.5, -72)
        ..lineTo(-13.5, -72)
        ..quadraticBezierTo(-10, -84, 0, -98), _fill(const Color(0xFFFF5470)));
      canvas.drawCircle(const Offset(0, -52), 8.5, _fill(const Color(0xFF3A4668)));
      canvas.drawCircle(const Offset(0, -52), 6, _fill(const Color(0xFF8FE0FF)));
      final flame = 10 + 4 * math.sin(t * 23);
      canvas.drawPath(_poly([(-7, -8), (0, flame), (7, -8)]), _fill(const Color(0xFFFFB627)));
    case 11:
      canvas.drawOval(const Rect.fromLTRB(-36, -14, 36, 8), _fill(const Color(0xFF7A4E2E)));
      for (var i = 0; i < 9; i++) {
        final x = -28.0 + (i % 5) * 14 + (i > 4 ? 7 : 0), y = i > 4 ? 2.0 : -6.0;
        final tall = 24 + 12 * scatter(i, 5);
        final tip = Offset(x + math.sin(t * 1.4 + i) * 3, y - tall);
        canvas.drawLine(Offset(x, y), tip, _line(const Color(0xFF3E9B52), 2.6));
        for (var k = 0; k < 6; k++) {
          canvas.drawCircle(tip + Offset.fromDirection(k * math.pi / 3, 5), 4, _fill(rainbow(i * 0.13 + 0.86, l: 0.7)));
        }
        canvas.drawCircle(tip, 3.4, _fill(_gold));
      }
    case 12:
      canvas.drawOval(const Rect.fromLTRB(-46, -18, 46, 12), _fill(const Color(0xFFF0D9A3)));
      canvas.drawOval(const Rect.fromLTRB(-40, -15, 40, 9), _fill(const Color(0xFF4BBCEB)));
      for (var i = 0; i < 3; i++) {
        canvas.drawOval(Rect.fromCenter(center: Offset(-14 + i * 15, -4 + i * 3), width: 15, height: 3), _fill(const Color(0x77FFFFFF)));
      }
      canvas.save();
      canvas.translate(math.sin(t * 0.5) * 18, -8 + math.sin(t * 2) * 1.2);
      canvas.scale(math.cos(t * 0.5) >= 0 ? 1 : -1, 1);
      canvas.drawOval(const Rect.fromLTRB(-15, -14, 13, 4), _fill(const Color(0xFFFFD93D)));
      canvas.drawPath(_poly([(-13, -8), (-22, -16), (-10, -13)]), _fill(const Color(0xFFFFD93D)));
      canvas.drawCircle(const Offset(10, -19), 9, _fill(const Color(0xFFFFD93D)));
      canvas.drawPath(_poly([(17, -22), (27, -18), (17, -15)]), _fill(const Color(0xFFFF8A3D)));
      canvas.drawCircle(const Offset(13, -21), 1.9, _fill(const Color(0xFF26304A)));
      canvas.drawOval(const Rect.fromLTRB(-9, -11, 4, -2), _fill(const Color(0xFFF2BD1F)));
      canvas.restore();
    case 13:
      _tower(canvas, 28, 34, _stone);
      canvas.save();
      canvas.translate(0, -44);
      canvas.rotate(-0.8 + math.sin(t * 0.4) * 0.25);
      _box(canvas, 0, -7, 50, 7, const Color(0xFF3A4668), 3);
      _box(canvas, 44, -9, 54, 9, _gold, 3);
      canvas.restore();
      canvas.drawArc(Rect.fromCircle(center: const Offset(0, -34), radius: 30), math.pi, math.pi, true, _fill(const Color(0xFF6C7BFF)));
      canvas.drawArc(Rect.fromCircle(center: const Offset(0, -34), radius: 30), -math.pi / 2.6, math.pi / 2.6, true, _fill(_shade));
      _box(canvas, -7, -20, 7, 0, const Color(0xFF5A4684), 7);
      star(canvas, const Offset(-17, -18), 5, _fill(_gold));
      star(canvas, const Offset(17, -18), 5, _fill(_gold));
    case 14:
      for (var i = 0; i < 9; i++) {
        final a = i * math.pi * 2 / 9;
        canvas.drawOval(Rect.fromCenter(center: Offset(math.cos(a) * 26, math.sin(a) * 9), width: 12, height: 9), _fill(const Color(0xFF9A93AD)));
      }
      canvas.drawLine(const Offset(-16, 2), const Offset(14, -8), _line(_wood, 7));
      canvas.drawLine(const Offset(16, 2), const Offset(-14, -8), _line(const Color(0xFF6E4528), 7));
      for (final (wide, tall, c) in const [(17.0, 54.0, Color(0xFFFF5A1F)), (12.0, 40.0, Color(0xFFFF9E2C)), (7.0, 25.0, Color(0xFFFFE873))]) {
        final tip = math.sin(t * 7 + tall) * 4;
        canvas.drawPath(Path()
          ..moveTo(-wide, -8)
          ..quadraticBezierTo(-wide * 1.1, -tall * 0.55, tip, -tall - 6 * math.sin(t * 11 + wide))
          ..quadraticBezierTo(wide * 1.1, -tall * 0.55, wide, -8)
          ..close(), _fill(c));
      }
    case 15:
      canvas.drawOval(const Rect.fromLTRB(-40, -14, 40, 6), _fill(const Color(0xFFFF9ED2)));
      canvas.drawOval(const Rect.fromLTRB(-36, -14, 36, 2), _fill(const Color(0xFFFFE3F1)));
      _box(canvas, -4, -62, 4, -6, _gold);
      for (var i = 0; i < 5; i++) {
        final a = t * 0.7 + i * math.pi * 2 / 5;
        final x = math.cos(a) * 29, y = -6 + math.sin(a) * 6;
        final lift = math.sin(t * 2.4 + i * 2) * 4;
        canvas.drawLine(Offset(x, y), Offset(x, y - 50), _line(_gold, 2));
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y - 20 + lift), width: 18, height: 10), _fill(rainbow(i / 5, l: 0.72)));
        canvas.drawCircle(Offset(x + 8, y - 27 + lift), 5, _fill(rainbow(i / 5, l: 0.72)));
      }
      canvas.drawPath(_poly([(-44, -56), (0, -92), (44, -56)]), _fill(const Color(0xFFFF5FA8)));
      for (final x in const [-22.0, 8.0]) {
        canvas.drawPath(_poly([(x, -56), (0, -92), (x + 14, -56)]), _fill(Colors.white));
      }
      star(canvas, const Offset(0, -97), 8, _fill(_gold), t);
    case 16:
      _box(canvas, -5, -44, 5, 0, const Color(0xFFB9A4E8), 3);
      for (final (x, y, s, i) in const [(-20.0, -46.0, 0.8, 0), (20.0, -48.0, 0.85, 1), (0.0, -58.0, 1.2, 2), (-12.0, -72.0, 0.8, 3), (13.0, -76.0, 0.85, 4)]) {
        final c = HSLColor.fromAHSL(1, 185 + i * 28, 0.85, 0.68 + 0.06 * math.sin(t * 2 + i)).toColor();
        canvas.drawPath(_poly([(x, y - 22 * s), (x + 12 * s, y), (x, y + 12 * s), (x - 12 * s, y)]), _fill(c));
        canvas.drawPath(_poly([(x, y - 22 * s), (x, y + 12 * s), (x - 12 * s, y)]), _fill(const Color(0x55FFFFFF)));
      }
    default:
      _tower(canvas, 24, 16, _stone);
      canvas.save();
      canvas.translate(0, -16);
      _tower(canvas, 15, 16, const Color(0xFFD8D0E8));
      canvas.restore();
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4 + t * 0.4;
        canvas.drawLine(const Offset(0, -62) + Offset.fromDirection(a, 36), const Offset(0, -62) + Offset.fromDirection(a, 43), _line(const Color(0xCCFFF3A8), 3));
      }
      star(canvas, const Offset(0, -59), 32, _fill(const Color(0xFFC77800)));
      star(canvas, const Offset(0, -62), 32, _fill(_gold));
      star(canvas, const Offset(-3, -66), 17, _fill(const Color(0xFFFFF0A6)));
  }
}

/// One thing of the island as a picture on a card.
class PiecePainter extends CustomPainter {
  PiecePainter(this.kind, this.clock) : super(repaint: clock);

  final int kind;
  final ValueNotifier<double> clock;

  @override
  bool shouldRepaint(PiecePainter old) => old.kind != kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height * 0.9);
    canvas.scale(math.min(size.width / 110, size.height / 130));
    paintPiece(canvas, kind, clock.value);
  }
}
