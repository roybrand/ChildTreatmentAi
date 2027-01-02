import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/models.dart';
import '../strings.dart';
import '../games/play_learning.dart';
import '../home/look.dart';

/// A fraction while it is written: some parts over how many there are. The digits come from the keyboard or from the
/// keys on the card, and both go through here.
class Written {
  String top = '', bottom = '';

  /// Whether the next digit goes under the line.
  bool low = false;

  static const longest = 2;

  bool get whole => top.isNotEmpty && bottom.isNotEmpty;
  int get some => int.tryParse(top) ?? 0;
  int get of => int.tryParse(bottom) ?? 0;
  String get _now => low ? bottom : top;
  set _now(String to) => low ? bottom = to : top = to;

  /// No number here starts with a zero.
  bool takes(int digit) => _now.length < longest && (digit > 0 || _now.isNotEmpty);

  void digit(int d) {
    if (takes(d)) {
      _now = '$_now$d';
    }
  }

  void erase() {
    if (_now.isNotEmpty) {
      _now = _now.substring(0, _now.length - 1);
    } else {
      low = false;
    }
  }
}

/// The digit of a key, from the row over the letters or from the side of the keyboard.
int? digitOf(KeyEvent event) {
  final i = _digits.indexWhere((d) => d.contains(event.logicalKey) || d.contains(event.physicalKey));
  return i < 0 ? null : i;
}

final _digits = <Set<KeyboardKey>>[
  {LogicalKeyboardKey.digit0, LogicalKeyboardKey.numpad0, PhysicalKeyboardKey.digit0},
  {LogicalKeyboardKey.digit1, LogicalKeyboardKey.numpad1, PhysicalKeyboardKey.digit1},
  {LogicalKeyboardKey.digit2, LogicalKeyboardKey.numpad2, PhysicalKeyboardKey.digit2},
  {LogicalKeyboardKey.digit3, LogicalKeyboardKey.numpad3, PhysicalKeyboardKey.digit3},
  {LogicalKeyboardKey.digit4, LogicalKeyboardKey.numpad4, PhysicalKeyboardKey.digit4},
  {LogicalKeyboardKey.digit5, LogicalKeyboardKey.numpad5, PhysicalKeyboardKey.digit5},
  {LogicalKeyboardKey.digit6, LogicalKeyboardKey.numpad6, PhysicalKeyboardKey.digit6},
  {LogicalKeyboardKey.digit7, LogicalKeyboardKey.numpad7, PhysicalKeyboardKey.digit7},
  {LogicalKeyboardKey.digit8, LogicalKeyboardKey.numpad8, PhysicalKeyboardKey.digit8},
  {LogicalKeyboardKey.digit9, LogicalKeyboardKey.numpad9, PhysicalKeyboardKey.digit9},
];

/// The line of a fraction. On a Hebrew keyboard the sign is on another key, so the place of the key counts too.
bool isLine(KeyEvent event) =>
    event.character == '/' || event.logicalKey == LogicalKeyboardKey.slash || event.logicalKey == LogicalKeyboardKey.numpadDivide || event.physicalKey == PhysicalKeyboardKey.slash;

/// Where the fraction is written. Beside it a small tank is cut and filled by what is written so far.
class WriteCard extends StatelessWidget {
  const WriteCard({super.key, required this.round, required this.among, required this.written, this.hint, required this.onChange, required this.onSend, required this.onClose, required this.onExplain});

  final PlayRound round;

  /// What the question compares, when it is written only in its answers.
  final List<String> among;
  final Written written;
  final String? hint;

  /// Something in [written] was changed here.
  final VoidCallback onChange;
  final VoidCallback onSend, onClose, onExplain;

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context), scheme = page.colorScheme, size = MediaQuery.sizeOf(context);
    final low = size.height < 560 && size.width > size.height;
    void change(VoidCallback what) {
      what();
      onChange();
    }

    Widget place(String text, String name, String words, bool under) {
      final here = written.low == under;
      return Semantics(
        button: true,
        label: '$words: ${text.isEmpty ? Strings.writeEmpty : text}',
        selected: here,
        excludeSemantics: true,
        child: InkWell(
          key: ValueKey('write-$name'),
          canRequestFocus: false,
          borderRadius: BorderRadius.circular(14),
          onTap: () => change(() => written.low = under),
          child: Container(
            width: 92,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: here ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: here ? scheme.primary : scheme.outlineVariant, width: here ? 3 : 1.5),
            ),
            child: Text(text.isEmpty ? '?' : text, textScaler: TextScaler.noScaling, style: play(34, color: text.isEmpty ? scheme.outline : here ? scheme.onPrimaryContainer : scheme.onSurface)),
          ),
        ),
      );
    }

    Widget says(String words, bool under) => SizedBox(
          height: 56,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(words, textAlign: TextAlign.end, style: page.textTheme.bodyMedium?.copyWith(height: 1.15, fontWeight: written.low == under ? FontWeight.w800 : FontWeight.w400)),
          ),
        );

    final fraction = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [says(Strings.writeTop, false), const SizedBox(height: 16), says(Strings.writeBottom, true)])),
        const SizedBox(width: 10),
        Column(
          children: [
            place(written.top, 'top', Strings.writeTop, false),
            Container(width: 92, height: 4, margin: const EdgeInsets.symmetric(vertical: 6), decoration: BoxDecoration(color: scheme.onSurface, borderRadius: BorderRadius.circular(2))),
            place(written.bottom, 'bottom', Strings.writeBottom, true),
          ],
        ),
        const SizedBox(width: 16),
        ExcludeSemantics(child: CustomPaint(key: const ValueKey('write-tank'), size: const Size(64, 128), painter: _SmallTank(written.some, written.of))),
      ],
    );

    // Six in a row, as large as a finger where there is room for it.
    final wide = low ? 56.0 : math.min(56.0, (math.min(size.width, 560) - 60) / 6 - 6);
    Widget button(String name, Widget child, VoidCallback? press, {String? says}) => Padding(
          padding: const EdgeInsets.all(3),
          child: Semantics(
            label: says,
            excludeSemantics: says != null,
            button: says != null,
            onTap: says != null ? press : null,
            child: FilledButton.tonal(
              key: ValueKey('write-$name'),
              style: FilledButton.styleFrom(fixedSize: Size(wide, 48), minimumSize: Size(wide, 48), tapTargetSize: MaterialTapTargetSize.shrinkWrap, padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: press,
              child: child,
            ),
          ),
        );
    Widget number(int d) => button('$d', Text('$d', textScaler: TextScaler.noScaling, style: play(24)), written.takes(d) ? () => change(() => written.digit(d)) : null);
    final erase = button('erase', const Icon(Icons.backspace_outlined), written.top.isEmpty && written.bottom.isEmpty ? null : () => change(written.erase), says: Strings.writeErase);
    final line = button('line', Text('/', textScaler: TextScaler.noScaling, style: play(24)), written.low ? null : () => change(() => written.low = true), says: Strings.writeNowBottom);
    final keys = low
        ? [for (final d in const [1, 2, 3]) number(d), erase, for (final d in const [4, 5, 6]) number(d), line, for (final d in const [7, 8, 9, 0]) number(d)]
        : [for (final d in const [1, 2, 3, 4, 5]) number(d), erase, for (final d in const [6, 7, 8, 9, 0]) number(d), line];
    // As on a telephone, from left to right.
    final pad = Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(width: (wide + 6) * (low ? 4 : 6) + 0.5, child: Wrap(alignment: WrapAlignment.center, children: keys)),
    );

    return Card(
      key: const ValueKey('quest-write'),
      margin: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(round.text, textAlign: TextAlign.center, style: (low ? page.textTheme.bodyMedium : page.textTheme.titleMedium)?.copyWith(height: 1.3)),
                  if (round.math case final line?) PlayLine(line, size: low ? 20 : 24),
                  if (among case [final a, ...final rest]) PlayLine([a, ...rest].join('   ?   '), size: low ? 20 : 24),
                  if (hint case final hint?) Padding(padding: const EdgeInsets.only(top: 4), child: Text('💡 $hint', textAlign: TextAlign.center, style: page.textTheme.bodyMedium?.copyWith(height: 1.3))),
                  const SizedBox(height: 10),
                  if (low)
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [Flexible(child: fraction), const SizedBox(width: 8), pad])
                  else ...[
                    fraction,
                    const SizedBox(height: 10),
                    pad,
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                // While one of the numbers is missing, the button leads to it.
                FilledButton(
                  key: const ValueKey('write-send'),
                  onPressed: written.whole
                      ? onSend
                      : written.top.isEmpty && written.bottom.isEmpty
                          ? null
                          : () => change(() => written.low = written.bottom.isEmpty),
                  child: Text(written.whole || written.top.isEmpty && written.bottom.isEmpty ? Strings.writeSend : written.bottom.isEmpty ? Strings.writeNowBottom : Strings.writeNowTop),
                ),
                FilledButton.tonalIcon(key: const ValueKey('write-how'), onPressed: onExplain, icon: const Icon(Icons.lightbulb_outline), label: Text(size.width < 400 ? Strings.writeHelp : Strings.shopHow)),
                IconButton(key: const ValueKey('write-close'), tooltip: Strings.writeClose, onPressed: onClose, icon: const Icon(Icons.close)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The tank of the gate, small: cut by the number under the line, and filled by the one over it.
class _SmallTank extends CustomPainter {
  const _SmallTank(this.some, this.of);

  final int some, of;

  @override
  void paint(Canvas canvas, Size size) {
    final glass = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white;
    canvas.drawRRect(glass, Paint()..color = const Color(0xFF1C1147));
    canvas.save();
    canvas.clipRRect(glass);
    if (of > 0) {
      final high = size.height * math.min(1, some / of);
      canvas.drawRect(Rect.fromLTRB(0, size.height - high, size.width, size.height), Paint()..color = const Color(0xFFFFB640));
      for (var i = 1; i < of && of <= 40; i++) {
        canvas.drawLine(Offset(0, size.height * i / of), Offset(size.width, size.height * i / of), line..strokeWidth = of > 20 ? 0.8 : 1.6);
      }
    }
    canvas.restore();
    canvas.drawRRect(
        glass,
        line
          ..strokeWidth = 3
          ..color = const Color(0xFF6A55B8));
  }

  @override
  bool shouldRepaint(_SmallTank old) => old.some != some || old.of != of;
}
