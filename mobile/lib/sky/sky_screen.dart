import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/help_ladder.dart' show MovePicture;
import '../games/play_learning.dart';
import '../home/look.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/reading_text.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/sparkles.dart';
import '../widgets/speaker.dart';
import '../widgets/studio_parts.dart';
import '../widgets/supports.dart';
import 'garage.dart';
import 'gates.dart';
import 'island_art.dart';
import 'island_screen.dart';
import 'ride.dart';
import 'rider.dart';

/// How a round is asked: gates with answers, a picture that unlocks them, or a sentence that lights one.
enum _Ask { gates, picture, words }

/// A flight over one topic. Each right answer is a gate to another world, and after the last one something new
/// stands on the learner's island.
class SkyScreen extends StatefulWidget {
  const SkyScreen({super.key, required this.api, required this.child, required this.world, required this.subject, required this.topic});

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  /// math or english, and the sub-topic or the circle of words that was chosen.
  final String subject, topic;

  @override
  State<SkyScreen> createState() => _SkyScreenState();
}

class _Flight {
  _Flight(this.gate, this.right);

  final int gate;
  final bool right;
  double time = 0;
  bool hit = false;
}

class _SkyScreenState extends State<SkyScreen> with SingleTickerProviderStateMixin {
  late final _play = PlayLearning(widget.api, widget.child.id, 'sky')..addListener(_changed);
  final _ride = Ride(Look.current);
  final _clock = ValueNotifier(8.0);
  late final _sparks = Sparkles(moves: () => _moves);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  final _focus = FocusNode();
  final _stageKey = GlobalKey();
  final _gateKeys = <int, GlobalKey>{};

  bool _moves = false;
  _Flight? _flight;
  PlayRound? _seen;
  _Ask _ask = _Ask.gates;
  HelpTry? _picture;
  bool _found = false, _built = false;

  /// How far the gates have come out of the distance, from 0 to 1.
  double _near = 1;
  int _aimed = 0;
  int _worlds = 0;

  /// After the last round: a piece was chosen, and it stands.
  bool _landed = false;
  int _flights = 0;

  @override
  void initState() {
    super.initState();
    _ride.onStar = (i) {
      Sfx.star(i);
      if (_stage case final stage?) {
        _sparks.burst(SkyView(stage.size).riderAt(_ride) - const Offset(0, 50), count: 7, speed: 150);
      }
    };
    _play.load(subject: widget.subject, topic: widget.topic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _moves = Scene.animate && !MediaQuery.of(context).disableAnimations;
    if (_moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!_moves && _ticker.isActive) {
      _ticker.stop();
      _still();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _play.dispose();
    _ride.dispose();
    _clock.dispose();
    _sparks.dispose();
    _focus.dispose();
    super.dispose();
  }

  RenderBox? get _stage => _stageKey.currentContext?.findRenderObject() as RenderBox?;

  // ---- The flight ----

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0) {
      return;
    }
    _clock.value += math.min(dt, 0.05);
    _near = math.min(1, _near + math.min(dt, 0.05) / 0.8);
    if (_flight case final flight?) {
      _fly(flight, math.min(dt, 0.05));
    }
    _ride.step(dt);
    _sparks.step(dt);
  }

  void _fly(_Flight flight, double dt) {
    flight.time += dt;
    const reach = 0.42;
    if (!flight.hit) {
      _ride.fly = math.min(1, flight.time / reach);
      if (flight.time >= reach) {
        flight.hit = true;
        _hit(flight);
      }
      return;
    }
    final after = flight.time - reach;
    _ride.fly = math.max(0, 1 - after / (flight.right ? 0.7 : 0.45));
    if (flight.right) {
      _ride.reveal = math.min(1, after / 0.75);
    }
    if (_ride.fly == 0 && (!flight.right || _ride.reveal == 1)) {
      if (flight.right) {
        _arriveIn(_ride.next!);
      }
      setState(() => _flight = null);
    }
  }

  void _arriveIn(Look look) {
    _ride
      ..look = look
      ..next = null
      ..reveal = 0;
  }

  /// The world behind the next gate: every one comes before any comes back.
  Look _nextLook() {
    final others = [for (final k in const [LookKind.space, LookKind.candy, LookKind.sea, LookKind.snow, LookKind.meadow, LookKind.world]) if (k != Look.chosen.value) k, Look.chosen.value];
    return Look.of(others[_worlds++ % others.length]);
  }

  /// Off to a gate. On a still screen the choice takes effect at once.
  void _go(int gate) {
    final round = _play.round;
    if (_flight != null || round == null || _play.solved || _play.gone.contains(gate)) {
      return;
    }
    _focus.requestFocus();
    final flight = _Flight(gate, _built || round.answers[gate].right);
    final box = _gateKeys[gate]?.currentContext?.findRenderObject() as RenderBox?;
    final stage = _stage;
    if (box != null && stage != null) {
      _ride.flyTo = box.localToGlobal(box.size.center(Offset.zero), ancestor: stage);
      _ride.revealAt = _ride.flyTo;
    }
    if (!_moves) {
      _hit(flight);
      if (flight.right) {
        _arriveIn(_ride.next!);
      }
      _ride.touch();
      return;
    }
    Sfx.whoosh();
    setState(() => _flight = flight);
  }

  void _hit(_Flight flight) {
    if (flight.right) {
      Sfx.portal();
      _sparks.burst(_ride.flyTo, count: 90, speed: 460);
      _ride
        ..next = _nextLook()
        ..speed = Ride.rush
        ..doTrick();
      _play.solve();
    } else {
      // It was only a cloud.
      Sfx.tip();
      _sparks.burst(_ride.flyTo, count: 26, speed: 190, colors: const [Colors.white, Color(0xFFE3EBFF)]);
      _play.miss(flight.gate, _play.round!.answers[flight.gate].hint);
    }
  }

  void _still() {
    if (_ride.next case final next?) {
      _arriveIn(next);
    }
    _flight = null;
    _near = 1;
    _ride
      ..fly = 0
      ..trick = 1
      ..fun = _ride.free ? 1 : 0
      ..touch();
  }

  // ---- The rounds ----

  void _changed() {
    final round = _play.round;
    if (round != null && round != _seen) {
      _seen = round;
      // The next question may come while the world behind the gate is still opening.
      if (_flight != null) {
        _ride.fly = 0;
        if (_ride.next case final next?) {
          _arriveIn(next);
        }
        _flight = null;
      }
      _near = _moves ? 0 : 1;
      _built = false;
      _found = false;
      _picture = null;
      _aimed = 0;
      final words = round.words;
      if (_play.subject == 'english' && _play.turn.isOdd && words != null && words.length > 2) {
        _ask = _Ask.words;
        // Building a sentence is not what the topic asks, so it says nothing about how the topic goes.
        _play.show();
      } else if (_play.subject == 'math' && _play.turn % 3 == 0 && round.helpId != null) {
        _ask = _Ask.picture;
        _loadPicture(round);
      } else {
        _ask = _Ask.gates;
      }
    }
    if (_play.finished && _seen != null) {
      _seen = null;
      Sfx.fanfare();
      if (_stage case final stage?) {
        _sparks.confetti(stage.size);
      }
    }
    _ride.free = _play.set != null && !_play.teaching && !_play.asking;
    if (!_moves) {
      _ride.fun = _ride.free ? 1 : 0;
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadPicture(PlayRound round) async {
    HelpTry? picture;
    try {
      picture = (await widget.api.help(round.helpId!)).move;
    } catch (_) {
      // Without the picture the gates are simply open.
    }
    if (mounted && _seen == round) {
      setState(() {
        _picture = picture;
        if (picture == null) {
          _ask = _Ask.gates;
          _near = _moves ? 0 : 1;
        }
      });
    }
  }

  void _unlock() => setState(() {
        _ask = _Ask.gates;
        _near = _moves ? 0 : 1;
      });

  void _sentenceDone() {
    Sfx.unlock();
    final sentence = _play.round!.words!.join(' ');
    if (Speaker.available && (!Sfx.muted || Support.on(Support.readAloud))) {
      readLines([SpokenLine(sentence, 'en-US')], context: context);
    }
    _play.say(null);
    setState(() {
      _built = true;
      _ask = _Ask.gates;
      _near = _moves ? 0 : 1;
    });
  }

  Future<void> _build(int kind) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => IslandScreen(api: widget.api, child: widget.child, add: kind)));
    if (mounted) {
      setState(() => _landed = true);
    }
  }

  void _again() {
    setState(() {
      _landed = false;
      _flights++;
    });
    _play.load(subject: widget.subject, topic: widget.topic);
  }

  // ---- Steering ----

  List<int> get _open => _built ? const [0] : [for (var i = 0; i < (_play.round?.answers.length ?? 0); i++) if (!_play.gone.contains(i)) i];

  double? _gateX(int gate) {
    final box = _gateKeys[gate]?.currentContext?.findRenderObject() as RenderBox?;
    final stage = _stage;
    return box == null || stage == null ? null : box.localToGlobal(box.size.center(Offset.zero), ancestor: stage).dx;
  }

  bool get _gatesUp => _play.asking && _ask == _Ask.gates;

  void _steer(Offset at) {
    final stage = _stage;
    if (stage == null || !_moves) {
      return;
    }
    _ride.aim = SkyView(stage.size).aimAt(at.dx);
    if (_gatesUp && _flight == null) {
      final near = [for (final i in _open) (i, ((_gateX(i) ?? 1e9) - at.dx).abs())]..sort((a, b) => a.$2.compareTo(b.$2));
      if (near.isNotEmpty && near.first.$1 != _aimed) {
        setState(() => _aimed = near.first.$1);
      }
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || _play.set == null || _play.teaching || _play.explaining || _play.finished) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final side = key == LogicalKeyboardKey.arrowRight ? 1 : key == LogicalKeyboardKey.arrowLeft ? -1 : 0;
    if (side != 0) {
      if (_gatesUp) {
        final gates = _open..sort((a, b) => (_gateX(a) ?? 0).compareTo(_gateX(b) ?? 0));
        final at = gates.indexOf(_aimed);
        setState(() => _aimed = gates[(at < 0 ? 0 : at + side).clamp(0, gates.length - 1)]);
        if (_gateX(_aimed) case final x? when _stage != null) {
          _ride.aim = SkyView(_stage!.size).aimAt(x);
        }
      } else {
        _ride.aim = (_ride.aim + side * 0.3).clamp(-1.0, 1.0);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp || (key == LogicalKeyboardKey.space && node.hasPrimaryFocus) || (key == LogicalKeyboardKey.enter && node.hasPrimaryFocus)) {
      if (event is KeyDownEvent) {
        _gatesUp && _open.contains(_aimed) ? _go(_aimed) : _trick();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _trick() {
    if (_moves && _ride.free && _flight == null && _ride.trick >= 1) {
      Sfx.whoosh();
      _ride.doTrick();
    }
  }

  // ---- What is seen ----

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context);
    final set = _play.set;
    final explain = set != null && (_play.teaching || _play.explaining);
    final lock = _play.asking && _ask == _Ask.picture && !_play.explaining;
    final overlay = explain || lock || _play.finished || (set == null);
    return ListenableBuilder(
      listenable: Support.current,
      builder: (context, _) => Theme(
        data: studioDark(context, seed: const Color(0xFF6C7BFF)),
        child: Scaffold(
          backgroundColor: const Color(0xFF120B38),
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: const Color(0x66120B38),
            foregroundColor: Colors.white,
            scrolledUnderElevation: 0,
            // A phone has no room for the name of a topic here, and it is said on the card before the flight.
            title: Text(MediaQuery.sizeOf(context).width < 620 ? Strings.skyTitle : set?.title ?? Strings.skyTitle, style: play(20, color: Colors.white)),
            actions: [
              // On the smallest phones the board is changed from the map alone.
              if (MediaQuery.sizeOf(context).width >= 400) IconButton(
                key: const ValueKey('sky-garage'),
                tooltip: Strings.skyGarage,
                icon: const Icon(Icons.skateboarding),
                // On the page's own light colours, like every other sheet.
                onPressed: () => openGarage(this.context, _clock, look: _ride.look),
              ),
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
          body: Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: _key,
            child: Listener(
              onPointerHover: (e) => _steer(e.localPosition),
              onPointerMove: (e) => _steer(e.localPosition),
              child: Stack(
                key: _stageKey,
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    key: const ValueKey('sky-road'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _focus.requestFocus();
                      _trick();
                    },
                    child: ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(painter: RidePainter(_ride, SkyStyle.chosen)))),
                  ),
                  if (_play.round != null && !lock) SafeArea(child: ExcludeFocus(excluding: overlay, child: _asked())),
                  IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: SparklesPainter(_sparks)))),
                  if (explain) ...[
                    const ModalBarrier(dismissible: false, color: Color(0x66000000)),
                    _card(page, PlayExplain(key: ValueKey((set, _play.teaching, _play.turn)), play: _play, world: widget.world)),
                  ],
                  if (lock) _card(page, _lock()),
                  if (_play.finished) _card(page, _gift()),
                  if (set == null)
                    Center(
                      child: _play.loading
                          ? const CircularProgressIndicator()
                          : _card(
                              page,
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(Strings.skyRetry, textAlign: TextAlign.center),
                                      const SizedBox(height: 12),
                                      FilledButton(key: const ValueKey('sky-retry'), onPressed: _again, child: const Text(Strings.skyTryAgain)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(ThemeData page, Widget child) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Theme(data: page, child: Arrive(child: child))),
          ),
        ),
      );

  /// The question at the top, and under it what it is answered with. The rider keeps the lower part of the screen.
  Widget _asked() => LayoutBuilder(
        builder: (context, box) {
          final short = box.maxHeight < 430;
          final banner = PlayBanner(
            play: _play,
            tint: const Color(0xE61C1147),
            accent: const Color(0xFF8FE3FF),
            ask: _ask == _Ask.words ? Strings.skyBuild : _built ? Strings.skyOneGate : null,
            how: _play.solved
                ? null
                : _ask == _Ask.gates && !_built
                    ? Strings.skyHow
                    : null,
          );
          final field = switch (_ask) {
            _Ask.words when _play.asking => SentenceGame(
                key: ValueKey(_play.round),
                words: _play.round!.words!,
                onHint: (hint) {
                  Sfx.tip();
                  _play.say(hint);
                },
                onDone: _sentenceDone,
              ),
            _ when _play.asking || _flight != null => _gates(),
            _ => Align(
                alignment: const Alignment(0, 0.2),
                child: IgnorePointer(
                  // Said once, after the first gate.
                  child: _moves && _play.turn == 0 && _flights == 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                          decoration: BoxDecoration(color: const Color(0x99120B38), borderRadius: BorderRadius.circular(18)),
                          child: Text(Strings.skyFree, textAlign: TextAlign.center, style: play(15, color: Colors.white, weight: 500)),
                        )
                      : null,
                ),
              ),
          };
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: short
                ? Row(
                    children: [
                      Expanded(flex: 4, child: banner),
                      const SizedBox(width: 8),
                      Expanded(flex: 6, child: field),
                    ],
                  )
                : Column(
                    children: [
                      ConstrainedBox(constraints: BoxConstraints(maxWidth: 640, maxHeight: box.maxHeight * 0.4), child: banner),
                      const SizedBox(height: 6),
                      Expanded(child: field),
                      // The friend's ears are never behind a gate.
                      SizedBox(height: box.maxHeight * 0.3),
                    ],
                  ),
          );
        },
      );

  Widget _gates() => LayoutBuilder(
        builder: (context, box) {
          final texts = _built ? [_play.round!.words!.join(' ')] : [for (final a in _play.round!.answers) a.text];
          final long = texts.any((t) => t.length > 13);
          // On a narrow screen four gates, or gates with long answers, fly on two levels.
          final cols = _built ? 1 : box.maxWidth < 560 && (texts.length > 3 || (long && texts.length > 2)) ? 2 : texts.length;
          final rows = (texts.length / cols).ceil();
          final wide = math.min(box.maxWidth / cols, _built ? 420.0 : 250.0);
          final high = math.min(box.maxHeight / rows, wide * (_built ? 0.62 : 1.05));
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var r = 0; r < rows; r++)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = r * cols; i < math.min(texts.length, (r + 1) * cols); i++)
                        SizedBox(width: wide, height: high, child: _flying(i, texts[i], high, rows * cols > 1 && box.maxWidth < 560)),
                    ],
                  ),
              ],
            ),
          );
        },
      );

  /// One gate, as it comes out of the distance, sways, and opens around the rider.
  Widget _flying(int i, String text, double high, bool small) {
    final gone = _play.gone.contains(i) && !_built;
    final gate = Padding(
      padding: const EdgeInsets.all(3),
      child: SkyGate(
        key: ValueKey('sky-gate-$i'),
        text: text,
        color: _built ? const Color(0xFFFFC53D) : gateColors[i % gateColors.length],
        clock: _clock,
        aimed: _aimed == i && _moves,
        cloud: gone,
        big: small ? 25 : 32,
        onTap: gone ? null : () => _go(i),
      ),
    );
    return ListenableBuilder(
      key: _gateKeys.putIfAbsent(i, GlobalKey.new),
      listenable: _clock,
      child: gate,
      builder: (context, child) {
        final flight = _flight;
        var scale = 0.06 + 0.94 * Curves.easeOutCubic.transform(_near), shown = math.min(1.0, _near * 2);
        if (flight != null && flight.hit && flight.right) {
          final open = _ride.reveal;
          scale = flight.gate == i || _built ? 1 + open * 4 : 1 - open;
          shown = math.max(0, 1 - open * 1.8);
        }
        final sway = _moves ? math.sin(_clock.value * 1.3 + i * 1.7) * 5 : 0.0;
        return Transform.translate(
          offset: Offset(0, sway + (1 - _near) * -high * 0.2),
          child: Transform.scale(scale: scale, child: Opacity(opacity: shown.clamp(0.0, 1.0), child: child)),
        );
      },
    );
  }

  /// A gate that a picture unlocks: the idea is seen and moved by hand before any number is chosen.
  Widget _lock() {
    final theme = Theme.of(context);
    final round = _play.round!;
    final picture = _picture;
    return Card(
      key: const ValueKey('sky-lock'),
      margin: EdgeInsets.zero,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_found ? '🔓 ${Strings.skyUnlocked}' : Strings.skyLock, textAlign: TextAlign.center, style: play(18, color: theme.colorScheme.primary)),
            const SizedBox(height: 8),
            ReadingText(round.text, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.35)),
            if (round.math case final math?) PlayLine(math, size: 26, color: theme.colorScheme.primary),
            const SizedBox(height: 10),
            if (picture == null)
              const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
            else
              MovePicture(
                key: ValueKey(round),
                move: picture,
                onFound: () {
                  // What the picture showed may be the answer itself.
                  _play.show();
                  setState(() => _found = true);
                },
              ),
            const SizedBox(height: 12),
            Center(
              child: _found
                  ? FilledButton.icon(
                      key: const ValueKey('sky-unlock'),
                      onPressed: _unlock,
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18)),
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text(Strings.skyHow),
                    )
                  // Nobody has to. The gates can be tried without it.
                  : TextButton(key: const ValueKey('sky-pass'), onPressed: _unlock, child: const Text(Strings.skyPassLock)),
            ),
          ],
        ),
      ),
    );
  }

  /// The end of a flight: one of three things to build, in a fixed order, so nothing here is a matter of luck.
  Widget _gift() {
    final theme = Theme.of(context);
    final first = (widget.topic.codeUnits.fold(0, (a, b) => a + b) + _flights) * 3;
    return Card(
      key: const ValueKey('sky-gift'),
      margin: EdgeInsets.zero,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_landed ? Strings.playSetDone(_play.set!.title) : Strings.skyGift, textAlign: TextAlign.center, style: play(24, color: theme.colorScheme.primary)),
            const SizedBox(height: 14),
            if (!_landed)
              Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Semantics(
                          button: true,
                          child: Material(
                            color: theme.colorScheme.primaryContainer,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: theme.colorScheme.primary, width: 2)),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              key: ValueKey('sky-piece-$i'),
                              onTap: () => _build((first + i) % islandKinds),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
                                child: Column(
                                  children: [
                                    ExcludeSemantics(
                                      child: AspectRatio(aspectRatio: 0.86, child: RepaintBoundary(child: CustomPaint(painter: PiecePainter((first + i) % islandKinds, _clock)))),
                                    ),
                                    Text(Strings.skyPieces[(first + i) % islandKinds], textAlign: TextAlign.center, style: play(16)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              )
            else
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(key: const ValueKey('sky-again'), onPressed: _play.loading ? null : _again, icon: const Icon(Icons.rocket_launch_outlined), label: const Text(Strings.skyAgain)),
                  FilledButton.tonalIcon(key: const ValueKey('sky-map'), onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.map_outlined), label: const Text(Strings.skyMap)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
