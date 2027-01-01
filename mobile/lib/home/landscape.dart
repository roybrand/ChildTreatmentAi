import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../widgets/scene.dart';
import 'look.dart';

/// The seconds a page has been moving for. It stands still on a calm screen, when the device asks for less
/// motion, and while the page is not in view.
mixin Clocked<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  /// Starts a little way in, so a screen that never moves still has clouds and petals in good places.
  final clock = ValueNotifier(8.0);
  late final Ticker _ticker = createTicker((t) => clock.value = 8 + t.inMicroseconds / 1e6);

  bool get moves => Scene.animate && !MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (moves && !_ticker.isActive) {
      _ticker.start();
    } else if (!moves && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    super.dispose();
  }
}

/// A number from 0 to 1 that is always the same for the same [i], so a scattered scene stays put.
double scatter(int i, [int salt = 0]) {
  final v = math.sin(i * 127.1 + salt * 311.7 + 17.3) * 43758.5453;
  return v - v.floorToDouble();
}

/// The land behind the main page: the sky, what floats in it, three rows of hills, and what falls or rises.
/// Near things shift a little more than far ones as the pointer moves, which gives the picture its depth.
class LandscapePainter extends CustomPainter {
  LandscapePainter(this.look, this.clock, {this.pointer}) : super(repaint: Listenable.merge([clock, pointer]));

  final Look look;
  final ValueNotifier<double> clock;

  /// Where the pointer is, from -1 to 1 each way.
  final ValueNotifier<Offset>? pointer;

  @override
  bool shouldRepaint(LandscapePainter old) => old.look != look;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final t = clock.value;
    final lean = pointer?.value ?? Offset.zero;
    final w = size.width, h = size.height;
    air(canvas, size, t, lean);
    for (var i = 0; i < 3; i++) {
      final shift = -lean.dx * (4 + i * 6);
      _hill(canvas, size, i, shift);
      _growing(canvas, size, i, t, shift);
    }
    _drifting(canvas, Size(w, h), t);
    canvas.restore();
  }

  /// The sky and what floats in it, without the land. The flight game draws its worlds from it too.
  void air(Canvas canvas, Size size, double t, Offset lean) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: look.sky, stops: const [0, 0.5, 0.95])
            .createShader(Offset.zero & size),
    );
    _sky(canvas, size, t, lean);
  }

  Paint _fill(Color c) => Paint()..color = c;

  void _sky(Canvas canvas, Size size, double t, Offset lean) {
    final w = size.width, h = size.height;
    final unit = math.min(w, h * 1.3);
    final sun = Offset(w * 0.13 - lean.dx * 3, h * 0.15 - lean.dy * 2);
    final r = unit * 0.075;

    switch (look.kind) {
      case LookKind.sea:
        // Light comes down through the water.
        for (var i = 0; i < 5; i++) {
          final x = w * (0.08 + i * 0.21) + math.sin(t * 0.3 + i) * 18;
          final wide = w * (0.05 + 0.03 * scatter(i));
          canvas.drawPath(
            Path()
              ..moveTo(x, -10)
              ..lineTo(x + wide, -10)
              ..lineTo(x + wide * 2.6 - w * 0.1, h * 0.85)
              ..lineTo(x - wide - w * 0.1, h * 0.85)
              ..close(),
            Paint()
              ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x44FFFFFF), Color(0x00FFFFFF)])
                  .createShader(Offset.zero & size),
          );
        }
        for (var i = 0; i < 7; i++) {
          final right = i.isEven;
          final pace = 16 + 14 * scatter(i, 3);
          final span = w + 160;
          final gone = (t * pace + scatter(i, 4) * span) % span;
          final at = Offset(right ? gone - 80 : w + 80 - gone, h * (0.12 + 0.56 * scatter(i, 5)) + math.sin(t + i) * 8);
          _fish(canvas, at, unit * (0.022 + 0.02 * scatter(i, 6)), right, const [Color(0xFFFFB03A), Color(0xFFFF7B8B), Color(0xFFFFE066), Color(0xFFB79CFF)][i % 4], t * 7 + i);
        }
      case LookKind.space:
        for (var i = 0; i < 90; i++) {
          final shine = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * (0.8 + scatter(i, 2)) + i * 2.1));
          canvas.drawCircle(
            Offset(w * scatter(i), h * 0.8 * scatter(i, 1)) - lean * 2,
            0.7 + 1.5 * scatter(i, 3),
            _fill(Colors.white.withValues(alpha: shine * 0.9)),
          );
        }
        _planet(canvas, Offset(w * 0.14, h * 0.17) - lean * 5, r * 1.25, const Color(0xFFFF9E6B), true);
        _planet(canvas, Offset(w * 0.9, h * 0.4) - lean * 8, r * 0.6, const Color(0xFF7FD6E8), false);
        // A shooting star now and then.
        final pass = (t % 9) / 1.1;
        if (pass < 1) {
          final from = Offset(w * 0.85 - w * 0.5 * pass, h * 0.06 + h * 0.24 * pass);
          canvas.drawLine(
            from,
            from + Offset(w * 0.09, -h * 0.045),
            Paint()
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round
              ..color = Colors.white.withValues(alpha: math.sin(pass * math.pi) * 0.9),
          );
        }
      case LookKind.snow:
        for (var i = 0; i < 40; i++) {
          canvas.drawCircle(Offset(w * scatter(i), h * 0.4 * scatter(i, 1)), 0.8 + scatter(i, 3), _fill(Colors.white.withValues(alpha: 0.4 + 0.4 * math.sin(t + i).abs())));
        }
        // Northern lights.
        for (var k = 0; k < 3; k++) {
          final band = Path();
          for (var i = 0; i <= 24; i++) {
            final x = w * i / 24;
            final y = h * (0.12 + k * 0.07) + math.sin(i * 0.5 + t * 0.35 + k * 1.7) * h * 0.04;
            i == 0 ? band.moveTo(x, y) : band.lineTo(x, y);
          }
          canvas.drawPath(
            band,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = h * 0.075
              ..color = const [Color(0xFF7CF5C4), Color(0xFF6FC9FF), Color(0xFFC79BFF)][k].withValues(alpha: 0.16),
          );
        }
        _sun(canvas, sun, r * 0.85, const Color(0xFFFFF7DE), t, false);
      case LookKind.candy:
        // A rainbow behind everything.
        const bands = [Color(0xFFFF8FA8), Color(0xFFFFC07A), Color(0xFFFFEE8F), Color(0xFFA9EBB0), Color(0xFF9CD2FF), Color(0xFFCDAEFF)];
        for (var i = 0; i < bands.length; i++) {
          canvas.drawCircle(
            Offset(w * 0.5, h * 0.86),
            math.min(w * 0.52, h * 0.72) - i * unit * 0.022,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = unit * 0.023
              ..color = bands[i].withValues(alpha: 0.5),
          );
        }
        _clouds(canvas, size, t, lean, const Color(0xFFFFF4FB));
      case LookKind.world || LookKind.meadow:
        _sun(canvas, sun, r, look.kind == LookKind.meadow ? const Color(0xFFFFD84D) : look.glow, t, true);
        _clouds(canvas, size, t, lean, Colors.white);
        _balloon(canvas, Offset(w * 0.9 + math.sin(t * 0.25) * 14, h * 0.2 + math.sin(t * 0.5) * 9) - lean * 6, unit * 0.055, look);
    }
  }

  void _sun(Canvas canvas, Offset at, double r, Color color, double t, bool rays) {
    canvas.drawCircle(
      at,
      r * 3.4,
      Paint()
        ..shader = RadialGradient(colors: [color.withValues(alpha: 0.75), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: at, radius: r * 3.4)),
    );
    if (rays) {
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6 + t * 0.06;
        final far = r * (1.62 + 0.12 * math.sin(t * 1.4 + i * 2));
        canvas.drawLine(
          at + Offset.fromDirection(a, r * 1.28),
          at + Offset.fromDirection(a, far),
          Paint()
            ..strokeWidth = r * 0.16
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(color, const Color(0xFFFFC23D), 0.45)!.withValues(alpha: 0.75),
        );
      }
    }
    canvas.drawCircle(at, r, _fill(Color.lerp(color, const Color(0xFFFFC23D), rays ? 0.4 : 0)!));
    canvas.drawCircle(at - Offset(r * 0.2, r * 0.22), r * 0.68, _fill(Colors.white.withValues(alpha: 0.28)));
  }

  void _clouds(Canvas canvas, Size size, double t, Offset lean, Color color) {
    final w = size.width, h = size.height;
    for (var i = 0; i < 6; i++) {
      final s = math.min(w, 1100) * (0.035 + 0.03 * scatter(i, 8));
      final span = w + s * 8;
      final x = (scatter(i, 9) * span + t * (3 + 4 * scatter(i, 10))) % span - s * 4;
      final at = Offset(x, h * (0.06 + 0.4 * scatter(i, 11))) - lean * (2.0 + i);
      final paint = _fill(color.withValues(alpha: 0.55 + 0.3 * scatter(i, 12)));
      final cloud = Path()
        ..addOval(Rect.fromCircle(center: at, radius: s))
        ..addOval(Rect.fromCircle(center: at + Offset(s * 1.15, s * 0.28), radius: s * 0.74))
        ..addOval(Rect.fromCircle(center: at + Offset(-s * 1.2, s * 0.34), radius: s * 0.66))
        ..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(at.dx - s * 1.9, at.dy + s * 0.2, at.dx + s * 1.9, at.dy + s), Radius.circular(s * 0.4)));
      canvas.drawPath(cloud, paint);
    }
  }

  void _balloon(Canvas canvas, Offset at, double r, Look look) {
    final basket = Rect.fromCenter(center: at + Offset(0, r * 1.95), width: r * 0.62, height: r * 0.46);
    final rope = Paint()
      ..strokeWidth = 1.5
      ..color = look.trunk;
    canvas.drawLine(at + Offset(-r * 0.6, r * 0.75), basket.topLeft, rope);
    canvas.drawLine(at + Offset(r * 0.6, r * 0.75), basket.topRight, rope);
    canvas.drawRRect(RRect.fromRectAndRadius(basket, Radius.circular(r * 0.1)), _fill(look.trunk));
    final body = Path()
      ..moveTo(at.dx, at.dy - r)
      ..cubicTo(at.dx + r * 1.35, at.dy - r, at.dx + r * 1.2, at.dy + r * 0.4, at.dx + r * 0.35, at.dy + r * 1.2)
      ..lineTo(at.dx - r * 0.35, at.dy + r * 1.2)
      ..cubicTo(at.dx - r * 1.2, at.dy + r * 0.4, at.dx - r * 1.35, at.dy - r, at.dx, at.dy - r);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(Rect.fromCircle(center: at, radius: r * 2), _fill(look.leaves[1]));
    for (final x in const [-0.62, 0.0, 0.62]) {
      canvas.drawOval(Rect.fromCenter(center: at + Offset(r * x, 0), width: r * 0.34, height: r * 2.6), _fill(Colors.white.withValues(alpha: 0.75)));
    }
    canvas.drawCircle(at + Offset(-r * 0.45, -r * 0.4), r * 0.5, _fill(Colors.white.withValues(alpha: 0.22)));
    canvas.restore();
  }

  void _planet(Canvas canvas, Offset at, double r, Color color, bool ring) {
    void half(double from) => canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: r * 4, height: r * 1.1),
          from,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.24
            ..color = const Color(0xFFFFE3A8).withValues(alpha: 0.85),
        );
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(-0.35);
    if (ring) {
      half(math.pi);
    }
    final ball = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = RadialGradient(center: const Alignment(-0.4, -0.5), radius: 1.1, colors: [Color.lerp(color, Colors.white, 0.4)!, color, Color.lerp(color, const Color(0xFF3A1B5C), 0.55)!]).createShader(ball),
    );
    if (ring) {
      half(0);
    }
    canvas.restore();
  }

  void _fish(Canvas canvas, Offset at, double r, bool right, Color color, double swim) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(right ? 1 : -1, 1);
    final tail = math.sin(swim) * r * 0.25;
    canvas.drawPath(
      Path()
        ..moveTo(-r * 0.8, 0)
        ..lineTo(-r * 1.8, -r * 0.7 + tail)
        ..lineTo(-r * 1.5, tail)
        ..lineTo(-r * 1.8, r * 0.7 + tail)
        ..close(),
      _fill(Color.lerp(color, Colors.black, 0.12)!),
    );
    final body = Rect.fromCenter(center: Offset.zero, width: r * 2.3, height: r * 1.5);
    canvas.drawOval(body, _fill(color));
    canvas.save();
    canvas.clipPath(Path()..addOval(body));
    canvas.drawRect(Rect.fromLTWH(-r * 0.25, -r, r * 0.32, r * 2), _fill(Colors.white.withValues(alpha: 0.7)));
    canvas.restore();
    canvas.drawCircle(Offset(r * 0.66, -r * 0.16), r * 0.2, _fill(Colors.white));
    canvas.drawCircle(Offset(r * 0.72, -r * 0.16), r * 0.11, _fill(const Color(0xFF26304A)));
    canvas.restore();
  }

  double _ground(Size size, int i, double x) {
    final top = const [0.60, 0.70, 0.82][i];
    final wave = const [0.055, 0.045, 0.03][i];
    return size.height * (top + wave * math.sin(x / size.width * math.pi * (1.7 + i * 0.5) + i * 2.2 + 0.6));
  }

  void _hill(Canvas canvas, Size size, int i, double shift) {
    final path = Path()..moveTo(-30, size.height);
    for (var x = -30.0; x <= size.width + 30; x += 12) {
      path.lineTo(x, _ground(size, i, x - shift));
    }
    path
      ..lineTo(size.width + 30, size.height)
      ..close();
    final c = look.hills[i];
    final box = Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.45);
    canvas.drawPath(
      path,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(c, Colors.white, 0.18)!, c, Color.lerp(c, Colors.black, 0.08)!]).createShader(box),
    );
  }

  /// What grows on a row of hills.
  void _growing(Canvas canvas, Size size, int row, double t, double shift) {
    final count = (size.width / const [150, 130, 110][row]).round().clamp(3, 16);
    final s = math.min(size.width, 1000) * const [0.018, 0.026, 0.036][row] + 5;
    for (var i = 0; i < count; i++) {
      final x = size.width * (i + 0.15 + 0.7 * scatter(i, 20 + row)) / count;
      final at = Offset(x + shift, _ground(size, row, x) + s * (0.4 + scatter(i, 30 + row)));
      final pick = scatter(i, 40 + row);
      final sway = math.sin(t * 0.9 + i * 1.3 + row) * 0.06;
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(sway);
      plant(canvas, s, i, row, t, pick);
      canvas.restore();
    }
  }

  /// One thing that grows here, standing on the middle of the canvas.
  void plant(Canvas canvas, double s, int i, int row, double t, double pick) {
      switch (look.kind) {
        case LookKind.sea:
          pick < 0.6 ? _weed(canvas, s, t + i, row) : _coral(canvas, s, row);
        case LookKind.space:
          pick < 0.55 ? _crater(canvas, s, row) : _crystal(canvas, s, row, t + i);
        case LookKind.candy:
          pick < 0.6 ? _lolly(canvas, s, i) : _cane(canvas, s);
        case LookKind.snow:
          _pine(canvas, s, row);
        case LookKind.world || LookKind.meadow:
          row == 2 || pick < 0.3 ? _flower(canvas, s, i) : _bush(canvas, s, row);
      }
  }

  void _bush(Canvas canvas, double s, int row) {
    final c = Color.lerp(look.leaves[0], look.hills[row], row == 0 ? 0.65 : 0.35)!;
    canvas.drawRect(Rect.fromLTWH(-s * 0.12, -s * 1.2, s * 0.24, s * 1.3), _fill(Color.lerp(look.trunk, look.hills[row], 0.3)!));
    canvas.drawCircle(Offset(0, -s * 1.9), s, _fill(c));
    canvas.drawCircle(Offset(-s * 0.3, -s * 2.15), s * 0.55, _fill(Color.lerp(c, Colors.white, 0.18)!));
  }

  void _flower(Canvas canvas, double s, int i) {
    canvas.drawLine(Offset.zero, Offset(0, -s), Paint()
      ..strokeWidth = s * 0.1
      ..color = Color.lerp(look.hills[2], const Color(0xFF2C7A46), 0.55)!);
    final petal = [Colors.white, look.leaves[2], const Color(0xFFFFE28A), look.leaves[1]][i % 4];
    for (var k = 0; k < 6; k++) {
      canvas.drawCircle(Offset(0, -s) + Offset.fromDirection(k * math.pi / 3, s * 0.24), s * 0.18, _fill(petal));
    }
    canvas.drawCircle(Offset(0, -s), s * 0.16, _fill(const Color(0xFFFFB938)));
  }

  void _weed(Canvas canvas, double s, double t, int row) {
    for (var k = -1; k <= 1; k++) {
      final path = Path()..moveTo(k * s * 0.4, s * 0.3);
      for (var j = 1; j <= 6; j++) {
        path.lineTo(k * s * 0.5 + math.sin(t * 1.3 + j * 0.8 + k) * s * 0.05 * j, -j * s * (0.45 - 0.06 * k.abs()));
      }
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.24
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(const Color(0xFF39B88A), look.hills[row], row == 2 ? 0 : 0.5)!);
    }
  }

  void _coral(Canvas canvas, double s, int row) {
    final paint = Paint()
      ..strokeWidth = s * 0.34
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(const Color(0xFFFF8A70), look.hills[row], row == 2 ? 0 : 0.5)!;
    canvas.drawLine(Offset(0, s * 0.3), Offset(0, -s * 1.5), paint);
    canvas.drawLine(Offset(0, -s * 0.5), Offset(s * 0.7, -s * 1.3), paint);
    canvas.drawLine(Offset(0, -s * 0.2), Offset(-s * 0.7, -s), paint);
  }

  void _crater(Canvas canvas, double s, int row) {
    final c = look.hills[row];
    canvas.drawOval(Rect.fromCenter(center: Offset(0, s * 0.5), width: s * 2.2, height: s * 0.7), _fill(Color.lerp(c, Colors.black, 0.18)!));
    canvas.drawOval(Rect.fromCenter(center: Offset(0, s * 0.58), width: s * 1.8, height: s * 0.5), _fill(Color.lerp(c, Colors.black, 0.06)!));
  }

  void _crystal(Canvas canvas, double s, int row, double t) {
    final c = Color.lerp(look.leaves[2], look.hills[row], row == 2 ? 0.1 : 0.45)!;
    for (final (x, tall) in const [(-0.45, 1.1), (0.4, 1.4), (0.0, 2.0)]) {
      final tip = Offset(s * x, -s * tall);
      canvas.drawPath(Path()..addPolygon([Offset(s * (x - 0.28), s * 0.3), Offset(s * (x - 0.28), -s * tall * 0.65), tip, Offset(s * x, s * 0.3)], true), _fill(Color.lerp(c, Colors.white, 0.3)!));
      canvas.drawPath(Path()..addPolygon([Offset(s * x, s * 0.3), tip, Offset(s * (x + 0.28), -s * tall * 0.65), Offset(s * (x + 0.28), s * 0.3)], true), _fill(c));
    }
  }

  void _lolly(Canvas canvas, double s, int i) {
    canvas.drawLine(Offset(0, s * 0.3), Offset(0, -s * 1.4), Paint()
      ..strokeWidth = s * 0.16
      ..strokeCap = StrokeCap.round
      ..color = Colors.white);
    final at = Offset(0, -s * 2);
    canvas.drawCircle(at, s * 0.85, _fill(const [Color(0xFFFF6FA5), Color(0xFF7FC8FF), Color(0xFFFFC552), Color(0xFFB08CFF)][i % 4]));
    final swirl = Path()..moveTo(at.dx, at.dy);
    for (var k = 0; k < 40; k++) {
      final a = k * 0.34;
      swirl.lineTo(at.dx + math.cos(a) * s * 0.02 * k, at.dy + math.sin(a) * s * 0.02 * k);
    }
    canvas.drawPath(swirl, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.15
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.85));
  }

  void _cane(Canvas canvas, double s) {
    final cane = Path()
      ..moveTo(0, s * 0.3)
      ..lineTo(0, -s * 1.5)
      ..arcToPoint(Offset(s * 0.9, -s * 1.5), radius: Radius.circular(s * 0.45));
    canvas.drawPath(cane, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.32
      ..strokeCap = StrokeCap.round
      ..color = Colors.white);
    for (final metric in cane.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += s * 0.44) {
        canvas.drawPath(metric.extractPath(d, d + s * 0.2), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.32
          ..color = const Color(0xFFF2557E));
      }
    }
  }

  void _pine(Canvas canvas, double s, int row) {
    final c = Color.lerp(const Color(0xFF2F7C80), look.hills[row], const [0.6, 0.35, 0.05][row])!;
    canvas.drawRect(Rect.fromLTWH(-s * 0.13, -s * 0.4, s * 0.26, s * 0.7), _fill(look.trunk));
    for (var k = 0; k < 3; k++) {
      final base = -s * (0.3 + k * 0.72), half = s * (1 - k * 0.24);
      canvas.drawPath(Path()..addPolygon([Offset(-half, base), Offset(half, base), Offset(0, base - s * 1.15)], true), _fill(c));
      canvas.drawPath(Path()..addPolygon([Offset(-half * 0.42, base - s * 0.67), Offset(half * 0.42, base - s * 0.67), Offset(0, base - s * 1.17)], true), _fill(Colors.white));
    }
  }

  /// Petals, butterflies, bubbles, sweets or snow.
  void _drifting(Canvas canvas, Size size, double t) {
    final w = size.width, h = size.height;
    final count = look.kind == LookKind.snow ? 46 : 16;
    for (var i = 0; i < count; i++) {
      final up = look.kind == LookKind.sea || look.kind == LookKind.space;
      final way = ((scatter(i, 50) + t * (0.018 + 0.022 * scatter(i, 51))) % 1);
      final at = Offset(w * scatter(i, 52) + math.sin(t * 0.7 + i * 1.9) * 26, h * (up ? 1.05 - way * 1.1 : way * 1.1 - 0.05));
      final s = 4 + 5 * scatter(i, 53);
      switch (look.kind) {
        case LookKind.snow:
          canvas.drawCircle(at, s * 0.42, _fill(Colors.white.withValues(alpha: 0.85)));
        case LookKind.sea:
          canvas.drawCircle(at, s, _fill(Colors.white.withValues(alpha: 0.16)));
          canvas.drawCircle(at, s, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Colors.white.withValues(alpha: 0.6));
          canvas.drawCircle(at - Offset(s * 0.35, s * 0.35), s * 0.2, _fill(Colors.white));
        case LookKind.space:
          star(canvas, at, s * 0.7, _fill(look.glow.withValues(alpha: 0.65)), t * 0.5 + i);
        case LookKind.candy:
          canvas.save();
          canvas.translate(at.dx, at.dy);
          canvas.rotate(t + i);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 1.7, height: s * 0.6), Radius.circular(s)), _fill(const [Color(0xFFFF6FA5), Color(0xFF6CC3FF), Color(0xFFFFCB47), Color(0xFF9CE08B)][i % 4]));
          canvas.restore();
        case LookKind.meadow when i < 5:
          _butterfly(canvas, Offset(w * ((scatter(i, 54) + t * 0.012 * (1 + scatter(i, 55))) % 1.1), h * (0.3 + 0.45 * scatter(i, 56)) + math.sin(t * 1.5 + i * 2) * 26), s * 1.5, t, i);
        case LookKind.world || LookKind.meadow:
          canvas.save();
          canvas.translate(at.dx, at.dy);
          canvas.rotate(math.sin(t + i) * 1.3);
          canvas.scale(1, 0.5 + 0.4 * math.sin(t * 1.7 + i).abs());
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 1.7, height: s), _fill((i.isEven ? look.leaves[1] : look.leaves[2]).withValues(alpha: 0.9)));
          canvas.restore();
      }
    }
  }

  void _butterfly(Canvas canvas, Offset at, double s, double t, int i) {
    final flap = 0.35 + 0.65 * math.sin(t * 9 + i).abs();
    final wing = _fill(const [Color(0xFFFF8BB3), Color(0xFF8C9BFF), Color(0xFFFFB84D), Color(0xFFB98BFF), Color(0xFF5FD0C8)][i % 5]);
    for (final side in const [-1, 1]) {
      canvas.drawOval(Rect.fromCenter(center: at + Offset(side * s * 0.55 * flap, -s * 0.3), width: s * flap, height: s * 1.1), wing);
      canvas.drawOval(Rect.fromCenter(center: at + Offset(side * s * 0.4 * flap, s * 0.4), width: s * 0.7 * flap, height: s * 0.8), wing);
    }
    canvas.drawLine(at - Offset(0, s * 0.6), at + Offset(0, s * 0.6), Paint()
      ..strokeWidth = s * 0.16
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF4A3550));
  }
}

/// A star with five soft points.
void star(Canvas canvas, Offset at, double r, Paint paint, [double turn = 0]) => canvas.drawPath(
      Path()
        ..addPolygon([
          for (var k = 0; k < 10; k++) at + Offset.fromDirection(turn - math.pi / 2 + k * math.pi / 5, k.isEven ? r : r * 0.5),
        ], true),
      paint,
    );
