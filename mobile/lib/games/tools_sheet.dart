import 'package:flutter/material.dart';

import '../strings.dart';

/// Tools to count and draw with beside any question: counters on ten-frames, a number line, and a fraction
/// bar. They check nothing and record nothing; they are paper and counters on the screen, for a learner for
/// whom holding numbers in the head is the hard part.
Future<void> openTools(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const FractionallySizedBox(heightFactor: 0.8, child: ToolsSheet()),
    );

class ToolsSheet extends StatelessWidget {
  const ToolsSheet({super.key});

  @override
  Widget build(BuildContext context) => const DefaultTabController(
        length: 3,
        child: Column(
          children: [
            TabBar(
              tabs: [
                Tab(key: ValueKey('tool-counters'), icon: Text('🔴', style: TextStyle(fontSize: 20)), text: Strings.toolCounters),
                Tab(key: ValueKey('tool-line'), icon: Text('📏', style: TextStyle(fontSize: 20)), text: Strings.toolLine),
                Tab(key: ValueKey('tool-bar'), icon: Text('🍫', style: TextStyle(fontSize: 20)), text: Strings.toolBar),
              ],
            ),
            Expanded(child: TabBarView(children: [_Counters(), _NumberLine(), _FractionBar()])),
          ],
        ),
      );
}

/// Counters on ten-frames: tap a place to put a counter or take it away. Full frames read as tens.
class _Counters extends StatefulWidget {
  const _Counters();

  @override
  State<_Counters> createState() => _CountersState();
}

class _CountersState extends State<_Counters> {
  static const _frames = 5;
  final _on = List<bool>.filled(_frames * 10, false);

  int get _count => _on.where((c) => c).length;

  void _set(int n) => setState(() {
        for (var i = 0; i < _on.length; i++) {
          _on[i] = i < n;
        }
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tens = _count ~/ 10;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(Strings.toolCountersHint, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          Strings.toolCount(_count, tens, _count % 10),
          key: const ValueKey('counters-count'),
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var f = 0; f < _frames; f++)
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outline, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var row = 0; row < 2; row++)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var col = 0; col < 5; col++)
                              () {
                                final i = f * 10 + row * 5 + col;
                                return GestureDetector(
                                  key: ValueKey('counter-$i'),
                                  onTap: () => setState(() => _on[i] = !_on[i]),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    margin: const EdgeInsets.all(1),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: scheme.outlineVariant),
                                      color: scheme.surface,
                                    ),
                                    alignment: Alignment.center,
                                    child: _on[i]
                                        ? Container(
                                            width: 20,
                                            height: 20,
                                            decoration: BoxDecoration(
                                              color: row == 0 ? const Color(0xFFE5534B) : const Color(0xFF4A90D9),
                                              shape: BoxShape.circle,
                                            ),
                                          )
                                        : null,
                                  ),
                                );
                              }(),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            OutlinedButton(onPressed: _count == 0 ? null : () => _set(_count - 1), child: const Text('− 1')),
            OutlinedButton(key: const ValueKey('counters-plus'), onPressed: _count == _on.length ? null : () => _set(_count + 1), child: const Text('+ 1')),
            OutlinedButton(onPressed: _count + 10 > _on.length ? null : () => _set(_count + 10), child: const Text('+ 10')),
            TextButton(onPressed: () => _set(0), child: const Text(Strings.toolClear)),
          ],
        ),
      ],
    );
  }
}

/// A number line from −20 to 20. The marker hops by the step chosen, to the right or the left, and the
/// hops are drawn as arcs, so adding and taking away, also with negatives, are seen as moving.
class _NumberLine extends StatefulWidget {
  const _NumberLine();

  @override
  State<_NumberLine> createState() => _NumberLineState();
}

class _NumberLineState extends State<_NumberLine> {
  static const _low = -20;
  static const _high = 20;
  int _at = 0;
  int _step = 1;
  final _hops = <(int, int)>[];

  void _hop(int by) {
    final to = (_at + by).clamp(_low, _high);
    if (to == _at) {
      return;
    }
    setState(() {
      _hops.add((_at, to));
      if (_hops.length > 8) {
        _hops.removeAt(0);
      }
      _at = to;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(Strings.toolLineHint, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(Strings.toolLineAt(_at), key: const ValueKey('line-at'), style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            height: 110,
            child: CustomPaint(
              painter: _LinePainter(low: _low, high: _high, at: _at, hops: _hops, color: scheme.primary, ink: scheme.onSurface),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('1')),
              ButtonSegment(value: 2, label: Text('2')),
              ButtonSegment(value: 5, label: Text('5')),
              ButtonSegment(value: 10, label: Text('10')),
            ],
            selected: {_step},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _step = s.first),
          ),
        ),
        const SizedBox(height: 10),
        // Left is smaller and right is bigger on the line, also in a Hebrew screen.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _hop(-_step),
                icon: const Icon(Icons.arrow_back),
                label: Text('− $_step'),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                key: const ValueKey('line-right'),
                onPressed: () => _hop(_step),
                icon: const Icon(Icons.arrow_forward),
                label: Text('+ $_step'),
              ),
            ],
          ),
        ),
        Center(
          child: TextButton(
            onPressed: () => setState(() {
              _at = 0;
              _hops.clear();
            }),
            child: const Text(Strings.toolClear),
          ),
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.low,
    required this.high,
    required this.at,
    required this.hops,
    required this.color,
    required this.ink,
  });

  final int low;
  final int high;
  final int at;
  final List<(int, int)> hops;
  final Color color;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 34;
    final unit = (size.width - 20) / (high - low);
    double x(int v) => 10 + (v - low) * unit;
    final line = Paint()
      ..color = ink
      ..strokeWidth = 2;
    canvas.drawLine(Offset(x(low), y), Offset(x(high), y), line);
    for (var v = low; v <= high; v++) {
      final big = v % 5 == 0;
      canvas.drawLine(Offset(x(v), y - (big ? 8 : 4)), Offset(x(v), y + (big ? 8 : 4)), line);
      if (big) {
        final label = TextPainter(
          text: TextSpan(text: '$v', style: TextStyle(color: v == 0 ? color : ink, fontSize: 12, fontWeight: v == 0 ? FontWeight.bold : null)),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(canvas, Offset(x(v) - label.width / 2, y + 10));
      }
    }
    final arc = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final (from, to) in hops) {
      final path = Path()
        ..moveTo(x(from), y)
        ..quadraticBezierTo((x(from) + x(to)) / 2, y - 26 - (to - from).abs() * 1.2, x(to), y);
      canvas.drawPath(path, arc);
    }
    canvas.drawCircle(Offset(x(at), y), 9, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}

/// A fraction bar: choose how many equal parts, and tap parts to colour them.
class _FractionBar extends StatefulWidget {
  const _FractionBar();

  @override
  State<_FractionBar> createState() => _FractionBarState();
}

class _FractionBarState extends State<_FractionBar> {
  int _parts = 4;
  final _filled = <int>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(Strings.toolBarHint, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          '${_filled.length}/$_parts',
          key: const ValueKey('bar-fraction'),
          textDirection: TextDirection.ltr,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Directionality(
          textDirection: TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, box) {
              final cell = (box.maxWidth - 4) / _parts;
              return Container(
                decoration: BoxDecoration(border: Border.all(color: scheme.outline, width: 2)),
                child: Row(
                  children: [
                    for (var i = 0; i < _parts; i++)
                      GestureDetector(
                        key: ValueKey('bar-part-$i'),
                        onTap: () => setState(() => _filled.contains(i) ? _filled.remove(i) : _filled.add(i)),
                        child: Container(
                          width: cell,
                          height: 54,
                          decoration: BoxDecoration(
                            color: _filled.contains(i) ? const Color(0xFFE58FB9) : scheme.surface,
                            border: Border(right: i < _parts - 1 ? BorderSide(color: scheme.outlineVariant) : BorderSide.none),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Text(Strings.toolBarParts(_parts), style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        Slider(
          value: _parts.toDouble(),
          min: 1,
          max: 12,
          divisions: 11,
          label: '$_parts',
          onChanged: (v) => setState(() {
            _parts = v.round();
            _filled.removeWhere((i) => i >= _parts);
          }),
        ),
      ],
    );
  }
}
