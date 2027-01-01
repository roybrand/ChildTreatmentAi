import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../home/home_hub.dart';
import '../home/look.dart';
import '../home/mascot.dart';
import '../strings.dart';
import '../widgets/crisis_button.dart';
import '../widgets/sfx.dart';
import 'island_art.dart';
import 'ride.dart';

/// Where on the island a piece stands: on its top, never over the edge.
IslandPiece placed(int kind, double u, double v) {
  final far = math.sqrt(u * u + v * v);
  final keep = far > 0.9 ? 0.9 / far : 1.0;
  int whole(double a) => ((a * keep + 1) * 500).round().clamp(0, 1000);
  return IslandPiece(kind, whole(u), whole(v));
}

/// The freest place left, so a new piece never hides another.
IslandPiece freePlace(int kind, List<IslandPiece> pieces) {
  (double, double) best = (0, 0);
  var most = -1.0;
  for (var i = 0; i < 90; i++) {
    final r = 0.88 * math.sqrt((i + 0.5) / 90), a = i * 2.399963;
    final (u, v) = (r * math.cos(a), r * math.sin(a));
    var near = 9.0;
    for (final p in pieces) {
      near = math.min(near, math.sqrt(math.pow(p.x / 500 - 1 - u, 2) + math.pow(p.y / 500 - 1 - v, 2)));
    }
    // A little towards the middle, when it makes no other difference.
    final good = near - r * 0.04;
    if (good > most) {
      most = good;
      best = (u, v);
    }
  }
  return placed(kind, best.$1, best.$2);
}

/// The island the learner builds, one piece after each flight. It stays as it was left, for as long as it takes to
/// come back.
class IslandScreen extends StatefulWidget {
  const IslandScreen({super.key, required this.api, required this.child, this.add});

  final ApiClient api;
  final Child child;

  /// A piece that was just chosen, to stand on the island now.
  final int? add;

  @override
  State<IslandScreen> createState() => _IslandScreenState();
}

class _IslandScreenState extends State<IslandScreen> {
  List<IslandPiece>? _pieces;
  bool _failed = false, _unsaved = false;
  int? _held;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final pieces = [...await widget.api.island(widget.child.id)];
      if (!mounted) {
        return;
      }
      final add = widget.add;
      setState(() {
        _pieces = pieces;
        if (add != null && pieces.length < IslandPiece.most) {
          pieces.add(freePlace(add, pieces));
          _held = pieces.length - 1;
        }
      });
      if (_held != null) {
        Sfx.fanfare();
        await _save();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  Future<void> _save() async {
    try {
      await widget.api.saveIsland(widget.child.id, _pieces!);
      if (mounted) {
        setState(() => _unsaved = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _unsaved = true);
      }
    }
  }

  (double, double) _ground(Offset at, IslandView view) =>
      ((at.dx - view.middle.dx) / view.r, (at.dy - view.middle.dy) / (view.r * IslandView.flat));

  void _touch(Offset at, IslandView view) {
    final pieces = _pieces!;
    int? found;
    var nearest = 1.0;
    for (final (i, p) in pieces.indexed) {
      final foot = view.at(p), s = view.scaleOf(p);
      final off = (at - foot + Offset(0, 46 * s));
      final far = math.max(off.dx.abs() / (42 * s), off.dy.abs() / (56 * s));
      if (far < nearest || (far <= 1 && found != null && pieces[found].y < p.y)) {
        found = i;
        nearest = math.min(nearest, far);
      }
    }
    Sfx.pick();
    setState(() => _held = found);
  }

  void _move(Offset at, IslandView view) {
    if (_held case final held?) {
      final (u, v) = _ground(at, view);
      setState(() => _pieces![held] = placed(_pieces![held].kind, u, v));
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.current;
    final pieces = _pieces;
    final note = _unsaved
        ? Strings.skyNotSaved
        : pieces == null
            ? null
            : pieces.isEmpty
                ? Strings.skyIslandEmpty
                : widget.add != null && _held == pieces.length - 1
                    ? Strings.skyBuilt
                    : Strings.skyIslandHow;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: look.ink,
        scrolledUnderElevation: 0,
        title: Text(Strings.skyIsland, style: play(24, color: look.ink)),
        actions: const [CrisisButton()],
      ),
      body: Landscape(
        look: look,
        veil: 0.15,
        builder: (context, clock, pointer) => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final view = IslandView(box.biggest);
                    return GestureDetector(
                      key: const ValueKey('sky-island'),
                      behavior: HitTestBehavior.opaque,
                      onTapDown: pieces == null ? null : (e) => _touch(e.localPosition, view),
                      onPanStart: pieces == null ? null : (e) => _touch(e.localPosition, view),
                      onPanUpdate: pieces == null ? null : (e) => _move(e.localPosition, view),
                      onPanEnd: pieces == null ? null : (_) {
                        if (_held != null) {
                          Sfx.drop();
                          _save();
                        }
                      },
                      child: Semantics(
                        image: true,
                        label: [Strings.skyIsland, if (pieces != null) for (final p in pieces) Strings.skyPieces[p.kind % islandKinds]].join(', '),
                        child: pieces == null
                            ? Center(child: _failed ? FilledButton(key: const ValueKey('sky-retry'), onPressed: _load, child: const Text(Strings.skyTryAgain)) : const CircularProgressIndicator())
                            : RepaintBoundary(
                                child: CustomPaint(size: Size.infinite, painter: IslandPainter(look, [...pieces], clock, pointer, held: _held)),
                              ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    if (note != null)
                      Semantics(
                        liveRegion: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(18)),
                          child: Text(note, key: const ValueKey('sky-note'), textAlign: TextAlign.center, style: play(17, weight: 500)),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        PillButton(key: const ValueKey('sky-back'), icon: Icons.rocket_launch_outlined, label: Strings.skyOpen, onTap: () => Navigator.of(context).pop()),
                        if (_held != null)
                          PillButton(
                            key: const ValueKey('sky-away'),
                            icon: Icons.inventory_2_outlined,
                            label: Strings.skyPutAway,
                            onTap: () {
                              Sfx.drop();
                              setState(() {
                                _pieces!.removeAt(_held!);
                                _held = null;
                              });
                              _save();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the island is on a screen of some size, and its pieces on it.
class IslandView {
  IslandView(Size size) : r = math.min(size.width * 0.47, size.height * 0.78), middle = Offset(size.width / 2, size.height * 0.56);

  static const flat = 0.42;
  final double r;
  final Offset middle;

  Offset at(IslandPiece p) => middle + Offset((p.x / 500 - 1) * r, (p.y / 500 - 1) * r * flat);

  /// What is nearer is larger.
  double scaleOf(IslandPiece p) => r / 340 * (0.85 + 0.3 * p.y / 1000);
}

class IslandPainter extends CustomPainter {
  IslandPainter(this.look, this.pieces, this.clock, this.pointer, {this.held}) : super(repaint: clock);

  final Look look;
  final List<IslandPiece> pieces;
  final ValueNotifier<double> clock;
  final ValueNotifier<Offset> pointer;
  final int? held;

  @override
  bool shouldRepaint(IslandPainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final view = IslandView(size);
    canvas.translate(0, math.sin(t * 0.7) * 4);
    floatingIsland(canvas, view.middle, view.r, look, 3, flat: IslandView.flat);
    // A path across it, so the land is not bare on the first day.
    for (var i = 0; i < 9; i++) {
      final a = -2.6 + i * 0.65;
      canvas.drawOval(
        Rect.fromCenter(center: view.middle + Offset(math.cos(a) * view.r * 0.5, math.sin(a) * view.r * IslandView.flat * 0.5), width: view.r * 0.11, height: view.r * 0.045),
        Paint()..color = const Color(0x55FFF3D0),
      );
    }
    final order = [for (var i = 0; i < pieces.length; i++) i]..sort((a, b) => pieces[a].y.compareTo(pieces[b].y));
    for (final i in order) {
      final at = view.at(pieces[i]), s = view.scaleOf(pieces[i]);
      if (i == held) {
        canvas.drawOval(Rect.fromCenter(center: at, width: 100 * s, height: 32 * s), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFE066));
      }
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(s);
      paintPiece(canvas, pieces[i].kind % islandKinds, t + i);
      canvas.restore();
    }
    // The friend lives here, and strolls along the front.
    final s = view.r / 340;
    final walk = math.sin(t * 0.22) * 0.45;
    final at = view.middle + Offset(walk * view.r, view.r * IslandView.flat * 0.86);
    canvas.save();
    canvas.translate(at.dx - 42 * s, at.dy - 105 * s - math.sin(t * 5).abs() * 3);
    MascotPainter(look, clock, pointer: pointer, glad: held != null).paint(canvas, Size(84 * s, 105 * s));
    canvas.restore();
  }

}
