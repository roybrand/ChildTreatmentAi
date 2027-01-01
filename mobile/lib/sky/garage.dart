import 'package:flutter/material.dart';

import '../home/look.dart';
import '../strings.dart';
import '../widgets/sfx.dart';
import 'ride.dart' show SkyView;
import 'rider.dart';

/// The boards and the trails, all of them open, with the friend trying them on.
Future<void> openGarage(BuildContext context, ValueNotifier<double> clock, {Look? look}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (_) => Garage(look: look ?? Look.current, clock: clock),
    );

class Garage extends StatelessWidget {
  const Garage({super.key, required this.look, required this.clock});

  final Look look;
  final ValueNotifier<double> clock;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: SkyStyle.chosen,
        builder: (context, chosen, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(Strings.skyGarageTitle, textAlign: TextAlign.center, style: play(26)),
              Text(Strings.skyGarageWhy, textAlign: TextAlign.center, style: play(16, weight: 500)),
              const SizedBox(height: 10),
              ExcludeSemantics(
                child: Container(
                  height: 190,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: look.sky),
                  ),
                  child: CustomPaint(painter: _TryPainter(clock, look, chosen)),
                ),
              ),
              _shelf(context, Strings.skyBoardsTitle, 'board', Strings.skyBoards, chosen.board, (i) => SkyStyle.choose(board: i),
                  (i) => _ItemPainter(board: i)),
              _shelf(context, Strings.skyTrailsTitle, 'trail', Strings.skyTrails, chosen.trail, (i) => SkyStyle.choose(trail: i),
                  (i) => _ItemPainter(trail: i)),
            ],
          ),
        ),
      );

  Widget _shelf(BuildContext context, String title, String id, List<String> names, int chosen, ValueChanged<int> onChoose, CustomPainter Function(int) art) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.only(top: 14, bottom: 8), child: Text(title, style: play(20))),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, name) in names.indexed)
              Semantics(
                button: true,
                selected: i == chosen,
                child: Material(
                  color: const Color(0xFF33265E),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: i == chosen ? const Color(0xFFFFC53D) : scheme.outlineVariant, width: i == chosen ? 5 : 1)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('sky-$id-$i'),
                    onTap: () {
                      Sfx.whoosh();
                      onChoose(i);
                    },
                    child: SizedBox(
                      width: 102,
                      child: Column(
                        children: [
                          SizedBox(height: 62, width: 102, child: CustomPaint(painter: art(i))),
                          Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 9), child: Text(name, textAlign: TextAlign.center, style: play(15, color: Colors.white))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ItemPainter extends CustomPainter {
  _ItemPainter({this.board, this.trail});

  final int? board, trail;

  @override
  bool shouldRepaint(_ItemPainter old) => old.board != board || old.trail != trail;

  @override
  void paint(Canvas canvas, Size size) {
    if (board case final board?) {
      canvas.translate(size.width / 2, size.height * 0.55);
      canvas.scale(0.72);
      paintBoard(canvas, board, 8.2);
      return;
    }
    if (trail == 0) {
      for (var c = 0; c < 6; c++) {
        canvas.drawRect(Rect.fromLTWH(12, 12 + c * 7.0, size.width - 24, 7.2), Paint()..color = rainbow(c / 6.5));
      }
      return;
    }
    for (var i = 0; i < 4; i++) {
      paintTrailSign(canvas, trail!, Offset(20 + i * 21, size.height * (i.isEven ? 0.38 : 0.66)), 8 + i * 1.6, i, 8, 1);
    }
  }
}

class _TryPainter extends CustomPainter {
  _TryPainter(this.clock, this.look, this.style) : super(repaint: clock);

  final ValueNotifier<double> clock;
  final Look look;
  final SkyStyle style;

  @override
  bool shouldRepaint(_TryPainter old) => old.style != style || old.look != look;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final at = Offset(size.width * 0.5, size.height * 0.62);
    // The trail streams to the side here, where there is room to see it.
    if (style.trail == 0) {
      for (var c = 0; c < 6; c++) {
        final band = Path();
        for (var x = 0.0; x <= 1; x += 0.1) {
          final p = Offset(at.dx * (1 - x), at.dy - 14 + c * 7 + math(x, t));
          x == 0 ? band.moveTo(p.dx, p.dy) : band.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(band, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.4
          ..color = rainbow(c / 6.5));
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final way = (t * 0.7 + i / 12) % 1;
        paintTrailSign(canvas, style.trail, Offset(at.dx * (1 - way), at.dy + (i % 3 - 1) * 13 + math(way, t)), 7 + 5 * (1 - way), i, t, 1 - way * 0.7);
      }
    }
    canvas.translate(at.dx, at.dy);
    canvas.scale(SkyView.riderZ / 3);
    paintRider(canvas, look, style, t, lean: -0.12);
  }

  static double math(double x, double t) => 6 * x * ((t * 0.9 + x * 2) % 2 - 1).abs();
}
