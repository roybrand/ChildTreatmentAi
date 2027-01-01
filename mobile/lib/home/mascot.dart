import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'landscape.dart';
import 'look.dart';

/// The friend who climbs the tree of classes. The same friend in every look, dressed for the place.
///
/// It breathes, blinks and looks at the pointer. It has one mood, glad, and never looks sad or let down.
class MascotPainter extends CustomPainter {
  MascotPainter(this.look, this.clock, {this.pointer, this.stretch = 0, this.glad = false})
      : super(repaint: Listenable.merge([clock, pointer]));

  final Look look;
  final ValueNotifier<double> clock;
  final ValueNotifier<Offset>? pointer;

  /// Above 0 while it jumps, and below 0 as it lands.
  final double stretch;

  /// Eyes closed in a smile.
  final bool glad;

  @override
  bool shouldRepaint(MascotPainter old) => old.look != look || old.stretch != stretch || old.glad != glad;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final gaze = pointer?.value ?? Offset.zero;
    final s = size.width / 100;
    canvas.save();
    canvas.translate(size.width / 2, size.height);
    canvas.scale(s);

    final tall = 1 + stretch * 0.18 + math.sin(t * 2.2) * 0.018;
    Paint fill(Color c) => Paint()..color = c;
    final fur = look.fur;
    final dark = Color.lerp(fur, const Color(0xFF3B2450), 0.28)!;
    final light = Color.lerp(fur, Colors.white, 0.62)!;

    // Feet stay on the ground while the body breathes.
    for (final x in const [-17.0, 17.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, -5 - math.max(0, stretch) * 4), width: 25, height: 13), fill(dark));
    }
    canvas.scale(1 / math.sqrt(tall), tall);

    // Tail.
    canvas.save();
    canvas.translate(32, -24);
    canvas.rotate(math.sin(t * 3) * 0.22);
    canvas.drawCircle(const Offset(9, -5), 11, fill(dark));
    canvas.drawCircle(const Offset(11, -8), 7, fill(light));
    canvas.restore();

    // Ears.
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 23, -72);
      canvas.rotate(side * (0.3 + math.sin(t * 1.7 + side) * 0.05 - stretch * 0.25));
      canvas.drawPath(Path()
        ..moveTo(-12, 8)
        ..quadraticBezierTo(-9, -24, 0, -25)
        ..quadraticBezierTo(9, -24, 12, 8), fill(fur));
      canvas.drawPath(Path()
        ..moveTo(-6, 6)
        ..quadraticBezierTo(-5, -15, 0, -16)
        ..quadraticBezierTo(5, -15, 6, 6), fill(const Color(0xFFFFB3C6)));
      canvas.restore();
    }

    final body = Rect.fromLTRB(-38, -84, 38, -4);
    canvas.drawRRect(
      RRect.fromRectAndCorners(body, topLeft: const Radius.circular(37), topRight: const Radius.circular(37), bottomLeft: const Radius.circular(30), bottomRight: const Radius.circular(30)),
      Paint()..shader = RadialGradient(center: const Alignment(-0.35, -0.6), radius: 1.15, colors: [Color.lerp(fur, Colors.white, 0.35)!, fur, dark], stops: const [0, 0.55, 1]).createShader(body),
    );
    canvas.drawOval(const Rect.fromLTRB(-23, -36, 23, -6), fill(light.withValues(alpha: 0.9)));

    // Arms: lifted while jumping.
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 35, -36);
      canvas.rotate(side * (-0.4 - math.max(0, stretch) * 1.7 + math.sin(t * 2.2 + side) * 0.07));
      canvas.drawOval(const Rect.fromLTRB(-7, -3, 7, 20), fill(Color.lerp(fur, dark, 0.45)!));
      canvas.restore();
    }

    // The face.
    final blink = glad || (t + 1.3) % 4.1 < 0.13;
    for (final side in const [-1.0, 1.0]) {
      final eye = Offset(side * 15, -56);
      if (blink) {
        canvas.drawArc(Rect.fromCenter(center: eye + const Offset(0, 2), width: 15, height: 12), math.pi, math.pi, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF2E2140));
      } else {
        canvas.drawOval(Rect.fromCenter(center: eye, width: 20, height: 23), fill(Colors.white));
        final pupil = eye + Offset(gaze.dx.clamp(-1, 1) * 3.2, gaze.dy.clamp(-1, 1) * 3.6);
        canvas.drawOval(Rect.fromCenter(center: pupil, width: 13, height: 16), fill(const Color(0xFF2E2140)));
        canvas.drawCircle(pupil + const Offset(-2.6, -4), 3, fill(Colors.white));
        canvas.drawCircle(pupil + const Offset(2.4, 3.6), 1.5, fill(Colors.white70));
      }
      canvas.drawOval(Rect.fromCenter(center: Offset(side * 27, -43), width: 12, height: 7.5), fill(const Color(0x88FF7F9C)));
    }
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, -47), width: 7, height: 5), fill(const Color(0xFF6B3A55)));
    canvas.drawPath(Path()
      ..moveTo(-8, -42)
      ..quadraticBezierTo(0, -40, 8, -42)
      ..quadraticBezierTo(6, -31, 0, -31)
      ..quadraticBezierTo(-6, -31, -8, -42), fill(const Color(0xFF7A2F4C)));
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, -33.5), width: 8, height: 4.5), fill(const Color(0xFFFF8FA3)));

    _dressed(canvas, t, fill);
    canvas.restore();
  }

  void _dressed(Canvas canvas, double t, Paint Function(Color) fill) {
    switch (look.kind) {
      case LookKind.world:
        // A scarf and a star on the head, in the colours of the world.
        _scarf(canvas, look.seed, fill);
        star(canvas, const Offset(0, -94), 10, fill(const Color(0xFFFFCE3D)), math.sin(t * 1.5) * 0.2);
      case LookKind.meadow:
        // A sprout.
        canvas.drawLine(const Offset(0, -83), const Offset(0, -96), Paint()
          ..strokeWidth = 3
          ..color = const Color(0xFF3E9B52));
        for (final side in const [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(0, -95);
          canvas.rotate(side * (0.9 + math.sin(t * 2) * 0.1));
          canvas.drawOval(const Rect.fromLTRB(-5, -17, 5, 1), fill(const Color(0xFF66C26A)));
          canvas.restore();
        }
      case LookKind.sea:
        // Goggles pushed up, and a snorkel.
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-31, -84, 31, -70), const Radius.circular(8)), fill(const Color(0xFF2B5C8A)));
        for (final x in const [-14.0, 14.0]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(x, -78), width: 24, height: 16), fill(const Color(0xFFFF6B6B)));
          canvas.drawOval(Rect.fromCenter(center: Offset(x, -78), width: 18, height: 11), fill(const Color(0xFFBDF3FF)));
        }
        canvas.drawPath(Path()
          ..moveTo(38, -50)
          ..quadraticBezierTo(46, -56, 45, -98), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFF6B6B));
      case LookKind.space:
        // A round helmet of glass.
        final glass = Rect.fromCircle(center: const Offset(0, -62), radius: 47);
        canvas.drawOval(glass, Paint()..shader = const RadialGradient(center: Alignment(-0.5, -0.6), radius: 1.2, colors: [Color(0x66FFFFFF), Color(0x1ABFF6FF), Color(0x40BFF6FF)]).createShader(glass));
        canvas.drawOval(glass, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xCCEAFBFF));
        canvas.drawLine(const Offset(0, -109), const Offset(0, -117), Paint()
          ..strokeWidth = 2.5
          ..color = Colors.white);
        canvas.drawCircle(const Offset(0, -119), 4.5, fill(Color.lerp(const Color(0xFFFF6B6B), const Color(0xFFFFE066), 0.5 + 0.5 * math.sin(t * 3))!));
      case LookKind.candy:
        // A hat of cream, with a cherry.
        for (final (y, wide) in const [(-82.0, 46.0), (-91.0, 33.0), (-99.0, 20.0)]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(0, y), width: wide, height: 14), fill(y == -91 ? const Color(0xFFFFD9EC) : Colors.white));
        }
        canvas.drawCircle(const Offset(0, -108), 6, fill(const Color(0xFFE8345E)));
        canvas.drawCircle(const Offset(-2, -110), 1.8, fill(Colors.white70));
      case LookKind.snow:
        _scarf(canvas, const Color(0xFFE2574C), fill);
        canvas.drawPath(Path()
          ..moveTo(-31, -76)
          ..quadraticBezierTo(0, -122, 31, -76)
          ..close(), fill(const Color(0xFFE2574C)));
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-34, -83, 34, -71), const Radius.circular(6)), fill(Colors.white));
        canvas.drawCircle(const Offset(0, -102), 8, fill(Colors.white));
    }
  }

  void _scarf(Canvas canvas, Color color, Paint Function(Color) fill) {
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-33, -30, 33, -20), const Radius.circular(6)), fill(color));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(12, -26, 23, -5), const Radius.circular(4)), fill(Color.lerp(color, Colors.black, 0.12)!));
  }
}
