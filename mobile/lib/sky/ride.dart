import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart';
import '../home/look.dart';
import 'rider.dart';
import 'storm.dart';
import 'storm_art.dart';

/// The flight itself: where the rider is, how fast, and through which world. It knows nothing of questions.
///
/// There is no race in it. Between questions the road is free to play on, and while something is asked the rider
/// glides and waits for as long as it takes.
class Ride extends ChangeNotifier {
  Ride(this.look);

  Look look;

  /// The world that opens through a gate: how much of it is seen, from 0 to 1, and from where on the screen.
  Look? next;
  double reveal = 0;
  Offset revealAt = Offset.zero;

  double t = 8, d = 0, speed = glide;
  static const glide = 7.0, play = 12.0, chase = 16.0, rush = 34.0;

  /// After the storm, which is faster than playing on the road.
  bool chasing = false;

  /// Left to right, from -1 to 1: where the rider is, and where they are going.
  double x = 0, aim = 0;
  double lean = 0;

  /// How much there is to play with on the road, from 0 to 1, and whether there should be.
  double fun = 0;
  bool free = false;

  /// On the way to a gate, from 0 to 1, and where it is on the screen.
  double fly = 0;
  Offset flyTo = Offset.zero;

  double trick = 1;
  int trickKind = 0;

  /// The stars that were picked up, and how many in a row, for the tune.
  final taken = <int>{};
  int _tune = 0;

  /// Called with the number of the star in the tune.
  ValueChanged<int>? onStar;

  static const starStep = 3.0;
  final _path = <(double, double)>[];

  void step(double dt) {
    dt = math.min(dt, 0.05);
    t += dt;
    d += speed * dt;
    speed += ((chasing ? chase : free ? play : glide) - speed) * math.min(1, dt * 1.6);
    final before = x;
    x += (aim - x) * math.min(1, dt * 7);
    lean += (((x - before) / dt * 0.32).clamp(-1.0, 1.0) - lean) * math.min(1, dt * 9);
    fun += ((free ? 1 : 0) - fun) * math.min(1, dt * 3.5);
    if (trick < 1) {
      trick = math.min(1, trick + dt / 0.85);
    }
    _path.add((d, x));
    if (_path.length > 90) {
      _path.removeAt(0);
    }
    if (fun > 0.5) {
      final near = ((d + SkyView.riderZ) / starStep).floor();
      for (var k = near; k <= near + 1; k++) {
        final way = k * starStep - d - SkyView.riderZ;
        if (way.abs() < 0.9 && starOn(k) && (starX(k) - x).abs() < 0.3 && taken.add(k)) {
          onStar?.call(_tune++);
        }
      }
    }
    notifyListeners();
  }

  /// Something done in the air, only for the joy of it.
  void doTrick([int? kind]) {
    if (trick >= 1) {
      trickKind = kind ?? (trickKind + 1) % 3;
      trick = 0;
    }
  }

  void touch() => notifyListeners();

  /// Stars come in groups, each group a curve to follow.
  static bool starOn(int k) => k % 9 < 6;
  static double starX(int k) => math.sin((k ~/ 9) * 2.4 + (k % 9) * 0.34) * 0.72;

  /// Where the rider was when the road was at [at].
  double was(double at) {
    for (var i = _path.length - 1; i >= 0; i--) {
      if (_path[i].$1 <= at) {
        return _path[i].$2;
      }
    }
    return _path.isEmpty ? x : _path.first.$2;
  }

  double get bend => math.sin(d * 0.011) * 0.8 + math.sin(d * 0.027 + 1) * 0.5;
  double get rise => math.sin(d * 0.014 + 2);
}

/// How the world is seen on a screen of some size.
class SkyView {
  SkyView(this.size)
      : focal = math.min(size.width * 1.36, size.height * 1.9),
        horizon = size.height * 0.4,
        ground = size.height * 0.86;

  static const riderZ = 3.6;
  final Size size;
  final double focal, horizon, ground;

  double get high => (ground - horizon) * riderZ / focal;

  /// How far to a side the rider goes, in the world.
  double get reach => size.width * 0.38 * riderZ / (focal * (1 - _follow));
  double get half => reach + 0.6;
  static const _follow = 0.4;

  double scale(double z) => focal / z;

  Offset at(Ride ride, double x, double y, double z) {
    final s = focal / z;
    final far = math.max(0, z - riderZ);
    return Offset(
      size.width / 2 + (x - ride.x * reach * _follow) * s + ride.bend * far * far * 0.0042 * s,
      horizon + (high - y) * s - ride.rise * far * far * 0.0011 * s,
    );
  }

  /// How big the friend is, as a part of their own drawing.
  double get rider => math.min(size.width * 0.0031, size.height * 0.0021).clamp(0.85, 1.9);

  Offset riderAt(Ride ride) => Offset.lerp(at(ride, ride.x * reach, 0, riderZ), ride.flyTo, Curves.easeInOut.transform(ride.fly))!;

  /// Where on the road, from -1 to 1, something on the screen is.
  double aimAt(double dx) => ((dx / size.width - 0.5) / 0.38).clamp(-1.0, 1.0);
}

/// The whole flight, drawn: sky, islands, road, stars, and the friend on the board.
class RidePainter extends CustomPainter {
  RidePainter(this.ride, this.style, {this.rider = true, this.storm}) : super(repaint: Listenable.merge([ride, style]));

  final Ride ride;
  final ValueNotifier<SkyStyle> style;
  final bool rider;
  final Storm? storm;

  @override
  bool shouldRepaint(RidePainter old) => old.ride != ride || old.storm != storm;

  Paint _fill(Color c) => Paint()..color = c;

  @override
  void paint(Canvas canvas, Size size) {
    final view = SkyView(size);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (storm case final storm? when storm.shake > 0) {
      // A little larger while it shakes, so no edge is seen.
      canvas.translate(size.width / 2 + math.sin(storm.t * 71) * 16 * storm.shake, size.height / 2 + math.sin(storm.t * 53) * 12 * storm.shake);
      canvas.scale(1 + 0.11 * storm.shake);
      canvas.translate(-size.width / 2, -size.height / 2);
    }
    _world(canvas, view, ride.look);
    if (ride.next case final next? when ride.reveal > 0) {
      final r = Curves.easeIn.transform(ride.reveal) * size.longestSide * 1.25;
      final hole = Path()..addOval(Rect.fromCircle(center: ride.revealAt, radius: r));
      canvas.save();
      canvas.clipPath(hole);
      _world(canvas, view, next);
      canvas.restore();
      for (final (wide, color) in [(34.0, rainbow(ride.t * 0.4, a: 0.35)), (16.0, rainbow(ride.t * 0.4 + 0.15, a: 0.8)), (5.0, Colors.white)]) {
        canvas.drawCircle(ride.revealAt, r, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = wide
          ..color = color);
      }
    }
    if (storm case final storm? when ride.reveal == 0) {
      paintStorm(canvas, view, ride, storm);
    }
    _rush(canvas, view);
    // After a crash it blinks, and nothing else can hit.
    if (rider && ((storm?.safe ?? 0) <= 0 || (storm!.t * 9).floor().isEven)) {
      _trail(canvas, view);
      final s = view.rider * (1 - 0.45 * ride.fly);
      final at = view.riderAt(ride);
      // Its shadow stays on the road.
      if (ride.trick < 1) {
        canvas.drawOval(Rect.fromCenter(center: at + Offset(0, 14 * s), width: 80 * s, height: 16 * s), _fill(const Color(0x40000000)));
      }
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(s);
      paintRider(canvas, ride.look, style.value, ride.t, lean: ride.lean, trick: ride.trick, kind: ride.trickKind);
      canvas.restore();
    }
    if (storm case final storm?) {
      paintStormNear(canvas, view, ride, storm);
    }
    canvas.restore();
  }

  void _world(Canvas canvas, SkyView view, Look look) {
    final size = view.size;
    final land = LandscapePainter(look, _still);
    land.air(canvas, size, ride.t, Offset(ride.x * 1.4, 0));
    _below(canvas, view, look);
    _islands(canvas, view, look, land);
    _road(canvas, view, look);
    _toys(canvas, view, look);
  }

  static final _still = ValueNotifier(0.0);

  /// Far under the road: the colours of the land, and clouds that pass.
  void _below(Canvas canvas, SkyView view, Look look) {
    final size = view.size;
    final top = view.horizon - size.height * 0.06;
    final box = Rect.fromLTRB(0, top, size.width, size.height);
    final deep = look.night ? Color.lerp(look.sky[0], look.seed, 0.35)! : Color.lerp(look.hills[1], look.seed, 0.25)!;
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0, 0.16, 1], colors: [
          look.sky[2].withValues(alpha: 0),
          Color.lerp(look.sky[2], look.hills[0], 0.35)!,
          deep,
        ]).createShader(box),
    );
    for (var i = 0; i < 12; i++) {
      const long = 46.0;
      final z = long - (ride.d * 0.55 + i * long / 12 + scatter(i, 61) * 3) % long + 2.4;
      final side = scatter(i + (ride.d * 0.55 / long).floor(), 62) * 2 - 1;
      final at = view.at(ride, side * 17, -3.4, z);
      final r = view.scale(z) * (1.1 + scatter(i, 63));
      final shown = ((long - z) / 12).clamp(0.0, 1.0) * ((z - 2.4) / 2).clamp(0.0, 1.0);
      final paint = _fill((look.night ? look.sky[1] : Colors.white).withValues(alpha: 0.34 * shown));
      canvas.drawOval(Rect.fromCenter(center: at, width: r * 3.2, height: r * 0.8), paint);
      canvas.drawOval(Rect.fromCenter(center: at - Offset(r * 0.4, r * 0.28), width: r * 1.7, height: r * 0.8), paint);
    }
  }

  /// Small islands that float at both sides, with what grows in this world.
  void _islands(Canvas canvas, SkyView view, Look look, LandscapePainter land) {
    const gap = 5.5;
    const count = 11;
    final first = (ride.d / gap).floor();
    for (var j = first + count; j >= first; j--) {
      final z = j * gap - ride.d + 2.2;
      if (z < 1.5) {
        continue;
      }
      final side = j.isEven ? -1 : 1;
      final x = side * (view.half + 1.9 + scatter(j, 71) * 4.6);
      final y = scatter(j, 72) * 2.6 - 1.7;
      final at = view.at(ride, x, y, z);
      final r = view.scale(z) * (0.75 + 0.75 * scatter(j, 73)) * ((count * gap - z + 2.2) / 9).clamp(0.0, 1.0);
      if (r < 2 || at.dx < -r * 2 || at.dx > view.size.width + r * 2) {
        continue;
      }
      floatingIsland(canvas, at, r, look, j);
      canvas.save();
      canvas.translate(at.dx - r * 0.25, at.dy);
      land.plant(canvas, r * 0.4, j, 2, ride.t + j, scatter(j, 74));
      canvas.translate(r * 0.62, r * 0.1);
      land.plant(canvas, r * 0.24, j + 1, 2, ride.t + j, scatter(j, 75));
      canvas.restore();
    }
  }

  /// A road of light: bands of colour, two bright edges, and lines that run to the far end.
  void _road(Canvas canvas, SkyView view, Look look) {
    const long = 2.4;
    const far = 27;
    final hue = HSLColor.fromColor(look.seed).hue / 360;
    final first = (ride.d / long).floor();
    for (var k = first + far; k >= first; k--) {
      final near = math.max(1.7, k * long - ride.d + 0.6), end = (k + 1) * long - ride.d + 0.6;
      if (end <= near) {
        continue;
      }
      final shown = ((far * long - near) / 22).clamp(0.0, 1.0);
      final h = view.half;
      Path strip(double a, double b, [double y = 0]) => Path()
        ..addPolygon([view.at(ride, a, y, near), view.at(ride, b, y, near), view.at(ride, b, y, end), view.at(ride, a, y, end)], true);
      final turn = hue + 0.16 * math.sin(k * 0.42) + k * 0.006;
      canvas.drawPath(strip(-h, h), _fill(rainbow(turn, s: 0.78, l: k.isEven ? 0.5 : 0.57, a: 0.9 * shown)));
      canvas.drawPath(strip(-h * 0.86, h * 0.86), _fill(Colors.black.withValues(alpha: 0.13 * shown)));
      for (final line in [-h / 3, h / 3]) {
        if (k.isEven) {
          canvas.drawPath(strip(line - 0.045, line + 0.045), _fill(Colors.white.withValues(alpha: 0.6 * shown)));
        }
      }
      for (final side in const [-1, 1]) {
        final edge = k % 2 == 0 ? Colors.white : rainbow(turn + 0.45, l: 0.68);
        canvas.drawPath(strip(side * (h + 0.3), side * h, 0), _fill(edge.withValues(alpha: 0.28 * shown)));
        canvas.drawPath(strip(side * (h + 0.14), side * h, 0.1), _fill(edge.withValues(alpha: shown)));
      }
    }
  }

  /// Rings over the road and stars on it. They are there between questions, and step aside for one.
  void _toys(Canvas canvas, SkyView view, Look look) {
    if (ride.fun < 0.02) {
      return;
    }
    const gap = 26.0;
    for (var j = ((ride.d + 60) / gap).floor(); j * gap > ride.d + 1.8; j--) {
      final z = j * gap - ride.d;
      final shown = ride.fun * ((58 - z) / 14).clamp(0.0, 1.0);
      if (shown <= 0) {
        continue;
      }
      final a = view.at(ride, -view.half - 0.2, 0, z), b = view.at(ride, view.half + 0.2, 0, z);
      final tall = view.scale(z) * (view.half * 1.15);
      final arch = Rect.fromLTRB(a.dx, a.dy - tall, b.dx, a.dy + tall);
      for (final (wide, color) in [(0.42, rainbow(j * 0.21, a: 0.3 * shown)), (0.2, rainbow(j * 0.21, l: 0.66, a: shown)), (0.06, Colors.white.withValues(alpha: shown))]) {
        canvas.drawArc(arch, math.pi, math.pi, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = wide * view.scale(z)
          ..color = color);
      }
    }
    final first = ((ride.d + 2) / Ride.starStep).floor();
    for (var k = first + 15; k >= first; k--) {
      final z = k * Ride.starStep - ride.d;
      if (!Ride.starOn(k) || z < 1.9 || ride.taken.contains(k)) {
        continue;
      }
      final shown = ride.fun * ((46 - z) / 10).clamp(0.0, 1.0);
      final at = view.at(ride, Ride.starX(k) * view.reach, 0.42, z);
      final r = view.scale(z) * 0.19 * shown;
      final glow = Rect.fromCircle(center: at, radius: r * 2);
      canvas.drawOval(glow, Paint()..shader = const RadialGradient(colors: [Color(0x99FFF3A8), Color(0x00FFF3A8)]).createShader(glow));
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(0.35 + 0.65 * math.cos(ride.t * 3.4 + k).abs(), 1);
      star(canvas, Offset(0, r * 0.12), r * 1.04, _fill(const Color(0xFFC77800)));
      star(canvas, Offset.zero, r, _fill(const Color(0xFFFFD23F)));
      star(canvas, Offset(0, -r * 0.05), r * 0.55, _fill(const Color(0xFFFFF0A6)));
      canvas.restore();
    }
  }

  /// Lines of light from the far end, while the board rushes.
  void _rush(Canvas canvas, SkyView view) {
    final much = ((ride.speed - Ride.play - 2) / 18).clamp(0.0, 1.0);
    if (much <= 0) {
      return;
    }
    final from = Offset(view.size.width / 2, view.horizon);
    final long = view.size.longestSide;
    for (var i = 0; i < 46; i++) {
      final way = Offset.fromDirection(scatter(i, 81) * math.pi * 2);
      final out = (scatter(i, 82) + ride.t * (1.3 + scatter(i, 83))) % 1;
      canvas.drawLine(from + way * long * (0.16 + out * 0.5), from + way * long * (0.2 + out * 0.72), Paint()
        ..strokeWidth = 1 + 4 * out
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.6 * much * math.sin(out * math.pi)));
    }
  }

  void _trail(Canvas canvas, SkyView view) {
    final kind = style.value.trail;
    final lift = Curves.easeInOut.transform(ride.fly);
    Offset back(double z, [double x = 0]) {
      final was = ride.was(ride.d - (SkyView.riderZ - z) * 1.1);
      final road = view.at(ride, was * view.reach + x, 0.05, z);
      // On the way to a gate the trail is drawn up after the board.
      final near = (z - 1.5) / (SkyView.riderZ - 1.5);
      return Offset.lerp(road, view.riderAt(ride) + Offset(x * view.scale(SkyView.riderZ) * 0.5, 0), lift * near * near)!;
    }

    const steps = 12;
    double zOf(int i) => SkyView.riderZ - 0.1 - (SkyView.riderZ - 1.6) * i / steps;
    if (kind == 0) {
      // Six ribbons, side by side.
      for (var c = 0; c < 6; c++) {
        for (var i = 0; i < steps; i++) {
          final a = zOf(i), b = zOf(i + 1);
          final left = -0.42 + c * 0.14;
          canvas.drawPath(
            Path()..addPolygon([back(a, left), back(a, left + 0.145), back(b, left + 0.145), back(b, left)], true),
            _fill(rainbow(c / 6.5, a: 0.8 * (1 - i / steps))),
          );
        }
      }
      return;
    }
    const gap = 0.16;
    final first = (ride.d / gap).floor();
    for (var k = first; k > first - 13; k--) {
      final gone = ride.d - k * gap;
      final z = SkyView.riderZ - 0.15 - gone;
      if (z < 1.6) {
        break;
      }
      final at = back(z, (scatter(k, 91) - 0.5) * 0.75) - Offset(0, scatter(k, 92) * view.scale(z) * 0.14);
      paintTrailSign(canvas, kind, at, view.scale(z) * (0.05 + 0.05 * scatter(k, 93)), k, ride.t, (1 - gone / 2.1).clamp(0.0, 1.0));
    }
  }
}

/// A piece of land in the air: its top at [at], [r] to each side.
void floatingIsland(Canvas canvas, Offset at, double r, Look look, int i, {double flat = 0.3}) {
  final grass = look.hills[2];
  final rock = Color.lerp(look.trunk, look.hills[1], 0.25)!;
  final under = Path()..moveTo(at.dx - r, at.dy);
  for (var k = 1; k <= 6; k++) {
    final x = -1 + k / 3.5;
    under.lineTo(at.dx + r * x, at.dy + r * (0.35 + 0.75 * (1 - x * x) * (0.6 + 0.5 * scatter(i * 7 + k, 76))));
  }
  under
    ..lineTo(at.dx + r, at.dy)
    ..close();
  final box = Rect.fromLTRB(at.dx - r, at.dy, at.dx + r, at.dy + r * 1.3);
  canvas.drawPath(under, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [rock, Color.lerp(rock, Colors.black, 0.38)!]).createShader(box));
  final top = Rect.fromCenter(center: at, width: r * 2.08, height: r * flat * 2);
  canvas.drawOval(top.shift(Offset(0, r * 0.07)), Paint()..color = Color.lerp(grass, Colors.black, 0.22)!);
  canvas.drawOval(top, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(grass, Colors.white, 0.28)!, grass]).createShader(top));
}
