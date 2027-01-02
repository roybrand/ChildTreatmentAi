import 'package:flutter/material.dart';

import '../home/landscape.dart' show Clocked;
import '../home/look.dart';
import '../strings.dart';
import 'night.dart';
import 'night_painter.dart';

/// The door to the city at night, and in it a ride that goes on by itself.
class NightDoorCard extends StatefulWidget {
  const NightDoorCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<NightDoorCard> createState() => _NightDoorCardState();
}

class _NightDoorCardState extends State<NightDoorCard> with SingleTickerProviderStateMixin, Clocked {
  int _round = 0;
  late Night _night = Night(5, part: true);
  double _before = 8, _wait = 0;

  @override
  void initState() {
    super.initState();
    while (!_night.canHack) {
      _go(1 / 60);
    }
    clock.addListener(() {
      final dt = (clock.value - _before).clamp(0.0, 0.05);
      _before = clock.value;
      if (_night.phase == NightPhase.done) {
        _night = Night(5 + ++_round, part: true);
      }
      if (dt > 0) {
        _go(dt);
      }
    });
  }

  void _go(double dt) {
    _night.safe = 1;
    final gap = [for (final f in _night.fences) if (!f.passed) f.gap].firstOrNull;
    _night.aim = gap ?? 4;
    _night.set = _night.hack.beam.b;
    _wait = _night.hacking ? _wait + dt : 0;
    if (_night.canHack && clock.value > 9) {
      _night.startHack();
    } else if (_wait > 1.6 && _night.shot == null) {
      _night.fire(_night.hack.beam);
    }
    _night.step(dt);
  }

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        elevation: 14,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: InkWell(
          onTap: widget.onOpen,
          child: Column(
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: RepaintBoundary(
                    child: CustomPaint(painter: NightPainter(night: _night, view: (s) => NightView.near(s, _night.y), hack: () => 0, aim: () => _night.hacking ? _night.hack.beam : null, repaint: clock)),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFB0206E), Color(0xFF1B0B45)])),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(Strings.nightTitle, style: play(32, color: Colors.white, height: 1.1)),
                          const SizedBox(height: 4),
                          Text(Strings.nightCardBody, style: play(16, color: const Color(0xFFFFE3F2), weight: 500, height: 1.35)),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('night-open'),
                      onPressed: widget.onOpen,
                      style: FilledButton.styleFrom(backgroundColor: neonBlue, foregroundColor: nightInk, elevation: 8, padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16)),
                      icon: const Icon(Icons.two_wheeler_rounded),
                      label: Text(Strings.nightOpen, style: play(20, color: nightInk)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
