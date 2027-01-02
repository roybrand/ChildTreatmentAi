import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart';
import '../home/look.dart';
import '../sky/gates.dart' show gateColors;
import '../strings.dart';
import 'errand_task.dart';
import 'level.dart';
import 'world.dart';

/// Where the game is looked at from. It follows the hero, and where something is asked it stands over the answers.
class Camera {
  double x = 1.5, y = 3, lead = 2;

  /// From 0 to 1: how far back it stands, so the big one is whole in the picture.
  double far = 0;
  bool _set = false;

  void follow(World world, double dt, {bool still = false}) {
    final h = world.hero, a = world.asking;
    // While something runs after the hero, a little more of what is behind is seen.
    lead += ((world.chaser != null ? 0.4 : h.face * 2.2) - lead) * math.min(1, dt * 1.8);
    final back = world.inArena ? 1.0 : 0.0;
    far += (back - far) * (still ? 1 : math.min(1, dt * 2));
    final (tx, ty) = a != null && (world.work?.sent ?? false) && world.work!.kind == WorkKind.bridge ? (a.wall + 5.5, a.y) : a != null ? (a.middle, a.y) : world.boss.state == BossState.beaten ? (world.boss.x, world.level.stops.last.y) : (h.x + lead, math.max(h.y - 1.2, world.level.top(h.x).clamp(1, 9)));
    if (!_set || still) {
      _set = true;
      x = tx;
      y = ty.toDouble();
      return;
    }
    x += (tx - x) * math.min(1, dt * (a != null ? 4 : 7));
    y += (ty - y) * math.min(1, dt * 3.2);
  }
}

/// How the world is laid out on a screen of some size.
class QuestView {
  QuestView(this.size, this.camera) : base = size.height * (size.width > size.height ? 0.8 : 0.77) {
    // The answers and the big one over them are always in the picture, below the bar of the screen.
    final near = _room(base / 8.6, 6.2), back = _room((base - math.min(48, size.height * 0.1)) / 9.3, 9.3);
    tile = near + (back - near) * camera.far;
  }

  /// Where there is no room for the question beside the answers, it is over them. There everything is a little smaller, so
  /// that the question is read whole. [rows] is how many tiles are in use over the ground.
  double _room(double tile, double rows) {
    final t = math.min(tile, size.width / 11.4);
    if (beside(size, t)) {
      return t;
    }
    final phone = size.width < 620;
    return math.min(t, math.max(t * (phone ? 0.88 : 0.5), (base - (phone ? 126 : 86) - math.max(phone ? 0 : 200, size.height * (rows > 8 ? 0.2 : 0.25))) / rows));
  }

  /// The room beside the answers, when they hang in the middle, and whether the question fits in it.
  static double side(Size size, double tile) => (size.width - Stop.field * tile) / 2 - 14;
  static bool beside(Size size, double tile) => size.width > size.height && side(size, tile) >= (size.height < 480 ? 130 : 190);

  final Size size;
  final Camera camera;

  /// Where the ground is on the screen.
  final double base;
  late final double tile;

  Offset at(num x, num y) => Offset((x - camera.x) * tile + size.width / 2, base - (y - camera.y) * tile);
  (double, double) back(Offset p) => ((p.dx - size.width / 2) / tile + camera.x, (base - p.dy) / tile + camera.y);
  double get left => camera.x - size.width / 2 / tile;
  double get right => camera.x + size.width / 2 / tile;
}

/// Words are laid out once and drawn many times.
class _Words {
  final _kept = <Object, TextPainter>{};

  TextPainter of(String text, double size, Color color, {double? wide, bool outline = false, double weight = 700}) =>
      _kept.putIfAbsent((text, size.round(), color, wide?.round(), outline), () {
        if (_kept.length > 300) {
          for (final p in _kept.values) {
            p.dispose();
          }
          _kept.clear();
        }
        return TextPainter(
          text: TextSpan(
            text: text,
            style: play(size, color: color, weight: weight, height: 1.12).copyWith(shadows: outline ? [const Shadow(color: Color(0xCC1C1147), blurRadius: 6), const Shadow(color: Color(0xFF1C1147), blurRadius: 2)] : null),
          ),
          textAlign: TextAlign.center,
          textDirection: RegExp('[א-ת]').hasMatch(text) ? TextDirection.rtl : TextDirection.ltr,
        )..layout(maxWidth: wide ?? double.infinity);
      });
}

class QuestPainter extends CustomPainter {
  QuestPainter({required this.world, required this.camera, required this.look, required this.friend, this.answers = const [], this.signs = const [], this.calm = false, this.keys = false, this.task})
      : land = LandscapePainter(look, ValueNotifier(0)),
        super(repaint: world);

  final World world;
  final Camera camera;

  /// The place, and the look whose friend is the hero.
  final Look look, friend;
  final LandscapePainter land;
  final List<String> answers;
  final List<String> signs;

  /// No shaking and no flashes.
  final bool calm;

  /// Whether each answer shows the key that chooses it.
  final bool keys;

  /// What is looked for now, for somebody on the way.
  final ErrandTask? task;

  static final _words = _Words();

  late Canvas _c;
  late QuestView _v;
  late double _t;

  @override
  bool shouldRepaint(QuestPainter old) => old.world != world || old.look != look || old.friend != friend || old.answers != answers || old.calm != calm || old.keys != keys || old.task != task;

  Paint _fill(Color c) => Paint()..color = c;
  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w;

  /// Draws in tiles around a place in the world, with y going down as on any canvas.
  void _in(num x, num y, void Function() draw, {double scale = 1}) {
    final p = _v.at(x, y);
    _c.save();
    _c.translate(p.dx, p.dy);
    _c.scale(_v.tile * scale);
    draw();
    _c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    _c = canvas;
    _v = QuestView(size, camera);
    _t = world.t;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    land.air(canvas, size, _t + 8, Offset((camera.x * 0.05) % 2 - 1, 0) * 0.5);
    _hills(size);
    _rainbow(size);
    if (!calm && world.shake > 0) {
      canvas.translate(math.sin(_t * 90) * world.shake * 9, math.cos(_t * 77) * world.shake * 7);
    }
    _ground(size);
    _ledges();
    _dark(size);
    _life(size);
    _things();
    _givers();
    _bridge();
    _cannon();
    _tank();
    _sling();
    _stops();
    _rival();
    _chaser();
    _foes();
    _boss();
    _friend();
    _tokens();
    _hero();
    _shots();
    _crystals();
    _sparks();
    _mood(size);
    canvas.restore();
  }

  // ---- The place ----

  void _hills(Size size) {
    for (var row = 0; row < 2; row++) {
      final slow = 0.12 + row * 0.16, shift = camera.x * slow;
      final base = _v.base + (camera.y - 3) * _v.tile * slow * 0.6;
      final high = _v.tile * (3.4 - row * 1.2);
      double top(double x) => base - high * (0.55 + 0.45 * math.sin(x * 0.55 + row * 2)) - _v.tile * 0.6 * math.sin(x * 1.3 + row);
      final path = Path()..moveTo(0, size.height);
      for (var px = 0.0; px <= size.width + 12; px += 12) {
        path.lineTo(px, top(px / _v.tile * (0.6 + 0) + shift));
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      _c.drawPath(path, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(look.hills[row], Colors.white, 0.1)!, look.hills[row]]).createShader(Offset(0, base - high) & Size(size.width, high * 2)));
      // What grows there.
      final from = (shift / 1.7).floor() - 1;
      for (var i = from; i < from + size.width / _v.tile * 0.6 / 1.7 + 3; i++) {
        final wx = (i + scatter(i, 31 + row) * 0.6) * 1.7;
        final px = (wx - shift) / 0.6 * _v.tile;
        _c.save();
        _c.translate(px, top(wx) + 4);
        land.plant(_c, _v.tile * (0.22 + 0.16 * scatter(i, 33)) * (1 + row * 0.35), i, row, _t, scatter(i, 32));
        _c.restore();
      }
    }
  }

  // ---- The light that comes back ----

  /// What is still without its light. Only the place is grey: the hero, the answers and whoever is met stay bright.
  void _dark(Size size) {
    if (world.light >= 1 && world.spread >= 1) {
      return;
    }
    final box = Offset.zero & size, from = _v.at(world.lightX, world.lightY), r = math.max(1.0, world.spread * World.lightReach * _v.tile);
    void veil(double light) {
      if (light >= 1) {
        return;
      }
      // At first most of the colour is gone, and it is evening.
      _c.drawRect(box, Paint()
        ..blendMode = BlendMode.saturation
        ..color = const Color(0xFF808080).withValues(alpha: 0.88 * (1 - light)));
      _c.drawRect(box, _fill(const Color(0xFF161040).withValues(alpha: 0.34 * (1 - light))));
    }

    if (world.spread >= 1) {
      veil(world.light);
      return;
    }
    final circle = Path()..addOval(Rect.fromCircle(center: from, radius: r));
    _c.save();
    _c.clipPath(Path.combine(PathOperation.difference, Path()..addRect(box), circle));
    veil(world.lightWas);
    _c.restore();
    _c.save();
    _c.clipPath(circle);
    veil(world.light);
    _c.restore();
    // The edge of the light as it runs over the land.
    final fade = 1 - world.spread;
    _c.drawCircle(from, r, _line(const Color(0xFFFFF3B8).withValues(alpha: 0.3 * fade), _v.tile * 1.1));
    _c.drawCircle(from, r, _line(Colors.white.withValues(alpha: 0.75 * fade), _v.tile * 0.16));
  }

  /// How far something has come back at [x]: it begins with light number [from] of all seven.
  double _back(double x, double from) => (world.lightAt(x) * World.fullLight - from).clamp(0.0, 1.0);

  /// From the fifth light there is a rainbow over the hills.
  void _rainbow(Size size) {
    final there = _back(camera.x, 4) * (world.light > world.lightWas ? world.spread : 1);
    if (there <= 0) {
      return;
    }
    final centre = Offset(size.width * 0.62 - camera.x * _v.tile * 0.03, _v.base + _v.tile * 0.5), r = math.min(size.width * 0.5, _v.base * 0.95);
    for (var i = 0; i < 6; i++) {
      _c.drawArc(Rect.fromCircle(center: centre, radius: r - i * _v.tile * 0.16), math.pi, math.pi * there, false,
          _line(HSLColor.fromAHSL(0.5, i * 52.0, 0.95, 0.66).toColor(), _v.tile * 0.17)..strokeCap = StrokeCap.butt);
    }
  }

  static const _petals = [Color(0xFFFF6FA8), Color(0xFFFFC53D), Color(0xFF8FD3FF), Color(0xFFB98CFF), Colors.white];

  /// What comes back with the light: flowers from the second, then butterflies, then birds.
  void _life(Size size) {
    if (world.light <= 0) {
      return;
    }
    final ground = world.level.ground;
    for (var i = math.max(0, _v.left.floor()); i < math.min(ground.length, _v.right.ceil()); i++) {
      if (ground[i] <= 0) {
        continue;
      }
      for (var k = 0; k < 2; k++) {
        final pick = scatter(i, 70 + k);
        final grown = pick < 0.75 ? _back(i.toDouble(), 1 + pick * 3) : 0.0;
        if (grown > 0) {
          _in(i + 0.2 + 0.6 * scatter(i, 72 + k), ground[i], () {
            final high = (0.32 + 0.3 * scatter(i, 74 + k)) * Curves.easeOutBack.transform(grown), sway = math.sin(_t * 2 + i + k) * 0.05;
            _c.drawLine(Offset.zero, Offset(sway, -high), _line(const Color(0xFF3FA34D), 0.06));
            final main = _petals[(pick * 97).floor() % _petals.length];
            for (var p = 0; p < 5; p++) {
              _c.drawCircle(Offset(sway, -high) + Offset.fromDirection(p * math.pi * 2 / 5, 0.1 * grown), 0.085 * grown, _fill(main));
            }
            _c.drawCircle(Offset(sway, -high), 0.065 * grown, _fill(main == _petals[1] ? const Color(0xFFB5651D) : const Color(0xFFFFD84D)));
          });
        }
      }
      if (i % 5 == 2) {
        final there = _back(i.toDouble(), 2);
        if (there > 0) {
          final x = i + math.sin(_t * 0.7 + i) * 1.8, y = ground[i] + 1.5 + 0.8 * math.sin(_t * 1.3 + i * 2) + 2 * (1 - there);
          _in(x, y, () {
            final flap = 0.35 + 0.65 * math.sin(_t * 11 + i).abs(), main = _petals[i % 4].withValues(alpha: there);
            for (final side in const [-1.0, 1.0]) {
              _c.drawOval(Rect.fromCenter(center: Offset(side * 0.13 * flap, -0.06), width: 0.24 * flap, height: 0.26), _fill(main));
              _c.drawOval(Rect.fromCenter(center: Offset(side * 0.1 * flap, 0.1), width: 0.17 * flap, height: 0.18), _fill(Color.lerp(main, Colors.white, 0.3)!));
            }
            _c.drawLine(const Offset(0, -0.12), const Offset(0, 0.14), _line(const Color(0xFF3B2450).withValues(alpha: there), 0.05));
          });
        }
      }
    }
    final birds = _back(camera.x, 3);
    if (birds > 0) {
      for (var i = 0; i < 5; i++) {
        final p = Offset(((_t * 42 + i * 46 - camera.x * 9) % (size.width + 200)) - 100, size.height * 0.24 + (i - 2).abs() * 15 + math.sin(_t * 1.5 + i) * 5);
        final flap = math.sin(_t * 8 + i) * 6;
        _c.drawPath(
            Path()
              ..moveTo(p.dx - 12, p.dy - flap)
              ..quadraticBezierTo(p.dx - 5, p.dy - 5, p.dx, p.dy)
              ..quadraticBezierTo(p.dx + 5, p.dy - 5, p.dx + 12, p.dy - flap),
            _line(Colors.white.withValues(alpha: 0.9 * birds), 3));
      }
    }
  }

  /// The colours of the ground: what is on it, and what it is made of.
  (Color, Color, Color) get _soil => switch (look.kind) {
        LookKind.sea => (const Color(0xFFFFE7B0), const Color(0xFFE2B975), const Color(0xFFB98A55)),
        LookKind.space => (const Color(0xFFC9B4FF), const Color(0xFF6C55B5), const Color(0xFF3B2C78)),
        LookKind.candy => (const Color(0xFFFF9ED0), const Color(0xFFB8764F), const Color(0xFF7E4A33)),
        LookKind.snow => (Colors.white, const Color(0xFF8FB9DC), const Color(0xFF5A86B5)),
        _ => (const Color(0xFF7ED35E), const Color(0xFFB07B4B), const Color(0xFF7C5233)),
      };

  void _ground(Size size) {
    final ground = world.level.ground;
    final (top, body, deep) = _soil;
    var c = _v.left.floor() - 1;
    final to = math.min(ground.length + 30, _v.right.ceil() + 1);
    int at(int i) => i < 0 || i >= ground.length ? 3 : ground[i];
    while (c < to) {
      final h = at(c);
      var end = c + 1;
      while (end < to && at(end) == h) {
        end++;
      }
      if (h > 0) {
        final a = _v.at(c, h), b = Offset(_v.at(end, h).dx, size.height + 20), tile = _v.tile;
        final box = Rect.fromPoints(a, b);
        final corner = Radius.circular(tile * 0.3);
        final shape = RRect.fromRectAndCorners(box, topLeft: at(c - 1) < h ? corner : Radius.zero, topRight: at(end) < h ? corner : Radius.zero);
        _c.drawRRect(shape, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [body, deep]).createShader(Rect.fromLTWH(box.left, box.top, box.width, tile * 6)));
        _c.save();
        _c.clipRRect(shape);
        for (var i = c; i < end; i++) {
          // Stones in it, each where it always is.
          for (var k = 0; k < 2; k++) {
            final p = _v.at(i + scatter(i, 40 + k), h - 0.9 - scatter(i, 42 + k) * 2.6);
            _c.drawOval(Rect.fromCenter(center: p, width: tile * (0.2 + 0.25 * scatter(i, 44 + k)), height: tile * 0.16), _fill(Color.lerp(body, k == 0 ? Colors.white : deep, 0.28)!));
          }
        }
        _c.restore();
        // The top, with drops of itself over the edge.
        final edge = Path()
          ..moveTo(box.left, box.top + tile * 0.24)
          ..lineTo(box.left, box.top + tile * 0.1)
          ..quadraticBezierTo(box.left, box.top, box.left + tile * 0.16, box.top)
          ..lineTo(box.right - tile * 0.16, box.top)
          ..quadraticBezierTo(box.right, box.top, box.right, box.top + tile * 0.1)
          ..lineTo(box.right, box.top + tile * 0.24);
        for (var i = end * 2; i > c * 2; i--) {
          final x = _v.at(i / 2, h).dx, next = _v.at((i - 1) / 2, h).dx;
          edge.quadraticBezierTo((x + next) / 2, box.top + tile * (0.3 + 0.24 * scatter(i, 50)), next, box.top + tile * 0.24);
        }
        edge.close();
        _c.drawPath(edge, _fill(top));
        _c.drawLine(box.topLeft + Offset(tile * 0.15, tile * 0.06), box.topRight + Offset(-tile * 0.15, tile * 0.06), _line(Colors.white.withValues(alpha: 0.5), tile * 0.05));
        for (var i = c; i < end; i++) {
          if (scatter(i, 52) < 0.34) {
            final p = _v.at(i + 0.5, h);
            _c.save();
            _c.translate(p.dx, p.dy + 2);
            land.plant(_c, tile * (0.15 + 0.1 * scatter(i, 53)), i, 2, _t, scatter(i, 54));
            _c.restore();
          }
        }
      }
      c = end;
    }
  }

  void _ledges() {
    final (top, body, _) = _soil;
    for (final l in world.level.ledges) {
      if (!l.there || l.x1 < _v.left - 1 || l.x0 > _v.right + 1) {
        continue;
      }
      final y = l.at(_t), a = _v.at(l.x0, y), b = _v.at(l.x0 + (l.x1 - l.x0) * l.grown, y - 0.42), tile = _v.tile;
      final box = RRect.fromRectAndRadius(Rect.fromPoints(a, b), Radius.circular(tile * 0.2));
      if (l.x1 - l.x0 > 8) {
        if (world.built case final built?) {
          _planks(l.x0, l.y, 9, built);
          continue;
        }
        // The bridge that was given is made of light.
        for (var i = 0; i < 9 * l.grown; i++) {
          _c.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(a.dx + i * tile + 2, a.dy, tile - 4, tile * 0.34), Radius.circular(tile * 0.1)),
            _fill(HSLColor.fromAHSL(0.95, (i * 40 + _t * 60) % 360, 0.9, 0.66).toColor()),
          );
        }
        _c.drawLine(a, Offset(b.dx, a.dy), _line(Colors.white, 3));
        continue;
      }
      _c.drawRRect(box.shift(Offset(0, tile * 0.1)), _fill(const Color(0x33000000)));
      _c.drawRRect(box, _fill(body));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromPoints(a, Offset(b.dx, a.dy + tile * 0.2)), Radius.circular(tile * 0.14)), _fill(top));
    }
  }

  /// Planks of a bridge of this length, over this many tiles. [falls] is from 0 to 1, when they come down.
  void _planks(double x0, double y, double tiles, int length, {double falls = 0}) {
    final unit = length <= 30 ? 1 : length <= 300 ? 10 : 100;
    final each = tiles * unit / length, many = (length / unit).ceil();
    for (var i = 0; i < many; i++) {
      final wide = math.min(each, tiles - i * each);
      // The last one goes first.
      final q = (falls * 1.9 - (many - 1 - i) / many * 0.9).clamp(0.0, 1.0);
      _in(x0 + i * each + wide / 2, y - q * q * 7, () {
        _c.rotate(q * (i.isEven ? 2.2 : -1.8));
        final plank = RRect.fromRectAndRadius(Rect.fromLTWH(-wide / 2 + 0.02, 0, math.max(0.01, wide - 0.04), 0.34), Radius.circular(math.min(0.1, wide / 3)));
        final main = (i ~/ 5).isEven ? const Color(0xFFFFB347) : const Color(0xFFFF8A5C);
        _c.drawRRect(plank.shift(const Offset(0, 0.07)), _fill(const Color(0xFF8A4B22)));
        _c.drawRRect(plank, _fill(main));
        _c.drawLine(Offset(-wide / 2 + 0.08, 0.06), Offset(wide / 2 - 0.08, 0.06), _line(Colors.white.withValues(alpha: 0.6), 0.04));
      });
    }
  }

  void _badge(String text, double x, double y, Color color, {double size = 0.62}) {
    final words = _words.of(text, _v.tile * size, color == _asked ? const Color(0xFF2A1E5C) : Colors.white), at = _v.at(x, y);
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: math.max(words.width, _v.tile * size) + _v.tile * 0.3, height: words.height + _v.tile * 0.08), Radius.circular(_v.tile * 0.2));
    _c.drawRRect(box.inflate(_v.tile * 0.05), _fill(Colors.white));
    _c.drawRRect(box, _fill(color));
    words.paint(_c, at - Offset(words.width / 2, words.height / 2));
  }

  static const _asked = Color(0xFFFFC53D), _found = Color(0xFF1FA05A), _off = Color(0xFFD65A31);

  /// The pit that is as wide as the answer, the bridge that is sent over it, and the line on the road where it is built.
  void _bridge() {
    final stop = world.level.stops.first, b = world.work?.kind == WorkKind.bridge ? world.work : null;
    final near = stop.wall + 1, far = near + 9;
    if (b == null && world.built == null || far < _v.left - 2 || stop.start > _v.right + 2) {
      return;
    }
    // How wide the pit is, as it is written in a drawing: two ends, and the number or what is asked between them.
    final done = world.built != null;
    final low = _v.at(near, stop.y - 1.5), end = _v.at(far, stop.y - 1.5), mark = _line(Colors.white.withValues(alpha: 0.9), _v.tile * 0.07);
    _c.drawLine(low, end, mark);
    for (final p in [low, end]) {
      _c.drawLine(p - Offset(0, _v.tile * 0.25), p + Offset(0, _v.tile * 0.25), mark);
    }
    _badge(done ? '${world.built}' : '?', near + 4.5, stop.y - 1.5, done ? _found : _asked);
    if (b == null) {
      return;
    }
    if (b.sent) {
      final out = Curves.easeInOut.transform((b.run / Work.out).clamp(0, 1).toDouble());
      // It is as long next to the pit as its number is next to the answer. Far too long goes only as far as is seen,
      // and one that is off by a little is still seen to be off.
      final true9 = 9 * b.length / b.goal;
      final whole = b.fits ? 9.0 : b.length < b.goal ? math.min(8.3, true9) : true9.clamp(9.8, 11.6);
      final falls = b.fits ? 0.0 : ((b.run - Work.hold) / (Work.end - Work.hold)).clamp(0.0, 1.0);
      if (out > 0.02) {
        _c.save();
        _c.clipRect(Rect.fromLTRB(_v.at(near, 0).dx, 0, math.max(_v.at(near, 0).dx, _v.at(near + whole * out, 0).dx) + (falls > 0 ? 400 : 0), _v.size.height));
        _planks(near, stop.y, whole, b.length, falls: falls);
        _c.restore();
      }
      if (falls == 0) {
        _badge('${b.length}', near + math.min(whole * out, 9.4), stop.y + 0.75, b.run < Work.out ? const Color(0xFF6A55B8) : b.fits ? _found : _off);
      }
      return;
    }
    _ruler(stop, b);
  }

  /// The line of numbers in the road, with what was laid on it.
  void _ruler(Stop stop, Work b) {
    final from = stop.middle - Stop.field / 2, tiles = Stop.field / b.most;
    final y = stop.y - 0.14;
    _c.drawRRect(RRect.fromRectAndRadius(Rect.fromPoints(_v.at(from - 0.1, y + 0.06), _v.at(from + Stop.field + 0.1, y - 0.46)), Radius.circular(_v.tile * 0.14)), _fill(const Color(0xE61C1147)));
    if (b.length > 0) {
      _planks(from, y, b.length * tiles, b.length);
    }
    for (var i = 0; i <= 10; i++) {
      final x = from + Stop.field * i / 10, big = i % 5 == 0;
      _c.drawLine(_v.at(x, y - 0.46), _v.at(x, y - (big ? 0.66 : 0.56)), _line(Colors.white, _v.tile * 0.05));
      if (big) {
        final words = _words.of('${b.most * i ~/ 10}', math.max(11, _v.tile * 0.3), Colors.white, outline: true);
        words.paint(_c, _v.at(x, y - 0.68) - Offset(words.width / 2, 0));
      }
    }
    if (b.length > 0) {
      _badge('${b.length}', from + b.length * tiles, y - 0.95, const Color(0xFF6A55B8), size: 0.55);
    }
  }

  /// The light that the shield of the big one is fed from, and the line to it. It goes out when it is hit.
  void _feed(Offset at, Work b) {
    final boss = _v.at(world.boss.x, world.boss.y), left = b.fits ? 1 - ((b.run - Work.out) / 0.5).clamp(0.0, 1.0) : 1.0;
    if (left > 0) {
      final way = boss - at, side = Offset(-way.dy, way.dx) / math.max(1, way.distance) * _v.tile * 0.16;
      final path = Path()..moveTo(at.dx, at.dy);
      for (var i = 1; i <= 24; i++) {
        final p = at + way * (i / 24) + side * math.sin(i * 1.1 - b.run * 9);
        path.lineTo(p.dx, p.dy);
      }
      _c.drawPath(path, _line(const Color(0xFF59D8FF).withValues(alpha: 0.35 * left), _v.tile * 0.28));
      _c.drawPath(path, _line(const Color(0xFFD6F7FF).withValues(alpha: left), _v.tile * 0.07));
    }
  }

  /// A star that is thrown as far as the answer. Until it is thrown only the line of numbers is seen, so that the place
  /// of the mark does not tell the number.
  void _sling() {
    final stop = world.asking, b = world.work;
    if (stop == null || b == null || b.kind != WorkKind.sling) {
      return;
    }
    if (!b.sent) {
      _ruler(stop, b);
      return;
    }
    final from = stop.middle + Work.slingFrom, to = stop.middle + Work.slingTo, lands = stop.middle + b.lands;
    final done = b.run >= Work.out, hit = done && b.fits;
    // How far it is, as it is written in a drawing.
    final low = stop.y - 0.55, mark = _line(Colors.white.withValues(alpha: 0.9), _v.tile * 0.07);
    _c.drawLine(_v.at(from, low), _v.at(to, low), mark);
    for (final x in [from, to]) {
      _c.drawLine(_v.at(x, low - 0.25), _v.at(x, low + 0.25), mark);
    }
    _badge(hit ? '${b.goal}' : '?', (from + to) / 2, low, hit ? _found : _asked);
    _feed(_v.at(to, stop.y + 0.55), b);
    _in(to, stop.y, () {
      _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-0.5, -0.22, 1, 0.22), const Radius.circular(0.08)), _fill(const Color(0xFF2A1E5C)));
      _c.drawCircle(const Offset(0, -0.6), 0.5, _fill(Colors.white));
      _c.drawCircle(const Offset(0, -0.6), 0.42, _fill(hit ? _found : const Color(0xFF25B4E8)));
      star(_c, const Offset(0, -0.6), 0.26, _fill(Colors.white), 0);
    });
    // The arm that throws.
    final swing = Curves.easeOutBack.transform((b.run / 0.3).clamp(0.0, 1.0));
    _in(from, stop.y, () {
      _c.drawPath(Path()..addPolygon(const [Offset(-0.5, 0), Offset(0, -0.9), Offset(0.5, 0)], false), _line(const Color(0xFF8A4B22), 0.2));
      _c.translate(0, -0.85);
      _c.rotate(-1.2 + swing * 1.5);
      _c.drawLine(const Offset(0, 0.45), const Offset(0, -1), _line(const Color(0xFFFFB347), 0.18));
      _c.drawArc(Rect.fromCircle(center: const Offset(0, -1.15), radius: 0.28), 0, math.pi, false, _line(const Color(0xFF8A4B22), 0.14));
      _c.drawCircle(Offset.zero, 0.14, _fill(const Color(0xFF2A1E5C)));
    });
    final fly = ((b.run - 0.2) / (Work.out - 0.2)).clamp(0.0, 1.0);
    (double, double) way(double p) => (from + (lands - from) * p, stop.y + 1.7 * (1 - p) + 0.4 * p + math.sin(p * math.pi) * 2.6);
    final fade = b.fits ? 1.0 : 1 - ((b.run - Work.hold) / (Work.end - Work.hold)).clamp(0.0, 1.0);
    for (var i = 0; i <= 26 * fly; i++) {
      final (x, y) = way(i / 26);
      _c.drawCircle(_v.at(x, y), _v.tile * 0.07, _fill(const Color(0xFFFFE27A).withValues(alpha: 0.9 * fade)));
    }
    if (!hit) {
      final (x, y) = way(fly);
      _in(x, y, () {
        _c.rotate(fly * 9);
        star(_c, Offset.zero, 0.52, _fill(Colors.white.withValues(alpha: fade)), 0);
        star(_c, Offset.zero, 0.42, _fill(_asked.withValues(alpha: fade)), 0);
      });
    }
    if (done && !b.fits) {
      _badge('${b.length}', lands, stop.y + 1.35, _off);
    }
  }

  /// The tank of power. A fraction cuts it into equal parts, and any other has a line of numbers on its side.
  void _tank() {
    final stop = world.asking, b = world.work;
    if (stop == null || b == null || b.kind != WorkKind.tank) {
      return;
    }
    const wide = 3.4, high = Work.high, low = 0.2;
    final done = b.sent && b.run >= Work.out, x = stop.middle, y = stop.y + low;
    double at(double level) => -level * high;
    _in(x, y, () {
      final glass = RRect.fromRectAndRadius(const Rect.fromLTWH(-wide / 2, -high, wide, high), const Radius.circular(0.22));
      for (final (top, h) in const [(-high - 0.3, 0.34), (-0.04, 0.24)]) {
        _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-wide / 2 - 0.18, top, wide + 0.36, h), const Radius.circular(0.12)), _fill(const Color(0xFF6A55B8)));
      }
      _c.drawRRect(glass, _fill(const Color(0xCC1C1147)));
      _c.save();
      _c.clipRRect(glass);
      if (b.level > 0) {
        final full = Rect.fromLTRB(-wide / 2, at(b.level), wide / 2, 0);
        _c.drawRect(full, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: done && b.fits ? const [Color(0xFF8CFFC0), _found] : const [Color(0xFFFFE27A), Color(0xFFFF9F2E)]).createShader(full));
        _c.drawLine(full.topLeft, full.topRight, _line(Colors.white, 0.07));
      }
      if (b is Parts) {
        for (var i = 1; i < b.parts && b.parts <= 40; i++) {
          _c.drawLine(Offset(-wide / 2, at(i / b.parts)), Offset(wide / 2, at(i / b.parts)), _line(Colors.white.withValues(alpha: 0.9), b.parts > 25 ? 0.02 : b.parts > 12 ? 0.035 : 0.06));
        }
      }
      // What is missing, or what is too much.
      if (done && !b.fits) {
        final between = Rect.fromLTRB(-wide / 2, at(math.max(b.level, b.line)), wide / 2, at(math.min(b.level, b.line)));
        _c.drawRect(between, _fill(_off.withValues(alpha: 0.6)));
      }
      _c.restore();
      _c.drawRRect(glass, _line(Colors.white, 0.08));
      if (b is! Parts) {
        for (var i = 0; i <= 10; i++) {
          _c.drawLine(Offset(-wide / 2, at(i / 10)), Offset(-wide / 2 + (i % 5 == 0 ? 0.42 : 0.22), at(i / 10)), _line(Colors.white, 0.05));
        }
      }
      if (b.sent) {
        // The line of what the gate needs comes across.
        final come = ((b.run - 0.2) / 0.8).clamp(0.0, 1.0), to = -wide / 2 - 0.5 + (wide + 1) * come;
        for (var px = -wide / 2 - 0.5; px < to; px += 0.36) {
          _c.drawLine(Offset(px, at(b.line)), Offset(math.min(to, px + 0.2), at(b.line)), _line(const Color(0xFF8FF6FF), 0.12));
        }
        if (done && b.fits) {
          // And the power goes to the gate, or to the shield of the big one.
          final end = stop.kind == StopKind.boss ? Offset(world.boss.x - x, y - world.boss.y + 1.2) : Offset(stop.wall - x + 0.35, -5.4);
          final far = ((b.run - Work.out) / 0.5).clamp(0.0, 1.0), from = const Offset(0, -high - 0.3);
          final bolt = Path()..moveTo(from.dx, from.dy);
          for (var i = 1; i <= 8; i++) {
            final p = Offset.lerp(from, end, far * i / 8)!;
            bolt.lineTo(p.dx, p.dy + (i == 8 ? 0 : i.isEven ? 0.18 : -0.18));
          }
          _c.drawPath(bolt, _line(const Color(0xFF8FF6FF).withValues(alpha: 0.5), 0.4));
          _c.drawPath(bolt, _line(Colors.white, 0.12));
        }
      }
    });
    void side(String text, double level) {
      final words = _words.of(text, math.max(11, _v.tile * 0.32), Colors.white, outline: true);
      words.paint(_c, _v.at(x - wide / 2 - 0.3, y + level * high) - Offset(words.width, words.height / 2));
    }

    if (b is Parts) {
      side('1', 1);
      side('0', 0);
    } else {
      for (final part in [0, if (b.most.isEven) 1, 2]) {
        side(b.say(b.most * part ~/ 2), part / 2);
      }
    }
    if (!b.empty || b is Parts && b.parts > 1) {
      final note = done && b.fits && b.note != null ? ' = ${b.note}' : '';
      _badge('${b.label}$note', x + wide / 2 + (note.isEmpty ? 0.75 : 1.5), y + b.level * high, !done ? const Color(0xFF6A55B8) : b.fits ? _found : _off);
    }
  }

  /// The cannon of light, on half a circle of degrees like the one in a pencil case: 0 is on the right, and it opens
  /// upwards from there.
  void _cannon() {
    final stop = world.asking, b = world.work;
    if (stop == null || b == null || b.kind != WorkKind.cannon) {
      return;
    }
    final sent = b.sent, out = ((b.run - 0.25) / (Work.out - 0.25)).clamp(0.0, 1.0);
    final at = b.length, way = -at * math.pi / 180, goal = -b.lock * math.pi / 180;
    const r = 3.2;
    if (sent && stop.kind == StopKind.boss) {
      _feed(_v.at(stop.middle + math.cos(goal) * Work.reach, stop.y + Work.pivot - math.sin(goal) * Work.reach), b);
    }
    Offset on(double angle, double far) => Offset.fromDirection(angle, far);
    _in(stop.middle, stop.y + Work.pivot, () {
      _c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r), math.pi, math.pi, true, _fill(const Color(0xB31C1147)));
      if (at > 0) {
        _c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r - 0.12), 0, way, true, _fill(_asked.withValues(alpha: 0.45)));
      }
      _c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r), math.pi, math.pi, true, _line(Colors.white, 0.07));
      for (var d = 0; d <= 180; d += 10) {
        final a = -d * math.pi / 180;
        _c.drawLine(on(a, r), on(a, r - (d % 90 == 0 ? 0.34 : 0.18)), _line(Colors.white, 0.05));
      }
      _c.drawLine(on(-math.pi / 4, r), on(-math.pi / 4, r - 0.34), _line(Colors.white, 0.05));
      _c.drawLine(on(-math.pi * 3 / 4, r), on(-math.pi * 3 / 4, r - 0.34), _line(Colors.white, 0.05));
      if (sent && out > 0) {
        final far = (b.fits ? Work.reach : 7.5) * out;
        final fade = b.fits ? 1.0 : 1 - ((b.run - Work.hold) / (Work.end - Work.hold)).clamp(0.0, 1.0);
        _c.drawLine(on(way, 2), on(way, math.max(2, far)), _line(const Color(0xFF8FF6FF).withValues(alpha: 0.4 * fade), 0.5));
        _c.drawLine(on(way, 2), on(way, math.max(2, far)), _line(Colors.white.withValues(alpha: fade), 0.17));
      }
      // How far it is from where it had to go.
      if (sent && !b.fits && b.run >= Work.out) {
        for (var i = 0; i <= 6; i++) {
          _c.drawCircle(on(way + (goal - way) * i / 6, Work.reach), 0.05, _fill(_off));
        }
      }
      _c.save();
      _c.rotate(way);
      final back = sent && b.run < 0.4 ? -0.3 * math.sin(b.run / 0.4 * math.pi) : 0.0;
      final barrel = RRect.fromRectAndCorners(Rect.fromLTWH(-0.45 + back, -0.36, 2.35, 0.72), topLeft: const Radius.circular(0.36), bottomLeft: const Radius.circular(0.36), topRight: const Radius.circular(0.1), bottomRight: const Radius.circular(0.1));
      _c.drawRRect(barrel, _fill(const Color(0xFF6A55B8)));
      _c.drawRRect(barrel, _line(const Color(0xFF2A1E5C), 0.07));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(1.68 + back, -0.46, 0.34, 0.92), const Radius.circular(0.1)), _fill(_asked));
      // A line along its middle, since that is what shows the degrees.
      _c.drawLine(Offset(0.2 + back, 0), Offset(1.6 + back, 0), _line(Colors.white.withValues(alpha: 0.8), 0.06));
      _c.restore();
      _c.drawCircle(Offset.zero, 0.34, _fill(const Color(0xFF2A1E5C)));
      star(_c, Offset.zero, 0.22, _fill(_asked), 0);
      if (sent) {
        final done = b.fits && b.run >= Work.out, p = on(goal, Work.reach);
        _c.drawCircle(p, 0.5, _fill(Colors.white));
        _c.drawCircle(p, 0.42, _fill(done ? _found : _asked));
        star(_c, p, 0.28, _fill(Colors.white), 0);
      }
    });
    for (final d in const [0, 45, 90, 135, 180]) {
      final a = d * math.pi / 180, words = _words.of('$d', math.max(11, _v.tile * 0.3), Colors.white, outline: true);
      words.paint(_c, _v.at(stop.middle + math.cos(a) * (r - 0.68), stop.y + Work.pivot + math.sin(a) * (r - 0.68) + (d % 180 == 0 ? 0.25 : 0)) - Offset(words.width / 2, words.height / 2));
    }
    if (b.length > 0) {
      _badge('${b.length}°', stop.middle, stop.y - 0.62, !sent || b.run < Work.out ? const Color(0xFF6A55B8) : b.fits ? _found : _off);
    }
  }

  void _things() {
    final level = world.level;
    bool seen(double x) => x > _v.left - 1.5 && x < _v.right + 1.5;
    for (final s in level.signs) {
      if (seen(s.x) && s.kind < signs.length) {
        _in(s.x, s.y, () {
          _c.drawRect(const Rect.fromLTWH(-0.07, -1.5, 0.14, 1.5), _fill(const Color(0xFF8A5A3B)));
          final board = RRect.fromRectAndRadius(const Rect.fromLTWH(-1.5, -2.9, 3, 1.5), const Radius.circular(0.18));
          _c.drawRRect(board, _fill(const Color(0xFFB77B4D)));
          _c.drawRRect(board.deflate(0.09), _fill(const Color(0xFFFFE9C2)));
        });
        final words = _words.of(signs[s.kind], _v.tile * 0.34, const Color(0xFF4A2C17), wide: _v.tile * 2.7);
        words.paint(_c, _v.at(s.x, s.y + 2.15) - Offset(words.width / 2, words.height / 2));
      }
    }
    for (final s in level.springs) {
      if (seen(s.x)) {
        _in(s.x, s.y, () {
          final up = 0.34 + s.push * 0.5;
          for (var i = 0; i < 3; i++) {
            _c.drawLine(Offset(-0.25, -up * i / 3), Offset(0.25, -up * (i + 1) / 3), _line(const Color(0xFF8792A8), 0.09));
          }
          _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-0.45, -up - 0.16, 0.9, 0.2), const Radius.circular(0.1)), _fill(const Color(0xFFFF4D6D)));
        });
      }
    }
    for (final b in level.boxes) {
      if (seen(b.x)) {
        _in(b.x, b.y + b.bump * 0.3, () {
          final box = RRect.fromRectAndRadius(const Rect.fromLTWH(-0.48, -0.98, 0.96, 0.96), const Radius.circular(0.16));
          final main = b.full ? const Color(0xFFFFB627) : const Color(0xFFB9A58C);
          _c.drawRRect(box.shift(const Offset(0, 0.07)), _fill(Color.lerp(main, Colors.black, 0.4)!));
          _c.drawRRect(box, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(main, Colors.white, 0.45)!, main]).createShader(box.outerRect));
          _c.drawRRect(box.deflate(0.04), _line(Colors.white.withValues(alpha: 0.7), 0.05));
          if (b.full) {
            star(_c, const Offset(0, -0.5), 0.27, _fill(Colors.white), math.sin(_t * 2 + b.x) * 0.2);
          }
        });
      }
    }
    for (final (i, g) in level.gems.indexed) {
      if (!g.taken && seen(g.x)) {
        _in(g.x, g.y + math.sin(_t * 3 + i) * 0.07, () {
          if (g.star) {
            for (var k = 3; k > 0; k--) {
              _c.drawCircle(Offset.zero, 0.3 + k * 0.22, _fill(const Color(0xFFFFE27A).withValues(alpha: 0.16)));
            }
            star(_c, Offset.zero, 0.62, _fill(const Color(0xFFFFC53D)), _t);
            star(_c, Offset.zero, 0.36, _fill(const Color(0xFFFFF3B8)), _t);
            return;
          }
          final wide = 0.24 * (0.25 + 0.75 * math.cos(_t * 2.6 + i * 0.5).abs());
          final shape = Path()..addPolygon([const Offset(0, -0.32), Offset(wide, -0.05), const Offset(0, 0.32), Offset(-wide, -0.05)], true);
          _c.drawPath(shape, _fill(const Color(0xFF28D7E8)));
          _c.drawPath(Path()..addPolygon([const Offset(0, -0.32), Offset(wide, -0.05), Offset(-wide, -0.05)], true), _fill(const Color(0xFFB8FBFF)));
          _c.drawPath(shape, _line(Colors.white.withValues(alpha: 0.9), 0.035));
        });
      }
    }
  }

  void _stops() {
    for (final s in world.level.stops) {
      if (s.kind == StopKind.boss || s.wall < _v.left - 3 || s.wall > _v.right + 4) {
        continue;
      }
      _in(s.wall + 0.35, s.y, () {
        // Two posts, and a wall of light between them that opens from its middle.
        for (final x in const [-0.45, 0.45]) {
          final post = RRect.fromRectAndRadius(Rect.fromLTWH(x - 0.2, -5.4, 0.4, 5.4), const Radius.circular(0.16));
          _c.drawRRect(post, _fill(const Color(0xFF3A2C6E)));
          _c.drawRRect(post.deflate(0.07), _fill(const Color(0xFF6A55B8)));
        }
        _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-0.85, -5.9, 1.7, 0.6), const Radius.circular(0.2)), _fill(const Color(0xFF3A2C6E)));
        star(_c, const Offset(0, -5.6), 0.26, _fill(s.open ? const Color(0xFF7CFFB2) : const Color(0xFFFF6B8B)), _t);
        if (s.opened < 1) {
          final open = s.opened * 2.6;
          final glow = 0.55 + 0.2 * math.sin(_t * 6);
          for (final half in [Rect.fromLTWH(-0.24, -5.3, 0.48, math.max(0, 2.65 - open)), Rect.fromLTWH(-0.24, -2.65 + open, 0.48, math.max(0, 2.65 - open))]) {
            _c.drawRect(half, Paint()..shader = LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [const Color(0x00FF5FA8), const Color(0xFFFF5FA8).withValues(alpha: glow + 0.2), const Color(0x00FF5FA8)]).createShader(half.inflate(0.2)));
            _c.drawRect(half.deflate(0.17), _fill(Colors.white.withValues(alpha: glow)));
          }
        }
        if (s.kind == StopKind.cage && !s.open) {
          // Somebody small is waiting inside.
          _c.save();
          _c.translate(1.9, -1.2);
          _spark(0);
          _c.restore();
          final cage = const Rect.fromLTWH(1.1, -2.1, 1.6, 2.1);
          for (var i = 0; i <= 4; i++) {
            _c.drawLine(Offset(cage.left + i * 0.4, cage.top), Offset(cage.left + i * 0.4, cage.bottom), _line(const Color(0xFF4B4F66), 0.07));
          }
          _c.drawLine(cage.topLeft, cage.topRight, _line(const Color(0xFF4B4F66), 0.16));
          _c.drawLine(cage.bottomLeft, cage.bottomRight, _line(const Color(0xFF4B4F66), 0.16));
        }
      });
    }
  }

  // ---- Those who live here ----

  void _eyes(double wide, double y, double r, double look, {bool cross = true, Color white = Colors.white}) {
    for (final side in const [-1.0, 1.0]) {
      _c.drawCircle(Offset(side * wide, y), r, _fill(white));
      _c.drawCircle(Offset(side * wide + look * r * 0.35, y + r * 0.1), r * 0.5, _fill(const Color(0xFF1E1233)));
      if (cross) {
        _c.drawLine(Offset(side * (wide + r * 1.05), y - r * 1.35), Offset(side * (wide - r * 0.9), y - r * 0.6), _line(const Color(0xFF1E1233), r * 0.42));
      }
    }
  }

  void _foes() {
    for (final f in world.level.foes) {
      if (f.gone || f.x < _v.left - 1.5 || f.x > _v.right + 1.5) {
        continue;
      }
      _in(f.x, f.y, () {
        final beat = math.sin(f.t * 9) * 0.06;
        final flash = f.hurt > 0.4;
        _c.drawOval(Rect.fromCenter(center: const Offset(0, 0.03), width: 0.9, height: 0.16), _fill(f.kind == FoeKind.bat ? const Color(0x00000000) : const Color(0x44000000)));
        switch (f.kind) {
          case FoeKind.blob || FoeKind.thorn:
            final thorn = f.kind == FoeKind.thorn;
            final main = flash ? Colors.white : thorn ? const Color(0xFFE8394F) : const Color(0xFF9A4DFF);
            if (thorn) {
              for (var k = 0; k < 7; k++) {
                final way = -math.pi + k * math.pi / 6;
                _c.drawPath(
                  Path()..addPolygon([Offset.fromDirection(way - 0.22, 0.42) - const Offset(0, 0.36), Offset.fromDirection(way, 0.74) - const Offset(0, 0.36), Offset.fromDirection(way + 0.22, 0.42) - const Offset(0, 0.36)], true),
                  _fill(const Color(0xFFFFE3C2)),
                );
              }
            }
            final body = Rect.fromLTRB(-0.46 - beat, -0.82 + beat, 0.46 + beat, 0);
            _c.drawRRect(
              RRect.fromRectAndCorners(body, topLeft: const Radius.circular(0.45), topRight: const Radius.circular(0.45), bottomLeft: const Radius.circular(0.16), bottomRight: const Radius.circular(0.16)),
              Paint()..shader = RadialGradient(center: const Alignment(-0.4, -0.6), colors: [Color.lerp(main, Colors.white, 0.5)!, main, Color.lerp(main, Colors.black, 0.25)!], stops: const [0, 0.55, 1]).createShader(body),
            );
            _eyes(0.17, -0.46, 0.13, f.dir);
            _c.drawPath(
              Path()
                ..moveTo(-0.2, -0.2)
                ..quadraticBezierTo(0, -0.32, 0.2, -0.2),
              _line(const Color(0xFF1E1233), 0.06),
            );
          case FoeKind.bat:
            final flap = math.sin(f.t * 16) * 0.35;
            for (final side in const [-1.0, 1.0]) {
              _c.drawPath(
                Path()
                  ..moveTo(side * 0.2, -0.45)
                  ..quadraticBezierTo(side * 0.6, -0.95 - flap, side * 0.95, -0.5 - flap)
                  ..quadraticBezierTo(side * 0.72, -0.42 - flap * 0.4, side * 0.6, -0.2)
                  ..quadraticBezierTo(side * 0.4, -0.35, side * 0.2, -0.2)
                  ..close(),
                _fill(const Color(0xFF2B5FD9)),
              );
            }
            _c.drawCircle(const Offset(0, -0.4), 0.36, _fill(flash ? Colors.white : const Color(0xFF4E8BFF)));
            _eyes(0.14, -0.44, 0.11, f.dir);
          case FoeKind.spitter:
            final main = flash ? Colors.white : const Color(0xFF18A37A);
            _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-0.42, -0.5, 0.84, 0.5), const Radius.circular(0.12)), _fill(const Color(0xFFB5543A)));
            _c.drawRect(const Rect.fromLTWH(-0.5, -0.58, 1, 0.18), _fill(const Color(0xFFD86E4D)));
            final puff = f.t < 0.3 ? 0.12 : 0.0;
            _c.drawCircle(const Offset(0, -0.95), 0.42 + puff, _fill(main));
            _c.drawOval(Rect.fromCenter(center: Offset(f.dir * 0.42, -0.9), width: 0.34, height: 0.42 + puff), _fill(Color.lerp(main, Colors.black, 0.35)!));
            _eyes(0.13, -1.12, 0.11, f.dir);
        }
      });
    }
  }

  /// The little light that was let out, or still waits.
  void _spark(double t) {
    _c.drawCircle(Offset.zero, 0.55, _fill(const Color(0x33FFF3A0)));
    for (final side in const [-1.0, 1.0]) {
      _c.drawOval(Rect.fromCenter(center: Offset(side * 0.34, -0.1 - math.sin(t * 20) * 0.08), width: 0.34, height: 0.2), _fill(const Color(0xCCFFFFFF)));
    }
    star(_c, Offset.zero, 0.36, _fill(const Color(0xFFFFD34E)));
    _c.drawCircle(const Offset(-0.09, -0.03), 0.05, _fill(const Color(0xFF4A2C17)));
    _c.drawCircle(const Offset(0.09, -0.03), 0.05, _fill(const Color(0xFF4A2C17)));
    _c.drawArc(Rect.fromCircle(center: const Offset(0, 0.03), radius: 0.08), 0.3, math.pi - 0.6, false, _line(const Color(0xFF4A2C17), 0.035));
  }

  void _friend() {
    if (world.friend) {
      _in(world.friendX, world.friendY, () => _spark(_t));
    }
  }

  void _hero() {
    final h = world.hero;
    // A hero that was hit blinks until something can touch it again.
    if (!calm && h.safe > 0 && (h.safe * 9).floor().isOdd) {
      return;
    }
    if (h.mega > 0) {
      for (var i = 1; i < 5; i++) {
        final p = _v.at(h.x - h.vx * i * 0.02, h.y + 0.55);
        _c.drawCircle(p, _v.tile * (0.62 - i * 0.08), _fill(HSLColor.fromAHSL(0.2, (_t * 200 + i * 40) % 360, 1, 0.65).toColor()));
      }
    }
    _in(h.x, h.y, () {
      _c.drawOval(Rect.fromCenter(center: const Offset(0, 0.03), width: 0.8, height: 0.14), _fill(h.grounded ? const Color(0x44000000) : const Color(0x00000000)));
      if (h.safe > 1.7 || world.empty) {
        _c.drawCircle(const Offset(0, -0.55), 0.95, _fill(const Color(0x4499E8FF)));
        _c.drawCircle(const Offset(0, -0.55), 0.95, _line(Colors.white, 0.05));
      }
      _c.scale(h.face, 1);
      paintQuestHero(_c, friend, _t, run: h.run, moving: h.vx.abs() > 0.8 && h.grounded, air: !h.grounded, vy: h.vy, squash: h.squash, spin: h.spin, shooting: h.shooting > 0, mega: h.mega > 0);
    });
  }

  void _rival() {
    final x = world.rival;
    if (world.second && world.asking != null || x < 0.5 || x < _v.left - 2 || x > _v.right + 2) {
      return;
    }
    // It jumps over what it has to, a little behind the road.
    final level = world.level;
    final ahead = level.top(x + 1), here = level.top(x), behind = level.top(x - 1);
    final ground = math.max(here, math.max(behind, ahead)), pit = here < 0 || ahead < 0 || behind < 0;
    final y = (ground < 0 ? 4.0 : ground) + (pit ? 1.0 + 0.3 * math.sin(_t * 9) : 0.0);
    _in(x, y, () {
      _c.scale(0.92);
      paintRival(_c, _t, pit);
    });
  }

  void _chaser() {
    final x = world.chaser;
    if (x == null) {
      return;
    }
    _in(x, world.level.top(x).clamp(2, 9), () {
      // A wave of dark with the big one in it.
      for (var i = 0; i < 9; i++) {
        final up = -i * 0.95 + 1;
        _c.drawCircle(Offset(-1.2 + math.sin(_t * 5 + i * 1.3) * 0.5, up), 1.5, _fill(Color.lerp(const Color(0xFF3B1263), const Color(0xFF7A2BBF), i / 9)!.withValues(alpha: 0.9)));
      }
      _c.drawRect(const Rect.fromLTWH(-40, -9, 39, 14), _fill(const Color(0xE63B1263)));
      _c.translate(-1, -2.4 + math.sin(_t * 8) * 0.15);
      paintBoss(_c, look.kind, _t, angry: true);
    });
  }

  void _boss() {
    final b = world.boss;
    if (b.state == BossState.away) {
      return;
    }
    _in(b.x, b.y, () {
      if (b.state == BossState.beaten) {
        _c.rotate(math.sin(b.t * 20) * 0.1);
        _c.scale(math.max(0.3, 1 - b.t * 0.22));
      }
      paintBoss(_c, look.kind, b.t, angry: b.state == BossState.angry || b.state == BossState.shielded, dizzy: b.state == BossState.dizzy || b.state == BossState.beaten, flash: b.hurt > 0.4);
      if (b.state == BossState.shielded) {
        // What was made hit it: the shield flies apart.
        final w = world.work, off = w != null && w.sent && w.fits ? ((w.run - Work.out - 0.3) / 0.7).clamp(0.0, 1.0) : 0.0;
        final corners = [for (var k = 0; k < 8; k++) Offset.fromDirection(k * math.pi / 4 + b.t * 0.6, 1.75)];
        _c.drawPath(Path()..addPolygon(corners, true), _fill(const Color(0xFF59D8FF).withValues(alpha: 0.24 * (1 - off))));
        for (var k = 0; k < 8; k++) {
          final one = corners[k], two = corners[(k + 1) % 8], out = (one + two) * (0.55 * off);
          _c.drawLine(one + out, two + out, _line(const Color(0xFF9CEBFF).withValues(alpha: 1 - off), 0.09));
        }
      }
      // What is left of it, and how many shields are behind.
      for (var i = 0; i < Boss.shields; i++) {
        final at = Offset((i - 1) * 0.6, -2.15);
        star(_c, at, 0.24, _fill(i < b.broken ? const Color(0x66FFFFFF) : const Color(0xFFFF4D6D)));
      }
      if (b.state == BossState.dizzy || b.state == BossState.angry) {
        final bar = RRect.fromRectAndRadius(const Rect.fromLTWH(-1, -1.8, 2, 0.2), const Radius.circular(0.1));
        _c.drawRRect(bar, _fill(const Color(0x88000000)));
        _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-1, -1.8, 2 * math.max(0, b.life) / Boss.lives, 0.2), const Radius.circular(0.1)), _fill(const Color(0xFFFF4D6D)));
      }
    });
  }

  void _shots() {
    for (final s in world.shots) {
      _in(s.x, s.y, () {
        if (s.mine) {
          final c = s.big ? HSLColor.fromAHSL(1, (s.t * 700) % 360, 1, 0.65).toColor() : const Color(0xFFFFE066);
          _c.drawLine(Offset.zero, Offset(-s.vx, s.vy) * 0.045, _line(c.withValues(alpha: 0.6), 0.16));
          star(_c, Offset.zero, s.big ? 0.34 : 0.26, _fill(c), s.t * 14);
          _c.drawCircle(Offset.zero, 0.1, _fill(Colors.white));
        } else {
          final r = s.heavy ? 0.36 : 0.24;
          _c.drawCircle(Offset.zero, r + 0.1, _fill(const Color(0x55FF3B6B)));
          _c.drawCircle(Offset.zero, r, _fill(const Color(0xFF3B1263)));
          _c.drawCircle(Offset(-r * 0.3, -r * 0.35), r * 0.3, _fill(const Color(0xFFFF8FB5)));
        }
      });
    }
  }

  // ---- Those who need help ----

  /// Everyone on the way has the friend of another place, without a mask and a cape.
  late final _looks = [
    for (final k in const [LookKind.sea, LookKind.candy, LookKind.meadow, LookKind.snow])
      if (k != friend.kind) Look.of(k),
  ];

  void _givers() {
    for (final e in world.level.errands) {
      final there = e.giver > _v.left - 4 && e.giver < _v.right + 4;
      if (there) {
        final hop = e.done && e.glad < 1 ? (math.sin(e.glad * math.pi * 8)).abs() * 0.5 : 0.0;
        _giver(e.index, e.giver, e.y + hop, world.hero.x < e.giver);
        if ((world.hero.x - e.giver).abs() < 10) {
          _bubble(
            e.done
                ? Strings.errandThanks
                : switch (e.kind) {
                    ErrandKind.thieves => Strings.errandThieves(e.index),
                    ErrandKind.chests => Strings.errandChests(e.index),
                    ErrandKind.pieces => task?.sentence ?? false ? Strings.errandSentence : Strings.errandScroll,
                  },
            e.giver,
            e.y + 1.7,
          );
        }
      }
    }
    // Whoever was helped comes to the last place, and jumps for joy.
    if (world.inArena) {
      final a = world.level.stops.last;
      for (final (i, e) in world.level.errands.where((e) => e.done).indexed) {
        _giver(e.index, a.wall - 0.7 + i * 0.95, a.y + math.sin(_t * 6 + i * 2).abs() * 0.35, true);
      }
    }
  }

  void _giver(int i, double x, double y, bool left) => _in(x, y, () {
        _c.drawOval(Rect.fromCenter(center: const Offset(0, 0.03), width: 0.8, height: 0.14), _fill(const Color(0x33000000)));
        _c.scale(left ? -1 : 1, 1);
        paintQuestHero(_c, _looks[i % _looks.length], _t + i * 1.3, plain: true);
      });

  void _bubble(String text, double x, double y) {
    final words = _words.of(text, math.max(12, _v.tile * 0.36), const Color(0xFF2A1E5C), wide: _v.tile * 3.7);
    final pad = _v.tile * 0.2, tip = _v.at(x, y);
    // It stays whole at the edge of the screen for as long as the one who speaks is seen.
    final wide = words.width + pad * 2;
    final left = tip.dx < pad * 2 ? tip.dx - pad * 2 : math.max(6.0, tip.dx - wide / 2);
    final box = Rect.fromLTWH(left, tip.dy - words.height - pad * 1.5 - _v.tile * 0.2, wide, words.height + pad * 1.5);
    final shape = Path()
      ..addRRect(RRect.fromRectAndRadius(box, Radius.circular(_v.tile * 0.25)))
      ..addPolygon([Offset(tip.dx - pad, box.bottom - 1), Offset(tip.dx + pad, box.bottom - 1), tip], true);
    _c.drawPath(shape.shift(Offset(0, _v.tile * 0.06)), _fill(const Color(0x33000000)));
    _c.drawPath(shape, _fill(Colors.white));
    words.paint(_c, Offset(box.left + pad, box.top + pad * 0.75));
  }

  /// Words as big as their room lets them be.
  void _fit(String text, Offset at, double room, double tall, Color color, {bool outline = false}) {
    var size = _v.tile * (text.length <= 5 ? 0.58 : text.length <= 9 ? 0.44 : 0.36);
    var words = _words.of(text, size, color, wide: room, outline: outline);
    while ((words.height > tall || words.maxIntrinsicWidth > room && !text.contains(' ')) && size > 9) {
      size -= 1.5;
      words = _words.of(text, size, color, wide: room, outline: outline);
    }
    words.paint(_c, at - Offset(words.width / 2, words.height / 2));
  }

  void _tokens() {
    final e = world.errand, texts = task?.texts;
    if (e == null || texts == null) {
      return;
    }
    final many = world.tokens.length;
    for (final k in world.tokens) {
      final text = texts.elementAtOrNull(k.index);
      if (k.gone || text == null) {
        continue;
      }
      final scale = Curves.easeOutBack.transform(k.born);
      final color = gateColors[k.index % gateColors.length];
      final dark = Color.lerp(color, Colors.black, 0.45)!;
      switch (e.kind) {
        case ErrandKind.thieves:
          final step = math.sin(k.t * 11) * 0.06;
          _in(k.x, k.y, scale: scale, () {
            _c.drawOval(Rect.fromCenter(center: const Offset(0, 0.03), width: 1, height: 0.16), _fill(const Color(0x44000000)));
            // The sign it carries over its head.
            _c.drawRect(const Rect.fromLTWH(-0.05, -1.5, 0.1, 0.9), _fill(const Color(0xFF6B4A33)));
            final sign = RRect.fromRectAndRadius(const Rect.fromLTWH(-1.45, -2.5, 2.9, 1.1), const Radius.circular(0.2));
            _c.drawRRect(sign.shift(const Offset(0, 0.08)), _fill(dark));
            _c.drawRRect(sign, _fill(Colors.white));
            _c.drawRRect(sign.deflate(0.04), _line(color, 0.09));
            final body = Rect.fromLTRB(-0.5 - step, -0.82 + step, 0.5 + step, 0);
            _c.drawRRect(
              RRect.fromRectAndCorners(body, topLeft: const Radius.circular(0.45), topRight: const Radius.circular(0.45), bottomLeft: const Radius.circular(0.16), bottomRight: const Radius.circular(0.16)),
              Paint()..shader = RadialGradient(center: const Alignment(-0.4, -0.6), colors: [Color.lerp(color, Colors.white, 0.5)!, color, dark], stops: const [0, 0.6, 1]).createShader(body),
            );
            // A thief has a band over its eyes, and a smile.
            _c.drawRect(const Rect.fromLTRB(-0.47, -0.64, 0.47, -0.36), _fill(const Color(0xFF221A38)));
            _eyes(0.17, -0.5, 0.11, k.dir, cross: false);
            _c.drawArc(const Rect.fromLTRB(-0.15, -0.36, 0.15, -0.14), 0.2, math.pi - 0.4, false, _line(const Color(0xFF221A38), 0.05));
          });
          if (k.born > 0.7) {
            _fit(text, _v.at(k.x, k.y + 1.95), _v.tile * 2.6, _v.tile * 0.95, const Color(0xFF2A1E5C));
          }
        case ErrandKind.chests:
          final y = k.y + k.bump * 0.3;
          _in(k.x, y, scale: scale, () {
            final box = RRect.fromRectAndRadius(const Rect.fromLTWH(-1.45, -Token.high, 2.9, Token.high), const Radius.circular(0.18));
            _c.drawRRect(box.shift(const Offset(0, 0.1)), _fill(const Color(0xFF4A2C17)));
            _c.drawRRect(box, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFC98447), Color(0xFF8D5429)]).createShader(box.outerRect));
            final lid = RRect.fromRectAndCorners(const Rect.fromLTWH(-1.52, -Token.high - 0.42, 3.04, 0.5), topLeft: const Radius.circular(0.36), topRight: const Radius.circular(0.36));
            _c.drawRRect(lid, _fill(const Color(0xFFDB9A58)));
            for (final x in const [-1.1, 1.1]) {
              _c.drawRect(Rect.fromCenter(center: Offset(x, -Token.high / 2 - 0.2), width: 0.16, height: Token.high + 0.42), _fill(color));
            }
            _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-0.16, -Token.high - 0.2, 0.32, 0.34), const Radius.circular(0.08)), _fill(const Color(0xFFFFD34E)));
          });
          if (k.born > 0.7) {
            _fit(text, _v.at(k.x, y + Token.high * 0.42), _v.tile * 1.95, _v.tile * 0.8, Colors.white, outline: true);
          }
        case ErrandKind.pieces:
          final y = k.y + math.sin(_t * 1.8 + k.index) * 0.06 + k.bump * 0.2;
          final wide = many > 4 ? math.min(3.1, Errand.field / many * 2 - 0.3) : 2.5;
          final lit = task?.lit == k.index;
          _in(k.x, y, scale: scale, () {
            final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: wide, height: Token.high), const Radius.circular(0.16));
            if (lit) {
              _c.drawRRect(box.inflate(0.2), _fill(const Color(0xFFFFE066).withValues(alpha: 0.5 + 0.3 * math.sin(_t * 6))));
            }
            _c.drawRRect(box.shift(const Offset(0, 0.09)), _fill(const Color(0xFFB48A4E)));
            _c.drawRRect(box, _fill(const Color(0xFFFFF0CC)));
            _c.drawRRect(box.deflate(0.04), _line(lit ? const Color(0xFFFF9F1C) : const Color(0xFFDDB877), 0.07));
          });
          if (k.born > 0.7) {
            _fit(text, _v.at(k.x, y), _v.tile * (wide - 0.25), _v.tile * 0.85, const Color(0xFF4A2C17));
          }
      }
    }
  }

  void _crystals() {
    final many = world.crystals.length;
    // A shot goes up through where the blocks hang, and the big one is over them.
    if (many == 0 || world.asking == null || (world.work?.sent ?? false) && (world.inArena || world.work!.kind == WorkKind.cannon)) {
      return;
    }
    final wide = math.min(Stop.field / many - 0.18, 3.2);
    final answers = switch (world.work) {
      final b? => [...b.signs, ''],
      _ => this.answers,
    };
    for (final c in world.crystals) {
      if (c.gone) {
        continue;
      }
      final flying = c.fly >= 0;
      final (x, y) = flying ? world.flyAt(c) : (c.x, c.y + Crystal.high / 2 + c.bump * 0.35 + math.sin(_t * 1.6 + c.index * 1.4) * 0.05);
      final color = gateColors[c.index % gateColors.length];
      final scale = flying ? 1 - 0.55 * math.min(1, c.fly) : Curves.easeOutBack.transform(c.born);
      _in(x, y, scale: scale, () {
        if (flying) {
          _c.rotate(c.fly * 7);
        }
        final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: wide, height: Crystal.high), const Radius.circular(0.28));
        _c.drawRRect(box.inflate(0.12), _fill(color.withValues(alpha: 0.28 + 0.1 * math.sin(_t * 4 + c.index))));
        _c.drawRRect(box.shift(const Offset(0, 0.1)), _fill(Color.lerp(color, Colors.black, 0.5)!));
        _c.drawRRect(box, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(color, Colors.white, 0.35)!, color, Color.lerp(color, Colors.black, 0.18)!]).createShader(box.outerRect));
        _c.drawRRect(box.deflate(0.05), _line(Colors.white.withValues(alpha: 0.85), 0.06));
      });
      if (world.work case final b? when c.index == b.blocks - 1) {
        // The one that sends what was made, with a picture of it: a bridge, or something to aim at.
        _in(x, y, scale: scale, () {
          if (b.kind == WorkKind.tank) {
            _c.drawPath(Path()..addPolygon(const [Offset(0.12, -0.5), Offset(-0.3, 0.08), Offset(-0.03, 0.08), Offset(-0.12, 0.5), Offset(0.3, -0.1), Offset(0.03, -0.1)], true), _fill(Colors.white));
            return;
          }
          if (b.kind == WorkKind.sling) {
            star(_c, Offset.zero, 0.5, _fill(Colors.white), 0);
            return;
          }
          if (b.kind == WorkKind.cannon) {
            _c.drawCircle(Offset.zero, 0.36, _line(Colors.white, 0.1));
            _c.drawCircle(Offset.zero, 0.12, _fill(Colors.white));
            for (var i = 0; i < 4; i++) {
              _c.drawLine(Offset.fromDirection(i * math.pi / 2, 0.28), Offset.fromDirection(i * math.pi / 2, 0.5), _line(Colors.white, 0.1));
            }
            return;
          }
          final line = _line(Colors.white, 0.1);
          _c.drawLine(const Offset(-0.62, 0.18), const Offset(0.62, 0.18), line);
          for (final side in const [-0.3, 0.3]) {
            _c.drawLine(Offset(side, 0.38), Offset(side, -0.36), line);
          }
          _c.drawPath(
              Path()
                ..moveTo(-0.62, 0.1)
                ..quadraticBezierTo(-0.4, -0.02, -0.3, -0.34)
                ..quadraticBezierTo(0, 0.28, 0.3, -0.34)
                ..quadraticBezierTo(0.4, -0.02, 0.62, 0.1),
              _line(Colors.white, 0.07));
        });
      }
      if (!flying && c.index < answers.length && c.born > 0.6) {
        final text = answers[c.index], room = (wide - 0.24) * _v.tile, tall = Crystal.high * _v.tile * 0.9;
        var size = _v.tile * (text.length <= 5 ? 0.62 : text.length <= 9 ? 0.46 : 0.36);
        var words = _words.of(text, size, Colors.white, wide: room, outline: true);
        while ((words.height > tall || words.maxIntrinsicWidth > room && !text.contains(' ')) && size > 9) {
          size -= 1.5;
          words = _words.of(text, size, Colors.white, wide: room, outline: true);
        }
        words.paint(_c, _v.at(x, y) - Offset(words.width / 2, words.height / 2));
        // Where the answer is made, the numbers of the keyboard write it.
        if (keys && world.work == null) {
          // Drawn as a key of the keyboard, so it is not taken for a part of the answer.
          const side = 0.56;
          final low = y - Crystal.high / 2 - 0.12;
          _in(x, low, () {
            final cap = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: side, height: side), const Radius.circular(0.13));
            _c.drawRRect(cap.shift(const Offset(0, 0.08)), _fill(const Color(0xFF8A8FB5)));
            _c.drawRRect(cap, _fill(Colors.white));
            _c.drawRRect(cap, _line(const Color(0xFF2A1E5C), 0.05));
          });
          final digit = _words.of('${c.index + 1}', _v.tile * 0.36, const Color(0xFF2A1E5C), wide: _v.tile);
          digit.paint(_c, _v.at(x, low) - Offset(digit.width / 2, digit.height / 2));
        }
      }
    }
  }

  void _sparks() {
    for (final s in world.sparks) {
      final left = 1 - s.t / s.life;
      _c.drawCircle(_v.at(s.x, s.y), s.size * _v.tile * left, _fill(HSLColor.fromAHSL(left.clamp(0, 1).toDouble(), s.hue * 360 % 360, 1, 0.68).toColor()));
    }
    for (final c in world.cries) {
      final words = _words.of(c.text, _v.tile * (c.text.startsWith('×') ? 0.8 : 0.48), const Color(0xFFFFF0A8), outline: true);
      words.paint(_c, _v.at(c.x, c.y + c.t * 1.2) - Offset(words.width / 2, words.height / 2));
    }
  }

  /// The light of the moment: cold and quiet while the world waits, hot while something is after the hero.
  void _mood(Size size) {
    final box = Offset.zero & size;
    final quiet = world.crystals.isNotEmpty ? 1 - world.pace : 0.0;
    if (quiet > 0.02) {
      _c.drawRect(box, Paint()..shader = RadialGradient(radius: 0.9, colors: [const Color(0x004FB7FF), const Color(0xFF12307A).withValues(alpha: 0.5 * quiet)]).createShader(box));
    }
    if (world.chaser != null && !calm) {
      _c.drawRect(box, Paint()..shader = RadialGradient(radius: 1, colors: [const Color(0x00FF2D55), const Color(0xFFFF2D55).withValues(alpha: 0.25 + 0.08 * math.sin(_t * 8))]).createShader(box));
    }
  }
}

/// The light that came back, as a sun: each light is one of its rays.
class SunPainter extends CustomPainter {
  const SunPainter(this.lights);

  final int lights;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / 2;
    final on = lights / World.fullLight;
    for (var i = 0; i < World.fullLight; i++) {
      final way = Offset.fromDirection(-math.pi / 2 + i * math.pi * 2 / World.fullLight);
      canvas.drawLine(
          c + way * r * 0.66,
          c + way * r * 0.95,
          Paint()
            ..color = i < lights ? const Color(0xFFFFD23C) : const Color(0x66FFFFFF)
            ..strokeWidth = r * 0.24
            ..strokeCap = StrokeCap.round);
    }
    canvas.drawCircle(c, r * 0.46, Paint()..color = Color.lerp(const Color(0xFF8A84A8), const Color(0xFFFFC21A), on)!);
  }

  @override
  bool shouldRepaint(SunPainter old) => old.lights != lights;
}

/// The learner's friend from the side, on the run. It looks to the right, stands on the middle of the canvas, and is
/// a little more than 1 tall.
void paintQuestHero(Canvas canvas, Look look, double t, {double run = 0, bool moving = false, bool air = false, double vy = 0, double squash = 0, double spin = 1, bool shooting = false, bool mega = false, bool plain = false}) {
  Paint fill(Color c) => Paint()..color = c;
  final fur = mega ? Color.lerp(look.fur, const Color(0xFFFFE066), 0.45)! : look.fur;
  final dark = Color.lerp(fur, const Color(0xFF3B2450), 0.3)!;
  canvas.save();
  canvas.scale(1 + squash * 0.7, 1 - squash);
  if (spin < 1) {
    canvas.translate(0, -0.55);
    canvas.rotate(Curves.easeOut.transform(spin) * math.pi * 2);
    canvas.translate(0, 0.55);
  }
  // The cape is behind it, and the faster, the flatter.
  final blow = moving ? 0.55 : air ? 0.4 : 0.08;
  final wave = [for (var i = 0; i < 3; i++) math.sin(t * 12 + i * 1.7) * 0.05];
  if (!plain) {
    canvas.drawPath(
    Path()
      ..moveTo(-0.06, -0.72)
      ..quadraticBezierTo(-0.5 - blow * 0.4, -0.74 + wave[0], -0.46 - blow, -0.3 + wave[1] - vy * 0.012)
      ..quadraticBezierTo(-0.3 - blow * 0.5, -0.16 + wave[2], -0.14, -0.2)
      ..close(),
    Paint()..shader = LinearGradient(colors: [Color.lerp(look.seed, Colors.black, 0.25)!, Color.lerp(look.seed, Colors.white, 0.15)!]).createShader(const Rect.fromLTWH(-1, -0.8, 1, 0.7)),
  );
  }
  // Feet.
  for (final (i, way) in const [0.0, math.pi].indexed) {
    final p = air ? Offset(i == 0 ? 0.2 : -0.16, -0.1 - (i == 0 ? 0.1 : 0)) : moving ? Offset(math.cos(run + way) * 0.26, -0.07 - math.max(0, math.sin(run + way)) * 0.2) : Offset(i == 0 ? 0.16 : -0.14, -0.06);
    canvas.drawOval(Rect.fromCenter(center: p, width: 0.3, height: 0.17), fill(dark));
  }
  final bob = moving ? math.sin(run * 2) * 0.03 : math.sin(t * 2.4) * 0.012;
  canvas.translate(0, bob);
  canvas.rotate(moving ? 0.1 : 0);
  // Ears, which fall back on the run.
  for (final x in const [-0.15, 0.1]) {
    canvas.save();
    canvas.translate(x, -0.88);
    canvas.rotate((moving ? -0.55 : -0.12) + vy * 0.02 + x);
    canvas.drawOval(const Rect.fromLTRB(-0.1, -0.36, 0.1, 0.08), fill(Color.lerp(fur, dark, x < 0 ? 0.6 : 0.2)!));
    canvas.drawOval(const Rect.fromLTRB(-0.045, -0.28, 0.045, 0), fill(const Color(0xFFFFB3C7)));
    canvas.restore();
  }
  const body = Rect.fromLTRB(-0.4, -1, 0.42, -0.08);
  canvas.drawRRect(
    RRect.fromRectAndCorners(body, topLeft: const Radius.circular(0.4), topRight: const Radius.circular(0.42), bottomLeft: const Radius.circular(0.3), bottomRight: const Radius.circular(0.3)),
    Paint()..shader = RadialGradient(center: const Alignment(0.3, -0.6), radius: 1.1, colors: [Color.lerp(fur, Colors.white, 0.45)!, fur, dark], stops: const [0, 0.55, 1]).createShader(body),
  );
  canvas.drawOval(const Rect.fromLTRB(-0.06, -0.5, 0.36, -0.12), fill(Color.lerp(fur, Colors.white, 0.6)!));
  // The mask of a hero, and two bright eyes in it.
  if (!plain) {
  canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.16, -0.84, 0.43, -0.53), const Radius.circular(0.15)), fill(look.seed));
  }
  final blink = (t * 0.37) % 1 > 0.96 ? 0.15 : 1.0;
  for (final x in const [0.05, 0.29]) {
    canvas.drawOval(Rect.fromCenter(center: Offset(x, -0.69), width: 0.17, height: 0.2 * blink), fill(Colors.white));
    canvas.drawOval(Rect.fromCenter(center: Offset(x + 0.035, -0.68), width: 0.085, height: 0.13 * blink), fill(const Color(0xFF21143A)));
  }
  canvas.drawArc(Rect.fromCircle(center: const Offset(0.2, -0.47), radius: 0.09), 0.2, math.pi - 0.5, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 0.045
    ..color = const Color(0xFF4A2350));
  // The hand the stars come from.
  final hand = shooting ? const Offset(0.55, -0.42) : Offset(0.38 + (moving ? math.sin(run) * 0.1 : 0), -0.32);
  if (shooting) {
    star(canvas, hand + const Offset(0.16, 0), 0.22, fill(const Color(0xFFFFF3A0)), t * 9);
  }
  canvas.drawCircle(hand, 0.13, fill(dark));
  canvas.drawCircle(hand, 0.07, fill(const Color(0xFFFFE066)));
  canvas.restore();
}

/// What those on the way give: planks, a key, and a fire. It is only an outline until it is won.
class GiftPainter extends CustomPainter {
  const GiftPainter(this.index, this.on);

  final int index;
  final bool on;

  @override
  bool shouldRepaint(GiftPainter old) => old.index != index || old.on != on;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width, size.height);
    final shape = switch (index) {
      0 => Path()
        ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0.08, 0.16, 0.84, 0.18), const Radius.circular(0.05)))
        ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0.08, 0.42, 0.84, 0.18), const Radius.circular(0.05)))
        ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0.08, 0.68, 0.84, 0.18), const Radius.circular(0.05))),
      1 => Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(const Rect.fromLTWH(0.06, 0.28, 0.42, 0.42))
        ..addOval(const Rect.fromLTWH(0.18, 0.4, 0.18, 0.18))
        ..addPolygon(const [Offset(0.47, 0.43), Offset(0.94, 0.43), Offset(0.94, 0.72), Offset(0.84, 0.72), Offset(0.84, 0.56), Offset(0.74, 0.56), Offset(0.74, 0.68), Offset(0.64, 0.68), Offset(0.64, 0.56), Offset(0.47, 0.56)], true),
      _ => Path()
        ..moveTo(0.5, 0.06)
        ..quadraticBezierTo(0.9, 0.42, 0.82, 0.68)
        ..quadraticBezierTo(0.74, 0.94, 0.5, 0.94)
        ..quadraticBezierTo(0.24, 0.94, 0.18, 0.68)
        ..quadraticBezierTo(0.16, 0.48, 0.34, 0.36)
        ..quadraticBezierTo(0.4, 0.5, 0.46, 0.46)
        ..quadraticBezierTo(0.54, 0.3, 0.5, 0.06)
        ..close(),
    };
    if (on) {
      canvas.drawPath(shape, Paint()..color = const [Color(0xFFE0A064), Color(0xFFFFD34E), Color(0xFFFF7A3D)][index]);
    } else {
      canvas.drawPath(shape, Paint()..color = const Color(0x40FFFFFF));
    }
  }
}

/// The one who runs the same way: a quick little machine on a wheel.
void paintRival(Canvas canvas, double t, bool air) {
  Paint fill(Color c) => Paint()..color = c;
  final tilt = air ? -0.2 : 0.14;
  canvas.drawCircle(const Offset(0, -0.24), 0.24, fill(const Color(0xFF22283A)));
  for (var k = 0; k < 3; k++) {
    canvas.drawLine(const Offset(0, -0.24), const Offset(0, -0.24) + Offset.fromDirection(t * 14 + k * 2.1, 0.18), Paint()
      ..strokeWidth = 0.05
      ..color = const Color(0xFFFFA23D));
  }
  canvas.save();
  canvas.rotate(tilt);
  final body = RRect.fromRectAndRadius(const Rect.fromLTRB(-0.34, -1.06, 0.34, -0.42), const Radius.circular(0.2));
  canvas.drawRRect(body, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFC46B), Color(0xFFE8641B)]).createShader(body.outerRect));
  canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.1, -0.94, 0.37, -0.64), const Radius.circular(0.12)), fill(const Color(0xFF1B2136)));
  for (final x in const [0.04, 0.24]) {
    canvas.drawRect(Rect.fromCenter(center: Offset(x, -0.79), width: 0.1, height: 0.12), fill(const Color(0xFF7DF0FF)));
  }
  canvas.drawLine(const Offset(-0.1, -1.05), const Offset(-0.2, -1.34), Paint()
    ..strokeWidth = 0.05
    ..color = const Color(0xFF22283A));
  canvas.drawCircle(const Offset(-0.2, -1.36), 0.08, fill(const Color(0xFFFF4D6D)));
  canvas.restore();
}

/// The big one of each world, around the middle of the canvas and about 2.5 wide. It is cross, and never frightening.
void paintBoss(Canvas canvas, LookKind kind, double t, {bool angry = false, bool dizzy = false, bool flash = false}) {
  Paint fill(Color c) => Paint()..color = c;
  Paint line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w;
  final main = flash
      ? Colors.white
      : switch (kind) {
          LookKind.sea => const Color(0xFFB04AD8),
          LookKind.space => const Color(0xFF4A3BC9),
          LookKind.candy => const Color(0xFFD9782F),
          LookKind.snow => const Color(0xFF7FC4EE),
          LookKind.meadow => const Color(0xFF3FA04B),
          LookKind.world => const Color(0xFF5B5F86),
        };
  final dark = Color.lerp(main, Colors.black, 0.35)!;
  final breath = math.sin(t * 3) * 0.04;
  switch (kind) {
    case LookKind.sea:
      for (var k = 0; k < 6; k++) {
        final x = -0.95 + k * 0.38;
        final arm = Path()
          ..moveTo(x, 0.5)
          ..quadraticBezierTo(x + math.sin(t * 4 + k) * 0.4, 1.2, x + math.sin(t * 4 + k + 1) * 0.5, 1.65);
        canvas.drawPath(arm, line(k.isEven ? main : dark, 0.3));
      }
    case LookKind.space:
      canvas.save();
      canvas.rotate(-0.35);
      canvas.drawOval(const Rect.fromLTRB(-2, -0.45, 2, 0.45), line(const Color(0xFFFFC53D), 0.2));
      canvas.restore();
    case LookKind.meadow:
      for (final side in const [-1.0, 1.0]) {
        final flap = math.sin(t * 7) * 0.3;
        canvas.drawPath(
          Path()
            ..moveTo(side * 0.8, 0)
            ..lineTo(side * 2.1, -0.9 - flap)
            ..lineTo(side * 1.8, 0 - flap * 0.5)
            ..lineTo(side * 1.5, 0.3)
            ..lineTo(side * 1.1, 0.5)
            ..close(),
          fill(const Color(0xFFFFB627)),
        );
      }
      for (var k = 0; k < 5; k++) {
        final way = -math.pi * 0.85 + k * math.pi * 0.175;
        canvas.drawPath(Path()..addPolygon([Offset.fromDirection(way - 0.14, 1.1), Offset.fromDirection(way, 1.65), Offset.fromDirection(way + 0.14, 1.1)], true), fill(const Color(0xFFFF7043)));
      }
    case LookKind.candy:
      for (final side in const [-1.0, 1.0]) {
        canvas.drawLine(Offset(side * 0.7, -0.8), Offset(side * 1, -1.5), line(Colors.white, 0.12));
        canvas.drawCircle(Offset(side * 1.05, -1.6), 0.34, fill(const Color(0xFFFF5FA8)));
        canvas.drawArc(Rect.fromCircle(center: Offset(side * 1.05, -1.6), radius: 0.19), t * 3, 4.5, false, line(Colors.white, 0.08));
      }
    case LookKind.snow:
      for (var k = 0; k < 7; k++) {
        final way = -math.pi * 0.95 + k * math.pi * 0.15;
        canvas.drawPath(Path()..addPolygon([Offset.fromDirection(way - 0.16, 1.05), Offset.fromDirection(way, 1.5 + (k.isOdd ? 0.25 : 0)), Offset.fromDirection(way + 0.16, 1.05)], true), fill(const Color(0xFFE8F8FF)));
      }
    case LookKind.world:
      for (var k = 0; k < 3; k++) {
        final x = -0.7 + k * 0.7, y = 0.9 + (math.sin(t * 9 + k * 2) > 0 ? 0.1 : 0);
        canvas.drawPath(Path()..addPolygon([Offset(x, y), Offset(x - 0.22, y + 0.45), Offset(x + 0.02, y + 0.42), Offset(x - 0.12, y + 0.85), Offset(x + 0.3, y + 0.3), Offset(x + 0.06, y + 0.32), Offset(x + 0.2, y)], true), fill(const Color(0xFFFFE066)));
      }
  }
  final body = Rect.fromCenter(center: Offset.zero, width: 2.5 + breath, height: 2.3 - breath);
  final shade = Paint()..shader = RadialGradient(center: const Alignment(-0.35, -0.55), radius: 0.95, colors: [Color.lerp(main, Colors.white, 0.45)!, main, dark], stops: const [0, 0.5, 1]).createShader(body);
  if (kind == LookKind.world) {
    for (final (x, y, r) in const [(-0.95, 0.25, 0.62), (0.95, 0.25, 0.62), (-0.55, -0.45, 0.72), (0.55, -0.45, 0.72), (0.0, 0.3, 0.95), (0.0, -0.7, 0.66)]) {
      canvas.drawCircle(Offset(x, y), r + breath, shade);
    }
  } else {
    canvas.drawOval(body, shade);
  }
  if (kind == LookKind.candy) {
    for (final (x, y, c) in const [(-0.8, 0.5, Color(0xFFFF5FA8)), (0.75, 0.6, Color(0xFF7DF0FF)), (0.1, -0.9, Color(0xFFFFE066)), (0.9, -0.25, Color(0xFFB7FF8A))]) {
      canvas.drawCircle(Offset(x, y), 0.13, fill(c));
    }
  }
  if (kind == LookKind.space) {
    // One eye sees more than enough.
    canvas.drawCircle(const Offset(0, -0.2), 0.58, fill(Colors.white));
    canvas.drawCircle(Offset(math.sin(t * 1.4) * 0.18, -0.16), 0.3, fill(const Color(0xFFFF4D6D)));
    canvas.drawCircle(Offset(math.sin(t * 1.4) * 0.18, -0.16), 0.15, fill(const Color(0xFF1E1233)));
    if (angry) {
      canvas.drawLine(const Offset(-0.7, -0.78), const Offset(0.7, -0.62), line(const Color(0xFF1E1233), 0.2));
    }
  } else {
    for (final side in const [-1.0, 1.0]) {
      final at = Offset(side * 0.45, -0.22);
      if (dizzy) {
        for (final a in const [math.pi / 4, -math.pi / 4]) {
          canvas.drawLine(at - Offset.fromDirection(a, 0.24), at + Offset.fromDirection(a, 0.24), line(const Color(0xFF1E1233), 0.12));
        }
        continue;
      }
      canvas.drawCircle(at, 0.32, fill(Colors.white));
      canvas.drawCircle(at + Offset(math.sin(t * 1.4) * 0.1, 0.04), 0.15, fill(const Color(0xFF1E1233)));
      if (angry) {
        canvas.drawLine(at + Offset(side * 0.4, -0.46), at + Offset(-side * 0.3, -0.24), line(const Color(0xFF1E1233), 0.15));
      }
    }
  }
  final mouth = Path()
    ..moveTo(-0.5, 0.42)
    ..quadraticBezierTo(0, angry ? 0.3 : 0.62, 0.5, 0.42)
    ..quadraticBezierTo(0, 0.98, -0.5, 0.42)
    ..close();
  canvas.drawPath(mouth, fill(const Color(0xFF2A0F2E)));
  for (final x in const [-0.24, 0.24]) {
    canvas.drawPath(Path()..addPolygon([Offset(x - 0.1, 0.42), Offset(x + 0.1, 0.42), Offset(x, 0.6)], true), fill(Colors.white));
  }
  if (dizzy) {
    for (var k = 0; k < 4; k++) {
      final way = t * 4 + k * math.pi / 2;
      star(canvas, Offset(math.cos(way) * 1.1, -1.35 + math.sin(way) * 0.25), 0.2, fill(const Color(0xFFFFE066)));
    }
  }
}
