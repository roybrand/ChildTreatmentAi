import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/models.dart';

/// Everything the nail studio draws: the hand, the polishes, the patterns, the gems, and what is behind them.
///
/// It is drawn in code, so it can shine and move, together with free pictures from assets/studio. The lists
/// here are what a [NailDesign] points into: add to their ends only, so an album keeps looking the same.

// ---- The lists ----

/// Polish colours.
const nailColors = [
  Color(0xFFE8114B), Color(0xFFFF4F9A), Color(0xFFFFA6C9), Color(0xFFFF7A59), //
  Color(0xFFFFB627), Color(0xFFF7E7CE), Color(0xFF2EC4B6), Color(0xFF1F8A5B),
  Color(0xFF38B6FF), Color(0xFF2541B2), Color(0xFF8E44EC), Color(0xFFC9A7FF),
  Color(0xFF15131C), Color(0xFFFFFFFF), Color(0xFF7A1031), Color(0xFFB8BCC8),
  // From here on, what comes out of the lab: every two of its five colours, in the order of mixedColor.
  Color(0xFFF0143F), Color(0xFFFF8A1F), Color(0xFF8E35D6), Color(0xFFFF86B5), Color(0xFF7C1030),
  Color(0xFFFFD21F), Color(0xFF27B35A), Color(0xFFFFF0B3), Color(0xFF7C7A22),
  Color(0xFF1F62E8), Color(0xFF7CC4FF), Color(0xFF12275E),
  Color(0xFFFFFFFF), Color(0xFFA9AEBB), Color(0xFF1B1622),
];

/// The bottles that stand in the studio from the start. The colours after them are mixed in the lab.
const firstMixed = 16;

const nailShapes = 5;

const nailSkins = [
  Color(0xFFFFE1D0), Color(0xFFF6C9A8), Color(0xFFE0A67E), Color(0xFFBD7F55), Color(0xFF8C5836), Color(0xFF5B3823), //
];

/// The finishes made in code, then one for each picture.
const nailFinishes = 5;
const studioPhotos = ['rose', 'sakura', 'crystal', 'aurora', 'peacock', 'marble', 'starry', 'wave', 'lilies', 'space'];

const nailPatterns = 9;
const nailGems = 9;

/// Pictures of one folder, read once.
class PhotoShelf {
  PhotoShelf(this.folder, this.names);

  final String folder;
  final List<String> names;
  final Map<int, ui.Image> _images = {};
  Future<void>? _loading;

  ui.Image? of(int index) => _images[index];

  Future<void> load() => _loading ??= () async {
        for (final (i, name) in names.indexed) {
          try {
            final data = await rootBundle.load('assets/$folder/$name.jpg');
            final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
            _images[i] = (await codec.getNextFrame()).image;
          } catch (_) {
            // A picture that cannot be read is drawn as plain colour.
          }
        }
      }();
}

/// The pictures of the nail studio.
class StudioPhotos {
  const StudioPhotos._();

  static final _shelf = PhotoShelf('studio', studioPhotos);

  static ui.Image? of(int index) => _shelf.of(index);

  static Future<void> load() => _shelf.load();
}

// ---- Where things are ----

/// The picture of the hand is laid out on this board and scaled to its place.
const handBoard = Size(400, 500);

/// One finger: where its tip is, how it leans, how wide it is, and the size of its nail.
class Finger {
  const Finger(this.tip, this.angle, this.width, this.nail);

  final Offset tip;
  final double angle;
  final double width;
  final Size nail;

  /// The nail in the finger's own frame, where the finger points up and its tip is at 0,0.
  Rect get rect => Rect.fromLTRB(-nail.width / 2, -nail.height * 0.42, nail.width / 2, nail.height * 0.58);

  /// From the board into the finger's own frame.
  Offset toLocal(Offset board) {
    final d = board - tip;
    final (c, s) = (math.cos(-angle), math.sin(-angle));
    return Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c);
  }

  Offset toBoard(Offset local) {
    final (c, s) = (math.cos(angle), math.sin(angle));
    return tip + Offset(local.dx * c - local.dy * s, local.dx * s + local.dy * c);
  }
}

/// The thumb first.
const fingers = [
  Finger(Offset(48, 300), -0.42, 68, Size(48, 82)),
  Finger(Offset(126, 150), -0.13, 66, Size(49, 94)),
  Finger(Offset(203, 104), -0.01, 69, Size(52, 100)),
  Finger(Offset(279, 142), 0.11, 65, Size(49, 94)),
  Finger(Offset(349, 226), 0.24, 56, Size(42, 80)),
];

/// The nail under a point of the board, with a little room around it for a finger, or null.
int? nailAt(Offset board) {
  int? best;
  var least = double.infinity;
  for (final (i, f) in fingers.indexed) {
    final p = f.toLocal(board);
    final d = (p - f.rect.center).distance;
    if (f.rect.inflate(12).contains(p) && d < least) {
      (best, least) = (i, d);
    }
  }
  return best;
}

/// The outline of a nail: almond, oval, square, coffin, or pointed.
Path nailPath(int shape, Rect r) {
  final (w, h) = (r.width, r.height);
  Offset at(double u, double v) => Offset(r.left + u * w, r.top + v * h);
  final path = Path();
  void to(double u, double v) => path.lineTo(at(u, v).dx, at(u, v).dy);
  void curve(double au, double av, double bu, double bv, double u, double v) {
    final (a, b, e) = (at(au, av), at(bu, bv), at(u, v));
    path.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
  }

  // From the left of the cuticle, up to the tip, down to the right, and around the cuticle.
  path.moveTo(at(0.03, 0.80).dx, at(0.03, 0.80).dy);
  switch (shape) {
    case 1:
      curve(-0.01, 0.5, 0.0, 0.34, 0.06, 0.22);
      curve(0.16, 0.02, 0.84, 0.02, 0.94, 0.22);
      curve(1.0, 0.34, 1.01, 0.5, 0.97, 0.80);
    case 2:
      curve(0.0, 0.5, 0.0, 0.3, 0.01, 0.10);
      curve(0.015, 0.045, 0.04, 0.04, 0.10, 0.035);
      curve(0.35, 0.02, 0.65, 0.02, 0.90, 0.035);
      curve(0.96, 0.04, 0.985, 0.045, 0.99, 0.10);
      curve(1.0, 0.3, 1.0, 0.5, 0.97, 0.80);
    case 3:
      curve(-0.02, 0.55, 0.05, 0.34, 0.20, 0.03);
      curve(0.22, 0.0, 0.25, 0.0, 0.30, 0.0);
      to(0.70, 0.0);
      curve(0.75, 0.0, 0.78, 0.0, 0.80, 0.03);
      curve(0.95, 0.34, 1.02, 0.55, 0.97, 0.80);
    case 4:
      curve(-0.03, 0.52, 0.10, 0.32, 0.42, 0.01);
      curve(0.46, -0.02, 0.54, -0.02, 0.58, 0.01);
      curve(0.90, 0.32, 1.03, 0.52, 0.97, 0.80);
    default:
      curve(-0.02, 0.50, 0.02, 0.30, 0.24, 0.08);
      curve(0.38, -0.02, 0.62, -0.02, 0.76, 0.08);
      curve(0.98, 0.30, 1.02, 0.50, 0.97, 0.80);
  }
  curve(0.93, 1.06, 0.07, 1.06, 0.03, 0.80);
  return path..close();
}

// ---- Paint ----

Color _dark(Color c, double by) => Color.lerp(c, const Color(0xFF14040E), by)!;
Color _light(Color c, double by) => Color.lerp(c, Colors.white, by)!;

ui.Shader _across(Rect r, List<Color> colors, List<double> stops) =>
    ui.Gradient.linear(r.centerLeft, r.centerRight, colors, stops);

/// Polish in any shape: a nail, or the glass of a bottle. [place] tells one nail from another, so a picture
/// runs across the whole hand and no two nails glitter alike. [t] is the time in seconds.
void paintPolish(Canvas canvas, Path shape, Rect r, NailPaint nail, {double t = 0, int place = 2}) {
  final color = nailColors[nail.color.clamp(0, nailColors.length - 1)];
  final photo = nail.finish >= nailFinishes ? StudioPhotos.of(nail.finish - nailFinishes) : null;
  canvas.save();
  canvas.clipPath(shape);

  final shade = _across(r, [_dark(color, 0.38), color, _light(color, 0.12), color, _dark(color, 0.45)], const [0, 0.22, 0.42, 0.7, 1]);
  canvas.drawRect(r.inflate(2), Paint()..shader = shade);

  if (photo != null) {
    // Each nail shows the next part of the same picture.
    final side = math.min(photo.width, photo.height).toDouble();
    final window = Size(side * 0.36 * r.width / r.height * 1.6, side * 0.58);
    final x = (photo.width - window.width) * (0.06 + 0.22 * place).clamp(0.0, 1.0);
    final y = (photo.height - window.height) * const [0.75, 0.3, 0.15, 0.3, 0.6][place.clamp(0, 4)];
    canvas.drawImageRect(photo, Rect.fromLTWH(x, y, window.width, window.height), r.inflate(1),
        Paint()..filterQuality = FilterQuality.medium);
    canvas.drawRect(
      r,
      Paint()..shader = _across(r, const [Color(0x88000000), Color(0x00000000), Color(0x00000000), Color(0x88000000)], const [0, 0.2, 0.75, 1]),
    );
  }

  final random = math.Random(place * 97 + 11);
  Offset any() => Offset(r.left + random.nextDouble() * r.width, r.top + random.nextDouble() * r.height);

  switch (nail.finish) {
    case 1: // Glitter: flakes that catch the light one after another.
      for (var i = 0; i < 110; i++) {
        final p = any();
        final lit = 0.5 + 0.5 * math.sin(t * (1.5 + random.nextDouble() * 3) + random.nextDouble() * 6.3);
        final tone = [Colors.white, const Color(0xFFFFE9A8), _light(color, 0.6), const Color(0xFFFFC4E8)][i % 4];
        canvas.drawCircle(p, r.width * (0.012 + random.nextDouble() * 0.022), Paint()..color = tone.withValues(alpha: 0.25 + 0.75 * lit));
        if (i % 14 == 0) {
          paintTwinkle(canvas, p, r.width * 0.13 * lit, Colors.white.withValues(alpha: lit));
        }
      }
    case 2: // Chrome: a mirror, with a horizon that moves.
      final shift = 0.05 * math.sin(t * 0.9 + place);
      canvas.drawRect(
        r,
        Paint()
          ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [
            _light(color, 0.9), _light(color, 0.35), _dark(color, 0.55), _light(color, 0.75), color, _dark(color, 0.5), _light(color, 0.6), //
          ], [0, 0.2 + shift, 0.36 + shift, 0.46 + shift, 0.66, 0.84 - shift, 1]),
      );
    case 3: // Holographic: a rainbow that turns as the light does.
      canvas.drawRect(
        r,
        Paint()
          ..blendMode = BlendMode.hardLight
          ..shader = ui.Gradient.linear(
            r.topLeft + Offset(0, r.height * 0.25 * math.sin(t * 0.8 + place)),
            r.bottomRight,
            [for (var i = 0; i <= 12; i++) HSVColor.fromAHSV(0.62, (i * 60 + t * 40 + place * 50) % 360, 0.5, 1).toColor()],
            [for (var i = 0; i <= 12; i++) i / 12],
          ),
      );
      for (var i = 0; i < 46; i++) {
        final p = any();
        final hue = (i * 41 + t * 90) % 360;
        canvas.drawCircle(p, r.width * 0.018, Paint()..color = HSVColor.fromAHSV(0.9, hue, 0.35, 1).toColor());
      }
    case 4: // Cat eye: a dark stone with a line of light inside it.
      canvas.drawRect(r, Paint()..color = _dark(color, 0.72).withValues(alpha: 0.86));
      final sway = r.width * 0.16 * math.sin(t * 1.1 + place * 0.6);
      canvas.save();
      canvas.translate(r.center.dx + sway, r.center.dy);
      canvas.rotate(0.5);
      for (final (wide, alpha, tone) in [(0.55, 0.55, color), (0.26, 0.85, _light(color, 0.45)), (0.08, 1.0, Colors.white)]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r.width * wide, height: r.height * 1.25),
          Paint()
            ..color = tone.withValues(alpha: alpha)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * wide * 0.32 + 0.5),
        );
      }
      canvas.restore();
  }
  _paintPattern(canvas, r, nail.pattern, color);
  canvas.restore();
}

void _paintPattern(Canvas canvas, Rect r, int pattern, Color color) {
  final (w, h) = (r.width, r.height);
  Offset at(double u, double v) => Offset(r.left + u * w, r.top + v * h);
  const gold = Color(0xFFFFD36B);
  final light = color.computeLuminance() > 0.7;
  final ink = light ? const Color(0xFFE8417F) : Colors.white;
  final metal = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * 0.045
    ..strokeCap = StrokeCap.round
    ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xFFFFF3C4), gold, Color(0xFFB57A1C), Color(0xFFFFF0B8)], const [0, 0.35, 0.65, 1]);
  switch (pattern) {
    case 1: // A light tip, with a line of gold under it.
      final (a, b, c) = (at(-0.05, 0.36), at(0.5, 0.17), at(1.05, 0.36));
      final tip = Path()
        ..moveTo(a.dx, r.top - 2)
        ..lineTo(a.dx, a.dy)
        ..quadraticBezierTo(b.dx, b.dy, c.dx, c.dy)
        ..lineTo(c.dx, r.top - 2)
        ..close();
      canvas.drawPath(tip, Paint()..color = ink);
      canvas.drawPath(Path()..moveTo(a.dx, a.dy)..quadraticBezierTo(b.dx, b.dy, c.dx, c.dy), metal);
    case 2: // One colour melting into another.
      canvas.drawRect(
        r,
        Paint()..shader = ui.Gradient.linear(at(0.5, 0.02), at(0.5, 0.85), [ink, ink.withValues(alpha: 0.75), ink.withValues(alpha: 0)], const [0, 0.3, 1]),
      );
    case 3: // Dots that grow toward the tip.
      for (var row = 0; row < 7; row++) {
        for (var i = 0; i < 4; i++) {
          canvas.drawCircle(at((i + (row.isOdd ? 0.75 : 0.25)) / 4 + 0.02, 0.1 + row * 0.13), w * (0.075 - row * 0.008), Paint()..color = ink);
        }
      }
    case 4: // Fine gold lines crossing.
      canvas.drawLine(at(-0.1, 0.62), at(1.1, 0.22), metal);
      canvas.drawLine(at(-0.1, 0.72), at(1.1, 0.32), metal);
      canvas.drawLine(at(0.1, 0.0), at(0.72, 1.0), metal);
    case 5: // Hearts.
      for (final (u, v, s) in [(0.3, 0.2, 0.15), (0.68, 0.34, 0.2), (0.3, 0.52, 0.2), (0.68, 0.7, 0.14)]) {
        canvas.drawPath(heartPath(at(u, v), w * s), Paint()..color = ink);
      }
    case 6: // A sky of stars.
      final random = math.Random(5);
      for (var i = 0; i < 16; i++) {
        canvas.drawPath(starPath(at(random.nextDouble(), random.nextDouble()), w * (0.03 + random.nextDouble() * 0.09), 4, 0.3), Paint()..color = ink);
      }
    case 7: // Waves.
      for (var i = 0; i < 4; i++) {
        final y = 0.18 + i * 0.2;
        final wave = Path()..moveTo(at(-0.1, y).dx, at(0, y).dy);
        for (var k = 0; k < 3; k++) {
          final (c, e) = (at(0.1 + k * 0.4, y - 0.1), at(0.3 + k * 0.4, y));
          wave.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
        }
        canvas.drawPath(wave, i.isEven ? metal : (Paint()..style = PaintingStyle.stroke..strokeWidth = w * 0.045..color = ink));
      }
    case 8: // Lightning.
      final bolt = Path()..addPolygon([at(0.62, 0.08), at(0.22, 0.52), at(0.48, 0.5), at(0.34, 0.9), at(0.8, 0.4), at(0.52, 0.42), at(0.76, 0.08)], true);
      canvas.drawPath(bolt, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFFFF7C2), Color(0xFFFFB300)]));
      canvas.drawPath(bolt, Paint()..style = PaintingStyle.stroke..strokeWidth = w * 0.025..color = Colors.white);
  }
}

Path heartPath(Offset c, double s) => Path()
  ..moveTo(c.dx, c.dy + s * 0.9)
  ..cubicTo(c.dx - s * 1.5, c.dy - s * 0.1, c.dx - s * 0.75, c.dy - s * 1.15, c.dx, c.dy - s * 0.35)
  ..cubicTo(c.dx + s * 0.75, c.dy - s * 1.15, c.dx + s * 1.5, c.dy - s * 0.1, c.dx, c.dy + s * 0.9)
  ..close();

Path starPath(Offset c, double s, int points, double inner) => Path()
  ..addPolygon([
    for (var i = 0; i < points * 2; i++)
      c + Offset.fromDirection(-math.pi / 2 + i * math.pi / points, i.isEven ? s : s * inner),
  ], true);

/// A glint: a thin four-pointed star with a glow.
void paintTwinkle(Canvas canvas, Offset c, double s, Color color) {
  if (s < 0.4) {
    return;
  }
  canvas.drawCircle(c, s * 0.6, Paint()..color = color.withValues(alpha: color.a * 0.35)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.4));
  canvas.drawPath(starPath(c, s, 4, 0.13), Paint()..color = color);
}

/// The shine on top of any polish: a soft window of light on one side, and a thin edge on the other.
void _paintGloss(Canvas canvas, Path shape, Rect r, double t, int place) {
  final (w, h) = (r.width, r.height);
  canvas.save();
  canvas.clipPath(shape);
  final streak = Path()
    ..moveTo(r.left + w * 0.24, r.top + h * 0.16)
    ..quadraticBezierTo(r.left + w * 0.11, r.top + h * 0.42, r.left + w * 0.15, r.top + h * 0.80)
    ..quadraticBezierTo(r.left + w * 0.30, r.top + h * 0.80, r.left + w * 0.27, r.top + h * 0.62)
    ..quadraticBezierTo(r.left + w * 0.26, r.top + h * 0.35, r.left + w * 0.38, r.top + h * 0.17)
    ..close();
  canvas.drawPath(
    streak,
    Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.022)
      ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xE6FFFFFF), Color(0x4DFFFFFF), Color(0x14FFFFFF)], const [0.1, 0.5, 0.85]),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(r.left + w * 0.24, r.top + h * 0.88), width: w * 0.12, height: h * 0.03),
    Paint()..color = const Color(0x99FFFFFF)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
  );
  // A light that passes over the hand now and then, from one side to the other.
  final pass = (t * 0.35 - place * 0.12) % 1.9;
  if (t > 0 && pass < 1) {
    final x = r.left - w + pass * w * 3;
    canvas.drawPath(
      Path()..addPolygon([Offset(x, r.top), Offset(x + w * 0.28, r.top), Offset(x - w * 0.15, r.bottom), Offset(x - w * 0.43, r.bottom)], true),
      Paint()..color = const Color(0x66FFFFFF)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.07),
    );
  }
  canvas.restore();
  canvas.drawPath(
    shape,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..shader = _across(r, const [Color(0x66FFFFFF), Color(0x00FFFFFF), Color(0x59FFFFFF)], const [0, 0.5, 1]),
  );
}

/// A gem, with its own light. [s] is its radius.
void paintGem(Canvas canvas, int kind, Offset c, double s, {double t = 0}) {
  final box = Rect.fromCircle(center: c, radius: s);
  void shadow(Path p) => canvas.drawPath(p.shift(Offset(0, s * 0.22)), Paint()..color = const Color(0x73000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.22));
  Paint glass(Color a, Color b, Color d) => Paint()..shader = ui.Gradient.radial(c - Offset(s * 0.35, s * 0.4), s * 1.7, [a, b, d], const [0, 0.45, 1]);

  void cut(Path p, Color a, Color b, Color d) {
    shadow(p);
    canvas.drawPath(p, glass(a, b, d));
    canvas.save();
    canvas.clipPath(p);
    for (var i = 0; i < 8; i++) {
      final from = i * math.pi / 4 + 0.2;
      canvas.drawPath(
        Path()..addPolygon([c, c + Offset.fromDirection(from, s * 1.5), c + Offset.fromDirection(from + math.pi / 4, s * 1.5)], true),
        Paint()..color = (i.isEven ? Colors.white : Colors.black).withValues(alpha: i.isEven ? 0.26 : 0.12),
      );
    }
    canvas.drawPath(starPath(c, s * 0.52, 8, 0.92), Paint()..color = Colors.white.withValues(alpha: 0.42));
    canvas.restore();
    canvas.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeWidth = s * 0.1..color = Colors.white.withValues(alpha: 0.75));
  }

  switch (kind) {
    case 1:
      cut(heartPath(c, s * 0.95), const Color(0xFFFFD0E4), const Color(0xFFFF3D8B), const Color(0xFFA3084C));
    case 2:
      cut(starPath(c, s * 1.15, 5, 0.5), const Color(0xFFFFF7D1), const Color(0xFFFFC93C), const Color(0xFFB87708));
    case 3:
      shadow(Path()..addOval(box));
      canvas.drawCircle(c, s * 0.86, glass(Colors.white, const Color(0xFFF6E6EE), const Color(0xFFA98FA8)));
      canvas.drawCircle(c - Offset(s * 0.3, s * 0.34), s * 0.2, Paint()..color = Colors.white..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.06));
    case 4:
      cut(Path()..addOval(Rect.fromCenter(center: c, width: s * 1.4, height: s * 2)), const Color(0xFFD1FFE9), const Color(0xFF13B07C), const Color(0xFF03583B));
    case 5:
      final petals = Path();
      for (var i = 0; i < 5; i++) {
        petals.addOval(Rect.fromCircle(center: c + Offset.fromDirection(i * math.pi * 0.4 - math.pi / 2, s * 0.58), radius: s * 0.48));
      }
      shadow(petals);
      canvas.drawPath(petals, glass(Colors.white, const Color(0xFFFFC2DC), const Color(0xFFE66BA1)));
      canvas.drawCircle(c, s * 0.3, glass(const Color(0xFFFFF6C9), const Color(0xFFFFC83D), const Color(0xFFB87708)));
    case 6:
      for (final side in [-1.0, 1.0]) {
        // The wings open and close a little.
        final open = side * (0.86 + 0.14 * math.sin(t * 3 + c.dx));
        final wing = Path()
          ..moveTo(c.dx, c.dy)
          ..cubicTo(c.dx + open * s * 0.4, c.dy - s * 1.5, c.dx + open * s * 1.7, c.dy - s * 1.1, c.dx + open * s * 1.1, c.dy)
          ..cubicTo(c.dx + open * s * 1.5, c.dy + s * 0.9, c.dx + open * s * 0.4, c.dy + s * 1.2, c.dx, c.dy)
          ..close();
        shadow(wing);
        canvas.drawPath(wing, glass(const Color(0xFFD6F4FF), const Color(0xFF3FA9FF), const Color(0xFF5B2BD0)));
        canvas.drawPath(wing, Paint()..style = PaintingStyle.stroke..strokeWidth = s * 0.09..color = const Color(0xD9FFFFFF));
      }
      canvas.drawOval(Rect.fromCenter(center: c, width: s * 0.2, height: s * 1.2), Paint()..color = const Color(0xFFFFE08A));
    case 7:
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(box),
        Path()..addOval(Rect.fromCircle(center: c + Offset(s * 0.5, -s * 0.18), radius: s * 0.82)),
      );
      cut(moon, const Color(0xFFFFFFFF), const Color(0xFFCFD8FF), const Color(0xFF6D77C9));
    case 8:
      cut(Path()..addPolygon([for (var i = 0; i < 6; i++) c + Offset.fromDirection(i * math.pi / 3, s)], true), const Color(0xFFF0D6FF), const Color(0xFF9B4DFF), const Color(0xFF3F0B8F));
    default:
      cut(Path()..addOval(box), Colors.white, const Color(0xFFD5ECFF), const Color(0xFF7FA3CF));
  }
  if (kind != 5 && kind != 6) {
    final lit = t == 0 ? 0.7 : math.max(0.0, math.sin(t * 2.2 + c.dx * 0.3 + c.dy * 0.17));
    paintTwinkle(canvas, c - Offset(s * 0.35, s * 0.4), s * 0.9 * lit, Colors.white.withValues(alpha: lit));
  }
}

// ---- The hand ----

/// What is being painted on one nail now: what was there, and where the new polish already is.
class WetPaint {
  WetPaint(this.before, this.after);

  final NailPaint before;
  final NailPaint after;

  /// The way of the brush, in the finger's own frame, one line for each touch.
  final strokes = <List<Offset>>[];

  /// The polish spreads by itself from here, from 0 to 1, to finish what was started.
  Offset spreadFrom = Offset.zero;
  double spread = 0;
}

const brushWidth = 25.0;

void _paintFinger(Canvas canvas, Finger f, Color skin) {
  canvas.save();
  canvas.translate(f.tip.dx, f.tip.dy);
  canvas.rotate(f.angle);
  final w = f.width;
  const long = 520.0;
  final body = Path()
    ..moveTo(-w * 0.56, long)
    ..cubicTo(-w * 0.55, 250, -w * 0.50, 190, -w * 0.505, 150)
    ..cubicTo(-w * 0.51, 110, -w * 0.47, 80, -w * 0.46, 46)
    ..cubicTo(-w * 0.45, 8, -w * 0.28, 0, 0, 0)
    ..cubicTo(w * 0.28, 0, w * 0.45, 8, w * 0.46, 46)
    ..cubicTo(w * 0.47, 80, w * 0.51, 110, w * 0.505, 150)
    ..cubicTo(w * 0.50, 190, w * 0.55, 250, w * 0.56, long)
    ..close();
  final box = Rect.fromLTRB(-w * 0.56, 0, w * 0.56, long);
  final deep = Color.lerp(skin, const Color(0xFF6B1F2A), 0.42)!;
  canvas.drawPath(body.shift(const Offset(7, 10)), Paint()..color = const Color(0x66000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
  canvas.drawPath(body, Paint()..shader = _across(box, [deep, skin, Color.lerp(skin, const Color(0xFFFFDCC2), 0.12 + 0.2 * skin.computeLuminance())!, skin, deep], const [0, 0.2, 0.42, 0.72, 1]));
  canvas.save();
  canvas.clipPath(body);
  // A blush at the tip and at the knuckle, and the fine lines of the joint.
  for (final (y, r, a) in [(2.0, w * 0.55, 0.38), (168.0, w * 0.55, 0.16)]) {
    canvas.drawCircle(Offset(0, y), r, Paint()..color = const Color(0xFFFF6B6B).withValues(alpha: a * 0.7)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
  }
  for (final (dy, spread) in [(0.0, 0.20), (6.0, 0.28), (13.0, 0.22)]) {
    canvas.drawPath(
      Path()..moveTo(-w * spread, 160 + dy)..quadraticBezierTo(0, 163 + dy + (dy - 6) * 0.6, w * spread, 160 + dy),
      Paint()..style = PaintingStyle.stroke..strokeWidth = 1.3..strokeCap = StrokeCap.round..color = deep.withValues(alpha: 0.5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7),
    );
  }
  canvas.restore();
  canvas.restore();
}

/// The hand without its nails. It changes only with the skin, so it is kept as one picture.
class HandPainter extends CustomPainter {
  const HandPainter(this.skin);

  final int skin;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / handBoard.width);
    final tone = nailSkins[skin.clamp(0, nailSkins.length - 1)];
    // The thumb lies behind.
    for (final f in fingers) {
      _paintFinger(canvas, f, tone);
    }
  }

  @override
  bool shouldRepaint(HandPainter old) => old.skin != skin;
}

/// The nails, alive: they shine and glitter with the time of [clock].
class NailsPainter extends CustomPainter {
  NailsPainter({required this.design, this.clock, this.wet = const {}, this.glow, Listenable? repaint})
      : super(repaint: Listenable.merge([clock, repaint]));

  final NailDesign design;
  final ValueNotifier<double>? clock;
  final Map<int, WetPaint> wet;

  /// A nail to point at, with a soft ring of light.
  final int? glow;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / handBoard.width);
    final t = clock?.value ?? 0;
    for (final (i, f) in fingers.indexed) {
      canvas.save();
      canvas.translate(f.tip.dx, f.tip.dy);
      canvas.rotate(f.angle);
      final shape = nailPath(design.shape, f.rect);
      if (glow == i) {
        final pulse = 0.55 + 0.45 * math.sin(t * 4);
        canvas.drawPath(shape, Paint()..style = PaintingStyle.stroke..strokeWidth = 9..color = const Color(0xFFFFE28A).withValues(alpha: 0.4 + 0.5 * pulse)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      }
      canvas.drawPath(shape.shift(const Offset(2, 5)), Paint()..color = const Color(0x80200010)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      _nail(canvas, shape, f.rect, wet[i]?.before ?? design.nails[i], t, i);
      if (wet[i] case final paint?) {
        canvas.saveLayer(f.rect.inflate(4), Paint());
        paint.after.bare ? _nail(canvas, shape, f.rect, paint.after, t, i) : paintPolish(canvas, shape, f.rect, paint.after, t: t, place: i);
        canvas.saveLayer(f.rect.inflate(4), Paint()..blendMode = BlendMode.dstIn);
        final brush = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = brushWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
        for (final stroke in paint.strokes) {
          canvas.drawPath(Path()..addPolygon([...stroke, stroke.last + const Offset(0.1, 0)], false), brush);
        }
        if (paint.spread > 0) {
          canvas.drawCircle(paint.spreadFrom, f.rect.height * 1.15 * paint.spread, Paint());
        }
        canvas.restore();
        canvas.restore();
      }
      _paintGloss(canvas, shape, f.rect, t, i);
      for (final gem in design.nails[i].gems) {
        paintGem(canvas, gem.kind, f.rect.topLeft + Offset(f.rect.width * gem.x / 100, f.rect.height * gem.y / 100), 8.5, t: t);
      }
      canvas.restore();
    }
  }

  static void _nail(Canvas canvas, Path shape, Rect r, NailPaint nail, double t, int place) {
    if (!nail.bare) {
      return paintPolish(canvas, shape, r, nail, t: t, place: place);
    }
    // A bare nail, with its light tip.
    canvas.drawPath(shape, Paint()..shader = _across(r, const [Color(0xFFE39A97), Color(0xFFFFD3CB), Color(0xFFFFE6DF), Color(0xFFDE938F)], const [0, 0.3, 0.55, 1]));
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawOval(Rect.fromCenter(center: Offset(r.center.dx, r.top - r.height * 0.02), width: r.width * 1.5, height: r.height * 0.62), Paint()..color = const Color(0xD9FFF8F1)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4));
    canvas.drawOval(Rect.fromCenter(center: Offset(r.center.dx, r.bottom), width: r.width * 0.8, height: r.height * 0.24), Paint()..color = const Color(0x8CFFF1EC)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.restore();
  }

  @override
  bool shouldRepaint(NailsPainter old) => true;
}

/// A whole look, for the album and the door: the hand, and what is behind it.
class NailLookPicture extends StatelessWidget {
  const NailLookPicture({super.key, required this.design, this.clock});

  final NailDesign design;
  final ValueNotifier<double>? clock;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: BackdropPainter(design.backdrop, clock: clock))),
            FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              child: SizedBox.fromSize(
                size: handBoard,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: HandPainter(design.skin))),
                    RepaintBoundary(child: CustomPaint(painter: NailsPainter(design: design, clock: clock))),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

/// What is behind the hand: the lights of the studio, or one of the pictures, with soft lights floating.
class BackdropPainter extends CustomPainter {
  BackdropPainter(this.backdrop, {this.clock}) : super(repaint: clock);

  /// 0 for the studio, or the place of a picture and one.
  final int backdrop;
  final ValueNotifier<double>? clock;

  static const _lights = [Color(0xFFFF5FA8), Color(0xFFFFC46B), Color(0xFFA86BFF), Color(0xFF5FC8FF), Color(0xFFFF8AC0)];

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    final all = Offset.zero & size;
    canvas.clipRect(all);
    final photo = backdrop > 0 ? StudioPhotos.of(backdrop - 1) : null;
    if (photo != null) {
      // Never still: it drifts and breathes a little.
      final zoom = 1.08 + 0.03 * math.sin(t * 0.25);
      final from = applyBoxFit(BoxFit.cover, Size(photo.width.toDouble(), photo.height.toDouble()), size).source;
      final window = Rect.fromCenter(
        center: Offset(photo.width / 2 + photo.width * 0.02 * math.sin(t * 0.19), photo.height / 2),
        width: from.width / zoom,
        height: from.height / zoom,
      );
      canvas.drawImageRect(photo, window, all, Paint()..filterQuality = FilterQuality.medium);
      canvas.drawRect(all, Paint()..shader = ui.Gradient.radial(size.center(Offset.zero), size.longestSide * 0.7, const [Color(0x00000000), Color(0x99000000)], const [0.45, 1]));
    } else {
      canvas.drawRect(all, Paint()..shader = ui.Gradient.radial(Offset(size.width * 0.5, size.height * 0.36), size.longestSide * 0.85, const [Color(0xFF8E2A6F), Color(0xFF45164F), Color(0xFF170A26)], const [0, 0.45, 1]));
      // Two spotlights that turn slowly.
      for (final side in [-1.0, 1.0]) {
        final top = Offset(size.width * (0.5 + side * 0.42), -20);
        final aim = Offset(size.width * (0.5 - side * (0.12 + 0.12 * math.sin(t * 0.5 + side))), size.height);
        // Soft edges come from four beams, one inside another: a blur this large is slow on a weak phone.
        for (final share in [0.22, 0.18, 0.14, 0.10]) {
          final wide = Offset(size.width * share, 0);
          canvas.drawPath(
            Path()..addPolygon([top - wide * 0.12, top + wide * 0.12, aim + wide, aim - wide], true),
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = ui.Gradient.linear(top, aim, [(side < 0 ? const Color(0xFFFF8AC8) : const Color(0xFFB08CFF)).withValues(alpha: 0.10), const Color(0x00FF8AC8)]),
          );
        }
      }
    }
    final random = math.Random(8);
    for (var i = 0; i < (photo == null ? 22 : 9); i++) {
      final (x, y, r, speed) = (random.nextDouble(), random.nextDouble(), 0.02 + random.nextDouble() * 0.07, 0.2 + random.nextDouble() * 0.5);
      final center = Offset((x + 0.03 * math.sin(t * speed + i)) * size.width, ((y - t * speed * 0.02) % 1.1) * size.height);
      final radius = r * size.shortestSide;
      final color = _lights[i % _lights.length];
      final alpha = 0.10 + 0.14 * (0.5 + 0.5 * math.sin(t * speed * 2 + i));
      canvas.drawCircle(center, radius, Paint()..blendMode = BlendMode.plus..color = color.withValues(alpha: alpha));
      canvas.drawCircle(center, radius, Paint()..blendMode = BlendMode.plus..style = PaintingStyle.stroke..strokeWidth = 1.2..color = color.withValues(alpha: alpha * 1.4));
    }
  }

  @override
  bool shouldRepaint(BackdropPainter old) => old.backdrop != backdrop || old.clock != clock;
}

/// A bottle of polish, filled with the real thing.
class BottlePainter extends CustomPainter {
  BottlePainter(this.nail, {this.clock, this.place = 2}) : super(repaint: clock);

  final NailPaint nail;
  final ValueNotifier<double>? clock;
  final int place;

  @override
  void paint(Canvas canvas, Size size) {
    final (w, h) = (size.width, size.height);
    final glass = RRect.fromRectAndCorners(Rect.fromLTWH(w * 0.06, h * 0.44, w * 0.88, h * 0.54),
        topLeft: Radius.circular(w * 0.26), topRight: Radius.circular(w * 0.26), bottomLeft: Radius.circular(w * 0.18), bottomRight: Radius.circular(w * 0.18));
    canvas.drawRRect(glass.shift(Offset(0, h * 0.03)), Paint()..color = const Color(0x80000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    final cap = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.32, h * 0.02, w * 0.36, h * 0.39), Radius.circular(w * 0.07));
    canvas.drawRRect(cap, Paint()..shader = _across(cap.outerRect, const [Color(0xFF09070C), Color(0xFF6E6678), Color(0xFF1D1823), Color(0xFF060508)], const [0, 0.28, 0.5, 1]));
    canvas.drawRect(Rect.fromLTWH(w * 0.30, h * 0.37, w * 0.40, h * 0.07), Paint()..shader = _across(cap.outerRect, const [Color(0xFFA86F12), Color(0xFFFFF0B5), Color(0xFFE0A93B), Color(0xFF8F5A0B)], const [0, 0.3, 0.6, 1]));
    if (nail.bare) {
      canvas.drawRRect(glass, Paint()..color = const Color(0x59D8F1FF));
    } else {
      paintPolish(canvas, Path()..addRRect(glass), glass.outerRect, nail, t: clock?.value ?? 0, place: place);
    }
    canvas.drawRRect(glass, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = const Color(0x8CFFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.15, h * 0.53, w * 0.11, h * 0.34), Radius.circular(w * 0.06)),
      Paint()..color = const Color(0xBFFFFFFF)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
    );
  }

  @override
  bool shouldRepaint(BottlePainter old) => old.nail != nail;
}

/// One nail by itself, to choose a shape or a pattern from.
class NailTipPainter extends CustomPainter {
  const NailTipPainter(this.shape, this.nail);

  final int shape;
  final NailPaint nail;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final path = nailPath(shape, r);
    canvas.drawPath(path.shift(const Offset(1, 3)), Paint()..color = const Color(0x80000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    NailsPainter._nail(canvas, path, r, nail, 0, 2);
    _paintGloss(canvas, path, r, 0, 2);
  }

  @override
  bool shouldRepaint(NailTipPainter old) => old.shape != shape || old.nail != nail;
}

class GemPainter extends CustomPainter {
  GemPainter(this.kind, {this.clock}) : super(repaint: clock);

  final int kind;
  final ValueNotifier<double>? clock;

  @override
  void paint(Canvas canvas, Size size) => paintGem(canvas, kind, size.center(Offset.zero), size.shortestSide * 0.36, t: clock?.value ?? 0);

  @override
  bool shouldRepaint(GemPainter old) => old.kind != kind;
}
