import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/lab_art.dart';
import '../games/nail_art.dart';
import '../games/play_learning.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/sparkles.dart';
import '../widgets/speaker.dart';
import '../widgets/studio_parts.dart';
import '../widgets/supports.dart';
import 'nail_studio_screen.dart';

const _night = Color(0xFF1B0F47);

/// Runs a scene while things may move, for the lab, for trying what was made, and for the door.
mixin _Moving<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final Ticker _ticker = createTicker(_onFrame);
  final clock = ValueNotifier(0.0);
  Duration _last = Duration.zero;

  bool get moves => Scene.animate && mounted && !MediaQuery.of(context).disableAnimations;

  void step(double dt);

  void _onFrame(Duration elapsed) {
    final dt = math.min(0.05, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    clock.value += dt;
    step(dt);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!moves && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    super.dispose();
  }
}

/// The lab of the nail studio: the learner makes a polish, a nail gel, a bubble bath or a perfume.
///
/// Mathematics is the recipe. The amount of each ingredient is worked out and measured in a glass, or, in English,
/// the recipe is read. Every ingredient that is right brings a choice: the first colour, the second one that it
/// mixes with, and what is sprinkled on top. Then the pot is stirred, and what comes out is kept and can be used.
/// Nothing is timed or counted, and an amount that is not the one brings what it would mean.
class LabScreen extends StatefulWidget {
  const LabScreen({super.key, required this.api, required this.child, required this.world});

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  @override
  State<LabScreen> createState() => _LabScreenState();
}

/// Three ingredients make one thing.
const _parts = 3;

class _LabScreenState extends State<LabScreen> with SingleTickerProviderStateMixin, _Moving {
  final _scene = LabScene();
  late final _sparks = Sparkles(moves: () => moves);
  final _screenKey = GlobalKey();
  final _tableKey = GlobalKey();
  late final _play = PlayLearning(widget.api, widget.child.id, 'lab')..addListener(_onPlay);
  PlayRound? _roundOf;

  List<LabMix> _shelf = const [];
  int? _kind;
  int? _first;
  int? _second;
  int? _topping;

  /// How far the pot was stirred, from 0 to 1. Null before the time comes.
  double? _stirred;
  Offset? _lastSpoon;
  double _lastSound = 0;

  /// What was just made, and whether its colour is new here.
  LabMix? _made;
  bool _newColor = false;
  bool _saved = true;

  /// What the last two colours became.
  String? _say;

  @override
  void initState() {
    super.initState();
    _play.load();
    widget.api.labShelf(widget.child.id).then((shelf) {
      if (mounted) {
        setState(() => _shelf = [..._shelf, ...shelf]);
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _play.dispose();
    _scene.dispose();
    _sparks.dispose();
    Speaker.stop();
    super.dispose();
  }

  @override
  void step(double dt) {
    _scene.step(dt);
    _sparks.step(dt);
  }

  void _show() {
    if (!moves) {
      _scene.settle();
    }
  }

  Offset _onScreen(Offset board) {
    final table = _tableKey.currentContext?.findRenderObject() as RenderBox?;
    final screen = _screenKey.currentContext?.findRenderObject() as RenderBox?;
    return table == null || screen == null ? Offset.zero : table.localToGlobal(board, ancestor: screen);
  }

  Offset get _potOnScreen => _onScreen(_stirred != null ? Offset(labBoard.width / 2, potCenter.dy) : potCenter);

  // ---- The recipe ----

  bool get _english => _play.subject == 'english';
  bool get _reads => _play.round?.answers.isEmpty ?? false;

  void _onPlay() {
    if (!mounted) {
      return;
    }
    setState(() {
      final round = _play.round;
      if (identical(round, _roundOf)) {
        return;
      }
      _roundOf = round;
      if (round == null) {
        // Another set, or the end of one: what was not finished is put away.
        _clear();
        return;
      }
      _scene
        ..most = round.most ?? 10
        ..layers = const [];
      _show();
      _speakRound();
    });
  }

  void _speakRound() {
    final round = _play.round;
    if (round != null && _kind != null && Support.on(Support.readAloud)) {
      readLines(playLines(round, english: _english), context: context);
    }
  }

  void _clear() {
    _kind = _first = _second = _topping = null;
    _stirred = null;
    _made = null;
    _say = null;
    _scene.fresh();
    _show();
  }

  int _amountOf(int item) => _scene.layers.where((l) => l.$1 == item).firstOrNull?.$2 ?? 0;

  void _set(int item, int amount) {
    if (!_play.asking || _scene.pour != null) {
      return;
    }
    final before = _amountOf(item);
    final others = _scene.total - before;
    final next = amount.clamp(0, _scene.most - others);
    if (next == before) {
      return;
    }
    if (next > before) {
      _scene.dropIn(labItems[item].$2);
      if (clock.value - _lastSound > 0.05 || !moves) {
        _lastSound = clock.value;
        Sfx.pour((others + next) / _scene.most);
      }
    } else {
      Sfx.tick();
    }
    setState(() {
      _scene.layers = [
        for (final l in _scene.layers)
          if (l.$1 != item) l else if (next > 0) (item, next),
        if (before == 0) (item, next),
      ];
    });
    _show();
  }

  void _empty() {
    Sfx.drop();
    setState(() => _scene.layers = const []);
    _show();
  }

  void _check() {
    final round = _play.round!;
    if (_reads) {
      final wrong = _whatElse(round);
      wrong == null ? _solved() : _miss(_scene.total, wrong);
      return;
    }
    final amount = _scene.total;
    if (amount == round.pours.single.amount) {
      _solved();
      return;
    }
    final known = round.answers.where((a) => a.text == '$amount').firstOrNull;
    _miss(amount, Strings.labPoured(amount, known?.hint ?? round.hint));
  }

  /// What in the glass is not as the recipe says: first what was not asked for, then what is missing, then how much.
  String? _whatElse(PlayRound round) {
    for (final (item, _) in _scene.layers) {
      if (!round.pours.any((p) => p.item == item)) {
        return Strings.labMeans(item);
      }
    }
    for (final pour in round.pours) {
      if (_amountOf(pour.item) == 0) {
        return Strings.labMeans(pour.item);
      }
    }
    for (final pour in round.pours) {
      if (_amountOf(pour.item) != pour.amount) {
        return pour.hint;
      }
    }
    return null;
  }

  void _miss(int amount, String? why) {
    Sfx.drop();
    _play.miss(amount, why);
    if (why != null && Support.on(Support.readAloud)) {
      readLines([SpokenLine(why, 'he-IL')], context: context);
    }
  }

  void _solved() {
    final line = _play.round!.steps.last;
    _scene
      ..empty(moves: moves)
      ..joy = 1
      ..fillTo = (_play.turn % _parts + 1) / _parts;
    _say = null;
    _play.solve();
    _show();
    if (_english && !Sfx.muted && line.math != null) {
      readLines([SpokenLine(line.math!, 'en-US')]);
    }
    Sfx.success();
    _sparks.burst(_potOnScreen, count: 46, speed: 300);
  }

  // ---- What the learner chooses ----

  void _chooseKind(int kind) {
    Sfx.unlock();
    setState(() => _kind = kind);
    _speakRound();
  }

  void _addColor(int pigment) {
    _scene
      ..dropIn(pigments[pigment], pot: true)
      ..joy = 1
      ..whirl = 5;
    Sfx.gem();
    _sparks.burst(_potOnScreen, count: 36, speed: 240, colors: [pigments[pigment], Colors.white]);
    setState(() {
      if (_first == null) {
        _first = pigment;
        _scene.colorTo = pigments[pigment];
      } else {
        _second = pigment;
        final color = mixedColor(_first!, pigment);
        _scene.colorTo = nailColors[color];
        _say = Strings.labMixed(_first!, pigment, color);
      }
    });
    _show();
    _play.next();
  }

  void _addTopping(int topping) {
    Sfx.unlock();
    setState(() {
      _topping = topping;
      _scene
        ..topping = topping
        ..joy = 1;
      _say = null;
      _stirred = 0;
    });
    _show();
    _sparks.burst(_potOnScreen, count: 60, speed: 320);
  }

  void _stir(double much) {
    final before = _stirred;
    if (before == null || _made != null) {
      return;
    }
    _scene.whirl = math.min(9, _scene.whirl.abs() + much * 22);
    if (clock.value - _lastSound > 0.16 || !moves) {
      _lastSound = clock.value;
      Sfx.stir(before);
      _sparks.burst(_potOnScreen + const Offset(0, -60), count: 5, speed: 170);
    }
    setState(() => _stirred = math.min(1, before + much));
    if (_stirred == 1) {
      _finish();
    }
  }

  void _drag(Offset at) {
    // Any way around the pot counts, and so does back and forth.
    final last = _lastSpoon;
    _lastSpoon = at;
    _scene.spoon = at - Offset(labBoard.width / 2 - potCenter.dx, 0);
    if (last != null) {
      _stir((at - last).distance / 1500);
    }
    _show();
  }

  void _lift() {
    _lastSpoon = null;
    _scene.spoon = null;
    _show();
  }

  Future<void> _finish() async {
    _lift();
    final mix = LabMix(kind: _kind!, first: _first!, second: _second!, topping: _topping!);
    final color = mixedColor(mix.first, mix.second);
    setState(() {
      _newColor = !_shelf.any((m) => mixedColor(m.first, m.second) == color);
      _made = mix;
      _saved = true;
      _shelf = [mix, ..._shelf];
    });
    Sfx.fanfare();
    final size = (_screenKey.currentContext!.findRenderObject()! as RenderBox).size;
    _sparks
      ..confetti(size)
      ..burst(size.center(Offset.zero), count: 90, speed: 460);
    try {
      await widget.api.addToShelf(widget.child.id, mix);
    } catch (_) {
      if (mounted && identical(_made, mix)) {
        setState(() => _saved = false);
      }
    }
  }

  void _more() {
    setState(_clear);
    _play.next();
  }

  Future<void> _try(LabMix mix) => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => mix.kind == 0
            ? NailStudioScreen(api: widget.api, child: widget.child, world: widget.world, mix: mix)
            : LabTryScreen(mix: mix),
      ));

  Future<void> _openShelf() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LabShelfScreen(shelf: _shelf, onTry: _try)));

  // ---- What is seen ----

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context);
    final explain = _play.set != null && (_play.teaching || _play.explaining);
    final overlay = explain || _made != null;
    return ListenableBuilder(
      listenable: Support.current,
      builder: (context, _) => Theme(
        data: studioDark(context),
        child: Scaffold(
          backgroundColor: _night,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: const Text(Strings.labTitle),
            actions: [
              IconButton(
                tooltip: Sfx.muted ? Strings.soundOn : Strings.soundOff,
                icon: Icon(Sfx.muted ? Icons.volume_off_outlined : Icons.volume_up_outlined),
                onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
              ),
              IconButton(
                key: const ValueKey('calm-break'),
                tooltip: Strings.breakLabel,
                icon: const Icon(Icons.self_improvement),
                onPressed: () => CalmBreakScreen.open(context),
              ),
              const CrisisButton(),
            ],
          ),
          body: Stack(
            key: _screenKey,
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: LabRoomPainter(clock: clock))),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ExcludeFocus(
                      excluding: overlay,
                      child: Column(children: [if (!_play.teaching && (_kind != null || _play.round == null)) _recipe(), Expanded(child: _table()), _tray()]),
                    ),
                  ),
                ),
              ),
              if (overlay) const ModalBarrier(dismissible: false, color: Color(0x99000000)),
              if (explain)
                SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Theme(
                          data: page,
                          child: Arrive(child: PlayExplain(key: ValueKey((_play.set, _play.teaching, _play.turn)), play: _play, world: widget.world)),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_made case final made?) SafeArea(child: Center(child: _result(made))),
              IgnorePointer(child: CustomPaint(painter: SparklesPainter(_sparks))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recipe() => Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: math.max(130, MediaQuery.sizeOf(context).height * 0.30)),
          child: PlayBanner(
            play: _play,
            tint: const Color(0xE62A1160),
            accent: const Color(0xFF8FE3FF),
            how: _play.asking ? (_reads ? Strings.labHowEnglish : Strings.labHow) : null,
            instead: switch (_play.turn % _parts) {
              _ when _stirred != null => Strings.labStir,
              0 => Strings.labFirst,
              1 => Strings.labSecond,
              _ => Strings.labTop,
            },
          ),
        ),
      );

  Widget _table() {
    final measuring = _play.asking && _kind != null || _scene.pour != null;
    final glass = _stirred == null && (measuring || _play.solved);
    final item = _play.asking && !_reads ? _play.round!.pours.single.item : null;
    return Stack(
      children: [
        Positioned.fill(
          child: FittedBox(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              key: const ValueKey('lab-table'),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: (d) => _touch(d.localPosition, item),
              onPanStart: (d) => _touch(d.localPosition, item),
              onPanUpdate: (d) => _touch(d.localPosition, item),
              onPanEnd: (_) => _lift(),
              onPanCancel: _lift,
              child: SizedBox.fromSize(
                key: _tableKey,
                size: labBoard,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: LabTablePainter(_scene, glass: glass))),
                    if (glass)
                      for (var n = glassScale(_scene.most).$2; n <= _scene.most; n += glassScale(_scene.most).$2)
                        Positioned(
                          right: labBoard.width - glassRect.left + 6,
                          top: glassRect.bottom - glassRect.height * n / _scene.most - 10,
                          child: ExcludeSemantics(
                            child: Text('$n',
                                textScaler: TextScaler.noScaling,
                                style: const TextStyle(color: Colors.white, fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 4)])),
                          ),
                        ),
                    if (glass)
                      Positioned.fromRect(
                        rect: glassRect.inflate(10),
                        child: Semantics(
                          key: const ValueKey('lab-glass'),
                          label: Strings.labGlass,
                          value: '${_scene.total}',
                          increasedValue: item == null ? null : '${math.min(_scene.most, _scene.total + 1)}',
                          decreasedValue: item == null ? null : '${math.max(0, _scene.total - 1)}',
                          onIncrease: item == null ? null : () => _set(item, _scene.total + 1),
                          onDecrease: item == null ? null : () => _set(item, _scene.total - 1),
                          child: const SizedBox.expand(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 0,
          start: 10,
          end: 10,
          child: Row(
            children: [
              const SizedBox(width: 48),
              Expanded(
                child: Center(
                  child: _say == null
                      ? null
                      : Arrive(
                          key: ValueKey(_say),
                          child: Semantics(
                            liveRegion: true,
                            child: Container(
                              key: const ValueKey('lab-say'),
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 10)]),
                              child: Text(_say!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF3A1038), fontSize: 16, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ),
                ),
              ),
              // Away from the glass, which reaches high on a small screen.
              GlassButton(
                key: const ValueKey('lab-shelf'),
                label: Strings.labShelf,
                onTap: _openShelf,
                child: const Text('🧪', style: TextStyle(fontSize: 22)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The glass is filled up to the finger, and the pot is stirred by it.
  void _touch(Offset at, int? item) {
    if (_stirred != null) {
      _drag(at);
    } else if (item != null && glassRect.inflate(26).contains(at)) {
      _set(item, glassAmount(at.dy, _scene.most));
    }
  }

  Widget _tray() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.36),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xF24B1C86), Color(0xF8200D45)]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: Color(0x998FE3FF), width: 1.6)),
          boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24)],
        ),
        child: SingleChildScrollView(child: _trayBody()),
      );

  Widget _trayBody() {
    if (_play.round == null) {
      return _shelf.isEmpty ? const SizedBox(height: 40, width: double.infinity) : Center(child: _choices([for (final (i, m) in _shelf.take(6).indexed) _product('lab-again-$i', m)]));
    }
    if (_kind == null) {
      return Column(
        key: const ValueKey('lab-kinds'),
        children: [
          const Text(Strings.labWhat, style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          _choices([
            for (var i = 0; i < labKinds; i++)
              _pick('lab-kind-$i', Strings.labKinds[i], const Size(84, 88), () => _chooseKind(i), CustomPaint(painter: ProductPainter(_samples[i], clock: clock))),
          ]),
          const SizedBox(height: 6),
          const Text(Strings.labPretend, textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFD9CBFF), fontSize: 13)),
        ],
      );
    }
    if (_stirred case final stirred?) {
      return Column(
        key: const ValueKey('lab-stir'),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(value: stirred, minHeight: 16, color: const Color(0xFFFFD36B), backgroundColor: const Color(0x33FFFFFF)),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('lab-stir-button'),
            onPressed: () => _stir(0.2),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF4F9A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16)),
            icon: const Text('🥄', style: TextStyle(fontSize: 20)),
            label: const Text(Strings.labStirButton, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ],
      );
    }
    if (_play.solved) {
      return _choices(_play.turn % _parts < 2
          ? [
              for (var i = 0; i < pigments.length; i++)
                _pick('lab-color-$i', Strings.labPigments[i], const Size(58, 66), () => _addColor(i), CustomPaint(painter: PigmentPainter(pigments[i]))),
            ]
          : [
              for (var i = 0; i < labToppings; i++)
                _pick('lab-top-$i', Strings.labToppings[i], const Size(76, 58), () => _addTopping(i), CustomPaint(painter: ToppingPainter(i))),
            ]);
    }
    return _measure();
  }

  static const _samples = [
    LabMix(kind: 0, first: 0, second: 3, topping: 0),
    LabMix(kind: 1, first: 0, second: 2, topping: 1),
    LabMix(kind: 2, first: 2, second: 3, topping: 2),
    LabMix(kind: 3, first: 0, second: 1, topping: 3),
  ];

  Widget _choices(List<Widget> all) => Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: all);

  /// Something to choose, with its name under it.
  Widget _pick(String name, String label, Size size, VoidCallback onTap, Widget picture, {bool english = false}) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: const Color(0x26FFFFFF),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: ValueKey(name),
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 7, 6, 5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: size.width * 0.86, height: size.height, child: picture),
                  const SizedBox(height: 3),
                  Text(label, textDirection: english ? TextDirection.ltr : null, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _product(String name, LabMix mix) => _pick(name, Strings.labKinds[mix.kind], const Size(66, 72), () => _try(mix), CustomPaint(painter: ProductPainter(mix)));

  Widget _ingredient(int item) => Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: IngredientPainter(item)),
          Align(alignment: const Alignment(0, 0.4), child: ExcludeSemantics(child: Text(labItems[item].$1, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 18)))),
        ],
      );

  Widget _measure() {
    final round = _play.round!;
    final item = _reads ? null : round.pours.single.item;
    final total = _scene.total;
    Widget step(int by) => FilledButton.tonal(
          key: ValueKey('lab-add-$by'),
          onPressed: by < 0 && total == 0 ? null : () => _set(item!, total + by),
          style: FilledButton.styleFrom(minimumSize: const Size(58, 52), padding: const EdgeInsets.symmetric(horizontal: 10), backgroundColor: const Color(0xFF7A3BD0), foregroundColor: Colors.white),
          child: Text(Strings.labAdd(by), textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        );
    return Column(
      key: const ValueKey('lab-measure'),
      children: [
        if (item == null)
          _choices([
            for (final i in _play.set!.shelf)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _pick('lab-item-$i', Strings.labItemsEnglish[i], const Size(62, 70), () => _set(i, _amountOf(i) + 1), _ingredient(i), english: true),
                  if (_amountOf(i) > 0)
                    PositionedDirectional(
                      top: -5,
                      end: -5,
                      child: IgnorePointer(
                        child: Container(
                          key: ValueKey('lab-count-$i'),
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Color(0xFFFFD36B), shape: BoxShape.circle),
                          child: Text('${_amountOf(i)}', textScaler: TextScaler.noScaling, style: const TextStyle(color: Color(0xFF3A1038), fontSize: 16, fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ),
                ],
              ),
          ])
        else
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 7,
            runSpacing: 7,
            children: [
              Semantics(label: Strings.labItems[item], image: true, child: SizedBox(width: 53, height: 70, child: _ingredient(item))),
              for (final by in [-1, 1, 5, 10])
                if (by <= _scene.most / 2) step(by),
            ],
          ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(Strings.labInGlass(total), key: const ValueKey('lab-amount'), style: const TextStyle(color: Color(0xFFFFE08A), fontSize: 21, fontWeight: FontWeight.w900)),
            ),
            FilledButton.icon(
              key: const ValueKey('lab-check'),
              onPressed: total == 0 ? null : _check,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF4F9A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15)),
              icon: const Icon(Icons.check),
              label: const Text(Strings.labCheck, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            TextButton(key: const ValueKey('lab-empty'), onPressed: total == 0 ? null : _empty, child: const Text(Strings.labEmpty)),
          ],
        ),
      ],
    );
  }

  /// What came out of the pot.
  Widget _result(LabMix mix) {
    final color = mixedColor(mix.first, mix.second);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        key: const ValueKey('lab-result'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(Strings.labWow[(color + mix.topping) % Strings.labWow.length], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
          SizedBox(
            width: 270,
            height: 270,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(child: CustomPaint(painter: _RaysPainter(nailColors[color], clock))),
                Arrive(turn: 0.5, child: SizedBox(width: 150, height: 180, child: CustomPaint(painter: ProductPainter(mix, clock: clock)))),
              ],
            ),
          ),
          Text(Strings.labName(mix.kind, color, mix.topping), key: const ValueKey('lab-name'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFE08A), fontSize: 22, fontWeight: FontWeight.w800)),
          if (_newColor) const Padding(padding: EdgeInsets.only(top: 6), child: Text('🎨 ${Strings.labNewColor}', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17))),
          if (!_saved) const Padding(padding: EdgeInsets.only(top: 6), child: Text(Strings.labNotSaved, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16))),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                key: const ValueKey('lab-try'),
                onPressed: () => _try(mix),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF4F9A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
                icon: Text(const ['💅', '🖐️', '🫧', '🌸'][mix.kind], style: const TextStyle(fontSize: 20)),
                label: Text(Strings.labTry[mix.kind], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              FilledButton.tonal(
                key: const ValueKey('lab-more'),
                onPressed: _more,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16)),
                child: Text(_play.turn + 1 < _play.turns ? Strings.labMore : Strings.playFinish),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Rays of light that turn behind what was made.
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color, this.clock) : super(repaint: clock);

  final Color color;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final (c, r) = (size.center(Offset.zero), size.shortestSide / 2);
    canvas.drawCircle(c, r, Paint()..shader = RadialGradient(colors: [Color.lerp(color, Colors.white, 0.5)!.withValues(alpha: 0.75), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)));
    for (var i = 0; i < 14; i++) {
      final a = i * math.pi / 7 + clock.value * 0.35;
      canvas.drawPath(
        Path()..addPolygon([c, c + Offset.fromDirection(a - 0.09, r), c + Offset.fromDirection(a + 0.09, r)], true),
        Paint()..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.4), Colors.white.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.color != color;
}

/// What was made is used: gel on the nails, bubbles to pop, or clouds of perfume. There is nothing to reach here.
class LabTryScreen extends StatefulWidget {
  const LabTryScreen({super.key, required this.mix});

  final LabMix mix;

  @override
  State<LabTryScreen> createState() => _LabTryScreenState();
}

class _LabTryScreenState extends State<LabTryScreen> with SingleTickerProviderStateMixin, _Moving {
  late final _scene = LabTryScene(widget.mix);
  late final _sparks = Sparkles(moves: () => moves);
  double _lastDab = -1;
  bool _started = false;
  Offset? _lastRub;
  final _finished = <int>{};

  /// Gel is spread on the nails all along the way of the finger, however fast it moves. A touch fills a whole nail.
  void _rub(Offset at, {bool drag = false, bool tap = false}) {
    final from = drag ? _lastRub ?? at : at;
    final steps = math.max(1, ((at - from).distance / 8).ceil());
    var spread = false;
    for (var i = 1; i <= steps; i++) {
      final nail = _scene.rub(Offset.lerp(from, at, i / steps)!, whole: tap, moves: moves);
      if (nail == null || _finished.contains(nail)) {
        continue;
      }
      spread = true;
      if (_scene.done(nail)) {
        setState(() => _finished.add(nail));
        Sfx.nail(nail);
        _sparks.burst(fingers[nail].toBoard(fingers[nail].rect.center), count: 18, speed: 150);
        if (_scene.covered) {
          Sfx.unlock();
        }
      }
    }
    _lastRub = at;
    if (!spread) {
      return;
    }
    if (!_started) {
      setState(() => _started = true);
    }
    if (clock.value - _lastDab > 0.12) {
      _lastDab = clock.value;
      Sfx.brush();
    }
  }

  void _lift() {
    _lastRub = null;
    _scene.lift();
  }

  @override
  void step(double dt) {
    _scene.step(dt);
    _sparks.step(dt);
  }

  @override
  void dispose() {
    _scene.dispose();
    _sparks.dispose();
    super.dispose();
  }

  void _at(Offset at, Size size, {bool drag = false, bool tap = false}) {
    if (widget.mix.kind == 1) {
      _rub(at, drag: drag, tap: tap);
      return;
    }
    if (!_started) {
      setState(() => _started = true);
    }
    // While the finger moves, a few times a second is enough.
    if (drag && moves && clock.value - _lastDab < 0.13) {
      return;
    }
    _lastDab = clock.value;
    final color = nailColors[mixedColor(widget.mix.first, widget.mix.second)];
    switch (widget.mix.kind) {
      case 2:
        if (_scene.pop(at) case final bubble?) {
          Sfx.pop();
          _sparks.burst(bubble.at, count: 14, speed: 170, colors: [color, Colors.white]);
        } else {
          Sfx.tick();
          _scene.blow(at, size);
        }
      default:
        Sfx.spray();
        _scene.spray(Offset(size.width / 2, size.height - 150), at);
        _sparks.burst(at, count: 10, speed: 120);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hand = widget.mix.kind == 1;
    Widget touch(Size size, Widget child) => GestureDetector(
          key: const ValueKey('lab-try-area'),
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (d) => _at(d.localPosition, size, tap: true),
          onPanStart: (d) => _at(d.localPosition, size),
          onPanUpdate: (d) => _at(d.localPosition, size, drag: true),
          onPanEnd: (_) => _lift(),
          child: child,
        );
    return Theme(
      data: studioDark(context),
      child: Scaffold(
        backgroundColor: _night,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          scrolledUnderElevation: 0,
          title: Text(Strings.labKinds[widget.mix.kind]),
          actions: const [CrisisButton()],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: LabRoomPainter(clock: clock))),
            if (hand)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: FittedBox(
                    alignment: Alignment.bottomCenter,
                    // A mouse spreads the gel by moving over a nail, with or without its button.
                    child: MouseRegion(
                      onHover: (d) => _rub(d.localPosition, drag: true),
                      onExit: (_) => _lift(),
                      child: touch(
                      handBoard,
                      SizedBox.fromSize(
                        size: handBoard,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const RepaintBoundary(child: CustomPaint(painter: HandPainter(1))),
                            CustomPaint(painter: NailsPainter(design: const NailDesign(), clock: clock, wet: _scene.wet, repaint: _scene)),
                            CustomPaint(painter: LabTryPainter(_scene)),
                            IgnorePointer(child: CustomPaint(painter: SparklesPainter(_sparks))),
                          ],
                        ),
                      ),
                    ),
                    ),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (_, box) => touch(
                  box.biggest,
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: LabTryPainter(_scene)),
                      Align(
                        alignment: const Alignment(0, 0.96),
                        child: IgnorePointer(child: SizedBox(width: 100, height: 125, child: CustomPaint(painter: ProductPainter(widget.mix, clock: clock)))),
                      ),
                      IgnorePointer(child: CustomPaint(painter: SparklesPainter(_sparks))),
                    ],
                  ),
                ),
              ),
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: _started
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.tonal(key: const ValueKey('lab-back'), onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.labBack)),
                            if (_scene.covered)
                              Semantics(
                                liveRegion: true,
                                child: const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(Strings.labGelDone, key: ValueKey('lab-gel-done'), textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFFFE08A), fontSize: 22, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 10)])),
                                ),
                              ),
                          ],
                        )
                      : IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(color: const Color(0xCC2A1160), borderRadius: BorderRadius.circular(18)),
                            child: Text(Strings.labTryHints[widget.mix.kind], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything the learner mixed, and the colours that came out so far.
class LabShelfScreen extends StatelessWidget {
  const LabShelfScreen({super.key, required this.shelf, required this.onTry});

  final List<LabMix> shelf;
  final Future<void> Function(LabMix) onTry;

  @override
  Widget build(BuildContext context) {
    final found = {for (final m in shelf) mixedColor(m.first, m.second)};
    const title = TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900);
    return Theme(
      data: studioDark(context),
      child: Scaffold(
        backgroundColor: _night,
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent, scrolledUnderElevation: 0, title: const Text(Strings.labShelf), actions: const [CrisisButton()]),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1B0F47), Color(0xFF6A2494), Color(0xFF2A0D45)]))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      children: [
                        const Text('🎨 ${Strings.labBook}', style: title),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 9,
                          runSpacing: 9,
                          children: [
                            for (var i = firstMixed; i < firstMixed + mixedColors; i++)
                              Tooltip(
                                message: found.contains(i) ? Strings.colorNames[i] : Strings.labUnknown,
                                child: Container(
                                  key: ValueKey(found.contains(i) ? 'lab-found-$i' : 'lab-hidden-$i'),
                                  width: 46,
                                  height: 46,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: found.contains(i) ? nailColors[i] : const Color(0x26FFFFFF),
                                    border: Border.all(color: found.contains(i) ? Colors.white : const Color(0x66FFFFFF), width: 2),
                                    boxShadow: found.contains(i) ? [BoxShadow(color: nailColors[i].withValues(alpha: 0.7), blurRadius: 12)] : null,
                                  ),
                                  child: found.contains(i) ? null : const ExcludeSemantics(child: Text('?', textScaler: TextScaler.noScaling, style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 20))),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (shelf.isEmpty)
                          const Text(Strings.labShelfEmpty, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 18))
                        else
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final (i, m) in shelf.indexed)
                                Semantics(
                                  button: true,
                                  label: Strings.labName(m.kind, mixedColor(m.first, m.second), m.topping),
                                  child: Material(
                                    color: const Color(0x26FFFFFF),
                                    borderRadius: BorderRadius.circular(20),
                                    child: InkWell(
                                      key: ValueKey('lab-made-$i'),
                                      onTap: () => onTry(m),
                                      borderRadius: BorderRadius.circular(20),
                                      child: Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: 78, height: 94, child: CustomPaint(painter: ProductPainter(m)))),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The way in, on the home page of a beauty world: the pot, which keeps mixing new colours by itself.
class LabDoorCard extends StatefulWidget {
  const LabDoorCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<LabDoorCard> createState() => _LabDoorCardState();
}

class _LabDoorCardState extends State<LabDoorCard> with SingleTickerProviderStateMixin, _Moving {
  final _scene = LabScene()
    ..fillTo = 0.86
    ..topping = 0
    ..colorTo = nailColors[firstMixed + 3]
    ..settle();
  int _look = 0;

  @override
  void step(double dt) {
    final look = clock.value ~/ 3;
    if (look != _look) {
      _look = look;
      _scene
        ..colorTo = nailColors[firstMixed + const [3, 2, 10, 1, 6][look % 5]]
        ..topping = look % labToppings
        ..joy = 1
        ..whirl = 5;
    }
    _scene.step(dt);
  }

  @override
  void dispose() {
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 10,
      color: _night,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: InkWell(
        onTap: widget.onOpen,
        child: Stack(
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: LabRoomPainter(clock: clock)))),
            Positioned.fill(
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: FractionallySizedBox(
                  widthFactor: 0.52,
                  child: FittedBox(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: 270,
                      height: labBoard.height,
                      child: OverflowBox(
                        maxWidth: labBoard.width,
                        child: SizedBox.fromSize(size: labBoard, child: RepaintBoundary(child: CustomPaint(painter: LabTablePainter(_scene, glass: false)))),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 230),
              child: FractionallySizedBox(
                widthFactor: 0.52,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 20, 0, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(Strings.labTitle, style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.15, shadows: const [Shadow(blurRadius: 10)])),
                      const SizedBox(height: 8),
                      Text(Strings.labCardBody, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white, shadows: const [Shadow(blurRadius: 8)])),
                      const SizedBox(height: 14),
                      FilledButton(
                        key: const ValueKey('lab-open'),
                        onPressed: widget.onOpen,
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7A3BD0), foregroundColor: Colors.white, elevation: 8, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14)),
                        child: const Text(Strings.labOpen),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
