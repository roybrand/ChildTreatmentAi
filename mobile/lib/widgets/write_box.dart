import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import 'supports.dart';

/// Writing in English: a sentence from its words, or a word from its letters, by touching them in order. A piece that was
/// placed goes back with a touch. For the older classes a word is typed, unless the learner chose to choose and not to type.
class WriteBox extends StatefulWidget {
  const WriteBox({super.key, required this.task, required this.onSubmit, this.solved = false, this.busy = false});

  final WriteTask task;
  final ValueChanged<String> onSubmit;
  final bool solved;
  final bool busy;

  @override
  State<WriteBox> createState() => _WriteBoxState();
}

class _WriteBoxState extends State<WriteBox> {
  /// The places of the pieces that were chosen, in order.
  final _line = <int>[];
  final _typed = TextEditingController();

  bool get _letters => widget.task.kind == 'letters';
  bool get _typing => widget.task.typed && !Support.on(Support.chooseAnswers);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  String get _written => _typing ? _typed.text.trim() : _line.map((i) => widget.task.pieces[i]).join(_letters ? '' : ' ');

  void _send() {
    if (_written.isNotEmpty && !widget.solved && !widget.busy) {
      widget.onSubmit(_written);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final open = !widget.solved && !widget.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // English is written from the left, also on a page that reads from the right.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: widget.solved ? scheme.primary : scheme.outlineVariant, width: widget.solved ? 2 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.task.before case final before?) ...[
                  Text(before, key: const ValueKey('write-before'), textAlign: TextAlign.left, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 18, height: 1.6)),
                  const SizedBox(height: 8),
                ],
                if (_typing)
                  TextField(
                    key: const ValueKey('write-type'),
                    controller: _typed,
                    enabled: !widget.solved,
                    // The keyboard does not finish the word, since writing it is the practice.
                    autocorrect: false,
                    enableSuggestions: false,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _send(),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: _line.isEmpty
                        ? Center(
                            child: Text(
                              _letters ? Strings.writeLetters : Strings.writeWords,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          )
                        : Wrap(
                            spacing: _letters ? 4 : 8,
                            runSpacing: 8,
                            children: [
                              for (final (place, i) in _line.indexed)
                                _Piece(
                                  key: ValueKey('write-placed-$place'),
                                  text: widget.task.pieces[i],
                                  placed: true,
                                  onTap: open ? () => setState(() => _line.removeAt(place)) : null,
                                ),
                            ],
                          ),
                  ),
              ],
            ),
          ),
        ),
        if (!widget.solved) ...[
          if (!_typing) ...[
            const SizedBox(height: 14),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (final (i, piece) in widget.task.pieces.indexed)
                    // A piece that was taken keeps its place, so the others do not move under the finger.
                    Visibility.maintain(
                      visible: !_line.contains(i),
                      child: _Piece(key: ValueKey('write-piece-$i'), text: piece, onTap: open && !_line.contains(i) ? () => setState(() => _line.add(i)) : null),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (!_typing) ...[
                OutlinedButton(
                  key: const ValueKey('write-clear'),
                  onPressed: open && _line.isNotEmpty ? () => setState(_line.clear) : null,
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16)),
                  child: const Text(Strings.writeClear),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  key: const ValueKey('write-check'),
                  onPressed: open && _written.isNotEmpty ? _send : null,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: Text(Strings.practiceCheck, style: theme.textTheme.titleMedium?.copyWith(color: open && _written.isNotEmpty ? scheme.onPrimary : null)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({super.key, required this.text, required this.onTap, this.placed = false});

  final String text;
  final VoidCallback? onTap;
  final bool placed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton.tonal(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        backgroundColor: placed ? scheme.primaryContainer : scheme.secondaryContainer,
        foregroundColor: placed ? scheme.onPrimaryContainer : scheme.onSecondaryContainer,
        disabledBackgroundColor: placed ? scheme.primaryContainer : null,
        disabledForegroundColor: placed ? scheme.onPrimaryContainer : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
    );
  }
}
