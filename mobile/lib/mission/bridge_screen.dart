import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../home/landscape.dart' show Clocked;
import '../home/look.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import 'bridge.dart';
import 'bridge_painter.dart';

const _ink = Color(0xFF2A1E5C), _yellow = Color(0xFFFFC53D), _violet = Color(0xFF5B2BC4);

/// The mission of the bridge that collapsed. What the child does is what happens: a short plank does not reach, a long
/// one does not go in, and every exact repair carries Pip over. Nothing is timed, counted or called a mistake.
class BridgeScreen extends StatefulWidget {
  const BridgeScreen({super.key});

  @override
  State<BridgeScreen> createState() => _BridgeScreenState();
}

class _BridgeScreenState extends State<BridgeScreen> with SingleTickerProviderStateMixin, Clocked {
  var _mission = BridgeMission();
  var _walk = const Walk(Walk.home, Walk.home, 0);
  final _scroll = ScrollController();
  final _hintKey = GlobalKey();

  /// What happened last, when it says more than the step itself does.
  String? _just;

  /// The hint that is open: 0 is none.
  int _hint = 0;
  String? _word, _moved;
  double _movedAt = 0;
  bool _hebrew = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The step as the child meets it. The hints belong to it.
  String get _stage => switch (_mission.step) {
        BridgeStep.fell => _mission.tried ? 'short' : 'fell',
        BridgeStep.compare => _mission.learned
            ? 'learned'
            : _mission.cut.length < 2
                ? 'cut'
                : _mission.beside.length < 2
                    ? 'beside'
                    : 'which',
        BridgeStep.take => 'take',
        BridgeStep.repair => _mission.gap == 0 ? 'full' : 'repair',
        BridgeStep.crossed => 'crossed',
      };

  String get _task => switch (_just ?? _stage) {
        'fell' => Strings.bridgeFell,
        'short' => Strings.bridgeNoReach,
        'cut' => Strings.bridgeCut,
        'beside' => Strings.bridgeBeside,
        'which' => Strings.bridgeWhich,
        'shorter' => Strings.bridgeShorter,
        'learned' => Strings.bridgeLearned,
        'take' => Strings.bridgeTake,
        'stays' => Strings.bridgeStays,
        'more' => Strings.bridgeMore,
        'still' => Strings.bridgeStill,
        'long' => Strings.bridgeTooLong,
        'full' => Strings.bridgeFull,
        'crossed' => Strings.bridgeCrossed,
        _ => Strings.bridgeRepair,
      };

  /// The one thing to do now.
  String get _do {
    int other(Set<int> done) => done.contains(BridgeMission.blue) ? BridgeMission.green : BridgeMission.blue;
    final m = _mission;
    return Strings.bridgeDo[switch (_stage) {
      'cut' when m.cut.isNotEmpty => 'cut-${other(m.cut)}',
      'beside' when m.beside.isNotEmpty => 'beside-${other(m.beside)}',
      'repair' when _just == 'long' => 'long',
      'repair' when m.saw == 1 => 'saw',
      final stage => stage,
    }]!;
  }

  /// Where the hand points. It shows how a thing is done the first time, and never which one is asked for.
  Offset? _handAt(BridgePlan p) {
    final m = _mission;
    return switch (_stage) {
      'fell' => Offset(p.left + Walk.home * p.unit, p.road - p.hero * 0.35),
      'cut' => p.row(m.cut.contains(BridgeMission.blue) ? BridgeMission.green : BridgeMission.blue, 1).center,
      'beside' => p.row(m.beside.contains(BridgeMission.blue) ? BridgeMission.green : BridgeMission.blue, 1).center,
      'repair' when m.saw > 1 && m.added.isEmpty && _just == null => p.onBench(m.saw, m.saw ~/ 2).center,
      _ => null,
    };
  }

  (String, String) get _says => Strings.bridgeSays[_just == 'still' ? 'more' : _just ?? _stage]!;

  /// What is left of the gap is another question than the whole of it.
  List<String> get _hints => _stage == 'repair' && _mission.added.isNotEmpty ? Strings.bridgeRest(_mission.gap) : Strings.bridgeHints[_stage]!;

  void _go(double to) {
    final now = clock.value;
    _walk = Walk(moves ? _walk.at(now) : _walk.to, to, now);
  }

  void _drop(String key) {
    _moved = key;
    _movedAt = clock.value;
  }

  /// Every touch goes through here, so what Pip says and the hints always fit what is seen.
  void _act(String? Function() what) {
    final stage = (_stage, _mission.length);
    setState(() {
      _just = what();
      _word = null;
      _hebrew = false;
      if ((_stage, _mission.length) != stage) {
        _hint = 0;
      }
      if (_mission.misses >= 2 && _hint == 0) {
        _hint = 1;
        _mission.misses = 0;
      }
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    if (_hint > 0) {
      _showHint();
    }
  }

  /// On a small phone a hint opens below what is seen, so it is brought up.
  void _showHint() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final at = _hintKey.currentContext;
        if (at != null && at.mounted) {
          Scrollable.ensureVisible(at, alignment: 1, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
        }
      });

  void _help() {
    setState(() => _hint = _hint % _hints.length + 1);
    _showHint();
  }

  void _cross() => _act(() {
        final move = _mission.cross();
        if (move == BridgeMove.done) {
          Sfx.fanfare();
          _go(Walk.beside);
          return null;
        }
        Sfx.tip();
        _go(_mission.length - 0.7);
        return _mission.step == BridgeStep.repair ? 'still' : null;
      });

  void _next() => _act(() {
        if (_mission.next()) {
          Sfx.whoosh();
          _walk = Walk(Walk.home, Walk.home, clock.value);
        }
        return null;
      });

  void _touch(int part) => _act(() {
        final move = _mission.touch(part);
        switch (move) {
          case BridgeMove.done:
            _mission.learned ? Sfx.success() : Sfx.drop();
            if (_mission.beside.contains(part) && _mission.given == null) {
              _drop('side-$part');
            }
          case BridgeMove.tooShort:
            Sfx.tip();
            return 'shorter';
          default:
        }
        return null;
      });

  void _lift(int index) => _act(() {
        final move = _mission.lift(index);
        if (move == BridgeMove.done) {
          Sfx.drop();
          _go(Walk.home);
          return _mission.step == BridgeStep.repair && _mission.added.isNotEmpty ? 'more' : null;
        }
        Sfx.tip();
        return _mission.step == BridgeStep.take ? 'stays' : null;
      });

  void _sawInto(int parts) => _act(() {
        Sfx.pick();
        _mission.sawInto(parts);
        return null;
      });

  void _lay() => _act(() {
        switch (_mission.lay()) {
          case BridgeMove.tooLong:
            Sfx.tip();
            _drop('over');
            return 'long';
          case BridgeMove.done:
            _mission.gap == 0 ? Sfx.success() : Sfx.drop();
            _drop('laid-${_mission.laid.length - 1}');
            return _mission.gap == 0 ? null : 'more';
          default:
            return null;
        }
      });

  void _again() => _act(() {
        _mission = BridgeMission();
        _walk = Walk(Walk.home, Walk.home, clock.value);
        return null;
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF3EEFF),
        appBar: AppBar(
          toolbarHeight: 48,
          titleSpacing: 8,
          scrolledUnderElevation: 0,
          backgroundColor: const Color(0xFFF3EEFF),
          foregroundColor: _ink,
          title: Text(Strings.bridgeTitle, style: play(20, color: _ink)),
          actions: [
            IconButton(
              tooltip: Sfx.muted ? Strings.soundOn : Strings.soundOff,
              icon: Icon(Sfx.muted ? Icons.volume_off_outlined : Icons.volume_up_outlined),
              onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
            ),
            IconButton(key: const ValueKey('calm-break'), tooltip: Strings.breakLabel, icon: const Icon(Icons.self_improvement), onPressed: () => CalmBreakScreen.open(context)),
            const CrisisButton(),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              // Side by side when the window is wide, and one over the other on a phone.
              if (w > h * 1.15 && w > 640) {
                return Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    Expanded(child: Column(children: [_now(), Expanded(child: _scene())])),
                    SizedBox(width: (w * 0.36).clamp(300.0, 460.0), child: _panel()),
                  ],
                );
              }
              return Column(
                children: [
                  _now(),
                  SizedBox(height: math.max(math.min(240, h * 0.45), h * 0.42), child: _scene()),
                  Expanded(child: _panel()),
                ],
              );
            },
          ),
        ),
      );

  /// What to do now, over the picture, where the eyes already are.
  Widget _now() => Container(
        width: double.infinity,
        color: _ink,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Semantics(
          liveRegion: true,
          child: Text(_do, key: const ValueKey('bridge-do'), textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: play(MediaQuery.sizeOf(context).width < 640 ? 19 : 25, color: const Color(0xFFFFE27A), height: 1.2)),
        ),
      );

  /// The world itself. It is drawn from left to right, like the numbers.
  Widget _scene() => Directionality(
        textDirection: TextDirection.ltr,
        child: LayoutBuilder(
          builder: (context, box) {
            final plan = BridgePlan(box.biggest, _mission.step);
            return Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: BridgePainter(mission: _mission, clock: clock, walk: _walk, moves: moves, moved: _moved, movedAt: _movedAt, cue: _hint > 1),
                    ),
                  ),
                ),
                ..._hits(plan),
                if (_stage == 'repair')
                  Positioned(left: 0, right: 0, bottom: 4, height: plan.size.height - plan.onBench(1, 0).bottom - 8, child: Center(child: _saws()))
                // The way on is in the picture too, big, and away from Pip at the table.
                else if (_button)
                  Positioned(
                    left: plan.left,
                    right: _stage == 'learned' ? plan.size.width * 0.36 : plan.left,
                    bottom: 4,
                    height: _stage == 'full' ? plan.size.height - plan.onBench(1, 0).bottom - 8 : math.max(52, plan.size.height * 0.2),
                    child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Directionality(textDirection: TextDirection.rtl, child: _main()))),
                  ),
                if (_handAt(plan) case final Offset at) _hand(at),
              ],
            );
          },
        ),
      );

  /// A hand that taps where a touch does something.
  Widget _hand(Offset at) => Positioned(
        left: at.dx - 8,
        top: at.dy - 4,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: ValueListenableBuilder(
              valueListenable: clock,
              builder: (context, t, child) => Transform.translate(offset: Offset(0, moves ? 7 * math.sin(t * 5).abs() : 0), child: child),
              child: const Text('👆', key: ValueKey('bridge-hand'), style: TextStyle(fontSize: 44, height: 1, shadows: [Shadow(color: Colors.black54, blurRadius: 8)])),
            ),
          ),
        ),
      );

  List<Widget> _hits(BridgePlan p) {
    final m = _mission;
    return [
      // Pip, the planks and what is missing: whichever is touched, he tries to cross.
      if (_stage == 'fell' || _stage == 'full')
        _hit('pip', Rect.fromLTRB(0, p.road - p.hero * 1.2, p.from(BridgeMission.whole, 0).left, p.road + p.thick), Strings.bridgeCross, _cross, down: false)
      // While the gap is being filled Pip can be sent to try, and the planks keep their own touch.
      else if (_stage == 'repair')
        _hit('pip', Rect.fromLTRB(0, p.road - p.hero * 1.2, p.left, p.road), Strings.bridgeCross, _cross, down: false),
      if (m.step == BridgeStep.compare && !m.learned)
        for (final part in const [BridgeMission.blue, BridgeMission.green])
          if (m.cut.length < 2) ...[
            if (!m.cut.contains(part))
              _hit('cut-$part', p.row(part).expandToInclude(p.row(part, BridgeMission.whole ~/ part - 1)), Strings.bridgeSawInto(BridgeMission.whole ~/ part), () => _touch(part)),
          ] else if (m.beside.length < 2) ...[
            if (!m.beside.contains(part))
              for (var i = 0; i < BridgeMission.whole ~/ part; i++) _hit('part-$part-$i', p.row(part, i), Strings.bridgeColors[part]!, () => _touch(part), drag: (part, part == BridgeMission.blue ? plankBlue : plankGreen)),
          ] else
            _hit('side-$part', p.side(part), Strings.bridgeColors[part]!, () => _touch(part), drag: (part, part == BridgeMission.blue ? plankBlue : plankGreen), up: part == BridgeMission.blue, down: part == BridgeMission.green),
      if (m.step == BridgeStep.take || m.step == BridgeStep.repair)
        for (var i = m.step == BridgeStep.take ? 0 : m.kept; i < m.laid.length; i++)
          _hit('laid-$i', p.onBridge(m.laid, i), m.step == BridgeStep.take ? Strings.bridgeColors[m.laid[i]]! : Strings.bridgeParts[m.laid[i]]!, () => _lift(i), drag: (m.laid[i], plankColor(i, m.kept, m.laid[i]))),
      if (m.step == BridgeStep.repair && m.saw > 1 && m.gap > 0)
        for (var i = 0; i < m.saw; i++) _hit('bench-$i', p.onBench(m.saw, i), Strings.bridgeParts[BridgeMission.whole ~/ m.saw]!, _lay, drag: (BridgeMission.whole ~/ m.saw, plankWood), down: false),
    ];
  }

  /// A plank that can be touched, dragged, or reached with the keyboard. All three do the same.
  Widget _hit(String id, Rect r, String label, VoidCallback act, {(int, Color)? drag, bool up = true, bool down = true}) {
    final more = math.max(0.0, (46 - r.height) / 2);
    final touch = Material(
      type: MaterialType.transparency,
      child: InkWell(key: ValueKey(id), onTap: act, borderRadius: BorderRadius.circular(8), focusColor: const Color(0x66FFC53D), child: Semantics(label: label, button: true, child: const SizedBox.expand())),
    );
    return Positioned.fromRect(
      rect: Rect.fromLTRB(r.left, r.top - (up ? more : 0), r.right, r.bottom + (down ? more : 0)),
      child: drag == null
          ? touch
          : LayoutBuilder(
              builder: (context, _) => Draggable<int>(
                data: drag.$1,
                feedback: CustomPaint(size: r.size, painter: _Plank(drag.$1, drag.$2)),
                // Carried away by more than its own thickness, it was meant.
                onDragEnd: (end) {
                  final box = context.findRenderObject() as RenderBox?;
                  if (box != null && box.attached && (end.offset - box.localToGlobal(Offset.zero)).distance > r.height) {
                    act();
                  }
                },
                child: touch,
              ),
            ),
    );
  }

  Widget _saws() => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            const Text('✂️', style: TextStyle(fontSize: 22)),
            for (final n in BridgeMission.cuts)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Semantics(
                  label: Strings.bridgeSawInto(n),
                  selected: _mission.saw == n,
                  excludeSemantics: true,
                  button: true,
                  onTap: () => _sawInto(n),
                  child: FilledButton(
                    key: ValueKey('saw-$n'),
                    onPressed: () => _sawInto(n),
                    style: FilledButton.styleFrom(
                      backgroundColor: _mission.saw == n ? _yellow : Colors.white,
                      foregroundColor: _ink,
                      minimumSize: const Size(52, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text('$n', style: play(20, color: _ink)),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _panel() {
    final (english, hebrew) = _says;
    return Column(
      children: [
        Expanded(
          child: Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _bubble(english, hebrew),
                  const SizedBox(height: 10),
                  Semantics(liveRegion: true, child: Text(_task, key: const ValueKey('bridge-task'), style: play(19, color: _ink, weight: 500, height: 1.35))),
                  if (_hint > 0) ...[const SizedBox(height: 10), KeyedSubtree(key: _hintKey, child: _hintBox())],
                  if (_mission.step == BridgeStep.crossed) ..._ways(),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Row(
            children: [
              FilledButton.icon(
                key: const ValueKey('bridge-help'),
                onPressed: _help,
                style: FilledButton.styleFrom(backgroundColor: _yellow, foregroundColor: const Color(0xFF2A1700), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(Strings.bridgeHelp, style: play(17, color: const Color(0xFF2A1700))),
              ),
              const SizedBox(width: 10),
              Expanded(child: _stage == 'repair' ? _main() : const SizedBox(height: 48)),
            ],
          ),
        ),
      ],
    );
  }

  bool get _button => !const ['cut', 'beside', 'which', 'take'].contains(_stage);

  Widget _main() {
    final (String id, String label, VoidCallback act) = switch (_stage) {
      'fell' || 'repair' || 'full' => ('bridge-cross', Strings.bridgeCross, _cross),
      'short' => ('bridge-next', Strings.bridgeToTable, _next),
      'learned' => ('bridge-next', Strings.bridgeBack, _next),
      'crossed' => ('bridge-again', Strings.bridgeAgain, _again),
      _ => throw StateError('no button'),
    };
    return FilledButton(
            key: ValueKey(id),
            onPressed: act,
            style: FilledButton.styleFrom(backgroundColor: _stage == 'repair' ? const Color(0xFF8E7BC4) : _violet, foregroundColor: Colors.white, elevation: _stage == 'repair' ? 0 : 8, padding: EdgeInsets.symmetric(horizontal: _stage == 'repair' ? 12 : 30, vertical: 14)),
            child: Text(label, style: play(_stage == 'repair' ? 17 : 21, color: Colors.white), textAlign: TextAlign.center),
          );
  }

  Widget _hintBox() => Container(
        key: const ValueKey('bridge-hint'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFF3CF), borderRadius: BorderRadius.circular(16), border: Border.all(color: _yellow, width: 2)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Strings.bridgeHelpAt(_hint, _hints.length), style: play(14, color: const Color(0xFF7A5200))),
            Text(_hints[_hint - 1], style: play(17, color: const Color(0xFF3A2A00), weight: 500, height: 1.35)),
          ],
        ),
      );

  void _say(String english) => readLines([SpokenLine(english, 'en-US')]);

  static String _plain(String marked) => marked.replaceAll(RegExp(r'[\[\]]'), '');

  /// What Pip says, in English. Each word with a line under it opens its picture, its sound and its Hebrew.
  Widget _bubble(String english, String hebrew) {
    final style = play(20, color: _ink, weight: 500, height: 1.3);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFD9CCF7), width: 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // A mark after a word stays with the word.
                for (final bit in RegExp(r'\[([^\]]+)\]([.,!?]?)|[^\s\[]+').allMatches(english))
                  if (bit[1] case final String word)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: InkWell(
                            key: ValueKey('word-${word.toLowerCase()}-${bit.start}'),
                            onTap: () {
                              setState(() => _word = word.toLowerCase());
                              _say(word);
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Text(word, style: style.copyWith(color: _violet, decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted, decorationColor: _violet)),
                            ),
                          ),
                        ),
                        Text('${bit[2]} ', style: style),
                      ],
                    )
                  else
                    Text('${bit[0]} ', style: style),
              ],
            ),
          ),
          if (_word case final String word) _wordCard(word),
          if (_hebrew) Padding(padding: const EdgeInsets.only(top: 4), child: Text(hebrew, key: const ValueKey('bridge-hebrew'), style: play(17, color: const Color(0xFF51458A), weight: 500))),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(Strings.bridgePip, style: play(14, color: const Color(0xFF6B5FA0))),
              if (Speaker.available) TextButton.icon(key: const ValueKey('bridge-listen'), onPressed: () => _say(_plain(english)), icon: const Icon(Icons.volume_up_outlined, size: 20), label: const Text(Strings.bridgeListen)),
              TextButton(key: const ValueKey('bridge-in-hebrew'), onPressed: () => setState(() => _hebrew = !_hebrew), child: const Text(Strings.bridgeInHebrew)),
            ],
          ),
          if (_stage == 'fell' && _word == null) Text(Strings.bridgeWordHow, style: play(14, color: const Color(0xFF6B5FA0), weight: 500)),
        ],
      ),
    );
  }

  Widget _wordCard(String word) {
    final (hebrew, picture) = Strings.bridgeWords[word]!;
    return Container(
      key: const ValueKey('word-card'),
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: const Color(0xFFEDE6FF), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          picture is int ? CustomPaint(size: const Size(110, 30), painter: _PartOf(picture)) : Text('$picture', style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(word, textDirection: TextDirection.ltr, style: play(18, color: _violet)),
                Text(hebrew, style: play(17, color: _ink, weight: 500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _ways() => [
        const SizedBox(height: 8),
        // What was built, as it is written at school.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (i, n) in _mission.laid.indexed) ...[
                if (i > 0) Text(' + ', style: play(20, color: _ink)),
                _Fraction(n, color: const [plankRed, plankBlue].elementAtOrNull(i) ?? const Color(0xFF8A5200)),
              ],
              Text(' = 1', style: play(22, color: _ink)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(Strings.bridgeOtherWays, style: play(17, color: _ink, weight: 500)),
        for (final (i, way) in _mission.otherWays.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton(
              key: ValueKey('way-$i'),
              onPressed: () => _act(() {
                Sfx.drop();
                _mission.show(way);
                return null;
              }),
              style: OutlinedButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    for (final (i, n) in way.indexed) ...[
                      if (i > 0) Text(' + ', style: play(18, color: _ink)),
                      _Fraction(n, color: const Color(0xFF8A5200)),
                    ],
                    Text(' = ', style: play(18, color: _ink)),
                    const _Fraction(BridgeMission.missing, color: _ink),
                  ],
                ),
              ),
            ),
          ),
      ];
}

class _Fraction extends StatelessWidget {
  const _Fraction(this.part, {required this.color});

  final int part;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: Strings.bridgeParts[part],
        child: CustomPaint(size: const Size(26, 46), painter: _FractionPainter(part, color)),
      );
}

class _FractionPainter extends CustomPainter {
  const _FractionPainter(this.part, this.color);

  final int part;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintFraction(canvas, part, size.center(Offset.zero), 20, color);

  @override
  bool shouldRepaint(_FractionPainter old) => old.part != part || old.color != color;
}

class _Plank extends CustomPainter {
  const _Plank(this.part, this.color);

  final int part;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintPlank(canvas, Offset.zero & size, part, color);

  @override
  bool shouldRepaint(_Plank old) => false;
}

/// One part of a plank, among all the parts it was cut into.
class _PartOf extends CustomPainter {
  const _PartOf(this.part);

  final int part;

  @override
  void paint(Canvas canvas, Size size) {
    final many = BridgeMission.whole ~/ part, wide = size.width / many;
    for (var i = 0; i < many; i++) {
      paintPlank(canvas, Rect.fromLTWH(i * wide, 0, wide, size.height - 4), part, i == 0 ? plankWood : const Color(0xFFCFC4E8), label: false);
    }
  }

  @override
  bool shouldRepaint(_PartOf old) => old.part != part;
}

/// The way in, on the page of the games: the bridge as it is found.
class BridgeDoorCard extends StatefulWidget {
  const BridgeDoorCard({super.key});

  @override
  State<BridgeDoorCard> createState() => _BridgeDoorCardState();
}

class _BridgeDoorCardState extends State<BridgeDoorCard> with SingleTickerProviderStateMixin, Clocked {
  final _mission = BridgeMission();

  void _open() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BridgeScreen()));

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        elevation: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: InkWell(
          onTap: _open,
          child: Column(
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: RepaintBoundary(child: CustomPaint(painter: BridgePainter(mission: _mission, clock: clock, walk: const Walk(Walk.home, Walk.home, 0), moves: moves))),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B6E8C), Color(0xFF123F6B)])),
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
                          Text(Strings.bridgeTitle, style: play(28, color: Colors.white, height: 1.1)),
                          const SizedBox(height: 4),
                          Text(Strings.bridgeCardBody, style: play(16, color: const Color(0xFFE0F2FF), weight: 500, height: 1.35)),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('bridge-open'),
                      onPressed: _open,
                      style: FilledButton.styleFrom(backgroundColor: _yellow, foregroundColor: const Color(0xFF2A1700), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
                      icon: const Icon(Icons.handyman_rounded),
                      label: Text(Strings.bridgeOpen, style: play(19, color: const Color(0xFF2A1700))),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
