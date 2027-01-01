import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/errors.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/reading_text.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';
import '../widgets/visuals.dart';
import 'explain_dialogue.dart';
import 'help_ladder.dart';
import 'tools_sheet.dart';

/// Opening a treat of the studio: one question of the learner's class, about what is done here.
///
/// Nothing is marked wrong and nothing is timed. Talking the solution through to its end opens the treat too,
/// so it never waits behind a question that is too hard.
class StudioQuestion extends StatefulWidget {
  const StudioQuestion({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    required this.name,
    required this.why,
    required this.draw,
    required this.customer,
    required this.clock,
    required this.onOpened,
    required this.onDone,
    required this.onLater,
  });

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  /// The treat, by name, and what is done here to open it.
  final String name;
  final String why;

  /// Draws one of the three things that wait inside, around 0,0, about 80 high.
  final void Function(Canvas canvas, int index, double t) draw;
  final ShopCustomer customer;
  final ValueNotifier<double> clock;

  /// The treat has just opened.
  final VoidCallback onOpened;

  /// The learner goes on to use it.
  final VoidCallback onDone;
  final VoidCallback onLater;

  @override
  State<StudioQuestion> createState() => _StudioQuestionState();
}

class _StudioQuestionState extends State<StudioQuestion> {
  final _answer = TextEditingController();
  PracticeCheck? _check;
  bool _busy = false;
  bool _open = false;
  bool _showHow = false;
  int _revealed = 1;

  @override
  void initState() {
    super.initState();
    if (Support.on(Support.readAloud)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          readLines(_says, context: context);
        }
      });
    }
  }

  @override
  void dispose() {
    Speaker.stop();
    _answer.dispose();
    super.dispose();
  }

  List<SpokenLine> get _says => [SpokenLine(spokenSays(widget.customer.says), 'he-IL')];

  Future<void> _submit([String? chosen]) async {
    final text = (chosen ?? _answer.text).trim();
    if (text.isEmpty || _busy || _open) {
      return;
    }
    _answer.text = text;
    setState(() => _busy = true);
    try {
      final check = await widget.api.checkAnswer(widget.customer.question.id, text);
      if (!mounted) {
        return;
      }
      setState(() => _check = check);
      if (check.same) {
        _unlock(gotIt: !_showHow);
      } else if (check.hint != null && Support.on(Support.readAloud)) {
        readLines([SpokenLine(check.hint!, 'he-IL')], context: context);
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _how() async {
    try {
      final check = _check ?? await widget.api.checkAnswer(widget.customer.question.id, '');
      if (mounted) {
        setState(() {
          _check = check;
          _showHow = true;
        });
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    }
  }

  void _unlock({required bool gotIt}) {
    setState(() {
      _open = true;
      _showHow = false;
    });
    Sfx.unlock();
    widget.api.recordPractice(widget.child.id, widget.customer.subtopicId, gotIt: gotIt).catchError((_) {});
    widget.onOpened();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final customer = widget.customer;
    final check = _check;
    final choosing = Support.on(Support.chooseAnswers) && customer.question.options.isNotEmpty;
    final place = widget.world?.world ?? '';

    return Card(
      key: const ValueKey('studio-question'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TreatPicture(draw: widget.draw, open: _open, clock: widget.clock),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _open ? '${widget.name} ${Strings.studioSolved}' : widget.why,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  // What was worked out stays on the drawing while the treat opens.
                  if (_open) ...[
                    if (customer.question.picture case final picture?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Center(child: QuestionPicture(picture, key: const ValueKey('studio-picture'), height: 140, plate: true, answer: check?.answer)),
                      ),
                    Center(
                      child: FilledButton.icon(
                        key: const ValueKey('studio-go'),
                        onPressed: widget.onDone,
                        style: _big,
                        icon: const Text('✨', style: TextStyle(fontSize: 20)),
                        label: const Text(Strings.studioGo),
                      ),
                    ),
                  ] else ...[
                    ReadingText(customer.says, style: theme.textTheme.titleMedium?.copyWith(height: 1.5)),
                    if (customer.meaning case final meaning?) ...[
                      const SizedBox(height: 6),
                      ReadingText('🔎 $meaning', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                    Center(child: ReadAloudButton(lines: _says)),
                    if (customer.question.picture case final picture?)
                      Center(child: QuestionPicture(picture, key: const ValueKey('studio-picture'), height: 140, plate: true)),
                    if (Support.on(Support.tools))
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: () => openTools(context),
                          icon: const Text('🧮', style: TextStyle(fontSize: 18)),
                          label: const Text(Strings.toolsOpen),
                        ),
                      ),
                    const SizedBox(height: 8),
                    if (choosing)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final option in customer.question.options)
                            FilledButton.tonal(
                              key: ValueKey('studio-option-$option'),
                              onPressed: _busy ? null : () => _submit(option),
                              style: _big,
                              child: Text(option, textDirection: TextDirection.ltr, style: theme.textTheme.headlineSmall),
                            ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('studio-answer'),
                              controller: _answer,
                              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.headlineSmall,
                              decoration: InputDecoration(
                                hintText: Strings.shopAnswerHint,
                                filled: true,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                              ),
                              onChanged: (_) => setState(() => _check = _showHow ? _check : null),
                              onSubmitted: (_) => _submit(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            key: const ValueKey('studio-try'),
                            onPressed: _busy ? null : _submit,
                            style: _big,
                            icon: const Icon(Icons.key),
                            label: const Text(Strings.studioTry),
                          ),
                        ],
                      ),
                    if (check != null && !check.same && _answer.text.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(Strings.shopNotYet, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
                      if (check.hint != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ReadingText('💡 ${check.hint!}', style: theme.textTheme.bodyLarge),
                        ),
                    ],
                    if (_showHow && check != null) ...[
                      const SizedBox(height: 12),
                      ExplainDialogue(
                        steps: check.steps,
                        answer: check.answer,
                        revealed: _revealed,
                        onNext: () => setState(() => _revealed++),
                        asker: Voice(figure: figureOf(place, 3, '👧')),
                        helper: Voice(figure: figureOf(place, 0, '👩')),
                        picture: check.visual == null ? null : SolutionPicture(visual: check.visual!, world: widget.world),
                        onStuck: hasHelp(customer.question.id) ? () => showHelp(context, api: widget.api, questionId: customer.question.id) : null,
                      ),
                      // The solution was talked through: that opens the treat as well.
                      if (_revealed >= check.steps.length)
                        Center(
                          child: FilledButton.icon(
                            key: const ValueKey('studio-got-it'),
                            onPressed: () => _unlock(gotIt: false),
                            style: _big,
                            icon: const Icon(Icons.lock_open),
                            label: const Text(Strings.studioGotIt),
                          ),
                        ),
                    ],
                    const SizedBox(height: 4),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        if (!_showHow)
                          TextButton.icon(
                            key: const ValueKey('studio-how'),
                            onPressed: _how,
                            icon: const Icon(Icons.lightbulb_outline),
                            label: const Text(Strings.shopHow),
                          ),
                        TextButton(key: const ValueKey('studio-later'), onPressed: widget.onLater, child: const Text(Strings.studioLater)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static final _big = FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18));
}

/// What waits to be opened: three things of the treat over turning rays of light, behind a lock.
class _TreatPicture extends StatelessWidget {
  const _TreatPicture({required this.draw, required this.open, required this.clock});

  final void Function(Canvas canvas, int index, double t) draw;
  final bool open;
  final ValueNotifier<double> clock;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: 150,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _TreatPainter(draw, open, clock)),
              Align(
                alignment: const Alignment(0, 0.92),
                child: AnimatedScale(
                  scale: open ? 0 : 1,
                  duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 500),
                  curve: Curves.easeInBack,
                  child: const Text('🔒', style: TextStyle(fontSize: 30)),
                ),
              ),
            ],
          ),
        ),
      );
}

class _TreatPainter extends CustomPainter {
  _TreatPainter(this.draw, this.open, this.clock) : super(repaint: clock);

  final void Function(Canvas canvas, int index, double t) draw;
  final bool open;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final all = Offset.zero & size;
    final center = size.center(Offset.zero);
    canvas.clipRect(all);
    canvas.drawRect(all, Paint()..shader = RadialGradient(colors: [open ? const Color(0xFFE84FA3) : const Color(0xFF8E2A6F), const Color(0xFF260C35)], radius: 1.3).createShader(all));
    for (var i = 0; i < 14; i++) {
      final from = i * math.pi / 7 + t * 0.25;
      canvas.drawPath(
        Path()..addPolygon([center, center + Offset.fromDirection(from, 500), center + Offset.fromDirection(from + math.pi / 16, 500)], true),
        Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: open ? 0.28 : 0.10),
      );
    }
    for (var i = 0; i < 3; i++) {
      final up = 6 * math.sin(t * 2 + i * 2);
      final at = center + Offset((i - 1) * 84, up - 6);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate((i - 1) * 0.16);
      draw(canvas, i, t);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TreatPainter old) => old.open != open;
}
