import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../api/models.dart';
import 'nail_art.dart';

/// Everything the arena draws: the stadium, the goal and the hoop, balls that turn in space, shirts, and cards.
///
/// Drawn in code, together with free pictures from assets/arena and assets/studio. The lists here are what a
/// [SportDesign] points into: add to their ends only, so an album keeps looking the same.

// ---- The lists ----

/// The colours are those of the nail studio, so one list serves both.
final sportColors = nailColors.sublist(0, firstMixed);
const shirtPatterns = 8;
const cardFrames = 4;

/// The magic of a ball: its look, the colours of its trail, and its picture among [studioPhotos], if any.
class BallMagic {
  const BallMagic(this.trail, {this.photo});

  final List<Color> trail;
  final int? photo;
}

const ballMagics = [
  BallMagic([Color(0xFFFFFFFF), Color(0xFFDCEBFF)]),
  BallMagic([Color(0xFFFFF3B0), Color(0xFFFFB627), Color(0xFFFF5A1F), Color(0xFFD91E18)]),
  BallMagic([Color(0xFFFFFFFF), Color(0xFFBFF2FF), Color(0xFF55C8FF), Color(0xFF2A7BFF)]),
  BallMagic([Color(0xFFFFFFFF), Color(0xFFFFF27A), Color(0xFFB88CFF), Color(0xFF6A2BFF)]),
  BallMagic([Color(0xFFFF4F6D), Color(0xFFFFC93C), Color(0xFF47E08A), Color(0xFF45B4FF), Color(0xFFB66BFF)]),
  BallMagic([Color(0xFFFFE9D0), Color(0xFFFF9E6B), Color(0xFF66C7FF), Color(0xFF7B4DFF)], photo: 9),
  BallMagic([Color(0xFFFFFFFF), Color(0xFFC9B6FF), Color(0xFF6D6BFF)], photo: 2),
  BallMagic([Color(0xFFB8FF7A), Color(0xFF35C97A), Color(0xFF1C8BFF)], photo: 4),
  BallMagic([Color(0xFFFFF1A0), Color(0xFF6FA8FF), Color(0xFF2B4FB8)], photo: 6),
  BallMagic([Color(0xFFFFFFFF), Color(0xFF9CC9E8), Color(0xFF23507F)], photo: 7),
];

final arenaPhotos = PhotoShelf('arena', const ['city', 'desert', 'dusk', 'volcano']);

/// Where to play: a picture down to its horizon, and the two colours of the ground. The first is drawn.
class Stadium {
  const Stadium(this.near, this.far, {this.arena, this.studio, this.horizon = 1});

  final Color near;
  final Color far;

  /// The place of its picture in [arenaPhotos] or in [studioPhotos].
  final int? arena;
  final int? studio;

  /// How far down its picture the ground begins.
  final double horizon;

  ui.Image? get photo => arena != null ? arenaPhotos.of(arena!) : studio != null ? StudioPhotos.of(studio!) : null;
}

const stadiums = [
  Stadium(Color(0xFF2FA84F), Color(0xFF1C7A3A)),
  Stadium(Color(0xFF3A4A78), Color(0xFF1D2850), arena: 0, horizon: 0.99),
  Stadium(Color(0xFFE09A55), Color(0xFFC07A3C), arena: 1, horizon: 0.52),
  Stadium(Color(0xFF6B566B), Color(0xFF45384F), arena: 2, horizon: 0.42),
  Stadium(Color(0xFFDDEBF7), Color(0xFFA9C4DC), arena: 3, horizon: 0.33),
  Stadium(Color(0xFFBFE3E0), Color(0xFF3F7F7D), studio: 3, horizon: 0.86),
  Stadium(Color(0xFF8D8796), Color(0xFF47414F), studio: 9, horizon: 0.95),
  Stadium(Color(0xFF7CCB6B), Color(0xFF4B9A48), studio: 1, horizon: 0.95),
  Stadium(Color(0xFF3C6EA8), Color(0xFF1E3A6B), studio: 6, horizon: 0.72),
];

/// A soft light around a point. A gradient, since a wide blur on every frame is slow.
void paintGlow(Canvas canvas, Offset c, double r, Color color) => canvas.drawCircle(c, r, Paint()..shader = ui.Gradient.radial(c, r, [color, color.withValues(alpha: color.a * 0.45), color.withValues(alpha: 0)], const [0, 0.5, 1]));

// ---- Space ----

/// The pitch is laid out on this board and scaled to its place.
const pitchBoard = Size(400, 500);
const _horizon = 205.0;
const _eye = 1.7;
const _back = 4.0;
const _focal = 660.0;

/// A point of the field, in metres: to the right, up, and away from the learner, who stands before 0.
class Spot3 {
  const Spot3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  /// How many units of the board a metre takes there.
  double get scale => _focal / (z + _back);

  Offset get board => Offset(200 + x * scale, _horizon + (_eye - y) * scale);
}

const goalFar = 12.0;
const goalHalf = 4.0;
const goalHigh = 2.8;
const hoopFar = 9.0;
const hoopHigh = 3.3;
const hoopWide = 0.62;
const ballRadius = 0.27;

/// The place in the plane [far] metres away that a point of the board shows.
Spot3 aimAt(Offset board, double far) {
  final scale = _focal / (far + _back);
  return Spot3((board.dx - 200) / scale, _eye - (board.dy - _horizon) / scale, far);
}

/// How a ball is turned: a rotation, kept as a matrix of three rows.
class Turn {
  Turn();

  List<double> _m = [1, 0, 0, 0, 1, 0, 0, 0, 1];

  (double, double, double) apply((double, double, double) p) => (
        _m[0] * p.$1 + _m[1] * p.$2 + _m[2] * p.$3,
        _m[3] * p.$1 + _m[4] * p.$2 + _m[5] * p.$3,
        _m[6] * p.$1 + _m[7] * p.$2 + _m[8] * p.$3,
      );

  /// Turns it further, around an axis of length one.
  void by((double, double, double) axis, double angle) {
    final (x, y, z) = axis;
    final (c, s) = (math.cos(angle), math.sin(angle));
    final k = 1 - c;
    final r = [
      c + x * x * k, x * y * k - z * s, x * z * k + y * s, //
      y * x * k + z * s, c + y * y * k, y * z * k - x * s,
      z * x * k - y * s, z * y * k + x * s, c + z * z * k,
    ];
    _m = [
      for (var i = 0; i < 3; i++)
        for (var j = 0; j < 3; j++) r[i * 3] * _m[j] + r[i * 3 + 1] * _m[3 + j] + r[i * 3 + 2] * _m[6 + j],
    ];
  }
}

typedef _P = (double, double, double);

_P _unit(_P p) {
  final l = math.sqrt(p.$1 * p.$1 + p.$2 * p.$2 + p.$3 * p.$3);
  return (p.$1 / l, p.$2 / l, p.$3 / l);
}

/// The panels of a ball: twelve five-sided patches, and the seams between them.
final (List<List<_P>>, List<(_P, _P)>) _panels = () {
  final g = (1 + math.sqrt(5)) / 2;
  final corners = <_P>[
    for (final a in [-1.0, 1.0])
      for (final b in [-g, g]) ...[(0, a, b), (a, b, 0), (b, 0, a)],
  ];
  double far(_P a, _P b) => math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2) + math.pow(a.$3 - b.$3, 2));
  // The point a third of the way from one corner to its neighbour.
  _P third(_P a, _P b) => _unit((2 * a.$1 + b.$1, 2 * a.$2 + b.$2, 2 * a.$3 + b.$3));
  final patches = <List<_P>>[];
  final seams = <(_P, _P)>[];
  for (final (i, a) in corners.indexed) {
    final near = [for (final b in corners) if (a != b && far(a, b) < 2.1) b];
    final patch = [near.first];
    // Neighbours in order around the corner: each next to the one before.
    while (patch.length < near.length) {
      patch.add(near.firstWhere((b) => !patch.contains(b) && far(patch.last, b) < 2.1));
    }
    patches.add([for (final b in patch) third(a, b)]);
    for (final b in near) {
      if (corners.indexOf(b) > i) {
        seams.add((third(a, b), third(b, a)));
      }
    }
  }
  return (patches, seams);
}();

/// A ball, turned by [turn]. [sport] is the kind of ball.
void paintBall(Canvas canvas, Offset c, double r, SportDesign d, Turn turn, {double t = 0}) {
  final box = Rect.fromCircle(center: c, radius: r);
  final round = Path()..addOval(box);
  final base = sportColors[d.ball % sportColors.length];
  final panel = sportColors[d.panels % sportColors.length];
  final magic = ballMagics[d.magic % ballMagics.length];
  if (d.magic > 0) {
    paintGlow(canvas, c, r * (1.9 + 0.15 * math.sin(t * 5)), magic.trail[1].withValues(alpha: 0.95));
  }
  canvas.save();
  canvas.clipPath(round);
  if (magic.photo != null) {
    paintPolish(canvas, round, box, NailPaint(color: d.ball, finish: nailFinishes + magic.photo!), t: t, place: 2);
  } else if (d.magic == 4) {
    canvas.drawRect(box, Paint()..shader = ui.Gradient.sweep(c, [...magic.trail, magic.trail.first], const [0, 0.2, 0.4, 0.6, 0.8, 1], TileMode.clamp, 0, math.pi * 2, (Matrix4.translationValues(c.dx, c.dy, 0)..rotateZ(t * 1.5)..multiply(Matrix4.translationValues(-c.dx, -c.dy, 0))).storage));
  } else if (d.magic > 0) {
    canvas.drawRect(box, Paint()..shader = ui.Gradient.radial(c + Offset(math.sin(t * 2) * r * 0.25, r * 0.2), r * 1.25, [magic.trail[0], magic.trail[1], magic.trail[2], magic.trail.last], const [0, 0.35, 0.72, 1]));
  } else {
    canvas.drawRect(box, Paint()..color = base);
  }
  Offset at(_P p) => c + Offset(p.$1, -p.$2) * r;
  final ink = d.magic > 0 ? Colors.white.withValues(alpha: 0.6) : Color.lerp(panel, Colors.black, 0.35)!;
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.045
    ..strokeCap = StrokeCap.round
    ..color = ink;
  if (d.sport == 1) {
    // Two rings and two curves, as on a ball for a hoop.
    line.strokeWidth = r * 0.06;
    for (final (tilt, side) in [(0, 0.0), (1, 0.0), (2, 0.55), (2, -0.55)]) {
      Path? path;
      for (var i = 0; i <= 48; i++) {
        final a = i / 48 * math.pi * 2;
        final p = turn.apply(switch (tilt) {
          0 => (math.cos(a), math.sin(a), 0.0),
          1 => (0.0, math.cos(a), math.sin(a)),
          _ => _unit((side * (1.25 - 0.55 * math.cos(2 * a)), math.sin(a), math.cos(a))),
        });
        if (p.$3 < 0) {
          if (path != null) {
            canvas.drawPath(path, line);
          }
          path = null;
          continue;
        }
        path == null ? path = (Path()..moveTo(at(p).dx, at(p).dy)) : path.lineTo(at(p).dx, at(p).dy);
      }
      if (path != null) {
        canvas.drawPath(path, line);
      }
    }
  } else {
    final (patches, seams) = _panels;
    for (final (a, b) in seams) {
      final (p, q) = (turn.apply(a), turn.apply(b));
      if (p.$3 > -0.15 && q.$3 > -0.15) {
        canvas.drawLine(at(p), at(q), line);
      }
    }
    final fill = Paint()..color = d.magic > 0 ? Colors.white.withValues(alpha: 0.26) : panel;
    for (final patch in patches) {
      final turned = [for (final p in patch) turn.apply(p)];
      if (turned.every((p) => p.$3 > -0.12)) {
        final shape = Path()..addPolygon([for (final p in turned) at(p)], true);
        canvas.drawPath(shape, fill);
        canvas.drawPath(shape, line);
      }
    }
  }
  if (d.magic == 3) {
    // Lightning jumps over it.
    final random = math.Random((t * 11).floor());
    final bolt = Path()..moveTo(c.dx - r, c.dy + (random.nextDouble() - 0.5) * r);
    for (var i = 1; i <= 6; i++) {
      bolt.lineTo(c.dx - r + i * r / 3, c.dy + (random.nextDouble() - 0.5) * r * 1.3);
    }
    canvas.drawPath(bolt, Paint()..style = PaintingStyle.stroke..strokeWidth = r * 0.07..color = Colors.white);
  }
  // Light from above on one side, and dark on the far edge, make it round.
  canvas.drawRect(box, Paint()..shader = ui.Gradient.radial(c + Offset(-r * 0.32, -r * 0.4), r * 1.5, const [Color(0x59FFFFFF), Color(0x00FFFFFF), Color(0x33000022), Color(0xB3000014)], const [0, 0.35, 0.72, 1]));
  canvas.drawOval(
    Rect.fromCenter(center: c + Offset(-r * 0.36, -r * 0.46), width: r * 0.6, height: r * 0.34),
    Paint()..color = const Color(0x99FFFFFF)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.1),
  );
  canvas.restore();
}

// ---- The place ----

/// The stadium and its ground, painted past the edges of the board so that it fills the screen behind it.
class PitchPainter extends CustomPainter {
  PitchPainter({required this.design, this.clock, this.bleed = EdgeInsets.zero, this.excited, this.lines = true})
      : super(repaint: Listenable.merge([clock, excited]));

  final SportDesign design;
  final ValueNotifier<double>? clock;

  /// How much of the screen there is around the board, in pixels.
  final EdgeInsets bleed;

  /// From 0 to 1: how loud the crowd is now.
  final ValueNotifier<double>? excited;
  final bool lines;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / pitchBoard.width, size.height / pitchBoard.height);
    canvas.save();
    canvas.translate((size.width - pitchBoard.width * s) / 2, size.height - pitchBoard.height * s);
    canvas.scale(s);
    final side = (size.width / s - pitchBoard.width) / 2;
    final view = Rect.fromLTRB(-side - bleed.left / s, pitchBoard.height - size.height / s - bleed.top / s, pitchBoard.width + side + bleed.right / s, pitchBoard.height + bleed.bottom / s);
    canvas.clipRect(view);
    final place = stadiums[design.stadium % stadiums.length];
    final t = clock?.value ?? 0;
    final sky = Rect.fromLTRB(view.left, view.top, view.right, _horizon + 1);
    final photo = place.photo;
    if (photo != null) {
      final high = photo.height * place.horizon;
      final fit = math.max(sky.width / photo.width, sky.height / high) * 1.04;
      final from = Size(sky.width / fit, sky.height / fit);
      final drift = photo.width * 0.012 * math.sin(t * 0.2);
      canvas.drawImageRect(photo, Rect.fromLTWH((photo.width - from.width) / 2 + drift, high - from.height, from.width, from.height), sky, Paint()..filterQuality = FilterQuality.medium);
    } else {
      _stands(canvas, sky, t);
    }
    _ground(canvas, view, place, t);
    canvas.restore();
  }

  void _stands(Canvas canvas, Rect sky, double t) {
    canvas.drawRect(sky, Paint()..shader = ui.Gradient.linear(sky.topCenter, sky.bottomCenter, const [Color(0xFF050B26), Color(0xFF14286B), Color(0xFF3E58B8)], const [0, 0.6, 1]));
    final loud = excited?.value ?? 0;
    const top = _horizon - 96;
    // The roof, the stand, and its edge.
    double bend(double x) => 0.00018 * (x - 200) * (x - 200);
    Path band(double from, double to) {
      final path = Path()..moveTo(sky.left, from - bend(sky.left));
      for (var i = 1; i <= 20; i++) {
        final x = sky.left + sky.width * i / 20;
        path.lineTo(x, from - bend(x));
      }
      for (var i = 20; i >= 0; i--) {
        final x = sky.left + sky.width * i / 20;
        path.lineTo(x, to);
      }
      return path..close();
    }

    canvas.drawPath(band(top, _horizon), Paint()..shader = ui.Gradient.linear(const Offset(0, top), const Offset(0, _horizon), const [Color(0xFF0A1030), Color(0xFF26347A)]));
    // The crowd wears the colours of the learner's shirt, and jumps when something happens.
    final random = math.Random(3);
    final colors = [sportColors[design.shirt % sportColors.length], sportColors[design.trim % sportColors.length], const Color(0xFFFFD7B5), const Color(0xFF9FB2FF), const Color(0xFF5A6AB8)];
    final points = [for (final _ in colors) <Offset>[]];
    const seat = 9.0;
    for (var row = 0; row < 9; row++) {
      for (var x = sky.left; x < sky.right; x += seat) {
        final jitter = random.nextDouble();
        final jump = loud * 5 * math.max(0, math.sin(t * 13 + x * 0.05 + jitter * 3));
        final y = top + 14 + row * 9 - bend(x) * (1 - row / 12) - jump;
        points[random.nextInt(colors.length)].add(Offset(x + jitter * 5, y));
      }
    }
    for (final (i, color) in colors.indexed) {
      canvas.drawPoints(ui.PointMode.points, points[i], Paint()..color = color.withValues(alpha: 0.85)..strokeWidth = 5.2..strokeCap = StrokeCap.round);
    }
    // Cameras in the crowd.
    for (var i = 0; i < 9; i++) {
      final on = math.sin(t * (2.3 + i * 0.37) + i * 1.9);
      if (on > 0.93 - loud * 0.5) {
        final x = sky.left + sky.width * ((i * 0.381 + (t * 0.6).floor() * 0.17) % 1);
        paintTwinkle(canvas, Offset(x, top + 22 + (i * 29) % 60 - bend(x)), 9, Colors.white);
      }
    }
    // Moving boards along the pitch.
    final board = Rect.fromLTRB(sky.left, _horizon - 13, sky.right, _horizon + 1);
    canvas.drawRect(board, Paint()..color = const Color(0xFF0B1238));
    for (var x = sky.left - 60 + (t * 22) % 60; x < sky.right; x += 60) {
      canvas.drawPath(starPath(Offset(x, board.center.dy), 4.5, 5, 0.5), Paint()..color = colors[0]);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 12, board.top + 5, 34, 4), const Radius.circular(2)), Paint()..color = colors[1].withValues(alpha: 0.8));
    }
    // Floodlights.
    for (final x in [18.0, 120.0, 280.0, 382.0]) {
      final lamp = Offset(x, top - 46 - bend(x));
      canvas.drawLine(lamp, Offset(x, top + 4), Paint()..strokeWidth = 3..color = const Color(0xFF26315F));
      paintGlow(canvas, lamp, 52 + 9 * loud, const Color(0x99CFE2FF));
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(lamp + Offset((i % 3 - 1) * 9, (i ~/ 3) * 9 - 5), 3.6, Paint()..color = Colors.white);
      }
      canvas.drawPath(
        Path()..addPolygon([lamp, Offset(200 + (x - 200) * 0.2 - 70, 330), Offset(200 + (x - 200) * 0.2 + 70, 330)], true),
        Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.linear(lamp, const Offset(200, 330), const [Color(0x2ED5E4FF), Color(0x00D5E4FF)]),
      );
    }
  }

  void _ground(Canvas canvas, Rect view, Stadium place, double t) {
    final wood = design.sport == 1 && design.stadium == 0;
    final (near, far) = wood ? (const Color(0xFFE2A35F), const Color(0xFFB87436)) : (place.near, place.far);
    final field = Rect.fromLTRB(view.left, _horizon, view.right, view.bottom);
    canvas.drawRect(field, Paint()..shader = ui.Gradient.linear(field.topCenter, Offset(field.center.dx, 500), [far, near]));
    double y(double z) => Spot3(0, 0, z).board.dy;
    if (wood) {
      final plank = Paint()..color = const Color(0x268A4F1E)..strokeWidth = 1;
      for (var x = -40.0; x <= 40; x += 0.8) {
        canvas.drawLine(Spot3(x, 0, 60).board, Spot3(x, 0, -2.6).board, plank);
      }
    } else {
      for (var z = -3.0; z < 40; z += 4) {
        canvas.drawRect(Rect.fromLTRB(view.left, y(z + 2), view.right, math.min(view.bottom, y(z))), Paint()..color = const Color(0x24FFFFFF));
      }
    }
    if (lines) {
      final chalk = Paint()..style = PaintingStyle.stroke..color = const Color(0xCCFFFFFF)..strokeJoin = StrokeJoin.round;
      void run(List<Spot3> points, {bool close = false}) => canvas.drawPath(
            Path()..addPolygon([for (final p in points) p.board], close),
            chalk..strokeWidth = 0.09 * points.first.scale,
          );
      if (design.sport == 1) {
        canvas.drawPath(Path()..addPolygon([for (final p in const [Spot3(-1.9, 0, 9), Spot3(1.9, 0, 9), Spot3(1.9, 0, 4), Spot3(-1.9, 0, 4)]) p.board], true), Paint()..color = sportColors[design.shirt % sportColors.length].withValues(alpha: 0.75));
        run(const [Spot3(-1.9, 0, 9), Spot3(1.9, 0, 9), Spot3(1.9, 0, 4), Spot3(-1.9, 0, 4)], close: true);
        run([for (var i = 0; i <= 24; i++) Spot3(1.9 * math.cos(i / 24 * math.pi), 0, 4 - 1.7 * math.sin(i / 24 * math.pi))]);
        run(const [Spot3(-12, 0, 9.6), Spot3(12, 0, 9.6)]);
      } else {
        run(const [Spot3(-30, 0, goalFar), Spot3(30, 0, goalFar)]);
        run(const [Spot3(-5.4, 0, goalFar), Spot3(-5.4, 0, 9), Spot3(5.4, 0, 9), Spot3(5.4, 0, goalFar)]);
        run([for (var i = 0; i <= 24; i++) Spot3(2.4 * math.cos(i / 24 * math.pi), 0, 9 - 1.8 * math.sin(i / 24 * math.pi))]);
      }
    }
    // Light falls in the middle of the field.
    canvas.drawRect(field, Paint()..shader = ui.Gradient.radial(const Offset(200, 330), math.max(260, view.width * 0.6), const [Color(0x2EFFFFFF), Color(0x00FFFFFF), Color(0x73000010)], const [0, 0.5, 1]));
  }

  @override
  bool shouldRepaint(PitchPainter old) => old.design != design || old.bleed != bleed || old.lines != lines || old.clock != clock;
}

/// What the ball is aimed at: a goal with its net, or a hoop. The net gives where the ball went in.
void paintTarget(Canvas canvas, SportDesign d, {Spot3? hit, double push = 0, double t = 0}) => d.sport == 1 ? _paintHoop(canvas, d, push, t) : _paintGoal(canvas, hit, push);

void _paintGoal(Canvas canvas, Spot3? hit, double push) {
  const deep = 1.7;
  Offset net(double x, double y, double z) {
    var bulge = 0.0;
    if (hit != null && push > 0) {
      final d2 = (x - hit.x) * (x - hit.x) + (y - hit.y) * (y - hit.y);
      bulge = push * 1.5 * math.exp(-d2 / 1.1);
    }
    return Spot3(x, y, z + bulge).board;
  }

  final string = Paint()..style = PaintingStyle.stroke..strokeWidth = 0.9..color = const Color(0xA6FFFFFF);
  void thread(Offset Function(double) at) {
    final path = Path();
    for (var i = 0; i <= 14; i++) {
      final p = at(i / 14);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, string);
  }

  canvas.drawPath(Path()..addPolygon([const Spot3(-goalHalf, 0, goalFar).board, const Spot3(-goalHalf, goalHigh, goalFar).board, const Spot3(goalHalf, goalHigh, goalFar).board, const Spot3(goalHalf, 0, goalFar).board], true), Paint()..color = const Color(0x2E000020));
  for (var x = -goalHalf; x <= goalHalf + 0.01; x += 0.4) {
    thread((u) => net(x, goalHigh * u, goalFar + deep * (1 - u * 0.35)));
    thread((u) => net(x, goalHigh, goalFar + deep * 0.65 * u));
  }
  for (var y = 0.0; y <= goalHigh + 0.01; y += 0.4) {
    final back = goalFar + deep * (1 - y / goalHigh * 0.35);
    thread((u) => net(-goalHalf + 2 * goalHalf * u, y, back));
    for (final side in [-goalHalf, goalHalf]) {
      thread((u) => net(side, y, goalFar + (back - goalFar) * u));
    }
  }
  final posts = Path()..addPolygon([const Spot3(-goalHalf, 0, goalFar).board, const Spot3(-goalHalf, goalHigh, goalFar).board, const Spot3(goalHalf, goalHigh, goalFar).board, const Spot3(goalHalf, 0, goalFar).board], false);
  Paint post(double w, Color c) => Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round..color = c;
  canvas.drawPath(posts.shift(const Offset(2, 2)), post(7, const Color(0x59000000)));
  canvas.drawPath(posts, post(6.5, const Color(0xFFB9C3D9)));
  canvas.drawPath(posts.shift(const Offset(-0.8, -0.8)), post(3.6, Colors.white));
}

void _paintHoop(Canvas canvas, SportDesign d, double push, double t) {
  const rim = Spot3(0, hoopHigh, hoopFar);
  final s = rim.scale;
  final c = rim.board;
  final color = sportColors[d.shirt % sportColors.length];
  // The post, then the glass board with its square.
  canvas.drawRect(Rect.fromLTRB(c.dx - 5, c.dy - 10, c.dx + 5, const Spot3(0, 0, hoopFar + 0.8).board.dy), Paint()..shader = ui.Gradient.linear(Offset(c.dx - 5, 0), Offset(c.dx + 5, 0), const [Color(0xFF3B4266), Color(0xFFAAB3D6), Color(0xFF2A3052)], const [0, 0.4, 1]));
  final board = Rect.fromCenter(center: c - Offset(0, 0.72 * s), width: 2.9 * s, height: 1.8 * s);
  final glass = RRect.fromRectAndRadius(board, const Radius.circular(6));
  canvas.drawRRect(glass, Paint()..shader = ui.Gradient.linear(board.topLeft, board.bottomRight, const [Color(0xD9FFFFFF), Color(0x8CCFE0FF), Color(0xCCF2F7FF)], const [0, 0.5, 1]));
  canvas.drawRRect(glass, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = color);
  canvas.drawRect(Rect.fromCenter(center: c - Offset(0, 0.5 * s), width: 0.95 * s, height: 0.72 * s), Paint()..style = PaintingStyle.stroke..strokeWidth = 3.5..color = color);
}

/// The rim and its net are in front of a ball that falls through, so they are painted after it.
void paintRim(Canvas canvas, double push, double t) {
  const rim = Spot3(0, hoopHigh, hoopFar);
  final s = rim.scale;
  final c = rim.board;
  final (w, h) = (hoopWide * s, 0.17 * s);
  final string = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.7..color = const Color(0xF2FFFFFF);
  final drop = 0.72 * s * (1 + 0.35 * push);
  final sway = math.sin(t * 18) * push * 5;
  Offset at(double a, double v) => c + Offset(math.cos(a) * w * (1 - 0.42 * v + 0.2 * push * math.sin(v * math.pi)) + sway * v, math.sin(a) * h * (1 - 0.3 * v) + drop * v);
  for (var i = 0; i < 12; i++) {
    for (final way in [-1, 1]) {
      final from = i * math.pi / 6;
      canvas.drawPath(Path()..addPolygon([for (var k = 0; k <= 4; k++) at(from + way * k * math.pi / 12, k / 4)], false), string);
    }
  }
  final ring = Rect.fromCenter(center: c, width: 2 * w, height: 2 * h);
  canvas.drawOval(ring.shift(const Offset(0, 2)), Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0x66000000));
  canvas.drawOval(ring, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xFFFF5A1F));
  canvas.drawArc(ring, math.pi, math.pi, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = const Color(0xFFFFC49E));
}

/// A star to aim at, floating.
void paintAim(Canvas canvas, Offset c, double r, int index, double t) {
  final p = c + Offset(0, 3 * math.sin(t * 2.4 + index * 2));
  final color = const [Color(0xFFFFD23C), Color(0xFF52E3FF), Color(0xFFFF6FB5)][index % 3];
  paintGlow(canvas, p, r * (2.2 + 0.2 * math.sin(t * 4 + index)), color.withValues(alpha: 0.8));
  canvas.drawCircle(p, r * 1.25, Paint()..style = PaintingStyle.stroke..strokeWidth = r * 0.16..color = Colors.white.withValues(alpha: 0.9));
  final star = starPath(p, r, 5, 0.52);
  canvas.drawPath(star, Paint()..shader = ui.Gradient.radial(p - Offset(r * 0.3, r * 0.3), r * 1.4, [Colors.white, color, Color.lerp(color, Colors.black, 0.25)!], const [0, 0.45, 1]));
  canvas.drawPath(star, Paint()..style = PaintingStyle.stroke..strokeWidth = r * 0.1..color = Colors.white);
}

/// A board that hangs from two ropes and carries an answer. [text] is laid out already.
void paintSign(Canvas canvas, Offset c, Size size, TextPainter text, int index, double t) {
  canvas.save();
  canvas.translate(c.dx, c.dy - size.height);
  canvas.rotate(0.035 * math.sin(t * 1.7 + index * 1.9));
  canvas.translate(0, size.height);
  final color = const [Color(0xFFFFD23C), Color(0xFF52E3FF), Color(0xFFFF6FB5)][index % 3];
  for (final x in [-0.32, 0.32]) {
    canvas.drawLine(Offset(size.width * x, -size.height / 2 - 26), Offset(size.width * x, -size.height / 2), Paint()..color = const Color(0xCCFFFFFF)..strokeWidth = 1.6);
  }
  paintGlow(canvas, Offset.zero, size.width * 0.78, color.withValues(alpha: 0.45));
  final board = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height), const Radius.circular(12));
  canvas.drawRRect(board, Paint()..shader = ui.Gradient.linear(Offset(0, -size.height / 2), Offset(0, size.height / 2), [Colors.white, Color.lerp(color, Colors.white, 0.72)!]));
  canvas.drawRRect(board, Paint()..style = PaintingStyle.stroke..strokeWidth = 3.4..color = color);
  final fit = math.min(1.0, math.min((size.width - 10) / text.width, (size.height - 6) / text.height));
  canvas.scale(fit);
  text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
  canvas.restore();
}

// ---- The shirt ----

Path _shirtPath(Rect r) {
  Offset at(double u, double v) => Offset(r.left + u * r.width, r.top + v * r.height);
  final p = Path()..moveTo(at(0.36, 0.04).dx, at(0.36, 0.04).dy);
  void line(double u, double v) => p.lineTo(at(u, v).dx, at(u, v).dy);
  void curve(double cu, double cv, double u, double v) => p.quadraticBezierTo(at(cu, cv).dx, at(cu, cv).dy, at(u, v).dx, at(u, v).dy);
  curve(0.5, 0.12, 0.64, 0.04);
  curve(0.76, 0.06, 0.84, 0.13);
  curve(0.94, 0.24, 1.0, 0.40);
  line(0.85, 0.48);
  curve(0.80, 0.42, 0.78, 0.36);
  curve(0.77, 0.7, 0.80, 0.97);
  curve(0.5, 1.03, 0.20, 0.97);
  curve(0.23, 0.7, 0.22, 0.36);
  curve(0.20, 0.42, 0.15, 0.48);
  line(0.0, 0.40);
  curve(0.06, 0.24, 0.16, 0.13);
  curve(0.24, 0.06, 0.36, 0.04);
  return p..close();
}

/// The back of a shirt, with its number.
void paintShirt(Canvas canvas, Rect r, SportDesign d, {double t = 0}) {
  final main = sportColors[d.shirt % sportColors.length];
  final trim = sportColors[d.trim % sportColors.length];
  final (w, h) = (r.width, r.height);
  Offset at(double u, double v) => Offset(r.left + u * w, r.top + v * h);
  final shape = _shirtPath(r);
  canvas.drawPath(shape.shift(Offset(w * 0.02, h * 0.04)), Paint()..color = const Color(0x80000018)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.05));
  canvas.save();
  canvas.clipPath(shape);
  canvas.drawRect(r.inflate(4), Paint()..color = main);
  final second = Paint()..color = trim;
  switch (d.pattern) {
    case 1:
      for (var i = 0; i < 5; i++) {
        canvas.drawRect(Rect.fromLTWH(r.left + w * (0.02 + i * 0.215), r.top, w * 0.1, h * 1.05), second);
      }
    case 2:
      for (var i = 0; i < 5; i++) {
        canvas.drawRect(Rect.fromLTWH(r.left, r.top + h * (0.14 + i * 0.2), w, h * 0.1), second);
      }
    case 3:
      canvas.drawPath(Path()..addPolygon([at(0.0, 0.08), at(0.22, 0.0), at(1.0, 0.86), at(0.86, 1.05)], true), second);
    case 4:
      canvas.drawRect(Rect.fromLTRB(r.center.dx, r.top, r.right, r.bottom + 9), second);
    case 5:
      final cell = w / 8;
      for (var i = 0; i < 8; i++) {
        for (var j = 0; j < 10; j++) {
          if ((i + j).isEven) {
            canvas.drawRect(Rect.fromLTWH(r.left + i * cell, r.top + j * cell, cell, cell), second);
          }
        }
      }
    case 6:
      canvas.drawPath(Path()..addPolygon([at(0.66, -0.05), at(0.3, 0.5), at(0.5, 0.5), at(0.34, 1.1), at(0.82, 0.38), at(0.58, 0.4), at(0.9, -0.05)], true), second);
    case 7:
      canvas.drawRect(r.inflate(4), Paint()..shader = ui.Gradient.linear(at(0.5, 0.15), at(0.5, 0.95), [main, trim]));
  }
  // Cuffs and hem.
  for (final (a, b) in [(at(0.0, 0.40), at(0.15, 0.48)), (at(1.0, 0.40), at(0.85, 0.48))]) {
    canvas.drawLine(a, b, Paint()..strokeWidth = h * 0.055..color = trim);
  }
  canvas.drawRect(Rect.fromLTRB(r.left, r.bottom - h * 0.045, r.right, r.bottom + h * 0.05), second);
  // Folds that move a little, as in a light wind.
  for (final (u, lean, dark) in [(0.30, 0.05, true), (0.38, 0.04, false), (0.64, -0.05, true), (0.72, -0.03, false)]) {
    final sway = 0.012 * math.sin(t * 1.7 + u * 9);
    final fold = Path()
      ..moveTo(at(u, 0.3).dx, at(u, 0.3).dy)
      ..quadraticBezierTo(at(u + lean + sway, 0.62).dx, at(u, 0.62).dy, at(u - lean + sway, 1.0).dx, at(u, 1.0).dy);
    canvas.drawPath(fold, Paint()..style = PaintingStyle.stroke..strokeWidth = w * 0.045..color = (dark ? Colors.black : Colors.white).withValues(alpha: dark ? 0.16 : 0.2)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.022));
  }
  canvas.drawRect(r.inflate(4), Paint()..shader = ui.Gradient.linear(r.centerLeft, r.centerRight, const [Color(0x66000010), Color(0x00000000), Color(0x26FFFFFF), Color(0x00000000), Color(0x73000010)], const [0, 0.28, 0.45, 0.68, 1]));
  canvas.restore();
  // The collar.
  canvas.drawPath(
    Path()..moveTo(at(0.36, 0.045).dx, at(0.36, 0.045).dy)..quadraticBezierTo(at(0.5, 0.125).dx, at(0.5, 0.125).dy, at(0.64, 0.045).dx, at(0.64, 0.045).dy),
    Paint()..style = PaintingStyle.stroke..strokeWidth = h * 0.035..strokeCap = StrokeCap.round..color = trim,
  );
  canvas.drawPath(shape, Paint()..style = PaintingStyle.stroke..strokeWidth = w * 0.008..color = const Color(0x59FFFFFF));
  // The number: light on a dark shirt and dark on a light one, with an edge that keeps it clear on any pattern.
  final light = main.computeLuminance() < 0.45;
  final ink = light ? Colors.white : const Color(0xFF14172E);
  final edge = light ? const Color(0xFF14172E) : Colors.white;
  for (final paint in [
    Paint()..style = PaintingStyle.stroke..strokeWidth = h * 0.05..strokeJoin = StrokeJoin.round..color = edge,
    Paint()..color = ink,
  ]) {
    final text = TextPainter(
      text: TextSpan(text: '${d.number}', style: TextStyle(fontFamily: 'Arial', fontSize: h * 0.42, fontWeight: FontWeight.w900, height: 1, foreground: paint)),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, at(0.5, 0.52) - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }
}

class ShirtPainter extends CustomPainter {
  ShirtPainter(this.design, {this.clock}) : super(repaint: clock);

  final SportDesign design;
  final ValueNotifier<double>? clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    final w = math.min(size.width, size.height / 1.08);
    canvas.translate(size.width / 2, size.height / 2 + math.sin(t * 1.4) * w * 0.012);
    // It turns a little from side to side, as something that hangs.
    canvas.scale(1 - 0.05 * (0.5 + 0.5 * math.sin(t * 0.9)), 1);
    canvas.rotate(math.sin(t * 0.9) * 0.02);
    paintShirt(canvas, Rect.fromCenter(center: Offset.zero, width: w, height: w * 1.08), design, t: t);
  }

  @override
  bool shouldRepaint(ShirtPainter old) => old.design != design;
}

/// One ball by itself, turning slowly.
class BallPainter extends CustomPainter {
  BallPainter(this.design, {this.clock}) : super(repaint: clock);

  final SportDesign design;
  final ValueNotifier<double>? clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    final turn = Turn()
      ..by((1, 0, 0), 0.5)
      ..by((0, 1, 0), 0.4 + t * 0.8);
    paintBall(canvas, size.center(Offset.zero), size.shortestSide * 0.42, design, turn, t: t);
  }

  @override
  bool shouldRepaint(BallPainter old) => old.design != design;
}

// ---- The card ----

/// A card to collect: the shirt and the ball in their stadium, in a frame that shines.
class CardPainter extends CustomPainter {
  CardPainter(this.design, {this.clock}) : super(repaint: clock);

  final SportDesign design;
  final ValueNotifier<double>? clock;

  static const shape = Size(300, 420);

  static List<Color> _metal(int frame, double t) => switch (frame) {
        1 => const [Color(0xFFF7FAFF), Color(0xFF8C99B5), Color(0xFFFFFFFF), Color(0xFF76839F), Color(0xFFE6ECF7)],
        2 => [for (var i = 0; i < 5; i++) HSVColor.fromAHSV(1, (i * 72 + t * 40) % 360, 0.45, 1).toColor()],
        3 => const [Color(0xFFFFE27A), Color(0xFFFF7A1F), Color(0xFFC4160D), Color(0xFFFF9A2E), Color(0xFF7A0A08)],
        _ => const [Color(0xFFFFF6CF), Color(0xFFE0A52E), Color(0xFFFFEFA8), Color(0xFFA86E10), Color(0xFFFFE08A)],
      };

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    canvas.scale(size.width / shape.width);
    final all = Offset.zero & shape;
    final outer = RRect.fromRectAndRadius(all, const Radius.circular(22));
    final inner = RRect.fromRectAndRadius(all.deflate(13), const Radius.circular(13));
    final metal = Paint()..shader = ui.Gradient.linear(all.topLeft, all.bottomRight, _metal(design.frame, t), [0, 0.28 + 0.06 * math.sin(t), 0.5, 0.74, 1]);
    canvas.drawRRect(outer, metal);
    canvas.save();
    canvas.clipRRect(inner);
    canvas.translate(13, 13);
    PitchPainter(design: design, clock: clock, lines: false).paint(canvas, Size(shape.width - 26, shape.height - 26));
    // Rays behind the shirt.
    const center = Offset(137, 168);
    for (var i = 0; i < 12; i++) {
      final from = i * math.pi / 6 + t * 0.15;
      canvas.drawPath(Path()..addPolygon([center, center + Offset.fromDirection(from, 420), center + Offset.fromDirection(from + math.pi / 14, 420)], true), Paint()..blendMode = BlendMode.plus..color = ballMagics[design.magic % ballMagics.length].trail[1].withValues(alpha: 0.10));
    }
    paintShirt(canvas, const Rect.fromLTWH(27, 38, 220, 238), design, t: t);
    final turn = Turn()
      ..by((1, 0, 0), 0.4)
      ..by((0, 1, 0), 0.6 + t * 0.7);
    canvas.drawOval(Rect.fromCenter(center: const Offset(208, 352), width: 100, height: 16), Paint()..color = const Color(0x80000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    paintBall(canvas, const Offset(208, 302), 48, design, turn, t: t);
    canvas.restore();
    canvas.drawRRect(inner, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..color = const Color(0x8C000000));
    // The corner with the number, and three stars at the foot.
    canvas.drawCircle(const Offset(48, 50), 31, metal);
    canvas.drawCircle(const Offset(48, 50), 25, Paint()..color = const Color(0xFF10142E));
    final text = TextPainter(text: TextSpan(text: '${design.number}', style: const TextStyle(fontFamily: 'Arial', fontSize: 27, fontWeight: FontWeight.w900, color: Colors.white, height: 1)), textDirection: TextDirection.ltr)..layout();
    text.paint(canvas, Offset(48 - text.width / 2, 50 - text.height / 2));
    text.dispose();
    for (var i = 0; i < 3; i++) {
      final c = Offset(46 + i * 32, 380);
      canvas.drawPath(starPath(c, 14, 5, 0.52), Paint()..color = const Color(0xB3000000));
      canvas.drawPath(starPath(c, 12, 5, 0.52), metal);
    }
    // A band of light passes over it.
    final pass = (t * 0.4) % 2.2;
    if (t > 0 && pass < 1) {
      canvas.save();
      canvas.clipRRect(outer);
      final x = -120 + pass * 540;
      canvas.drawPath(Path()..addPolygon([Offset(x, 0), Offset(x + 60, 0), Offset(x - 60, 420), Offset(x - 120, 420)], true), Paint()..color = const Color(0x4DFFFFFF)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CardPainter old) => old.design != design;
}
