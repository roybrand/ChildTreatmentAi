import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../games/nail_art.dart';

/// Light that flies: glitter behind a brush, a burst when something opens, confetti for a finished look.
/// Whoever owns it calls [step] on every frame. Nothing is added when nothing should move.
class Sparkles extends ChangeNotifier {
  Sparkles({required this.moves});

  /// Whether anything on the screen moves now.
  final bool Function() moves;
  final _random = math.Random();
  final _all = <_Spark>[];

  static const _most = 420;
  static const bright = [Color(0xFFFFE38A), Color(0xFFFF7ABF), Color(0xFFFFFFFF), Color(0xFF8FE3FF), Color(0xFFC79BFF)];

  void trail(Offset at, Color color) => _add(2, (i) => _Spark(
        at + Offset(_random.nextDouble() * 24 - 12, _random.nextDouble() * 24 - 12),
        Offset(_random.nextDouble() * 50 - 25, -20 - _random.nextDouble() * 50),
        0.7,
        2 + _random.nextDouble() * 4,
        i.isEven ? color : Colors.white,
        0,
        60,
      ));

  void burst(Offset at, {int count = 40, double speed = 260, List<Color> colors = bright}) => _add(count, (i) {
        final way = Offset.fromDirection(_random.nextDouble() * math.pi * 2, speed * (0.25 + 0.75 * _random.nextDouble()));
        return _Spark(at, way, 0.9 + _random.nextDouble() * 0.7, 3 + _random.nextDouble() * 6, colors[i % colors.length], i % 3, 240);
      });

  void confetti(Size size) => _add(150, (i) => _Spark(
        Offset(_random.nextDouble() * size.width, -20 - _random.nextDouble() * size.height * 0.5),
        Offset(_random.nextDouble() * 80 - 40, 150 + _random.nextDouble() * 170),
        4,
        4 + _random.nextDouble() * 5,
        bright[i % bright.length],
        i % 4,
        20,
      ));

  void _add(int count, _Spark Function(int) make) {
    if (moves()) {
      for (var i = 0; i < count && _all.length < _most; i++) {
        _all.add(make(i));
      }
    }
  }

  void step(double dt) {
    if (_all.isEmpty) {
      return;
    }
    for (final s in _all) {
      s
        ..age += dt
        ..speed += Offset(0, s.pull * dt)
        ..at += s.speed * dt;
    }
    _all.removeWhere((s) => s.age >= s.life);
    notifyListeners();
  }
}

class _Spark {
  _Spark(this.at, this.speed, this.life, this.size, this.color, this.form, this.pull);

  Offset at;
  Offset speed;
  final double life;
  final double size;
  final Color color;

  /// A glint, a dot, a heart, or a strip of paper.
  final int form;
  final double pull;
  double age = 0;
}

class SparklesPainter extends CustomPainter {
  SparklesPainter(this.sparkles) : super(repaint: sparkles);

  final Sparkles sparkles;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in sparkles._all) {
      final left = 1 - s.age / s.life;
      final color = s.color.withValues(alpha: math.min(1, left * 2));
      switch (s.form) {
        case 0:
          canvas.drawPath(starPath(s.at, s.size * (0.6 + 0.4 * math.sin(s.age * 14)), 4, 0.2), Paint()..color = color);
        case 1:
          canvas.drawCircle(s.at, s.size * 0.4, Paint()..color = color);
        case 2:
          canvas.drawPath(heartPath(s.at, s.size * 0.7), Paint()..color = color);
        default:
          canvas.save();
          canvas.translate(s.at.dx, s.at.dy);
          canvas.rotate(s.age * 5 + s.size);
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: s.size * 1.3, height: s.size * 0.8 * math.cos(s.age * 7).abs() + 0.5), Paint()..color = color);
          canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(SparklesPainter old) => old.sparkles != sparkles;
}
