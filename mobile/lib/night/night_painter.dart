import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../home/landscape.dart' show scatter;
import '../home/look.dart';
import 'hack.dart';
import 'night.dart';

const neonBlue = Color(0xFF5CF2FF), neonPink = Color(0xFFFF4FB0), neonGold = Color(0xFFFFD84A), neonGreen = Color(0xFF5BFFA0), neonRed = Color(0xFFFF5566), nightInk = Color(0xFF0B0620);

/// Where the plane is on the screen. A step to the right is as long as a step up, so a slope of 1 looks like one.
class NightView {
  const NightView(this.unit, this.zero);

  final double unit;
  final Offset zero;

  Offset at(num x, num y) => zero + Offset(x * unit, -y * unit);

  static const _left = 1.7, _wide = 13.0, _high = 9.7, hud = 44.0;

  /// Near the bike and going up and down with it, for the picture on the door.
  factory NightView.near(Size size, double y) {
    final unit = size.height / 6.6;
    return NightView(unit, Offset(unit * 2.4, size.height * 0.5 + unit * y.clamp(2.5, 5.2)));
  }

  factory NightView.riding(Size size) {
    final high = size.height - hud, unit = math.min(size.width / _wide, high / _high);
    final spare = high - unit * _high;
    return NightView(unit, Offset(unit * _left + math.max(0, size.width - unit * _wide) * 0.08, hud + spare * 0.42 + unit * 8.7));
  }

  /// Beside the panel of the hack, or above it.
  factory NightView.hacking(Size size) {
    final side = panelAside(size);
    final wide = size.width - (side ? panelWidth(size) : 0), high = size.height - (side ? 0 : panelHeight(size));
    final unit = math.min(wide / _wide, high / _high);
    return NightView(unit, Offset((wide - unit * _wide) / 2 + unit * _left, (high - unit * _high) / 2 + unit * 8.75));
  }

  static bool panelAside(Size size) => size.width > 600 && size.width > size.height * 1.1;
  static double panelWidth(Size size) => math.min(400, size.width * 0.47);
  static double panelHeight(Size size) => math.max(size.height * 0.45, size.height - size.width / _wide * _high);

  static NightView lerp(NightView a, NightView b, double t) => NightView(ui.lerpDouble(a.unit, b.unit, t)!, Offset.lerp(a.zero, b.zero, t)!);
}

/// The city, the ride and the plane that lights up in a hack.
class NightPainter extends CustomPainter {
  NightPainter({required this.night, required this.view, required this.hack, this.aim, this.missed, this.stairs = false, super.repaint});

  final Night night;
  final NightView Function(Size) view;

  /// How much of the plane is lit, from 0 to 1.
  final double Function() hack;

  /// The line that is being set, the last one that missed, and whether the steps between the drones are shown.
  final Beam? Function()? aim;
  final Beam? missed;
  final bool stairs;

  @override
  bool shouldRepaint(NightPainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final v = view(size), lit = hack();
    if (night.shake > 0) {
      canvas.translate(math.sin(night.t * 71) * night.shake * 9, math.cos(night.t * 57) * night.shake * 9);
    }
    _city(canvas, size, v);
    _rain(canvas, size);
    if (lit > 0.01) {
      canvas.drawRect((Offset.zero & size).inflate(20), Paint()..color = Color.fromRGBO(6, 4, 34, 0.62 * lit));
    }
    if (night.phase == NightPhase.boss || night.phase == NightPhase.done && night.t > 0 && night.booms.isNotEmpty) {
      _boss(canvas, v, lit);
    }
    for (final f in night.fences) {
      _fence(canvas, size, v, f, 1 - lit);
    }
    for (final r in night.rays) {
      _ray(canvas, size, v, r, 1 - lit);
    }
    if (lit > 0.01) {
      _plane(canvas, v, lit);
    }
    for (final s in night.scouts) {
      _scout(canvas, v, s, 1 - lit * 0.75);
    }
    for (final p in night.pulses) {
      final a = v.at(p.x - 0.7, p.y), b = v.at(p.x, p.y);
      _neon(canvas, a, b, night.drive > 0 ? neonGold : neonBlue, v.unit * 0.07, 0.9 * (1 - lit * 0.8));
    }
    for (final o in night.orbs) {
      _glow(canvas, v.at(o.x, o.y), v.unit * 0.75, neonPink, 0.7 * (1 - lit * 0.75));
      canvas.drawCircle(v.at(o.x, o.y), v.unit * 0.2, Paint()..color = Colors.white.withValues(alpha: 1 - lit * 0.75));
    }
    _aiming(canvas, size, v, lit);
    for (final d in night.drones) {
      if (!d.gone) {
        d.lock ? _lock(canvas, v, d) : _drone(canvas, v, d);
        if (lit > 0.5) {
          final rises = night.hack.beam.m.up > 0;
          // Where nothing else is: a line that rises leaves the left side of a drone free, and one that falls the right.
          final side = d.at.$2 == 0 || rises && stairs;
          final off = d.friend ? const Offset(0, -0.85) : side ? Offset(rises ? -1.2 : 1.2, -0.3) : const Offset(0, 0.95);
          _word(canvas, '(${d.at.$1}, ${d.at.$2})', v.at(d.x, d.y) + off * v.unit, math.max(12, v.unit * 0.32), d.friend ? neonGreen : Colors.white, lit);
        }
      }
    }
    _bike(canvas, v);
    _shot(canvas, size, v);
    for (final b in night.booms) {
      _boom(canvas, v, b);
    }
    canvas.restore();
    if (night.hurtFlash > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..shader = RadialGradient(radius: 0.9, colors: [const Color(0x00FF4466), neonRed.withValues(alpha: 0.45 * night.hurtFlash)], stops: const [0.55, 1]).createShader(Offset.zero & size),
      );
    }
  }

  // ---- Light ----

  static void _glow(Canvas canvas, Offset at, double r, Color color, [double a = 1]) => canvas.drawCircle(
        at,
        r,
        Paint()..shader = ui.Gradient.radial(at, r, [color.withValues(alpha: a.clamp(0, 1)), color.withValues(alpha: 0)]),
      );

  /// A line of light: wide and faint, then narrow and bright.
  static void _neon(Canvas canvas, Offset a, Offset b, Color color, double w, double alpha) {
    final p = Paint()..strokeCap = StrokeCap.round;
    for (final (wide, strong) in const [(4.5, 0.14), (2.4, 0.3), (1.0, 1.0)]) {
      canvas.drawLine(a, b, p..strokeWidth = w * wide..color = color.withValues(alpha: (alpha * strong).clamp(0, 1)));
    }
    canvas.drawLine(a, b, p..strokeWidth = w * 0.45..color = Colors.white.withValues(alpha: (alpha * 0.9).clamp(0, 1)));
  }

  static void _dashes(Canvas canvas, Offset a, Offset b, Paint paint, {double on = 9, double off = 7, double from = 0}) {
    final long = (b - a).distance;
    if (long < 1) {
      return;
    }
    final way = (b - a) / long;
    for (var d = from % (on + off) - on; d < long; d += on + off) {
      if (d + on > 0) {
        canvas.drawLine(a + way * math.max(0, d), a + way * math.min(long, d + on), paint);
      }
    }
  }

  static void _word(Canvas canvas, String words, Offset at, double size, Color color, double alpha, {bool box = true}) {
    final text = TextPainter(text: TextSpan(text: words, style: play(size, color: color.withValues(alpha: alpha.clamp(0, 1)))), textDirection: TextDirection.ltr)..layout();
    final place = at - Offset(text.width / 2, text.height / 2);
    if (box) {
      canvas.drawRRect(RRect.fromRectAndRadius((place & text.size).inflate(3), const Radius.circular(6)), Paint()..color = nightInk.withValues(alpha: 0.72 * alpha.clamp(0, 1)));
    }
    text
      ..paint(canvas, place)
      ..dispose();
  }

  // ---- The city ----

  static final _towers = <(int, int), (Path, Path, Path)>{};

  /// One strip of buildings, made once for every size: the walls, the windows, and the signs.
  static (Path, Path, Path) _strip(int layer, double u) {
    final key = (layer, u.round());
    if (_towers.length > 24) {
      _towers.clear();
    }
    return _towers.putIfAbsent(key, () {
      final walls = Path(), windows = Path(), signs = Path();
      var x = 0.0, i = layer * 100;
      while (x < 24) {
        final w = math.min(24 - x, 1.1 + scatter(i) * 1.7), h = (const [7.2, 5.0, 2.6][layer]) * (0.45 + scatter(i + 31) * 0.75);
        walls.addRect(Rect.fromLTWH(x * u, -h * u, (w - 0.06) * u, h * u + u * 12));
        if (scatter(i + 7) > 0.5) {
          walls.addRect(Rect.fromLTWH((x + w * 0.45) * u, -(h + 0.9) * u, 0.06 * u, 0.9 * u));
        }
        for (var r = 0.3; r < h + 3; r += 0.42) {
          for (var c = 0.2; c < w - 0.3; c += 0.34) {
            if (scatter(i * 31 + (r * 50).round() + (c * 90).round()) > 0.7) {
              windows.addRect(Rect.fromLTWH((x + c) * u, (-h + r) * u, 0.15 * u, 0.2 * u));
            }
          }
        }
        if (layer == 1 && scatter(i + 3) > 0.45) {
          signs.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH((x + w - 0.5) * u, (-h + 0.5) * u, 0.26 * u, 1.5 * u), Radius.circular(0.08 * u)));
        }
        x += w;
        i++;
      }
      return (walls, windows, signs);
    });
  }

  void _city(Canvas canvas, Size size, NightView v) {
    final ground = v.at(0, -0.75).dy;
    canvas.drawRect(
      (Offset.zero & size).inflate(20),
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, ground), const [Color(0xFF0A0524), Color(0xFF2B1060), Color(0xFF8E1F78), Color(0xFFFF6A88)], const [0, 0.5, 0.85, 1]),
    );
    // The moon, low and huge, behind everything.
    final moon = Offset(size.width * 0.68, ground - v.unit * 4.6), r = v.unit * 2.5;
    _glow(canvas, moon, r * 2.1, const Color(0xFFFF77C8), 0.4);
    canvas.drawCircle(moon, r, Paint()..shader = ui.Gradient.linear(moon - Offset(0, r), moon + Offset(0, r), const [Color(0xFFFFE9A8), Color(0xFFFF8FB8)]));
    for (var i = 0; i < 3; i++) {
      final u = v.unit, far = 24 * u, shift = -(night.way * const [0.04, 0.12, 0.34][i] * u) % far;
      final (walls, windows, signs) = _strip(i, u);
      for (var at = shift - far; at < size.width; at += far) {
        canvas
          ..save()
          ..translate(at, ground)
          ..drawPath(walls, Paint()..color = const [Color(0xFF3A1766), Color(0xFF1F0E4A), Color(0xFF0E0730)][i])
          ..drawPath(windows, Paint()..color = const [Color(0x66FF9AD0), Color(0x99FFCB7A), Color(0xAA66E6FF)][i])
          ..drawPath(signs, Paint()..color = const Color(0xCCFF4FB0))
          ..restore();
      }
    }
    // The road, and its light on the wet ground.
    canvas.drawRect(Rect.fromLTRB(-20, ground, size.width + 20, size.height + 20), Paint()..shader = ui.Gradient.linear(Offset(0, ground), Offset(0, math.max(ground + 1, size.height)), const [Color(0xFF2A0E58), Color(0xFF080418)]));
    final line = Paint()..color = const Color(0x55FF4FB0)..strokeWidth = 1.4;
    final shift = (night.way * 0.6) % 1;
    for (var i = -14; i < 15; i++) {
      final x = i - shift;
      canvas.drawLine(Offset(size.width / 2 + x * v.unit * 1.5, ground), Offset(size.width / 2 + x * v.unit * 4, size.height + 20), line);
    }
    for (var i = 1; i < 7; i++) {
      final y = ground + v.unit * 0.28 * i * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    _neon(canvas, Offset(-20, ground), Offset(size.width + 20, ground), neonPink, v.unit * 0.05, 0.9);
  }

  /// The rain hangs in the air when the world stops, since it falls by the way that was made and not by the clock.
  void _rain(Canvas canvas, Size size) {
    final fall = night.way * 46, fast = night.pace;
    final paint = Paint()..color = const Color(0x77BFE6FF)..strokeWidth = 1.3..strokeCap = StrokeCap.round;
    for (var i = 0; i < 70; i++) {
      final x = (scatter(i) * size.width * 1.3 - fall * (0.9 + scatter(i + 9) * 0.5)) % (size.width * 1.1), y = (scatter(i + 200) * size.height + fall * 1.3 * (0.8 + scatter(i + 5) * 0.5)) % size.height;
      final long = 2 + fast * (night.drive > 0 ? 46 : 20);
      if (fast < 0.3) {
        canvas.drawCircle(Offset(x, y), 1.8, paint);
      } else {
        canvas.drawLine(Offset(x, y), Offset(x + long * 0.75, y - long), paint);
      }
    }
    if (night.drive > 0) {
      for (var i = 0; i < 18; i++) {
        final y = scatter(i + 60) * size.height, x = (scatter(i + 90) * size.width - night.way * 120) % (size.width * 1.3) - 100;
        canvas.drawLine(Offset(x, y), Offset(x + 120, y), Paint()..color = neonGold.withValues(alpha: 0.35)..strokeWidth = 2);
      }
    }
  }

  // ---- The plane ----

  void _plane(Canvas canvas, NightView v, double lit) {
    final thin = Paint()..color = neonBlue.withValues(alpha: 0.2 * lit)..strokeWidth = 1;
    for (var x = 0; x <= Hack.width; x++) {
      canvas.drawLine(v.at(x, 0), v.at(x, Hack.top), thin);
    }
    for (var y = 0; y <= Hack.top; y++) {
      canvas.drawLine(v.at(0, y), v.at(Hack.width, y), thin);
    }
    _neon(canvas, v.at(0, 0), v.at(Hack.width + 0.6, 0), neonBlue, 1.6, 0.9 * lit);
    _neon(canvas, v.at(0, 0), v.at(0, Hack.top + 0.5), neonBlue, 1.6, 0.9 * lit);
    final size = math.max(11.0, v.unit * 0.32);
    for (var x = 1; x <= Hack.width; x++) {
      _word(canvas, '$x', v.at(x, -0.45), size, neonBlue, lit, box: false);
    }
    for (var y = 0; y <= Hack.top; y++) {
      _word(canvas, '$y', v.at(-0.38, y + (y == 0 ? -0.35 : 0)), size, neonBlue, lit);
    }
    _word(canvas, 'x', v.at(Hack.width + 0.85, 0), size * 1.2, neonBlue, lit, box: false);
    _word(canvas, 'y', v.at(0.4, Hack.top + 0.6), size * 1.2, neonBlue, lit, box: false);
  }

  /// The line from edge to edge of the screen, as far as it is over the plane.
  (Offset, Offset) _ends(NightView v, Beam b, Size size) => (v.at(0, b.b), v.at(24, b.at(24)));

  void _aiming(Canvas canvas, Size size, NightView v, double lit) {
    if (lit < 0.5 || night.phase == NightPhase.done) {
      return;
    }
    final h = night.hack;
    if (h.other case final other?) {
      final (a, b) = _ends(v, other, size);
      _dashes(canvas, a, b, Paint()..color = neonPink..strokeWidth = 3);
      // Its name stands on it, inside the plane.
      final x = [for (var x = 8.0; x >= 2; x -= 0.5) if (other.at(x) > 0.5 && other.at(x) < 7.6 && h.targets.every((t) => (t.$1 - x).abs() > 1.6)) x].firstOrNull ?? 2;
      _word(canvas, other.text, v.at(x, other.at(x)) - Offset(0, v.unit * 0.55), math.max(13, v.unit * 0.36), neonPink, 1);
    }
    if (missed case final missed? when night.shot == null) {
      final (a, b) = _ends(v, missed, size);
      _dashes(canvas, a, b, Paint()..color = Colors.white38..strokeWidth = 2, on: 4);
    }
    if (stairs && night.shot == null) {
      _stairs(canvas, v, h);
    }
    if (aim?.call() case final beam? when night.shot == null) {
      final end = h.live ? 24.0 : 1.5 / math.sqrt(1 + beam.m.value * beam.m.value);
      _dashes(canvas, v.at(0, beam.b), v.at(end, beam.at(end)), Paint()..color = neonGold..strokeWidth = 3.4..strokeCap = StrokeCap.round, from: night.t * 30);
      _glow(canvas, v.at(0, beam.b), v.unit * 0.6, neonGold, 0.6);
    }
  }

  /// So much to the right, and so much up: from one drone to the other, or from the bike to the first.
  void _stairs(Canvas canvas, NightView v, Hack h) {
    final m = h.beam.m;
    final (from, to) = switch (h.kind) {
      HackKind.slope => ((0, h.beam.b), h.targets.first),
      HackKind.both => (h.targets.first, h.targets.last),
      _ => ((h.targets.first.$1 - m.over, h.targets.first.$2 - m.up), h.targets.first),
    };
    final a = v.at(from.$1, from.$2), corner = v.at(to.$1, from.$2), b = v.at(to.$1, to.$2);
    _neon(canvas, a, corner, neonGreen, 2.2, 0.9);
    _neon(canvas, corner, b, neonGold, 2.2, 0.9);
    final up = to.$2 - from.$2, size = math.max(13.0, v.unit * 0.38);
    _word(canvas, '${to.$1 - from.$1}', Offset.lerp(a, corner, 0.5)! + Offset(0, (up > 0 ? 1 : -1) * v.unit * 0.42), size, neonGreen, 1);
    _word(canvas, up < 0 ? '−${-up}' : '+$up', Offset.lerp(corner, b, 0.5)! + Offset(v.unit * (to.$1 > 9 ? -0.5 : 0.5), 0), size, neonGold, 1);
  }

  // ---- What rides and flies ----

  void _bike(Canvas canvas, NightView v) {
    final u = v.unit, at = v.at(0, night.y + math.sin(night.t * 3) * 0.05 * night.pace);
    if (night.safe > 0 && !night.hacking && night.shot == null && (night.t * 7).floor().isEven && night.hurtFlash <= 0 && night.shield < Night.fullShield) {
      return;
    }
    final on = night.crashed ? 0.15 : 1.0;
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    if (night.drive > 0) {
      _glow(canvas, Offset(-0.4 * u, 0), u * 1.9, neonGold, 0.55);
    }
    canvas
      ..rotate(night.hacking || night.shot != null ? 0 : -night.lean)
      ..scale(u);
    // The fire behind, longer the faster.
    final long = (0.5 + night.pace * 1.1 + (night.drive > 0 ? 1.2 : 0)) * (0.9 + 0.1 * math.sin(night.t * 40)) * on;
    final fire = Path()..moveTo(-1.28, 0.02)..quadraticBezierTo(-1.3 - long * 0.4, 0.2, -1.3 - long, 0.13)..quadraticBezierTo(-1.3 - long * 0.4, 0.34, -1.28, 0.3)..close();
    canvas.drawPath(fire, Paint()..shader = ui.Gradient.linear(const Offset(-1.3, 0), Offset(-1.3 - long, 0), [Colors.white, neonPink, neonPink.withValues(alpha: 0)], const [0, 0.25, 1]));
    for (final x in const [-1.02, -0.02]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 0.52), width: 0.85, height: 0.26), Paint()..shader = ui.Gradient.radial(Offset(x, 0.52), 0.42, [neonBlue.withValues(alpha: 0.9 * on), neonBlue.withValues(alpha: 0)]));
    }
    // The body: long, low and dark, with a line of light.
    final body = Path()
      ..moveTo(0.42, 0.14)
      ..lineTo(0.05, -0.1)
      ..lineTo(-0.35, -0.16)
      ..lineTo(-0.62, 0.02)
      ..lineTo(-1.15, -0.2)
      ..lineTo(-1.35, -0.06)
      ..lineTo(-1.2, 0.34)
      ..lineTo(-0.2, 0.42)
      ..close();
    canvas
      ..drawPath(body, Paint()..shader = ui.Gradient.linear(const Offset(0, -0.2), const Offset(0, 0.42), const [Color(0xFF4A3B8F), Color(0xFF120A30)]))
      ..drawPath(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.035..color = neonBlue.withValues(alpha: on));
    canvas.drawLine(const Offset(-1.15, 0.14), const Offset(0.2, 0.2), Paint()..color = neonPink.withValues(alpha: on)..strokeWidth = 0.05..strokeCap = StrokeCap.round);
    // The rider, bent forward, with a scarf of light.
    final cloth = Paint()..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    final scarf = Path()..moveTo(-0.5, -0.62);
    for (var i = 1; i <= 8; i++) {
      scarf.lineTo(-0.5 - i * 0.14, -0.62 + math.sin(night.way * 1.6 - i * 0.8) * 0.015 * i);
    }
    canvas
      ..drawPath(scarf, cloth..strokeWidth = 0.11..color = neonPink)
      ..drawPath(Path()..moveTo(-0.78, -0.12)..lineTo(-0.44, 0.1)..lineTo(-0.56, 0.3), cloth..strokeWidth = 0.17..color = const Color(0xFF1B1238))
      ..drawPath(Path()..moveTo(-0.8, -0.16)..lineTo(-0.48, -0.56), cloth..strokeWidth = 0.27..color = const Color(0xFF2B1F5E))
      ..drawPath(Path()..moveTo(-0.52, -0.5)..lineTo(-0.28, -0.3)..lineTo(-0.04, -0.2), cloth..strokeWidth = 0.11..color = const Color(0xFF3B2C7A))
      ..drawCircle(const Offset(-0.36, -0.78), 0.22, Paint()..color = const Color(0xFF17102F))
      ..drawCircle(const Offset(-0.36, -0.78), 0.22, cloth..strokeWidth = 0.03..color = neonBlue.withValues(alpha: on))
      ..drawPath(Path()..moveTo(-0.3, -0.86)..quadraticBezierTo(-0.1, -0.82, -0.16, -0.7)..lineTo(-0.34, -0.72)..close(), Paint()..color = neonGold.withValues(alpha: on));
    canvas.restore();
    // The gun turns to the slope that is set.
    final m = night.shot?.m ?? (night.hacking ? aim?.call()?.m : null);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(m == null ? 0 : -math.atan(m.value))
      ..scale(u);
    for (final off in night.part ? const [-0.11, 0.11] : const [0.0]) {
      canvas
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-0.12, off - 0.07, 0.72, 0.14), const Radius.circular(0.05)), Paint()..color = const Color(0xFFD9D4FF))
        ..drawCircle(Offset(0.6, off), 0.07, Paint()..color = neonGold.withValues(alpha: on));
    }
    canvas
      ..drawCircle(Offset.zero, 0.15, Paint()..color = const Color(0xFF6A5BD0))
      ..restore();
  }

  static Path _hex(double r, [double turn = 0]) => Path()..addPolygon([for (var i = 0; i < 6; i++) Offset.fromDirection(turn + i * math.pi / 3, r)], true);

  void _drone(Canvas canvas, NightView v, Drone d) {
    final u = v.unit, at = v.at(d.x, d.y), main = d.friend ? neonGreen : neonRed;
    _glow(canvas, at, u * 1.1, main, 0.4);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(u);
    for (final s in const [-1.0, 1.0]) {
      final wide = 0.34 * (0.55 + 0.45 * math.sin(night.t * 30).abs());
      canvas
        ..drawLine(Offset(s * 0.25, -0.1), Offset(s * 0.6, -0.28), Paint()..color = const Color(0xFF9A93C9)..strokeWidth = 0.07)
        ..drawOval(Rect.fromCenter(center: Offset(s * 0.6, -0.34), width: wide * 2, height: 0.09), Paint()..color = Colors.white.withValues(alpha: 0.65));
    }
    if (d.friend) {
      canvas
        ..drawCircle(Offset.zero, 0.36, Paint()..color = const Color(0xFF0E3B2C))
        ..drawCircle(Offset.zero, 0.36, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.06..color = neonGreen)
        ..drawPath(Path()..moveTo(0, 0.2)..cubicTo(-0.42, -0.06, -0.14, -0.3, 0, -0.08)..cubicTo(0.14, -0.3, 0.42, -0.06, 0, 0.2), Paint()..color = neonGreen);
    } else {
      final body = Path()..moveTo(-0.45, -0.1)..lineTo(-0.2, -0.28)..lineTo(0.2, -0.28)..lineTo(0.45, -0.1)..lineTo(0.16, 0.34)..lineTo(-0.16, 0.34)..close();
      canvas
        ..drawPath(body, Paint()..shader = ui.Gradient.linear(const Offset(0, -0.3), const Offset(0, 0.35), const [Color(0xFF5B3A78), Color(0xFF160A2C)]))
        ..drawPath(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.045..color = neonRed)
        ..drawCircle(const Offset(0, -0.02), 0.15, Paint()..color = neonRed)
        ..drawCircle(const Offset(-0.05, -0.05), 0.06, Paint()..color = Colors.white);
      if (d.hp < Drone.full) {
        canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: 0.62), -math.pi / 2, math.pi * 2 * d.hp / Drone.full, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.05..color = neonGold);
      }
    }
    canvas.restore();
    if (d.cracked) {
      canvas.drawCircle(at, u * 0.66, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..color = neonGold);
    }
  }

  void _lock(Canvas canvas, NightView v, Drone d) {
    final at = v.at(d.x, d.y), u = v.unit;
    _neon(canvas, at, v.at(11.3, 4), neonPink, 1.4, 0.3);
    if (d.friend) {
      _drone(canvas, v, d);
      return;
    }
    _glow(canvas, at, u * 1.1, neonPink, 0.5);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..drawPath(_hex(u * 0.46, night.t * 0.5 * night.pace), Paint()..color = const Color(0xFF3A0D46))
      ..drawPath(_hex(u * 0.46, night.t * 0.5 * night.pace), Paint()..style = PaintingStyle.stroke..strokeWidth = u * 0.07..color = neonPink)
      ..drawCircle(Offset.zero, u * 0.15, Paint()..color = Colors.white)
      ..restore();
    if (d.cracked) {
      canvas.drawCircle(at, u * 0.66, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..color = neonGold);
    }
  }

  void _scout(Canvas canvas, NightView v, Scout s, double alpha) {
    final at = v.at(s.x, s.y), u = v.unit;
    _glow(canvas, at, u * 0.7, const Color(0xFFFF9A3D), 0.45 * alpha);
    final body = Path()..moveTo(-0.42, 0)..lineTo(0.3, -0.26)..lineTo(0.12, 0)..lineTo(0.3, 0.26)..close();
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(u)
      ..drawPath(body, Paint()..color = const Color(0xFF3A1E12).withValues(alpha: alpha))
      ..drawPath(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.06..strokeJoin = StrokeJoin.round..color = const Color(0xFFFFA64D).withValues(alpha: alpha))
      ..restore();
  }

  void _fence(Canvas canvas, Size size, NightView v, Fence f, double alpha) {
    if (f.broken || alpha < 0.05) {
      return;
    }
    final u = v.unit;
    for (final (from, to) in [(Hack.top + 1.4, f.gap + Fence.half), (-0.75, f.gap - Fence.half)]) {
      final a = v.at(f.x, from), b = v.at(f.x, to);
      if ((a - b).distance < u * 0.2) {
        continue;
      }
      canvas.drawRect(Rect.fromPoints(a - Offset(u * 0.28, 0), b + Offset(u * 0.28, 0)), Paint()..color = neonBlue.withValues(alpha: 0.13 * alpha));
      for (final s in const [-0.22, 0.0, 0.22]) {
        _neon(canvas, a + Offset(s * u, 0), b + Offset(s * u, 0), neonBlue, u * 0.045, 0.75 * alpha);
      }
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: b, width: u * 0.95, height: u * 0.2), Radius.circular(u * 0.08)), Paint()..color = Colors.white.withValues(alpha: alpha));
    }
  }

  void _ray(Canvas canvas, Size size, NightView v, Ray r, double alpha) {
    if (alpha < 0.05) {
      return;
    }
    final a = v.at(-3, r.beam.at(-3)), b = v.at(12, r.beam.at(12));
    if (!r.fires) {
      final near = r.t / Ray.warn;
      _dashes(canvas, a, b, Paint()..color = neonRed.withValues(alpha: (0.45 + 0.5 * near) * alpha)..strokeWidth = 2 + near * 2, from: night.t * 60);
      final x = [for (var x = 6.0; x >= 3; x -= 0.5) if (r.beam.at(x) < 7.5 && r.beam.at(x) > 0.5) x].firstOrNull ?? 3;
      _word(canvas, r.beam.text, v.at(x, r.beam.at(x)) - Offset(0, v.unit * 0.55), math.max(14, v.unit * 0.42), neonRed, alpha);
    } else {
      final left = 1 - (r.t - Ray.warn) / (Ray.end - Ray.warn);
      _neon(canvas, a, b, neonRed, v.unit * 0.28 * left + 1, alpha);
    }
  }

  void _boss(Canvas canvas, NightView v, double lit) {
    final u = v.unit, shown = night.phase == NightPhase.done ? 1.0 : Curves.easeOutCubic.transform(night.bossIn);
    final at = v.at(11.3 + (1 - shown) * 7, 4 + math.sin(night.t * 1.1) * 0.15 * night.pace);
    final done = night.phase == NightPhase.done, open = night.open > 0 || done;
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    _glow(canvas, Offset.zero, u * 4, open ? neonGold : neonRed, 0.35);
    canvas.scale(u);
    // Arms that turn around the core.
    for (var i = 0; i < 6; i++) {
      canvas
        ..save()
        ..rotate(i * math.pi / 3 + night.way * 0.05)
        ..drawPath(Path()..moveTo(1.1, -0.3)..lineTo(2.35, -0.16)..lineTo(2.7, 0.1)..lineTo(2.2, 0.2)..lineTo(1.1, 0.3)..close(), Paint()..color = const Color(0xFF241044))
        ..drawLine(const Offset(1.3, 0), const Offset(2.45, 0.03), Paint()..color = (open ? neonGold : neonRed).withValues(alpha: 0.8)..strokeWidth = 0.06)
        ..restore();
    }
    canvas
      ..drawPath(_hex(1.65), Paint()..shader = ui.Gradient.linear(const Offset(0, -1.6), const Offset(0, 1.6), const [Color(0xFF54327F), Color(0xFF150A2E)]))
      ..drawPath(_hex(1.65), Paint()..style = PaintingStyle.stroke..strokeWidth = 0.08..color = open ? neonGold : neonRed)
      ..drawCircle(Offset.zero, 0.95, Paint()..color = const Color(0xFF0C051C));
    final look = ((night.y - 4) * -0.06).clamp(-0.3, 0.3);
    canvas
      ..drawCircle(Offset(-0.15, look), 0.6, Paint()..shader = ui.Gradient.radial(Offset(-0.15, look), 0.6, [Colors.white, open ? neonGold : neonRed, const Color(0xFF3A0718)], const [0, 0.35, 1]))
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-0.15, look), width: 0.14, height: 0.62), const Radius.circular(0.07)), Paint()..color = const Color(0xFF12041C));
    if (night.bossHit > 0) {
      canvas.drawPath(_hex(1.65), Paint()..color = Colors.white.withValues(alpha: 0.28 * night.bossHit));
    }
    // The shield, until a line opens it.
    if (!open && shown > 0.9) {
      for (var i = 0; i < 3; i++) {
        canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: 2.75 + i * 0.12), math.pi * 0.62, math.pi * 0.76, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.06..color = neonPink.withValues(alpha: 0.8 - i * 0.22));
      }
    }
    canvas.restore();
  }

  void _shot(Canvas canvas, Size size, NightView v) {
    final beam = night.shot;
    if (beam == null) {
      return;
    }
    final (a, b) = _ends(v, beam, size);
    if (night.shotT < Night.flash) {
      final full = night.shotT / Night.flash;
      _glow(canvas, a, v.unit * (0.5 + 1.4 * full), neonGold, 0.9);
      canvas.drawLine(a, b, Paint()..color = neonGold.withValues(alpha: 0.35 * full)..strokeWidth = 1.5);
      return;
    }
    final left = (1 - (night.shotT - Night.flash) / (Night.after - Night.flash)).clamp(0.0, 1.0);
    final good = night.shotGood;
    _neon(canvas, a, b, good ? neonGold : neonBlue, v.unit * (good ? 0.34 : 0.12) * left + 1, 0.4 + 0.6 * left);
    _glow(canvas, a, v.unit * 1.6 * left + 1, Colors.white, 0.9);
    if (good) {
      _word(canvas, beam.text, v.at(0.4, 8.75) + Offset(v.unit * 3, 0), v.unit * 0.7, neonGold, 1);
    }
  }

  void _boom(Canvas canvas, NightView v, Boom b) {
    final t = b.t / 0.9, at = v.at(b.x, b.y), r = v.unit * b.size * (0.3 + Curves.easeOutCubic.transform(t) * 0.9);
    final main = const [neonPink, Color(0xFFFF9A3D), neonGold][b.hue];
    _glow(canvas, at, r * 1.3, main, 0.8 * (1 - t));
    canvas.drawCircle(at, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1 + 5 * (1 - t)..color = Colors.white.withValues(alpha: 0.8 * (1 - t)));
    final shard = Paint()..strokeWidth = 2.6..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final way = Offset.fromDirection(i * 0.449 * math.pi + b.x, r * (0.55 + 0.9 * scatter(i + (b.y * 10).round())));
      canvas.drawLine(at + way * 0.8, at + way, shard..color = (i.isEven ? main : neonBlue).withValues(alpha: 1 - t));
    }
  }
}
