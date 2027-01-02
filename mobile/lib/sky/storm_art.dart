import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart';
import '../home/look.dart';
import '../home/mascot.dart';
import 'ride.dart';
import 'storm.dart';

Paint _fill(Color c) => Paint()..color = c;

final _still = ValueNotifier(0.0);

/// A friend, standing on the middle of the canvas, about 100 high.
void paintFriend(Canvas canvas, int friend, double t) {
  _still.value = t;
  canvas.save();
  canvas.translate(-50, -104);
  MascotPainter(Look.of(LookKind.values[friend % LookKind.values.length]), _still).paint(canvas, const Size(100, 104));
  canvas.restore();
}

/// The storm and everything it sends, behind the rider.
void paintStorm(Canvas canvas, SkyView view, Ride ride, Storm storm) {
  final size = view.size;
  if (storm.weather > 0.01) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0xFF150A3A).withValues(alpha: 0.72 * storm.weather), const Color(0xFF150A3A).withValues(alpha: 0.12 * storm.weather)]).createShader(box),
    );
    final rain = Paint()
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.2 * storm.weather);
    for (var i = 0; i < 44; i++) {
      final y = (scatter(i, 41) + storm.t * (1.3 + scatter(i, 42))) % 1 * size.height, x = (scatter(i, 43) + storm.t * 0.05) % 1 * size.width;
      canvas.drawLine(Offset(x, y), Offset(x - 5, y + 20), rain);
    }
  }
  for (final bolt in storm.bolts) {
    _lane(canvas, view, ride, bolt);
  }
  _cloud(canvas, view, ride, storm);
  _stones(canvas, view, ride, storm, behind: true);
  for (final shot in storm.shots) {
    final part = (shot.t / Shot.time).clamp(0.0, 1.0);
    final from = view.riderAt(ride) - Offset(0, 60 * view.rider), to = view.at(ride, shot.x * view.reach, 1.9, storm.far);
    final at = Offset.lerp(from, to, part)!;
    star(canvas, at, 26 - 12 * part, _fill(const Color(0x66FFF3A8)), storm.t * 9);
    star(canvas, at, 18 - 8 * part, _fill(const Color(0xFFFFD23F)), storm.t * 9);
  }
}

/// What is already beside the rider, and the light of a strike.
void paintStormNear(Canvas canvas, SkyView view, Ride ride, Storm storm) {
  _stones(canvas, view, ride, storm, behind: false);
  for (final bolt in storm.bolts) {
    if (bolt.struck) {
      _strike(canvas, view.at(ride, Storm.lanes[bolt.lane] * view.reach, 0, SkyView.riderZ), view.size, bolt);
    }
  }
  final box = Offset.zero & view.size;
  if (storm.flash > 0) {
    canvas.drawRect(box, _fill(Colors.white.withValues(alpha: 0.3 * storm.flash)));
  }
  if (storm.hurtFlash > 0) {
    canvas.drawRect(box, Paint()..shader = RadialGradient(radius: 0.9, colors: [const Color(0x00FF3355), const Color(0xFFFF3355).withValues(alpha: 0.55 * storm.hurtFlash)], stops: const [0.55, 1]).createShader(box));
  }
}

/// The lane where lightning is about to come down: it is lit, with a target where the rider would be.
void _lane(Canvas canvas, SkyView view, Ride ride, Bolt bolt) {
  final x = Storm.lanes[bolt.lane] * view.reach, half = view.reach * 0.33;
  final part = (bolt.t / Bolt.warn).clamp(0.0, 1.0);
  final blink = 0.5 + 0.5 * math.sin(bolt.t * (10 + 14 * part));
  final gone = bolt.struck ? 1 - (bolt.t - Bolt.warn) / (Bolt.gone - Bolt.warn) : 1.0;
  final color = bolt.struck ? Colors.white : const Color(0xFFFFE23F);
  for (var z = 1.9; z < 26; z += 2.4) {
    canvas.drawPath(
      Path()..addPolygon([view.at(ride, x - half, 0.02, z), view.at(ride, x + half, 0.02, z), view.at(ride, x + half, 0.02, z + 2.4), view.at(ride, x - half, 0.02, z + 2.4)], true),
      _fill(color.withValues(alpha: (0.28 + 0.3 * part * blink) * gone * (1 - z / 30))),
    );
  }
  if (!bolt.struck) {
    final at = view.at(ride, x, 0.02, SkyView.riderZ), r = view.scale(SkyView.riderZ) * half;
    for (final much in [1.0, 1 - part]) {
      canvas.drawOval(Rect.fromCenter(center: at, width: r * 2 * much, height: r * 0.7 * much), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFFFF7A1A));
    }
  }
}

void _strike(Canvas canvas, Offset at, Size size, Bolt bolt) {
  final left = (1 - (bolt.t - Bolt.warn) / (Bolt.gone - Bolt.warn)).clamp(0.0, 1.0);
  final path = Path()..moveTo(at.dx + 40, -10);
  const many = 9;
  for (var i = 1; i <= many; i++) {
    final side = i == many ? 0.0 : (scatter(i + bolt.lane * 20, 51) - 0.5) * 90;
    path.lineTo(at.dx + 40 * (1 - i / many) + side, at.dy * i / many);
  }
  for (final (wide, color) in [(26.0, const Color(0xFF7DF0FF).withValues(alpha: 0.45 * left)), (11.0, const Color(0xFFFFF27A).withValues(alpha: left)), (4.0, Colors.white.withValues(alpha: left))]) {
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = wide
      ..color = color);
  }
  canvas.drawOval(Rect.fromCenter(center: at, width: 190 * (1.3 - left * 0.3), height: 52), _fill(Colors.white.withValues(alpha: 0.6 * left)));
}

void _stones(Canvas canvas, SkyView view, Ride ride, Storm storm, {required bool behind}) {
  for (final stone in storm.stones.reversed) {
    final z = stone.at - ride.d;
    if (z < 1.6 || z > 46 || (z >= SkyView.riderZ) != behind) {
      continue;
    }
    final on = view.at(ride, Storm.lanes[stone.lane] * view.reach, 0, z);
    final r = view.scale(z) * math.min(0.36, view.reach * 0.3) * ((46 - z) / 8).clamp(0.0, 1.0);
    canvas.drawOval(Rect.fromCenter(center: on, width: r * 2.5, height: r * 0.7), _fill(const Color(0x66000000)));
    canvas.save();
    canvas.translate(on.dx, on.dy - r * 0.9);
    // A glowing edge, so it is seen on every colour of the road.
    canvas.drawCircle(Offset.zero, r * 1.22, _fill(const Color(0x80FF6A2B)));
    canvas.rotate(storm.t * -5);
    final rock = Path()..addPolygon([for (var i = 0; i < 9; i++) Offset.fromDirection(i * math.pi * 2 / 9, r * (0.86 + 0.24 * scatter(i, 52)))], true);
    canvas.drawPath(rock, Paint()..shader = const RadialGradient(center: Alignment(-0.3, -0.4), colors: [Color(0xFF8D7BB5), Color(0xFF3A2A5E)]).createShader(Rect.fromCircle(center: Offset.zero, radius: r)));
    for (final (dx, dy, s) in const [(0.3, -0.25, 0.2), (-0.35, 0.1, 0.25), (0.15, 0.4, 0.16)]) {
      canvas.drawCircle(Offset(dx * r, dy * r), s * r, _fill(const Color(0xFF2A1B49)));
    }
    canvas.restore();
  }
}

/// The storm itself: an angry cloud, and under it the cage with the friend.
void _cloud(Canvas canvas, SkyView view, Ride ride, Storm storm) {
  final asked = 1 - storm.weather;
  final at = view.at(ride, storm.x * view.reach, 1.9, storm.far);
  final r = math.min(view.scale(storm.far) * 1.25, view.size.height * 0.17);
  final charged = storm.charged;
  canvas.save();
  canvas.translate(at.dx, at.dy + math.sin(storm.t * 2) * r * 0.06);
  if (charged > 0) {
    final glow = Rect.fromCircle(center: Offset(0, -r * 0.2), radius: r * (1.6 + charged + 0.1 * math.sin(storm.t * 18)));
    canvas.drawOval(glow, Paint()..shader = RadialGradient(colors: [const Color(0xFFFFF27A).withValues(alpha: 0.35 + 0.5 * charged), const Color(0x00FFF27A)]).createShader(glow));
    for (var i = 0; i < 5; i++) {
      final way = Offset.fromDirection(i * 1.26 + storm.t * 1.7);
      final side = Offset(-way.dy, way.dx);
      final zig = Path()
        ..moveTo(way.dx * r, way.dy * r - r * 0.2)
        ..lineTo(way.dx * r * 1.25 + side.dx * r * 0.14, way.dy * r * 1.25 - r * 0.2 + side.dy * r * 0.14)
        ..lineTo(way.dx * r * (1.4 + 0.4 * charged), way.dy * r * (1.4 + 0.4 * charged) - r * 0.2);
      canvas.drawPath(zig, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06
        ..color = Colors.white.withValues(alpha: 0.5 + 0.5 * charged));
    }
  }
  // The cage swings under it.
  canvas.save();
  canvas.rotate(math.sin(storm.t * 1.9) * 0.09);
  final cage = Rect.fromLTRB(-r * 0.46, r * 0.42, r * 0.46, r * 1.42);
  final bar = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.5, r * 0.05)
    ..color = const Color(0xFFFFD36B);
  canvas.drawLine(Offset(0, r * 0.1), Offset(0, cage.top), bar);
  canvas.drawRRect(RRect.fromRectAndRadius(cage, Radius.circular(r * 0.16)), _fill(const Color(0x66120B38)));
  canvas.save();
  canvas.translate(0, cage.bottom - r * 0.05);
  canvas.scale(r * 0.0079);
  paintFriend(canvas, storm.friend, storm.t);
  canvas.restore();
  canvas.drawRRect(RRect.fromRectAndRadius(cage, Radius.circular(r * 0.16)), bar);
  for (final x in const [-0.23, 0.0, 0.23]) {
    canvas.drawLine(Offset(x * r, cage.top), Offset(x * r, cage.bottom), bar..strokeWidth = math.max(1, r * 0.03));
  }
  canvas.restore();

  // While something is asked it is caught in ice, and waits.
  Color shade(Color c) => Color.lerp(c, const Color(0xFFBFE6FF), 0.6 * asked)!;
  final low = shade(const Color(0xFF2B1F55)), high = shade(const Color(0xFF6F5BB8));
  const puffs = [(-0.78, 0.1, 0.44), (0.78, 0.08, 0.46), (-0.4, -0.34, 0.54), (0.38, -0.4, 0.58), (0.0, 0.08, 0.66), (0.0, -0.55, 0.42)];
  for (final (x, y, s) in puffs) {
    canvas.drawCircle(Offset(x * r, y * r + r * 0.07), s * r, _fill(low));
  }
  for (final (x, y, s) in puffs) {
    final puff = Rect.fromCircle(center: Offset(x * r, y * r), radius: s * r);
    canvas.drawOval(puff, Paint()..shader = RadialGradient(center: const Alignment(-0.3, -0.5), colors: [high, low]).createShader(puff));
  }
  for (final side in const [-1.0, 1.0]) {
    final eye = Offset(side * r * 0.3, -r * 0.08);
    canvas.drawOval(Rect.fromCenter(center: eye, width: r * 0.36, height: r * 0.34), _fill(shade(const Color(0xFFFFE23F))));
    canvas.drawCircle(eye + Offset(ride.x * r * 0.05, r * 0.04), r * 0.08, _fill(const Color(0xFF1C1147)));
    canvas.drawPath(Path()..addPolygon([eye + Offset(side * r * 0.24, -r * 0.3), eye + Offset(-side * r * 0.2, -r * 0.1), eye + Offset(-side * r * 0.2, -r * 0.22), eye + Offset(side * r * 0.24, -r * 0.4)], true), _fill(low));
  }
  canvas.drawArc(Rect.fromCenter(center: Offset(0, r * 0.34), width: r * 0.44, height: r * 0.26), math.pi, math.pi, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = r * 0.07
    ..color = const Color(0xFF1C1147));
  canvas.restore();
}
