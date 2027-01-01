import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../games/nail_art.dart' show heartPath;
import '../home/landscape.dart';
import '../home/look.dart';

/// What the friend flies on and what flies behind them. Everything is open from the first day: a board is a
/// matter of taste here, and never a prize.
class SkyStyle {
  const SkyStyle(this.board, this.trail);

  final int board, trail;

  static const boards = 6, trails = 6;
  static final chosen = ValueNotifier(const SkyStyle(0, 0));

  /// Where the choice is kept: on this device only. Tests keep it in memory.
  static LookStore store = MemoryLookStore();

  static Future<void> restore() async {
    try {
      final kept = (await store.read())?.split(',').map(int.parse).toList();
      if (kept case [final board, final trail] when board >= 0 && board < boards && trail >= 0 && trail < trails) {
        chosen.value = SkyStyle(board, trail);
      }
    } catch (_) {
      // A device that keeps nothing starts with the first board.
    }
  }

  static Future<void> choose({int? board, int? trail}) async {
    final next = chosen.value = SkyStyle(board ?? chosen.value.board, trail ?? chosen.value.trail);
    try {
      await store.write('${next.board},${next.trail}');
    } catch (_) {
      // The choice still holds for this visit.
    }
  }
}

Paint _fill(Color c) => Paint()..color = c;

Color rainbow(double turn, {double s = 0.9, double l = 0.62, double a = 1}) => HSLColor.fromAHSL(a, turn * 360 % 360, s, l).toColor();

/// The board from behind, its middle on the middle of the canvas and about 100 wide.
void paintBoard(Canvas canvas, int kind, double t) {
  // Light under it, and the two jets.
  canvas.drawOval(
    const Rect.fromLTRB(-64, -4, 64, 34),
    Paint()
      ..shader = RadialGradient(colors: [boardColors[kind].$2.withValues(alpha: 0.6), boardColors[kind].$2.withValues(alpha: 0)])
          .createShader(const Rect.fromLTRB(-64, -4, 64, 34)),
  );
  for (final side in const [-1.0, 1.0]) {
    final long = 15 + 5 * math.sin(t * 31 + side) + 3 * math.sin(t * 47);
    canvas.drawPath(Path()
      ..moveTo(side * 30 - 7, 11)
      ..quadraticBezierTo(side * 30, 14 + long * 2, side * 30 + 7, 11), _fill(const Color(0xCCFFFFFF)));
    canvas.drawPath(Path()
      ..moveTo(side * 30 - 9, 11)
      ..quadraticBezierTo(side * 30, 12 + long * 2.6, side * 30 + 9, 11), _fill(boardColors[kind].$2.withValues(alpha: 0.55)));
  }

  final (main, trim) = boardColors[kind];
  final dark = Color.lerp(main, Colors.black, 0.4)!;
  if (kind == 2) {
    // A cloud is made of puffs, and has no edge.
    for (final (x, y, r) in const [(-36.0, 3.0, 15.0), (-16.0, 6.0, 17.0), (8.0, 7.0, 18.0), (32.0, 4.0, 16.0), (-25.0, -5.0, 15.0), (2.0, -7.0, 17.0), (26.0, -5.0, 14.0)]) {
      canvas.drawCircle(Offset(x, y + 3), r, _fill(const Color(0xFFB9CCF2)));
      canvas.drawCircle(Offset(x, y), r, _fill(Colors.white));
    }
    return;
  }
  final top = switch (kind) {
    // A wing with two points.
    5 => Path()
      ..addPolygon(const [Offset(-62, 12), Offset(-40, -9), Offset(0, -19), Offset(40, -9), Offset(62, 12), Offset(28, 7), Offset(0, 12), Offset(-28, 7)], true),
    // A crystal with straight sides.
    3 => Path()..addPolygon(const [Offset(-50, 6), Offset(-30, -14), Offset(30, -14), Offset(50, 6), Offset(36, 13), Offset(-36, 13)], true),
    _ => Path()
      ..moveTo(-50, 6)
      ..quadraticBezierTo(-46, -12, -24, -15)
      ..quadraticBezierTo(0, -19, 24, -15)
      ..quadraticBezierTo(46, -12, 50, 6)
      ..quadraticBezierTo(48, 14, 36, 14)
      ..lineTo(-36, 14)
      ..quadraticBezierTo(-48, 14, -50, 6),
  };
  canvas.drawPath(top.shift(const Offset(0, 7)), _fill(dark));
  final box = top.getBounds();
  canvas.drawPath(
    top,
    Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(main, Colors.white, 0.35)!, main]).createShader(box),
  );
  canvas.save();
  canvas.clipPath(top);
  switch (kind) {
    case 0:
      // Waves.
      for (var k = 0; k < 3; k++) {
        final wave = Path()..moveTo(-60, -8 + k * 9);
        for (var x = -60.0; x <= 60; x += 10) {
          wave.lineTo(x, -8 + k * 9 + math.sin(x * 0.12 + t * 4 + k) * 3);
        }
        canvas.drawPath(wave, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = k.isEven ? trim : Colors.white70);
      }
    case 1:
      // A slice of watermelon.
      canvas.drawRect(const Rect.fromLTRB(-60, 6, 60, 10), _fill(const Color(0xFFEFFFD6)));
      canvas.drawRect(const Rect.fromLTRB(-60, 10, 60, 20), _fill(trim));
      for (final x in const [-30.0, -15.0, 0.0, 15.0, 30.0]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, x % 2 == 0 ? -8 : -1), width: 4, height: 6), _fill(const Color(0xFF3A1420)));
      }
    case 3:
      for (final (a, b) in const [(Offset(-30, -14), Offset(-12, 13)), (Offset(0, -14), Offset(-12, 13)), (Offset(0, -14), Offset(14, 13)), (Offset(30, -14), Offset(14, 13))]) {
        canvas.drawLine(a, b, Paint()
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.8));
      }
    case 4:
      // A rainbow along it.
      for (var k = 0; k < 7; k++) {
        canvas.drawRect(Rect.fromLTWH(-50 + k * 14.4, -20, 14.6, 40), _fill(rainbow(k / 7 + t * 0.15)));
      }
      star(canvas, const Offset(0, -1), 10, _fill(Colors.white));
    case 5:
      canvas.drawPath(Path()..addPolygon(const [Offset(-62, 12), Offset(0, -12), Offset(62, 12), Offset(0, -3)], true), _fill(trim));
  }
  canvas.restore();
  canvas.drawPath(top, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..color = Colors.white.withValues(alpha: 0.85));
}

/// The colour of each board, and of its trim and light.
const boardColors = [
  (Color(0xFF2E7BF6), Color(0xFF7DF0FF)),
  (Color(0xFFFF5470), Color(0xFF3FBF62)),
  (Color(0xFFFFFFFF), Color(0xFFBFE3FF)),
  (Color(0xFF8B6CFF), Color(0xFFFF9EF5)),
  (Color(0xFFFF7AC6), Color(0xFFFFE066)),
  (Color(0xFF1D2340), Color(0xFFFF8A1F)),
];

/// The friend on the board, seen from behind. The board is on the middle of the canvas, and the friend is about
/// 100 tall. [lean] is from -1 to 1, and [trick] goes from 0 to 1 while something is done in the air.
void paintRider(Canvas canvas, Look look, SkyStyle style, double t, {double lean = 0, double trick = 1, int kind = 0}) {
  final turn = trick >= 1 ? 0.0 : Curves.easeInOutCubic.transform(trick) * math.pi * 2;
  final high = trick >= 1 ? 0.0 : math.sin(trick * math.pi);
  canvas.save();
  canvas.translate(0, math.sin(t * 2.6) * 2.5 - high * 70);
  canvas.rotate(lean * 0.34 + (kind == 0 ? turn : 0));
  if (kind == 1) {
    // Round and round, standing.
    canvas.scale(math.cos(turn).abs() < 0.12 ? 0.12 : math.cos(turn).abs(), 1);
  }
  canvas.save();
  if (kind == 2) {
    // The board turns over under the feet.
    canvas.translate(0, high * 26);
    canvas.rotate(turn);
  }
  paintBoard(canvas, style.board, t);
  canvas.restore();

  final fur = look.fur;
  final dark = Color.lerp(fur, const Color(0xFF3B2450), 0.28)!;
  canvas.translate(0, -3);
  canvas.scale(0.8);
  for (final x in const [-20.0, 20.0]) {
    canvas.drawOval(Rect.fromCenter(center: Offset(x, -4), width: 25, height: 13), _fill(dark));
  }
  // It leans into the turn.
  canvas.rotate(lean * 0.12);
  // Arms out, for balance and for joy.
  for (final side in const [-1.0, 1.0]) {
    canvas.save();
    canvas.translate(side * 33, -42);
    canvas.rotate(side * (-1.25 + math.sin(t * 2.4 + side) * 0.12 - high * 0.7) + lean * 0.5);
    canvas.drawOval(const Rect.fromLTRB(-7, -4, 7, 24), _fill(Color.lerp(fur, dark, 0.45)!));
    canvas.restore();
  }
  for (final side in const [-1.0, 1.0]) {
    canvas.save();
    canvas.translate(side * 23, -72);
    canvas.rotate(side * (0.34 + math.sin(t * 7 + side) * 0.07) - lean * 0.2);
    canvas.drawPath(Path()
      ..moveTo(-12, 8)
      ..quadraticBezierTo(-9, -24, 0, -25)
      ..quadraticBezierTo(9, -24, 12, 8), _fill(Color.lerp(fur, dark, 0.3)!));
    canvas.restore();
  }
  final body = const Rect.fromLTRB(-38, -84, 38, -4);
  canvas.drawRRect(
    RRect.fromRectAndCorners(body, topLeft: const Radius.circular(37), topRight: const Radius.circular(37), bottomLeft: const Radius.circular(30), bottomRight: const Radius.circular(30)),
    Paint()..shader = RadialGradient(center: const Alignment(-0.35, -0.6), radius: 1.15, colors: [Color.lerp(fur, Colors.white, 0.35)!, fur, dark], stops: const [0, 0.55, 1]).createShader(body),
  );
  // A cape with a star, blown by the flight.
  final blow = [for (var i = 0; i < 5; i++) math.sin(t * 8 + i * 1.5) * 3.5];
  final cape = Path()
    ..moveTo(-25, -58)
    ..quadraticBezierTo(0, -50, 25, -58)
    ..quadraticBezierTo(38, -34, 43 - lean * 14 + blow[0], -10 + blow[1])
    ..quadraticBezierTo(28 - lean * 14, 2 + blow[2], 15 - lean * 14, -7 + blow[3])
    ..quadraticBezierTo(0 - lean * 14, 4 + blow[4], -15 - lean * 14, -7 + blow[1])
    ..quadraticBezierTo(-28 - lean * 14, 2 + blow[0], -43 - lean * 14 + blow[2], -10 + blow[3])
    ..quadraticBezierTo(-38, -34, -25, -58)
    ..close();
  final cloth = cape.getBounds();
  canvas.drawPath(cape, Paint()
    ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(look.seed, Colors.white, 0.18)!, look.seed, Color.lerp(look.seed, Colors.black, 0.3)!]).createShader(cloth));
  canvas.drawPath(cape, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = Colors.white.withValues(alpha: 0.5));
  star(canvas, Offset(-lean * 6, -31), 12, _fill(const Color(0xFFFFD34E)), math.sin(t * 2) * 0.12);
  canvas.restore();
}

/// One sign of a trail: what flies behind the board. [slot] tells one from the next.
void paintTrailSign(Canvas canvas, int trail, Offset at, double r, int slot, double t, double alpha) {
  final c = rainbow(slot * 0.07);
  switch (trail) {
    case 1:
      star(canvas, at, r, _fill(const Color(0xFFFFE066).withValues(alpha: alpha)), slot * 0.7 + t * 2);
    case 2:
      canvas.drawCircle(at, r, _fill(Color.lerp(const Color(0xFFFFE066), const Color(0xFFFF4B1F), scatter(slot, 3))!.withValues(alpha: alpha * 0.85)));
      canvas.drawCircle(at, r * 0.45, _fill(Colors.white.withValues(alpha: alpha * 0.7)));
    case 3:
      canvas.drawCircle(at, r, _fill(c.withValues(alpha: alpha * 0.25)));
      canvas.drawCircle(at, r, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.14)
        ..color = Colors.white.withValues(alpha: alpha * 0.9));
      canvas.drawCircle(at - Offset(r * 0.35, r * 0.35), r * 0.2, _fill(Colors.white.withValues(alpha: alpha)));
    case 4:
      canvas.drawPath(heartPath(at, r), _fill([const Color(0xFFFF5FA8), const Color(0xFFFF9ED2), Colors.white][slot % 3].withValues(alpha: alpha)));
    default:
      // Lightning.
      canvas.drawPath(
        Path()
          ..addPolygon([
            for (final (x, y) in const [(0.25, -1.3), (-0.6, 0.15), (-0.05, 0.15), (-0.3, 1.3), (0.65, -0.25), (0.1, -0.25)]) at + Offset(x * r, y * r),
          ], true),
        _fill((slot.isEven ? const Color(0xFF7DF0FF) : const Color(0xFFFFF27A)).withValues(alpha: alpha)),
      );
  }
}
