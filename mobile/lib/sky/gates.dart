import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../games/play_learning.dart' show PlayLine;
import '../home/landscape.dart' show scatter;
import '../strings.dart';

/// The light of each gate. None of them is the colour of a right or a wrong answer.
const gateColors = [Color(0xFF45E3FF), Color(0xFFFF6FD0), Color(0xFFFFC53D), Color(0xFFA98BFF), Color(0xFFFF9466), Color(0xFF7FB2FF)];

/// A gate of light in the air with an answer in it. A gate that was tried is a soft cloud, and its answer can
/// still be read.
class SkyGate extends StatelessWidget {
  const SkyGate({super.key, required this.text, required this.color, required this.clock, required this.onTap, this.aimed = false, this.cloud = false, this.big = 30});

  final String text;
  final Color color;
  final Listenable clock;
  final VoidCallback? onTap;
  final bool aimed, cloud;
  final double big;

  @override
  Widget build(BuildContext context) => Semantics(
        button: !cloud,
        label: cloud ? '$text. ${Strings.skyCloud}' : text,
        onTap: onTap,
        excludeSemantics: true,
        child: MouseRegion(
          cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: CustomPaint(
              painter: _GatePainter(clock, color, aimed: aimed, cloud: cloud),
              child: LayoutBuilder(
                builder: (context, room) => Padding(
                  // The top of a wide gate is round, so its words stay further in.
                  padding: EdgeInsets.fromLTRB(room.maxWidth > room.maxHeight * 1.3 ? 46 : 15, 17, room.maxWidth > room.maxHeight * 1.3 ? 46 : 15, 15),
                  child: LayoutBuilder(
                    builder: (context, box) => Center(
                    // A long answer breaks into lines, and gets smaller only when they do not fit.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth),
                        child: PlayLine(text, size: text.length < 5 ? big * 1.4 : big, color: cloud ? const Color(0xFF6B7391) : Colors.white),
                      ),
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

class _GatePainter extends CustomPainter {
  _GatePainter(this.clock, this.color, {required this.aimed, required this.cloud}) : super(repaint: clock);

  final Listenable clock;
  final Color color;
  final bool aimed, cloud;

  double get t => clock is ValueNotifier<double> ? (clock as ValueNotifier<double>).value : 8;

  @override
  bool shouldRepaint(_GatePainter old) => old.aimed != aimed || old.cloud != cloud || old.color != color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(7);
    if (cloud) {
      final soft = Paint()..color = const Color(0xE6FFFFFF);
      canvas.drawRRect(RRect.fromRectAndRadius(box.deflate(size.shortestSide * 0.1), Radius.circular(size.shortestSide * 0.3)), soft);
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        final r = size.shortestSide * (0.15 + 0.05 * scatter(i, 5));
        canvas.drawCircle(box.center + Offset(math.cos(a) * (box.width / 2 - r), math.sin(a) * (box.height / 2 - r)), r, soft);
      }
      return;
    }
    final top = Radius.circular(box.width / 2);
    final shape = RRect.fromRectAndCorners(box, topLeft: top, topRight: top, bottomLeft: const Radius.circular(26), bottomRight: const Radius.circular(26)).scaleRadii();
    // Deep air inside, so white words are always read, with light that turns in it.
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = RadialGradient(colors: [const Color(0xF2140B33), Color.lerp(const Color(0xF2221050), color, 0.28)!], stops: const [0.45, 1]).createShader(box),
    );
    canvas.save();
    canvas.clipRRect(shape);
    for (var i = 0; i < 3; i++) {
      final wave = (t * 0.35 + i / 3) % 1;
      canvas.drawOval(
        Rect.fromCenter(center: box.center, width: box.width * 1.35 * (1 - wave), height: box.height * 1.35 * (1 - wave)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.35 * (1 - wave) * (wave < 0.1 ? wave * 10 : 1)),
      );
    }
    canvas.restore();
    for (final (wide, c) in [(aimed ? 17.0 : 12.0, color.withValues(alpha: aimed ? 0.5 : 0.3)), (6.0, color), (2.2, Colors.white)]) {
      canvas.drawRRect(shape, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wide
        ..color = c);
    }
    // Sparks that run around it.
    for (final way in (Path()..addRRect(shape)).computeMetrics()) {
      for (var i = 0; i < 4; i++) {
        final at = way.getTangentForOffset(way.length * ((t * 0.12 + i / 4) % 1));
        if (at != null) {
          canvas.drawCircle(at.position, 7, Paint()..color = color.withValues(alpha: 0.5));
          canvas.drawCircle(at.position, 3.6, Paint()..color = Colors.white);
        }
      }
    }
  }
}

/// A sentence to build: its pieces float mixed up, and each that fits goes to the line at the top.
/// A piece that does not come next shakes its head, and after that the next one is lit.
class SentenceGame extends StatefulWidget {
  const SentenceGame({super.key, required this.words, required this.onHint, required this.onDone});

  final List<String> words;
  final ValueChanged<String> onHint;
  final VoidCallback onDone;

  @override
  State<SentenceGame> createState() => _SentenceGameState();
}

class _SentenceGameState extends State<SentenceGame> {
  int _built = 0;
  int? _shaken;
  int _shakes = 0;
  bool _lit = false;

  // Mixed the same way each time it is drawn, and never already in order.
  late final List<int> _order = () {
    final count = widget.words.length;
    final order = [for (var i = 0; i < count; i++) i]..sort((a, b) => scatter(a, widget.words.join().length).compareTo(scatter(b, widget.words.join().length)));
    if (order.indexed.every((e) => e.$1 == e.$2)) {
      order.add(order.removeAt(0));
    }
    return order;
  }();
  late final _used = <int>{};

  void _tap(int piece) {
    final words = widget.words;
    // Two pieces that are the same fit in either place.
    if (words[piece] == words[_built]) {
      setState(() {
        _used.add(piece);
        _built++;
        _lit = false;
        _shaken = null;
      });
      if (_built == words.length) {
        widget.onDone();
      }
      return;
    }
    setState(() {
      _shaken = piece;
      _shakes++;
      _lit = true;
    });
    widget.onHint(_built == 0
        ? Strings.skyFirstWord
        : piece == words.length - 1 && _built < words.length - 1
            ? Strings.skyLastWord
            : Strings.skyNextWord(words[_built - 1]));
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final words = widget.words;
    return Center(
      child: SingleChildScrollView(
        child: Directionality(
          // An English sentence is built from the left.
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Container(
                  key: const ValueKey('sky-sentence'),
                  constraints: const BoxConstraints(minHeight: 58, minWidth: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xE6140B33),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _built == words.length ? const Color(0xFFFFD36B) : Colors.white70, width: 2.4),
                  ),
                  child: Text(
                    [for (var i = 0; i < words.length; i++) i < _built ? words[i] : '___'].join(' '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.35),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (place, piece) in _order.indexed)
                    AnimatedScale(
                      scale: _used.contains(piece) ? 0 : 1,
                      duration: still ? Duration.zero : const Duration(milliseconds: 220),
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey((piece, _shaken == piece ? _shakes : 0)),
                        tween: Tween(begin: _shaken == piece && !still ? 1 : 0, end: 0),
                        duration: const Duration(milliseconds: 500),
                        builder: (context, t, child) => Transform.rotate(angle: math.sin(t * 20) * 0.12 * t, child: child),
                        child: _Bubble(
                          key: ValueKey('sky-word-$place'),
                          text: words[piece],
                          color: gateColors[place % gateColors.length],
                          lit: _lit && words[piece] == words[math.min(_built, words.length - 1)],
                          onTap: _used.contains(piece) || _built == words.length ? null : () => _tap(piece),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.text, required this.color, required this.lit, required this.onTap});

  final String text;
  final Color color;
  final bool lit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: const Color(0xFF1B1038),
          disabledBackgroundColor: color,
          elevation: 8,
          minimumSize: const Size(64, 58),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(29),
            side: BorderSide(color: lit ? Colors.white : const Color(0x66FFFFFF), width: lit ? 6 : 2),
          ),
        ),
        child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      );
}
