import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../api/models.dart';
import 'nail_art.dart';

/// Everything the lab of the nail studio draws: the room, the pot with a face, the measuring glass, the
/// ingredients, and what is made. A [LabMix] points into the lists here: add to their ends only.

// ---- The lists ----

/// What is dropped into the pot: red, yellow, blue, white, black.
const pigments = [Color(0xFFF0143F), Color(0xFFFFD21F), Color(0xFF1F62E8), Color(0xFFFFFFFF), Color(0xFF1B1622)];

/// Where the colour of a mix stands in [nailColors]. Paints mix like this on a real palette too.
int mixedColor(int first, int second) {
  final (a, b) = first <= second ? (first, second) : (second, first);
  var place = 0;
  for (var i = 0; i < a; i++) {
    place += pigments.length - i;
  }
  return firstMixed + place + b - a;
}

const mixedColors = 15;
const labKinds = 4;
const labToppings = 6;

/// The mix as a polish: its colour, and what was sprinkled in as a finish or a pattern.
NailPaint mixPaint(LabMix mix) {
  final (finish, pattern) = const [(1, 0), (0, 5), (0, 6), (3, 0), (2, 0), (4, 0)][mix.topping.clamp(0, labToppings - 1)];
  return NailPaint(color: mixedColor(mix.first, mix.second), finish: finish, pattern: pattern);
}

/// The ingredients, in the order of the server's list.
const labItems = [
  ('🍯', Color(0xFFFFB320)), ('🥛', Color(0xFFFFF3E6)), ('🌿', Color(0xFF56E0A4)), ('🌹', Color(0xFFFF4F86)), //
  ('🍋', Color(0xFFFFEB3B)), ('🥥', Color(0xFFE4F3FF)), ('💜', Color(0xFFB084FF)), ('🍦', Color(0xFFFFE0A0)),
];

const _gold = [Color(0xFFA86F12), Color(0xFFFFF0B5), Color(0xFFE0A93B), Color(0xFF8F5A0B)];
const _goldStops = [0.0, 0.3, 0.6, 1.0];

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Paint _soft(Color color, double blur) => Paint()..color = color..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
Paint _golden(Rect r) => Paint()..shader = ui.Gradient.linear(r.centerLeft, r.centerRight, _gold, _goldStops);

/// One piece of what is sprinkled on top.
void paintTopping(Canvas canvas, int topping, Offset c, double s, double t, {double alpha = 1}) {
  final white = Colors.white.withValues(alpha: alpha);
  switch (topping) {
    case 1:
      canvas.drawPath(heartPath(c, s * 0.75), Paint()..color = const Color(0xFFFFE3F0).withValues(alpha: alpha));
    case 2:
      canvas.drawPath(starPath(c, s, 5, 0.48), Paint()..color = const Color(0xFFFFE27A).withValues(alpha: alpha));
    case 3:
      canvas.drawCircle(c, s * 0.55, Paint()..color = HSVColor.fromAHSV(alpha, (t * 70 + c.dx * 5 + c.dy * 3) % 360, 0.5, 1).toColor());
    case 4:
      canvas.drawCircle(c, s * 0.6, Paint()..shader = ui.Gradient.radial(c - Offset(s * 0.2, s * 0.25), s * 0.9, [white, const Color(0xFFD9C3DC).withValues(alpha: alpha)]));
    case 5:
      final moon = Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: c, radius: s * 0.75)),
          Path()..addOval(Rect.fromCircle(center: c + Offset(s * 0.36, -s * 0.14), radius: s * 0.62)));
      canvas.drawPath(moon, Paint()..color = const Color(0xFFDDE4FF).withValues(alpha: alpha));
    default:
      paintTwinkle(canvas, c, s * (0.65 + 0.45 * math.sin(t * 5 + c.dx)), white);
  }
}

// ---- The room ----

/// The lab at night: shelves of glowing bottles, and ribbons of light behind them.
class LabRoomPainter extends CustomPainter {
  LabRoomPainter({this.clock}) : super(repaint: clock);

  final ValueNotifier<double>? clock;

  static const _glows = [Color(0xFFFF5FA8), Color(0xFF5FE3FF), Color(0xFFFFD35C), Color(0xFFA97BFF), Color(0xFF5FF0B0), Color(0xFFFF8E5C)];

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    final all = Offset.zero & size;
    canvas.clipRect(all);
    canvas.drawRect(all, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), const [Color(0xFF1B0F47), Color(0xFF5A1E8A), Color(0xFFC93C93), Color(0xFF3A0F45)], const [0, 0.35, 0.68, 1]));
    // Ribbons of light that wave, each fading downward.
    final wide = size.height * 0.02;
    for (var k = 0; k < 3; k++) {
      final y = size.height * (0.10 + k * 0.15);
      final ribbon = Path();
      for (var i = 0; i <= 30; i++) {
        final u = i / 30;
        final p = Offset(size.width * (u * 1.1 - 0.05), y + size.height * (0.030 * math.sin(u * 5 + t * 0.4 + k * 2) + 0.014 * math.sin(u * 11 - t * 0.6 + k)));
        i == 0 ? ribbon.moveTo(p.dx, p.dy) : ribbon.lineTo(p.dx, p.dy);
      }
      for (var j = 0; j < 7; j++) {
        canvas.drawPath(
          ribbon.shift(Offset(0, j * wide * 0.8)),
          Paint()
            ..blendMode = BlendMode.plus
            ..style = PaintingStyle.stroke
            ..strokeWidth = wide * 1.7
            ..color = _glows[const [1, 3, 0][k]].withValues(alpha: 0.10 * (1 - j / 7)),
        );
      }
    }
    // Two shelves of bottles, lit from inside.
    final random = math.Random(21);
    final unit = math.min(size.width / 9, size.height / 16);
    for (final (row, y) in [size.height * 0.36, size.height * 0.53].indexed) {
      canvas.drawRect(Rect.fromLTWH(0, y + unit * 0.14, size.width, unit * 0.5), _soft(const Color(0x59000000), unit * 0.2));
      final count = (size.width / unit / 1.15).floor();
      for (var i = 0; i < count; i++) {
        final x = size.width * (i + 0.5) / count;
        final h = unit * (0.75 + random.nextDouble() * 0.6);
        final w = unit * (0.5 + random.nextDouble() * 0.3);
        final color = _glows[(i * 5 + row * 2) % 6];
        final lit = 0.72 + 0.26 * math.sin(t * (0.8 + random.nextDouble()) + i * 1.7 + row);
        canvas.drawCircle(Offset(x, y - h * 0.4), unit * 0.95, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(Offset(x, y - h * 0.4), unit * 0.95, [color.withValues(alpha: 0.38 * lit), const Color(0x00000000)]));
        final body = RRect.fromRectAndRadius(Rect.fromLTWH(x - w / 2, y - h * 0.72, w, h * 0.72), Radius.circular(w * (i.isEven ? 0.5 : 0.2)));
        canvas.drawRRect(body, Paint()..color = _mix(color, const Color(0xFF2A0F45), 0.45 - 0.25 * lit).withValues(alpha: 0.85));
        canvas.drawRect(Rect.fromLTWH(x - w * 0.16, y - h, w * 0.32, h * 0.3), Paint()..color = const Color(0xFFCDA3E8).withValues(alpha: 0.6));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - w * 0.32, y - h * 0.58, w * 0.13, h * 0.36), Radius.circular(w * 0.06)), Paint()..color = const Color(0x8CFFFFFF));
      }
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, unit * 0.16), Paint()..shader = ui.Gradient.linear(Offset(0, y), Offset(0, y + unit * 0.16), const [Color(0xFFFFC7E8), Color(0xFF7B3A93)]));
    }
    // Dust in the light, rising.
    for (var i = 0; i < 26; i++) {
      final (x, y, s) = (random.nextDouble(), random.nextDouble(), 0.01 + random.nextDouble() * 0.03);
      final p = Offset((x + 0.02 * math.sin(t * 0.7 + i)) * size.width, ((y - t * s) % 1.0) * size.height);
      canvas.drawCircle(p, 1.2 + (i % 4) * 0.7, Paint()..color = _glows[i % 6].withValues(alpha: 0.35 + 0.35 * math.sin(t * 2 + i)));
    }
  }

  @override
  bool shouldRepaint(LabRoomPainter old) => old.clock != clock;
}

// ---- The pot and the glass ----

/// The board the pot and the glass are laid out on.
const labBoard = Size(400, 330);
const potCenter = Offset(142, 205);
const potRadius = 100.0;
const glassRect = Rect.fromLTRB(300, 50, 366, 296);

/// How far apart the lines of the glass are, and the lines that have a number.
(int, int) glassScale(int most) => switch (most) { <= 10 => (1, 5), <= 12 => (1, 3), <= 20 => (1, 5), <= 40 => (2, 10), <= 60 => (5, 10), _ => (5, 20) };

/// How much stands at a height of the board.
int glassAmount(double y, int most) => ((glassRect.bottom - y) / glassRect.height * most).round().clamp(0, most);

/// What is seen on the table, and how it moves toward what it should be.
class LabScene extends ChangeNotifier {
  double time = 0;

  /// What stands in the glass, from the bottom: an ingredient, and how much.
  List<(int, int)> layers = const [];
  int most = 10;
  double shown = 0;

  /// The pot, from 0 to 1.
  double fill = 0;
  double fillTo = 0;
  static const plain = Color(0xFFF7E9FF);
  Color color = plain;
  Color colorTo = plain;
  int? topping;

  /// Which way the pot was stirred, how fast it still turns, and where the spoon is.
  double spin = 0;
  double whirl = 0;
  Offset? spoon;

  /// From 0 to 1 while the glass is emptied into the pot.
  double? pour;
  List<(int, int)> _poured = const [];

  /// An ingredient that falls into the glass, or a colour into the pot.
  double drip = 0;
  Color dripColor = plain;
  bool intoPot = false;

  /// The pot is glad for a moment.
  double joy = 0;

  int get total => layers.fold(0, (sum, l) => sum + l.$2);

  /// Straight to how it should be, when nothing moves.
  void settle() {
    shown = total.toDouble();
    fill = fillTo;
    color = colorTo;
    pour = null;
    drip = 0;
    whirl = 0;
    notifyListeners();
  }

  void dropIn(Color of, {bool pot = false}) {
    drip = 1;
    dripColor = of;
    intoPot = pot;
  }

  void empty({required bool moves}) {
    _poured = layers;
    layers = const [];
    if (moves) {
      pour = 0;
    }
  }

  void fresh() {
    fillTo = 0;
    colorTo = plain;
    topping = null;
    joy = 0;
    spoon = null;
    layers = const [];
  }

  void step(double dt) {
    time += dt;
    double near(double from, double to, double rate) => from + (to - from) * (1 - math.exp(-rate * dt));
    if (pour case final p?) {
      final next = p + dt / 1.15;
      pour = next >= 1 ? null : next;
      if (next >= 1) {
        shown = 0;
      }
    } else {
      shown = near(shown, total.toDouble(), 11);
    }
    fill = near(fill, fillTo, pour != null && pour! < 0.4 ? 0.3 : 3);
    color = _mix(color, colorTo, 1 - math.exp(-2.6 * dt));
    whirl = near(whirl, 0, 0.9);
    spin += whirl * dt;
    drip = math.max(0, drip - dt * 2.6);
    joy = math.max(0, joy - dt * 0.45);
    notifyListeners();
  }
}

class LabTablePainter extends CustomPainter {
  LabTablePainter(this.scene, {this.glass = true}) : super(repaint: scene);

  final LabScene scene;

  /// Whether the measuring glass stands on the table now.
  final bool glass;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / labBoard.width);
    canvas.save();
    if (!glass) {
      canvas.translate(labBoard.width / 2 - potCenter.dx, 0);
    }
    paintPot(canvas, scene);
    canvas.restore();
    if (glass) {
      _glass(canvas);
      _pour(canvas);
    }
  }

  void _glass(Canvas canvas) {
    const r = glassRect;
    final t = scene.time;
    final shape = Path()..addRRect(RRect.fromRectAndCorners(r, bottomLeft: const Radius.circular(20), bottomRight: const Radius.circular(20), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)));
    canvas.drawOval(Rect.fromCenter(center: Offset(r.center.dx, r.bottom + 9), width: 104, height: 20), _soft(const Color(0x99000000), 7));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(r.center.dx, r.bottom + 6), width: 88, height: 12), const Radius.circular(6)), _golden(Rect.fromCenter(center: r.center, width: 88, height: 10)));
    canvas.drawPath(shape, Paint()..color = const Color(0x40D9F3FF));
    canvas.save();
    canvas.clipPath(shape);
    // The layers, up to what is shown now.
    final pouring = scene.pour;
    final layers = pouring == null ? scene.layers : scene._poured;
    var left = pouring == null ? scene.shown : layers.fold(0, (s, l) => s + l.$2) * math.max(0.0, 1 - pouring * 1.35);
    var y = r.bottom;
    // What was taken out goes down in the colour that was there.
    final colors = layers.isEmpty && left > 0.05 ? [(dripItem: 0, amount: left)] : [for (final (i, n) in layers) (dripItem: i, amount: n.toDouble())];
    for (final (k, layer) in colors.indexed) {
      final last = k == colors.length - 1;
      final part = last ? left : math.min(left, layer.amount);
      if (part <= 0.01) {
        continue;
      }
      left -= part;
      final top = y - r.height * part / scene.most;
      final color = labItems[layer.dripItem].$2;
      final wave = Path()..moveTo(r.left, y + 1)..lineTo(r.left, top);
      for (var i = 0; i <= 8; i++) {
        wave.lineTo(r.left + r.width * i / 8, top + (last ? 2.2 : 0.8) * math.sin(t * 4 + i * 0.9));
      }
      wave..lineTo(r.right, y + 1)..close();
      canvas.drawPath(wave, Paint()..shader = ui.Gradient.linear(r.centerLeft, r.centerRight, [_mix(color, Colors.white, 0.35), color, _mix(color, const Color(0xFF3A0B3F), 0.32)], const [0, 0.45, 1]));
      for (var i = 0; i < 5; i++) {
        final rise = (t * (0.25 + i * 0.05) + i * 0.23 + k * 0.4) % 1;
        final p = Offset(r.left + 10 + (i * 23 + k * 11) % (r.width - 20), y - rise * (y - top));
        canvas.drawCircle(p, 1.6 + i % 3, Paint()..color = Colors.white.withValues(alpha: 0.55 * (1 - rise)));
      }
      y = top;
    }
    // A stream from above, while something is added.
    if (scene.drip > 0 && !scene.intoPot) {
      final wide = 9 * math.sin(math.pi * scene.drip) + 1;
      canvas.drawRect(Rect.fromLTRB(r.center.dx - wide / 2, r.top - 4, r.center.dx + wide / 2, y + 3), Paint()..color = scene.dripColor);
      canvas.drawOval(Rect.fromCenter(center: Offset(r.center.dx, y), width: 34 * scene.drip, height: 8), Paint()..color = Colors.white.withValues(alpha: 0.6));
    }
    canvas.restore();
    // The scale: a line for each step, and a number on the long ones.
    final (small, long) = glassScale(scene.most);
    for (var n = 0; n <= scene.most; n += small) {
      final at = r.bottom - r.height * n / scene.most;
      final named = n % long == 0 && n > 0;
      if (n > 0) {
        canvas.drawLine(Offset(r.left, at), Offset(r.left + (named ? 24 : 12), at), Paint()..color = Colors.white.withValues(alpha: named ? 0.95 : 0.6)..strokeWidth = named ? 2.2 : 1.2);
      }
    }
    canvas.drawPath(shape, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.6..color = const Color(0xD9FFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.right - 15, r.top + 18, 6, r.height - 60), const Radius.circular(3)), _soft(const Color(0xB3FFFFFF), 1.2));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left - 5, r.top - 5, r.right + 5, r.top + 4), const Radius.circular(4)), _golden(r.inflate(5)));
    // How high it stands: a small arrow to drag.
    final at = Offset(r.right + 6, y);
    canvas.drawPath(Path()..addPolygon([at, at + const Offset(15, -10), at + const Offset(15, 10)], true), Paint()..color = const Color(0xFFFFD36B));
  }

  /// The glass empties itself: drops of light fly over to the pot.
  void _pour(Canvas canvas) {
    final p = scene.pour;
    if (p == null) {
      return;
    }
    final colors = [for (final (i, _) in scene._poured) labItems[i].$2];
    const from = Offset(333, 44);
    const to = Offset(142, 135);
    const high = Offset(238, -60);
    for (var i = 0; i < 34; i++) {
      final u = p * 1.55 - i * 0.016;
      if (u <= 0 || u >= 1 || colors.isEmpty) {
        continue;
      }
      final v = 1 - u;
      final at = from * (v * v) + high * (2 * u * v) + to * (u * u) + Offset(math.sin(i * 2.4) * 7, math.cos(i * 1.7) * 7);
      final color = colors[i % colors.length];
      canvas.drawCircle(at, 11, _soft(color.withValues(alpha: 0.4), 6));
      canvas.drawCircle(at, 4 + i % 4 * 1.2, Paint()..color = _mix(color, Colors.white, 0.25));
      if (i % 6 == 0) {
        paintTwinkle(canvas, at, 11, Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(LabTablePainter old) => old.scene != scene || old.glass != glass;
}

/// The pot: round glass with a gold rim, a face, and what is being mixed inside it.
void paintPot(Canvas canvas, LabScene s) {
  const c = potCenter;
  const r = potRadius;
  final t = s.time;
  final glad = Curves.easeOut.transform(s.joy.clamp(0.0, 1.0));
  canvas.save();
  // A small hop when it is glad, and it breathes a little the rest of the time.
  final hop = glad > 0 ? -10 * math.sin(glad * math.pi * 3).abs() * glad : 0.0;
  final breath = 1 + 0.008 * math.sin(t * 2);
  canvas.drawOval(Rect.fromCenter(center: c + const Offset(0, r + 6), width: r * 1.8, height: 28), _soft(const Color(0xA6000000), 10));
  canvas.drawCircle(c, r * 1.35, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(c, r * 1.35, [s.color.withValues(alpha: 0.30 + 0.25 * glad), const Color(0x00000000)], const [0.55, 1]));
  canvas.translate(c.dx, c.dy + r + hop);
  canvas.scale(breath, 2 - breath);
  canvas.translate(-c.dx, -c.dy - r);

  final ball = Rect.fromCircle(center: c, radius: r);
  for (final side in [-1.0, 1.0]) {
    canvas.drawOval(Rect.fromCenter(center: c + Offset(side * 52, r - 2), width: 34, height: 20), _golden(Rect.fromCenter(center: c + Offset(side * 52, r), width: 34, height: 18)));
    canvas.drawArc(Rect.fromCenter(center: c + Offset(side * (r + 2), -16), width: 40, height: 52), side < 0 ? math.pi * 0.35 : -math.pi * 0.65, math.pi * 1.3, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 8..strokeCap = StrokeCap.round..shader = ui.Gradient.linear(c + Offset(side * r - 22, 0), c + Offset(side * r + 22, 0), _gold, _goldStops));
  }
  canvas.drawOval(ball, Paint()..color = const Color(0x4DE8D5FF));
  canvas.save();
  canvas.clipPath(Path()..addOval(ball.deflate(5)));
  if (s.fill > 0.01) {
    final top = c.dy + r - 8 - (2 * r - 52) * s.fill;
    final slope = math.min(9.0, s.whirl.abs() * 1.6);
    final liquid = Path()..moveTo(ball.left, ball.bottom)..lineTo(ball.left, top);
    for (var i = 0; i <= 16; i++) {
      final u = i / 16;
      // It sinks in the middle when it is stirred.
      final dip = slope * 2.2 * math.sin(math.pi * u);
      liquid.lineTo(ball.left + ball.width * u, top - slope + dip + 3.2 * math.sin(t * 2.6 + i * 0.75) + 1.6 * math.sin(t * 4.1 - i));
    }
    liquid..lineTo(ball.right, ball.bottom)..close();
    canvas.drawPath(liquid, Paint()..shader = ui.Gradient.radial(c + const Offset(-30, -10), r * 1.5, [_mix(s.color, Colors.white, 0.42), s.color, _mix(s.color, const Color(0xFF2A0638), 0.45)], const [0, 0.5, 1]));
    canvas.save();
    canvas.clipPath(liquid);
    // Ribbons that turn with the spoon.
    for (var arm = 0; arm < 3; arm++) {
      final ribbon = Path();
      for (var i = 0; i <= 26; i++) {
        final a = s.spin + arm * math.pi * 2 / 3 + i * 0.17;
        final p = c + const Offset(0, 14) + Offset(math.cos(a) * i * 3.7, math.sin(a) * i * 2.7);
        i == 0 ? ribbon.moveTo(p.dx, p.dy) : ribbon.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(ribbon, Paint()..style = PaintingStyle.stroke..strokeWidth = 11..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: 0.13 + math.min(0.16, s.whirl.abs() * 0.03))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }
    for (var i = 0; i < 16; i++) {
      final rise = (t * (0.10 + (i % 5) * 0.035) + i * 0.137) % 1;
      final x = ball.left + 20 + (i * 47) % (ball.width - 40) + 5 * math.sin(t * 2 + i);
      final p = Offset(x, ball.bottom - rise * (ball.bottom - top));
      final b = 2.5 + i % 4 * 1.8;
      canvas.drawCircle(p, b, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.3..color = Colors.white.withValues(alpha: 0.65));
      canvas.drawCircle(p - Offset(b * 0.35, b * 0.35), b * 0.25, Paint()..color = Colors.white);
    }
    if (s.topping case final topping?) {
      for (var i = 0; i < 24; i++) {
        final a = s.spin * (0.5 + (i % 3) * 0.2) + i * 2.4;
        final far = 18 + (i * 29) % 74;
        paintTopping(canvas, topping, c + const Offset(0, 16) + Offset(math.cos(a) * far, math.sin(a) * far * 0.75 + 3 * math.sin(t * 2 + i)), 6.5 + i % 3 * 1.8, t);
      }
    }
    canvas.restore();
  }
  canvas.restore();

  // A colour drops in.
  if (s.drip > 0 && s.intoPot) {
    final fall = 1 - s.drip;
    final at = Offset(c.dx, c.dy - r - 70 + fall * fall * 120);
    canvas.drawPath(Path()..moveTo(at.dx, at.dy - 26)..cubicTo(at.dx + 4, at.dy - 10, at.dx + 15, at.dy - 2, at.dx + 13, at.dy + 8)..arcToPoint(Offset(at.dx - 13, at.dy + 8), radius: const Radius.circular(13))..cubicTo(at.dx - 15, at.dy - 2, at.dx - 4, at.dy - 10, at.dx, at.dy - 26)..close(), Paint()..color = s.dripColor);
  }

  _face(canvas, s, glad);

  // The glass: its edge, its shine, and the gold rim.
  canvas.drawOval(ball.deflate(2.5), Paint()..style = PaintingStyle.stroke..strokeWidth = 5..shader = ui.Gradient.linear(ball.topLeft, ball.bottomRight, const [Color(0xF2FFFFFF), Color(0x59FFFFFF), Color(0xB3FFD9F2)], const [0, 0.5, 1]));
  canvas.drawArc(ball.deflate(17), math.pi * 1.06, math.pi * 0.32, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 10..strokeCap = StrokeCap.round..color = const Color(0xBFFFFFFF)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5));
  final rim = Rect.fromCenter(center: c - const Offset(0, r - 8), width: 126, height: 26);
  canvas.drawOval(rim, _golden(rim));
  canvas.drawOval(rim.deflate(6), Paint()..color = _mix(s.color, const Color(0xFF2B0B3D), 0.55));
  if (s.fill > 0.02) {
    // Steam.
    for (var i = 0; i < 6; i++) {
      final up = (t * 0.22 + i / 6) % 1;
      canvas.drawCircle(Offset(c.dx + (i - 2.5) * 15 + 10 * math.sin(t * 1.4 + i * 2), rim.center.dy - up * 58), 7 + up * 11, _soft(_mix(s.color, Colors.white, 0.6).withValues(alpha: 0.28 * math.sin(up * math.pi)), 6));
    }
  }
  if (s.spoon case final spoon?) {
    final tip = Offset(spoon.dx.clamp(c.dx - 48, c.dx + 48), c.dy + 6 + (spoon.dy - c.dy).clamp(-40.0, 40.0) * 0.3);
    canvas.drawLine(Offset(c.dx + (spoon.dx - c.dx) * 0.3 + 30, rim.top - 74), tip, Paint()..strokeWidth = 11..strokeCap = StrokeCap.round..shader = ui.Gradient.linear(rim.topLeft, rim.topRight, _gold, _goldStops));
    canvas.drawOval(Rect.fromCenter(center: tip, width: 34, height: 24), _golden(Rect.fromCenter(center: tip, width: 34, height: 24)));
  }
  canvas.restore();
}

void _face(Canvas canvas, LabScene s, double glad) {
  const c = potCenter;
  final t = s.time;
  final wow = s.pour != null || s.spoon != null || s.drip > 0;
  final ink = s.color.computeLuminance() < 0.16 && s.fill > 0.4 ? Colors.white : const Color(0xFF3A1038);
  // It looks at the glass while something is measured, and blinks now and then.
  final look = s.total > 0 ? 3.0 : 2 * math.sin(t * 0.6);
  final blink = t % 3.7 > 3.55 ? 0.12 : 1.0;
  for (final side in [-1.0, 1.0]) {
    final eye = c + Offset(side * 30 + look, 8);
    if (glad > 0.05) {
      canvas.drawArc(Rect.fromCenter(center: eye + const Offset(0, 4), width: 22, height: 20), math.pi, math.pi, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..strokeCap = StrokeCap.round..color = ink);
    } else {
      canvas.drawOval(Rect.fromCenter(center: eye, width: 17, height: 23 * blink), Paint()..color = ink);
      if (blink == 1) {
        final shine = ink == Colors.white ? const Color(0xFF3A1038) : Colors.white;
        canvas.drawCircle(eye + const Offset(3, -5), 3.6, Paint()..color = shine);
        canvas.drawCircle(eye + const Offset(-3, 4), 1.8, Paint()..color = shine);
      }
    }
    canvas.drawOval(Rect.fromCenter(center: c + Offset(side * 50 + look * 0.5, 25), width: 24, height: 13), _soft(const Color(0xB3FF6FA5), 3));
  }
  final mouth = c + Offset(look, 28);
  if (wow) {
    canvas.drawOval(Rect.fromCenter(center: mouth, width: 13, height: 16), Paint()..color = ink);
  } else {
    canvas.drawPath(Path()..moveTo(mouth.dx - 11, mouth.dy - 3)..quadraticBezierTo(mouth.dx, mouth.dy + (glad > 0.05 ? 20 : 11), mouth.dx + 11, mouth.dy - 3), Paint()..style = PaintingStyle.stroke..strokeWidth = 4.5..strokeCap = StrokeCap.round..color = ink);
  }
}

// ---- What stands on the shelves ----

/// An ingredient: a glass bottle with a dropper, full of its colour. Its picture is written on the label by the screen.
class IngredientPainter extends CustomPainter {
  const IngredientPainter(this.item);

  final int item;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    final color = labItems[item % labItems.length].$2;
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.12, h * 0.36, w * 0.76, h * 0.62), Radius.circular(w * 0.24));
    final box = body.outerRect;
    canvas.drawRRect(body.shift(const Offset(0, 3)), _soft(const Color(0x80000000), 4));
    canvas.drawRRect(body, Paint()..shader = ui.Gradient.linear(box.centerLeft, box.centerRight, [_mix(color, Colors.white, 0.45), color, _mix(color, const Color(0xFF3A0B3F), 0.35)], const [0, 0.5, 1]));
    canvas.drawRect(Rect.fromLTWH(w * 0.36, h * 0.24, w * 0.28, h * 0.14), _golden(Rect.fromLTWH(w * 0.36, 0, w * 0.28, h)));
    canvas.drawOval(Rect.fromLTWH(w * 0.38, h * 0.02, w * 0.24, h * 0.25), Paint()..shader = ui.Gradient.linear(Offset(w * 0.38, 0), Offset(w * 0.62, 0), const [Color(0xFFFF9CCB), Color(0xFFD9297F)]));
    canvas.drawCircle(box.center, w * 0.27, Paint()..color = const Color(0xE6FFFFFF));
    canvas.drawRRect(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = const Color(0xB3FFFFFF));
  }

  @override
  bool shouldRepaint(IngredientPainter old) => old.item != item;
}

/// A drop of colour to mix with.
class PigmentPainter extends CustomPainter {
  const PigmentPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    final drop = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..cubicTo(w * 0.58, h * 0.30, w * 0.90, h * 0.46, w * 0.86, h * 0.68)
      ..cubicTo(w * 0.80, h * 0.98, w * 0.20, h * 0.98, w * 0.14, h * 0.68)
      ..cubicTo(w * 0.10, h * 0.46, w * 0.42, h * 0.30, w * 0.5, h * 0.06)
      ..close();
    canvas.drawPath(drop, _soft(color.withValues(alpha: 0.7), 6));
    canvas.drawPath(drop, Paint()..shader = ui.Gradient.radial(Offset(w * 0.38, h * 0.5), w * 0.7, [_mix(color, Colors.white, 0.4), color, _mix(color, const Color(0xFF1A0322), 0.35)], const [0, 0.5, 1]));
    canvas.drawPath(drop, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = const Color(0xB3FFFFFF));
    canvas.drawOval(Rect.fromLTWH(w * 0.28, h * 0.46, w * 0.13, h * 0.2), _soft(const Color(0xE6FFFFFF), 1));
  }

  @override
  bool shouldRepaint(PigmentPainter old) => old.color != color;
}

class ToppingPainter extends CustomPainter {
  const ToppingPainter(this.topping);

  final int topping;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, s) in const [(0.5, 0.42, 0.26), (0.24, 0.68, 0.16), (0.76, 0.72, 0.18), (0.22, 0.24, 0.12), (0.8, 0.2, 0.12)]) {
      paintTopping(canvas, topping, Offset(size.width * x, size.height * y), size.shortestSide * s, x * 3);
    }
  }

  @override
  bool shouldRepaint(ToppingPainter old) => old.topping != topping;
}

/// What was made: a bottle of polish, a jar of nail gel, a bottle of bubbles, or perfume, full of the real mix.
class ProductPainter extends CustomPainter {
  ProductPainter(this.mix, {this.clock}) : super(repaint: clock);

  final LabMix mix;
  final ValueNotifier<double>? clock;

  @override
  void paint(Canvas canvas, Size size) => paintProduct(canvas, size, mix, clock?.value ?? 0);

  @override
  bool shouldRepaint(ProductPainter old) => old.mix != mix;
}

void paintProduct(Canvas canvas, Size size, LabMix mix, double t) {
  final (w, h) = (size.width, size.height);
  final paint = mixPaint(mix);
  final color = nailColors[paint.color];
  final edge = Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1.4, w * 0.016)..color = const Color(0xB3FFFFFF);
  void shine(Rect r) => canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width / 2)), _soft(const Color(0xBFFFFFFF), w * 0.012));
  void full(Path shape, Rect r) {
    canvas.drawPath(shape.shift(Offset(0, h * 0.02)), _soft(const Color(0x80000000), w * 0.05));
    paintPolish(canvas, shape, r, paint, t: t);
    canvas.drawPath(shape, edge);
  }

  switch (mix.kind) {
    case 1:
      // A low jar with a curl of gel above it.
      final jar = Rect.fromLTWH(w * 0.08, h * 0.52, w * 0.84, h * 0.42);
      final curl = Path()
        ..moveTo(w * 0.18, h * 0.52)
        ..cubicTo(w * 0.10, h * 0.34, w * 0.34, h * 0.36, w * 0.36, h * 0.28)
        ..cubicTo(w * 0.38, h * 0.16, w * 0.60, h * 0.18, w * 0.52, h * 0.05)
        ..cubicTo(w * 0.78, h * 0.12, w * 0.74, h * 0.28, w * 0.68, h * 0.32)
        ..cubicTo(w * 0.90, h * 0.36, w * 0.90, h * 0.46, w * 0.82, h * 0.52)
        ..close();
      canvas.drawPath(curl, Paint()..shader = ui.Gradient.linear(Offset(w * 0.2, 0), Offset(w * 0.85, 0), [_mix(color, Colors.white, 0.8), _mix(color, Colors.white, 0.45), _mix(color, const Color(0xFF3A0B3F), 0.12)], const [0, 0.5, 1]));
      canvas.drawPath(Path()..moveTo(w * 0.30, h * 0.44)..quadraticBezierTo(w * 0.55, h * 0.50, w * 0.72, h * 0.38), Paint()..style = PaintingStyle.stroke..strokeWidth = w * 0.03..strokeCap = StrokeCap.round..color = const Color(0x8CFFFFFF));
      full(Path()..addRRect(RRect.fromRectAndRadius(jar, Radius.circular(w * 0.16))), jar);
      final rim = Rect.fromLTWH(w * 0.06, h * 0.49, w * 0.88, h * 0.08);
      canvas.drawRRect(RRect.fromRectAndRadius(rim, Radius.circular(h * 0.03)), _golden(rim));
      shine(Rect.fromLTWH(w * 0.17, h * 0.62, w * 0.07, h * 0.22));
    case 2:
      // A bottle with a pump, and bubbles around it.
      final body = Rect.fromLTWH(w * 0.16, h * 0.34, w * 0.62, h * 0.62);
      final metal = _golden(Rect.fromLTWH(w * 0.36, 0, w * 0.22, h));
      canvas.drawRect(Rect.fromLTWH(w * 0.44, h * 0.13, w * 0.07, h * 0.16), metal);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.33, h * 0.26, w * 0.28, h * 0.09), Radius.circular(w * 0.03)), metal);
      canvas.drawPath(Path()..moveTo(w * 0.36, h * 0.14)..lineTo(w * 0.36, h * 0.07)..quadraticBezierTo(w * 0.60, h * 0.03, w * 0.86, h * 0.09)..lineTo(w * 0.84, h * 0.15)..quadraticBezierTo(w * 0.70, h * 0.12, w * 0.60, h * 0.14)..close(), metal);
      full(Path()..addRRect(RRect.fromRectAndCorners(body, topLeft: Radius.circular(w * 0.24), topRight: Radius.circular(w * 0.24), bottomLeft: Radius.circular(w * 0.12), bottomRight: Radius.circular(w * 0.12))), body);
      shine(Rect.fromLTWH(w * 0.24, h * 0.48, w * 0.06, h * 0.34));
      for (final (x, y, r) in [(0.88, 0.34, 0.09), (0.90, 0.56, 0.06), (0.08, 0.60, 0.07), (0.94, 0.78, 0.08), (0.08, 0.84, 0.05)]) {
        paintBubble(canvas, Offset(w * x, h * (y + 0.02 * math.sin(t * 2 + x * 9))), w * r, color, t);
      }
    case 3:
      // A cut glass bottle, with a ball to press.
      final body = Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.72, h * 0.54);
      final cut = Path()
        ..addPolygon([
          Offset(w * 0.34, h * 0.42), Offset(w * 0.66, h * 0.42), Offset(w * 0.86, h * 0.58), Offset(w * 0.86, h * 0.80), //
          Offset(w * 0.66, h * 0.96), Offset(w * 0.34, h * 0.96), Offset(w * 0.14, h * 0.80), Offset(w * 0.14, h * 0.58),
        ], true);
      final neck = Rect.fromLTWH(w * 0.38, h * 0.26, w * 0.24, h * 0.17);
      canvas.drawPath(Path()..moveTo(w * 0.6, h * 0.25)..quadraticBezierTo(w * 0.86, h * 0.20, w * 0.84, h * 0.36), Paint()..style = PaintingStyle.stroke..strokeWidth = w * 0.035..color = const Color(0xFFE0A93B));
      final ballAt = Offset(w * 0.85, h * 0.40);
      canvas.drawCircle(ballAt, w * 0.11, Paint()..shader = ui.Gradient.radial(ballAt - Offset(w * 0.04, w * 0.04), w * 0.15, const [Color(0xFFFFD6EA), Color(0xFFD9297F)]));
      full(cut, body);
      canvas.save();
      canvas.clipPath(cut);
      for (final (i, (a, b)) in const [(0.34, 0.50), (0.66, 0.50), (0.14, 0.42), (0.86, 0.58)].indexed) {
        canvas.drawLine(Offset(w * a, h * 0.42), Offset(w * b, h * 0.96), Paint()..color = Colors.white.withValues(alpha: i < 2 ? 0.4 : 0.2)..strokeWidth = w * 0.012);
      }
      canvas.restore();
      canvas.drawRect(neck, _golden(neck));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.33, h * 0.15, w * 0.34, h * 0.12), Radius.circular(w * 0.04)), _golden(neck.inflate(w * 0.05)));
      paintTwinkle(canvas, Offset(w * 0.30, h * 0.54), w * 0.12 * (0.7 + 0.3 * math.sin(t * 3)), Colors.white);
    default:
      canvas.save();
      canvas.translate(w * 0.14, 0);
      BottlePainter(paint).paint(canvas, Size(w * 0.72, h));
      canvas.restore();
  }
}

/// A soap bubble: thin, with every colour at its edge.
void paintBubble(Canvas canvas, Offset c, double r, Color color, double t, {double alpha = 1}) {
  final box = Rect.fromCircle(center: c, radius: r);
  canvas.drawCircle(c, r, Paint()..shader = ui.Gradient.radial(c, r, [color.withValues(alpha: 0.05 * alpha), color.withValues(alpha: 0.16 * alpha), color.withValues(alpha: 0.5 * alpha)], const [0, 0.7, 1]));
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, r * 0.07)
      ..shader = ui.Gradient.linear(box.topLeft, box.bottomRight, [
        for (var i = 0; i < 5; i++) HSVColor.fromAHSV(0.9 * alpha, (i * 72 + t * 40 + c.dx) % 360, 0.4, 1).toColor(), //
      ], const [0, 0.25, 0.5, 0.75, 1]),
  );
  canvas.drawArc(box.deflate(r * 0.24), math.pi * 1.05, math.pi * 0.35, false, Paint()..style = PaintingStyle.stroke..strokeWidth = r * 0.13..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: 0.85 * alpha));
}

// ---- Trying it ----

/// One bubble, or one puff of mist.
class Puff {
  Puff(this.at, this.size, {this.speed = Offset.zero, this.life = 3});

  Offset at;
  final double size;
  Offset speed;
  final double life;
  double age = 0;
}

/// What was made is tried here: gel on the nails, bubbles to pop, or a cloud of perfume.
class LabTryScene extends ChangeNotifier {
  LabTryScene(this.mix);

  final LabMix mix;

  final _random = math.Random();
  final puffs = <Puff>[];
  double time = 0;

  static const most = 90;

  /// The gel on each nail that was touched: where it already is, and how far it has spread. It stays there.
  final wet = <int, WetPaint>{};
  final _reached = <int, Set<int>>{};
  int? _onNail;

  /// The gel spreads to a little more than the whole nail, so that it covers it from any place.
  static const full = 1.2;

  bool done(int nail) => (wet[nail]?.spread ?? 0) > 0;

  /// Every nail has its gel.
  bool get covered => [for (var i = 0; i < fingers.length; i++) i].every(done);

  /// Gel is spread at a place of the hand, and only a nail takes it. The answer is the nail, or null.
  /// When most of a nail has gel, or with [whole], the rest of it fills by itself, at once when nothing [moves].
  int? rub(Offset at, {bool whole = false, bool moves = true}) {
    final i = nailAt(at);
    final before = _onNail;
    _onNail = i;
    if (i == null || done(i)) {
      return i;
    }
    final f = fingers[i];
    final local = f.toLocal(at);
    final paint = wet.putIfAbsent(i, () => WetPaint(const NailPaint(), mixPaint(mix)));
    if (before != i || paint.strokes.isEmpty) {
      paint.strokes.add([local]);
    } else {
      paint.strokes.last.add(local);
    }
    const across = 5;
    const along = 9;
    final reached = _reached.putIfAbsent(i, () => {});
    for (var c = 0; c < across * along; c++) {
      final p = f.rect.topLeft + Offset(f.rect.width * (c % across + 0.5) / across, f.rect.height * (c ~/ across + 0.5) / along);
      if ((p - local).distance < brushWidth * 0.55) {
        reached.add(c);
      }
    }
    if (whole || reached.length > across * along * 0.7) {
      paint
        ..spreadFrom = local
        ..spread = moves ? 0.02 : full;
    }
    notifyListeners();
    return i;
  }

  /// The finger left the hand, and its next touch begins a new line.
  void lift() => _onNail = null;

  void blow(Offset at, Size size) {
    final r = 14 + _random.nextDouble() * 34;
    _add(Puff(at + Offset(_random.nextDouble() * 30 - 15, 0), r, speed: Offset(_random.nextDouble() * 40 - 20, -38 - _random.nextDouble() * 40), life: 14));
    notifyListeners();
  }

  /// The bubble under a finger, taken out. Null when there is none.
  Puff? pop(Offset at) {
    for (final b in puffs.reversed) {
      if ((b.at - at).distance < b.size + 8) {
        puffs.remove(b);
        notifyListeners();
        return b;
      }
    }
    return null;
  }

  void spray(Offset from, Offset toward) {
    for (var i = 0; i < 16; i++) {
      final way = (toward - from) * (0.5 + _random.nextDouble() * 0.6);
      _add(Puff(from + way * 0.55, 20 + _random.nextDouble() * 36, speed: way * 0.35 + Offset(_random.nextDouble() * 50 - 25, _random.nextDouble() * 50 - 25), life: 2.6 + _random.nextDouble() * 1.8));
    }
    notifyListeners();
  }

  void _add(Puff p) {
    if (puffs.length >= most) {
      puffs.removeAt(0);
    }
    puffs.add(p);
  }

  void step(double dt) {
    time += dt;
    for (final paint in wet.values) {
      if (paint.spread > 0) {
        paint.spread = math.min(full, paint.spread + dt * 2.2);
      }
    }
    for (final p in puffs) {
      p.age += dt;
      p.at += p.speed * dt + (mix.kind == 2 ? Offset(math.sin(time * 1.6 + p.size) * 16 * dt, 0) : Offset.zero);
      if (mix.kind == 3) {
        p.speed *= math.exp(-1.6 * dt);
      }
    }
    puffs.removeWhere((p) => p.age >= p.life || p.at.dy < -80);
    notifyListeners();
  }
}

class LabTryPainter extends CustomPainter {
  LabTryPainter(this.scene) : super(repaint: scene);

  final LabTryScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final t = scene.time;
    final color = nailColors[mixedColor(scene.mix.first, scene.mix.second)];
    final topping = scene.mix.topping;
    switch (scene.mix.kind) {
      case 1:
        // A drop of gel waits on every nail that was not touched yet. The gel itself is painted with the nails.
        for (final (i, f) in fingers.indexed) {
          if (scene.wet.containsKey(i)) {
            continue;
          }
          final beat = 1 + 0.06 * math.sin(t * 3 + i);
          for (final (k, r) in const [12.0, 8.5, 4.5].indexed) {
            final at = f.toBoard(f.rect.center - Offset(0, k * 3.0));
            canvas.drawOval(Rect.fromCenter(center: at, width: r * 2 * beat, height: r * 1.6 * beat), Paint()..color = _mix(color, Colors.white, k * 0.28));
          }
        }
      case 2:
        for (final p in scene.puffs) {
          final r = p.size * math.min(1, 0.3 + p.age * 1.5);
          paintBubble(canvas, p.at, r, color, t);
          paintTopping(canvas, topping, p.at + Offset(0, r * 0.12), r * 0.34, t, alpha: 0.9);
        }
      default:
        for (final (i, p) in scene.puffs.indexed) {
          final left = 1 - p.age / p.life;
          canvas.drawCircle(p.at, p.size * (1.7 - 0.7 * left), Paint()..shader = ui.Gradient.radial(p.at, p.size * (1.7 - 0.7 * left), [_mix(color, Colors.white, 0.35).withValues(alpha: 0.42 * left), color.withValues(alpha: 0)]));
          paintTopping(canvas, topping, p.at + Offset(math.sin(i * 2.0) * p.size * 0.5, math.cos(i * 3.0) * p.size * 0.5), 5 + i % 4 * 2.0, t, alpha: left);
        }
    }
  }

  @override
  bool shouldRepaint(LabTryPainter old) => old.scene != scene;
}
