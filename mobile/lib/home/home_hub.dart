import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../strings.dart';
import '../widgets/sfx.dart';
import 'class_tree.dart';
import 'landscape.dart';
import 'look.dart';
import 'mascot.dart';

/// A door on the main page: a subject, or the games.
class HubDoor {
  const HubDoor({required this.id, required this.title, required this.note, required this.signs, required this.colors, required this.onOpen});

  final String id, title, note;

  /// What tumbles on the door, such as the signs of arithmetic.
  final List<String> signs;
  final (Color, Color) colors;
  final VoidCallback onOpen;
}

/// The land of the chosen look behind a page, alive and answering to the pointer.
class Landscape extends StatefulWidget {
  const Landscape({super.key, required this.look, required this.builder, this.veil = 0});

  final Look look;
  final Widget Function(BuildContext context, ValueNotifier<double> clock, ValueNotifier<Offset> pointer) builder;

  /// How much the land steps back behind a page that is read, from 0 to 1.
  final double veil;

  @override
  State<Landscape> createState() => _LandscapeState();
}

class _LandscapeState extends State<Landscape> with SingleTickerProviderStateMixin, Clocked {
  final _pointer = ValueNotifier(Offset.zero);

  @override
  void dispose() {
    _pointer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => MouseRegion(
          opaque: false,
          onHover: (e) {
            if (moves) {
              _pointer.value = Offset(e.localPosition.dx / box.maxWidth * 2 - 1, e.localPosition.dy / box.maxHeight * 2 - 1);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: LandscapePainter(widget.look, clock, pointer: _pointer))),
              if (widget.veil > 0) ColoredBox(color: Theme.of(context).colorScheme.surface.withValues(alpha: widget.veil)),
              widget.builder(context, clock, _pointer),
            ],
          ),
        ),
      );
}

/// The heart of the main page: the tree of classes, and the doors beside it or under it.
class TreeAndDoors extends StatelessWidget {
  const TreeAndDoors({
    super.key,
    required this.look,
    required this.clock,
    required this.pointer,
    required this.classes,
    required this.chosen,
    required this.own,
    required this.onChoose,
    required this.doors,
    required this.room,
  });

  final Look look;
  final ValueNotifier<double> clock;
  final ValueNotifier<Offset> pointer;
  final List<String> classes;
  final int chosen, own;
  final ValueChanged<int> onChoose;
  final List<HubDoor> doors;

  /// The height of the window, so on a computer the tree and the doors are seen together.
  final double room;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 720;
        final tree = ClassTree(
          look: look,
          clock: clock,
          pointer: pointer,
          classes: classes,
          chosen: chosen,
          own: own,
          onChoose: onChoose,
        );
        final list = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _Heading(Strings.hubChoose, look: look),
            for (final door in doors) Padding(padding: const EdgeInsets.only(bottom: 14), child: DoorButton(door, clock: clock)),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final (symbol, name) in Strings.subjectsComing)
                  Text('$symbol $name · ${Strings.practiceSoon}', style: play(15, color: look.ink.withValues(alpha: 0.85), weight: 500)),
              ],
            ),
          ],
        );
        if (wide) {
          final height = (room - 190).clamp(440.0, 620.0);
          return Row(
            children: [
              Expanded(flex: 11, child: SizedBox(height: height, child: tree)),
              const SizedBox(width: 28),
              Expanded(flex: 9, child: list),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: (box.maxWidth * 1.16).clamp(380.0, 620.0), child: tree),
            const SizedBox(height: 18),
            list,
          ],
        );
      });
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {required this.look});

  final String text;
  final Look look;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text, textAlign: TextAlign.center, style: play(24, color: look.ink)),
      );
}

/// A door: a thick button that sinks when it is pressed, with its signs tumbling at the side.
class DoorButton extends StatefulWidget {
  const DoorButton(this.door, {super.key, required this.clock});

  final HubDoor door;
  final ValueNotifier<double> clock;

  @override
  State<DoorButton> createState() => _DoorButtonState();
}

class _DoorButtonState extends State<DoorButton> {
  bool _down = false, _over = false;

  @override
  Widget build(BuildContext context) {
    final door = widget.door;
    final still = MediaQuery.of(context).disableAnimations;
    final (light, deep) = door.colors;
    const lip = 8.0;
    return Semantics(
      button: true,
      child: Container(
        decoration: BoxDecoration(
          color: Color.lerp(deep, Colors.black, 0.35),
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 14, offset: Offset(0, 8))],
        ),
        child: AnimatedPadding(
          duration: still ? Duration.zero : const Duration(milliseconds: 90),
          // The face sinks into the lip, and the door keeps its height.
          padding: EdgeInsets.only(top: _down ? lip - 2 : 0, bottom: _down ? 2 : lip),
          child: Material(
            type: MaterialType.transparency,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd, colors: [light, deep]),
                border: Border.all(color: Colors.white.withValues(alpha: _over ? 0.95 : 0.35), width: 2.5),
              ),
              child: InkWell(
                key: ValueKey('door-${door.id}'),
                borderRadius: BorderRadius.circular(28),
                onTap: () {
                  Sfx.success();
                  door.onOpen();
                },
                onHighlightChanged: (down) => setState(() => _down = down),
                onHover: (over) => setState(() => _over = over),
                onFocusChange: (on) => setState(() => _over = on),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 96),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(22, 10, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(door.title, style: play(28, color: Colors.white, height: 1.15)),
                              Text(door.note, style: play(16, color: Colors.white, weight: 500)),
                            ],
                          ),
                        ),
                        ExcludeSemantics(
                          child: SizedBox(
                            width: 128,
                            height: 84,
                            child: RepaintBoundary(child: CustomPaint(painter: _SignsPainter(door.signs, widget.clock, eager: _over && !still))),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The top of a subject's page: the door that was opened, now a banner, with the friend beside the name.
class SubjectBanner extends StatelessWidget {
  const SubjectBanner(this.door, {super.key, required this.look, required this.clock, required this.pointer});

  final HubDoor door;
  final Look look;
  final ValueNotifier<double> clock;
  final ValueNotifier<Offset> pointer;

  @override
  Widget build(BuildContext context) {
    final (light, deep) = door.colors;
    return Padding(
      // Room for the friend's ears above the banner.
      padding: const EdgeInsets.only(top: 22),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsetsDirectional.fromSTEB(122, 8, 12, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd, colors: [light, deep]),
              border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2.5),
              boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(door.title, style: play(28, color: Colors.white, height: 1.15)),
                      Text(door.note, style: play(17, color: Colors.white, weight: 500)),
                    ],
                  ),
                ),
                if (MediaQuery.sizeOf(context).width >= 560)
                  ExcludeSemantics(
                    child: SizedBox(width: 128, height: 76, child: RepaintBoundary(child: CustomPaint(painter: _SignsPainter(door.signs, clock, eager: false)))),
                  ),
              ],
            ),
          ),
          PositionedDirectional(
            start: 20,
            bottom: 6,
            child: ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(size: const Size(86, 104), painter: MascotPainter(look, clock, pointer: pointer)))),
          ),
        ],
      ),
    );
  }
}

/// Toy blocks with a sign on each, bobbing.
class _SignsPainter extends CustomPainter {
  _SignsPainter(this.signs, this.clock, {required this.eager}) : super(repaint: clock);

  final List<String> signs;
  final ValueNotifier<double> clock;
  final bool eager;

  @override
  bool shouldRepaint(_SignsPainter old) => old.signs != signs || old.eager != eager;

  static const _colors = [Color(0xFFFFD34E), Color(0xFF7FE3C4), Color(0xFFFF9EBB), Color(0xFF9CD0FF)];

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value * (eager ? 2.2 : 1);
    for (final (i, sign) in signs.indexed) {
      final s = size.height * (i.isEven ? 0.5 : 0.42);
      final x = size.width * (i + 0.5) / signs.length;
      final y = size.height * (i.isEven ? 0.62 : 0.34) + math.sin(t * 1.9 + i * 1.5) * 4;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.sin(t * 1.2 + i * 2) * 0.12 + (i.isEven ? -0.1 : 0.12));
      final face = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s, height: s), Radius.circular(s * 0.26));
      final color = _colors[i % _colors.length];
      canvas.drawRRect(face.shift(Offset(0, s * 0.12)), Paint()..color = Color.lerp(color, Colors.black, 0.35)!);
      canvas.drawRRect(face, Paint()..color = color);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.38, -s * 0.42, s * 0.76, s * 0.2), Radius.circular(s * 0.1)), Paint()..color = Colors.white.withValues(alpha: 0.4));
      final words = TextPainter(
        text: TextSpan(text: sign, style: play(s * 0.66, color: const Color(0xFF33264D), height: 1.1)),
        textDirection: TextDirection.ltr,
      )..layout();
      words.paint(canvas, Offset(-words.width / 2, -words.height / 2));
      words.dispose();
      canvas.restore();
    }
  }
}

/// A small thick button, for the look and for the way back to the tree.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton.icon(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.primary,
        elevation: 4,
        shadowColor: const Color(0x66000000),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      ),
      icon: Icon(icon),
      label: Text(label, style: play(16)),
    );
  }
}

/// The looks to choose from, each as a small picture of its place. The choice shows at once behind the sheet.
Future<void> chooseLook(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 760),
      builder: (_) => const LookSheet(),
    );

class LookSheet extends StatefulWidget {
  const LookSheet({super.key});

  @override
  State<LookSheet> createState() => _LookSheetState();
}

class _LookSheetState extends State<LookSheet> {
  // The small pictures stand still.
  final _still = ValueNotifier(8.0);

  @override
  void dispose() {
    _still.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Look.changes,
        builder: (context, _) {
          final scheme = Theme.of(context).colorScheme;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              children: [
                Text(Strings.lookTitle, style: play(24, color: scheme.onSurface)),
                const SizedBox(height: 4),
                Text(Strings.lookWhy, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                LayoutBuilder(builder: (context, box) {
                  final across = box.maxWidth >= 560 ? 3 : 2;
                  final wide = (box.maxWidth - 12 * (across - 1)) / across;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [for (final kind in LookKind.values) SizedBox(width: wide, child: _card(kind, scheme))],
                  );
                }),
                const SizedBox(height: 18),
                FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.lookDone)),
              ],
            ),
          );
        },
      );

  Widget _card(LookKind kind, ColorScheme scheme) {
    final look = Look.of(kind);
    final chosen = Look.chosen.value == kind;
    return Semantics(
      button: true,
      selected: chosen,
      child: InkWell(
        key: ValueKey('look-${kind.name}'),
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          Sfx.gem();
          Look.choose(kind);
        },
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: chosen ? scheme.primaryContainer : scheme.surfaceContainerLow,
            border: Border.all(color: chosen ? scheme.primary : scheme.outlineVariant, width: 3),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: SizedBox(
                  height: 124,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: LandscapePainter(look, _still)),
                      Align(
                        alignment: const Alignment(0, 0.9),
                        child: CustomPaint(size: const Size(66, 82), painter: MascotPainter(look, _still, glad: chosen)),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (chosen) Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: Icon(Icons.check_circle, size: 20, color: scheme.primary)),
                    Flexible(child: Text(look.name, textAlign: TextAlign.center, style: play(17, color: chosen ? scheme.onPrimaryContainer : scheme.onSurface))),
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
