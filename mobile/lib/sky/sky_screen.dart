import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/help_ladder.dart' show MovePicture;
import '../games/play_learning.dart';
import '../home/look.dart';
import '../quest/revive.dart';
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
import 'storm.dart';
import 'storm_art.dart';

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

class _SkyScreenState extends State<SkyScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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

  /// The storm that is flown after, and whether its story is still told. A calm flight has none.
  Storm? _storm;
  bool _brief = false, _calmly = false;
  bool _paused = false;

  /// What is asked to mend the board, when no hearts are left.
  Revive? _revive;
  int _revived = 0;
  final _past = <PlayRound>[];
  String? _shout;
  double _shoutFor = 0, _music = 0;
  int _bar = 0;

  @visibleForTesting
  Storm? get storm => _storm;
  @visibleForTesting
  Ride get flight => _ride;
  @visibleForTesting
  Revive? get revive => _revive;

  bool get _chasing => _storm?.chasing ?? false;

  /// The questions step aside: for the story, for the chase, and for the mending.
  bool get _held => _brief || _chasing || _revive != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ride.onStar = (i) {
      Sfx.star(i);
      if (_storm case final storm? when storm.chasing) {
        setState(() => storm.stars++);
      }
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
      _storm = null;
      _brief = false;
      _revive = null;
      _ride.chasing = false;
      _still();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _pause(true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
    if (_chasing) {
      if (!_paused && !(ModalRoute.of(context)?.isCurrent ?? true)) {
        // Something was opened over the chase: a break, the boards, or the way to urgent help.
        _pause(true);
      }
      if (_paused || _revive != null) {
        return;
      }
    }
    _clock.value += math.min(dt, 0.05);
    if (_storm case final storm?) {
      _blow(storm, math.min(dt, 0.05));
    }
    _near = math.min(1, _near + math.min(dt, 0.05) / 0.8);
    if (_flight case final flight?) {
      _fly(flight, math.min(dt, 0.05));
    }
    _ride.step(dt);
    _sparks.step(dt);
  }

  // ---- The storm ----

  void _blow(Storm storm, double dt) {
    storm.chasing ? storm.step(dt, _ride) : storm.rest(dt);
    if (_shoutFor > 0 && (_shoutFor -= dt) <= 0) {
      setState(() => _shout = null);
    }
    if (storm.chasing && (_music -= dt) <= 0) {
      final mood = storm.phase == StormPhase.charge ? MusicMood.rush : MusicMood.run;
      Sfx.music(_bar++, mood);
      _music = Sfx.bar(mood);
    }
  }

  void _say(String words, [double seconds = 1.7]) {
    _shout = words;
    _shoutFor = seconds;
  }

  void _beat(StormBeat beat) {
    final storm = _storm!;
    switch (beat) {
      case StormBeat.stones:
        Sfx.whoosh();
      case StormBeat.lightning:
        Sfx.tip();
        _say(Strings.stormLightning);
      case StormBeat.warn:
        Sfx.tick();
      case StormBeat.strike:
        Sfx.slam();
      case StormBeat.dodge:
        Sfx.jump();
      case StormBeat.hurt:
        Sfx.oof();
        _sparkAt(const [Colors.white, Color(0xFFFF7A8C)], 24);
      case StormBeat.charge:
        Sfx.pour(1);
        _say(Strings.stormCharge, 2.6);
      case StormBeat.threw:
        Sfx.zap();
      case StormBeat.hit:
        Sfx.caught(4);
        _say(Strings.stormNeed(storm.need), 1);
      case StormBeat.missed:
        _say(Strings.stormAim, 1.2);
      case StormBeat.burst:
        Sfx.cheer(0.7);
        _say(Strings.stormBurst);
        _sparkAt(const [Color(0xFFFFF27A), Color(0xFF7DF0FF), Colors.white], 70);
      case StormBeat.slam:
        Sfx.slam();
        _say(Strings.stormSlam);
      case StormBeat.caught:
        Sfx.success();
        _say(Strings.stormCaught, 1.2);
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _sparkAt(List<Color> colors, int count) {
    if (_stage case final stage?) {
      _sparks.burst(SkyView(stage.size).riderAt(_ride) - const Offset(0, 50), count: count, speed: 320, colors: colors);
    }
  }

  /// The story was told. The first part of the chase comes before the first question.
  void _begin({required bool calm}) {
    setState(() {
      _brief = false;
      if (calm) {
        _calmly = true;
        _storm = null;
        _near = 0;
      }
    });
    _focus.requestFocus();
    if (!calm) {
      _chase(0);
    }
  }

  void _chase(int stretch) {
    final storm = _storm!;
    final more = storm.ahead > 0;
    storm.start(stretch);
    _ride
      ..chasing = true
      ..free = true;
    _music = 0;
    setState(() => _say(more ? Strings.stormFar : Strings.stormStones, 2));
    _focus.requestFocus();
  }

  void _caught() {
    _ride
      ..chasing = false
      ..free = false
      ..aim = 0;
    setState(() {
      _shout = null;
      _near = 0;
    });
  }

  /// From a round that was solved into the chase, and the next question waits at its end.
  void _after() {
    _play.next();
    if (_storm != null && !_play.finished) {
      _chase(_play.turn);
    }
  }

  void _mend() {
    final round = Revive.pick(_play.set!, now: _play.round, before: _past, times: _revived);
    if (round == null) {
      _storm!.repair();
      return;
    }
    setState(() {
      _revived++;
      _revive = Revive(round);
    });
  }

  void _mended() {
    _storm!.repair();
    setState(() {
      _revive = null;
      _say(Strings.reviveGo);
    });
    _focus.requestFocus();
  }

  void _pause(bool on) {
    if (on && !_chasing || on == _paused) {
      return;
    }
    setState(() => _paused = on);
    if (!on) {
      _focus.requestFocus();
    }
  }

  void _steps(double to) {
    final at = Storm.lanes.indexed.reduce((a, b) => (a.$2 - _ride.aim).abs() <= (b.$2 - _ride.aim).abs() ? a : b).$1;
    _ride.aim = Storm.lanes[(at + to.toInt()).clamp(0, 2)];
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
      if (_play.round case final round?) {
        _past.add(round);
      }
      if (_storm case final storm?) {
        storm.broken++;
        _say(Strings.stormLock);
      }
      _play.solve();
    } else {
      _storm?.ahead++;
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
    if (round != null && _moves && _storm == null && !_calmly && !Support.on(Support.calm)) {
      // Another friend each time, and never the one on the board.
      final others = [for (var i = 0; i < LookKind.values.length; i++) if (LookKind.values[i] != Look.chosen.value) i];
      final seed = widget.topic.codeUnits.fold(0, (a, b) => a + b) + _flights;
      _storm = Storm(seed: seed, friend: others[seed % others.length], beat: _beat, onCaught: _caught, onEmpty: _mend);
      _brief = true;
    }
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
    _ride.free = _chasing || _play.set != null && !_play.teaching && !_play.asking;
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
      _storm = null;
      _calmly = false;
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

  bool get _gatesUp => !_held && _play.asking && _ask == _Ask.gates;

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
    if (event is KeyUpEvent || _play.set == null || _play.teaching || _play.explaining || _play.finished || _brief || _revive != null) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (_chasing && event is KeyDownEvent && (key == LogicalKeyboardKey.escape || event.physicalKey == PhysicalKeyboardKey.keyP)) {
      _pause(!_paused);
      return KeyEventResult.handled;
    }
    if (_paused) {
      return KeyEventResult.ignored;
    }
    final side = key == LogicalKeyboardKey.arrowRight ? 1 : key == LogicalKeyboardKey.arrowLeft ? -1 : 0;
    if (side != 0) {
      if (_chasing) {
        _steps(side.toDouble());
      } else if (_gatesUp) {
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
        if (_gatesUp && _open.contains(_aimed)) {
          _go(_aimed);
        } else if (key == LogicalKeyboardKey.enter && _storm != null && !_held && _play.solved && _flight == null) {
          _after();
        } else {
          _trick();
        }
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// The one thing that is done with a touch: a jump, and a star while the storm is charged.
  void _trick() {
    if (_paused || _brief || _revive != null) {
      return;
    }
    if (_storm case final storm? when storm.phase == StormPhase.charge) {
      if (storm.throwStar(_ride.x)) {
        setState(() {});
      }
      return;
    }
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
    final lock = !_held && _play.asking && _ask == _Ask.picture && !_play.explaining;
    final overlay = explain || lock || _play.finished || _paused || _brief || _revive != null || (set == null);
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
              if (_chasing)
                IconButton(
                  key: const ValueKey('sky-pause'),
                  tooltip: _paused ? Strings.questResume : Strings.questPaused,
                  icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                  onPressed: () => _pause(!_paused),
                ),
              // On the smallest phones the board is changed from the map alone.
              if (MediaQuery.sizeOf(context).width >= 400 && !_chasing) IconButton(
                key: const ValueKey('sky-garage'),
                tooltip: Strings.skyGarage,
                icon: const Icon(Icons.skateboarding),
                // On the page's own light colours, like every other sheet.
                onPressed: () => openGarage(this.context, _clock, look: _ride.look),
              ),
              // The pause takes its place where there is little room.
              if (!_chasing || MediaQuery.sizeOf(context).width >= 400) IconButton(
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
              // In the chase a touch is also the place to fly to.
              onPointerDown: (e) => _chasing ? _steer(e.localPosition) : null,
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
                    child: ExcludeSemantics(child: RepaintBoundary(child: CustomPaint(painter: RidePainter(_ride, SkyStyle.chosen, storm: _storm)))),
                  ),
                  if (_storm case final storm? when !_brief && !_play.finished && !explain && !lock)
                    SafeArea(child: Align(alignment: Alignment.topCenter, child: _hud(storm))),
                  if (_play.round != null && !lock && !_held) SafeArea(child: ExcludeFocus(excluding: overlay, child: _asked())),
                  IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: SparklesPainter(_sparks)))),
                  if (explain) ...[
                    const ModalBarrier(dismissible: false, color: Color(0x66000000)),
                    _card(page, PlayExplain(key: ValueKey((set, _play.teaching, _play.turn)), play: _play, world: widget.world)),
                  ],
                  if (_chasing && _storm!.phase == StormPhase.charge) SafeArea(child: Align(alignment: const Alignment(0, 0.25), child: IgnorePointer(child: _charging(_storm!)))),
                  if (_shout case final shout? when !overlay && _storm != null)
                    SafeArea(child: Align(alignment: Alignment(0, _chasing ? 0.05 : 0.25), child: IgnorePointer(child: _Call(shout, key: ValueKey(shout))))),
                  if (_brief || _paused || _revive != null) const ModalBarrier(dismissible: false, color: Color(0x66000000)),
                  if (_brief && !explain)
                    _card(page, _story())
                  else if (_paused)
                    _card(page, _break())
                  else if (_revive case final revive?)
                    _card(
                      page,
                      ReviveCard(
                        key: ObjectKey(revive),
                        revive: revive,
                        english: _play.subject == 'english',
                        keys: false,
                        seen: null,
                        hearts: Storm.fullHearts,
                        ask: Strings.stormRepair,
                        onChoose: (i) {
                          setState(() => revive.choose(i) ? Sfx.success() : Sfx.tip());
                        },
                        onShow: () => setState(() => revive.shown = true),
                        onGo: _mended,
                      ),
                    ),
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
            onNext: _storm == null ? null : _after,
            next: _storm == null ? null : Strings.stormNext,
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
                  child: _moves && _storm == null && _play.turn == 0 && _flights == 0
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
            padding: EdgeInsets.fromLTRB(10, _storm == null ? 6 : 48, 10, 6),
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

  // ---- What is said about the storm ----

  Widget _portrait(int friend, double size) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _FriendPainter(friend, _clock)));

  /// Who is saved, how many locks are left, the hearts, and the stars to throw.
  Widget _hud(Storm storm) {
    final locks = math.max(storm.broken, storm.broken + _play.turns - _play.turn - (_play.solved ? 1 : 0));
    return Semantics(
      label: Strings.stormHud(storm.hearts, storm.stars, storm.broken, locks),
      excludeSemantics: true,
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xB3120B38), borderRadius: BorderRadius.circular(20)),
            child: FittedBox(
              child: Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < Storm.fullHearts; i++) Icon(Icons.favorite, size: 22, color: i < storm.hearts ? const Color(0xFFFF4D6D) : const Color(0x44FFFFFF)),
                  const SizedBox(width: 10),
                  const Icon(Icons.star_rounded, size: 24, color: Color(0xFFFFD23F)),
                  Text('${storm.stars}', textScaler: TextScaler.noScaling, style: play(18, color: Colors.white)),
                  const SizedBox(width: 12),
                  for (var i = 0; i < locks; i++) Icon(i < storm.broken ? Icons.lock_open_rounded : Icons.lock_rounded, size: 19, color: i < storm.broken ? const Color(0xFF8CFFC0) : const Color(0xFFB9C7FF)),
                  const SizedBox(width: 6),
                  _portrait(storm.friend, 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// How full the big strike is. It is seen only in the chase, and never beside a question.
  Widget _charging(Storm storm) => ListenableBuilder(
        listenable: _clock,
        builder: (context, _) => Container(
          width: 250,
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          decoration: BoxDecoration(color: const Color(0xCC120B38), borderRadius: BorderRadius.circular(18)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('⚡ ${Strings.stormNeed(storm.need)}', textAlign: TextAlign.center, style: play(17, color: const Color(0xFFFFF0A8))),
              const SizedBox(height: 4),
              ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: storm.charged, minHeight: 10, color: const Color(0xFFFFC53D), backgroundColor: const Color(0x40FFFFFF))),
            ],
          ),
        ),
      );

  Widget _story() {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    final storm = _storm!;
    return Card(
      key: const ValueKey('sky-story'),
      margin: EdgeInsets.zero,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _portrait(storm.friend, 96),
                  Text(Strings.stormBrief(Strings.stormFriends[storm.friend]), textAlign: TextAlign.center, style: play(25, color: scheme.primary)),
                  const SizedBox(height: 6),
                  Text(Strings.stormMission(_play.turns), textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(height: 1.3)),
                  const SizedBox(height: 10),
                  for (final rule in Strings.stormRules)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Align(alignment: AlignmentDirectional.centerStart, child: Text(rule, style: theme.textTheme.bodyLarge?.copyWith(height: 1.3))),
                    ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(16)),
                    child: Text('❄️ ${Strings.stormStill}', textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onPrimaryContainer, height: 1.3)),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  key: const ValueKey('storm-go'),
                  autofocus: true,
                  onPressed: () => _begin(calm: false),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16), textStyle: play(19)),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text(Strings.stormGo),
                ),
                TextButton(key: const ValueKey('storm-calm'), onPressed: () => _begin(calm: true), child: const Text(Strings.stormCalm)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _break() => Card(
        key: const ValueKey('sky-paused'),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Strings.questPaused, style: play(26, color: Theme.of(context).colorScheme.primary)),
              const SizedBox(height: 14),
              FilledButton.icon(key: const ValueKey('sky-resume'), autofocus: true, onPressed: () => _pause(false), icon: const Icon(Icons.play_arrow_rounded), label: const Text(Strings.questResume)),
            ],
          ),
        ),
      );

  /// The last lock broke, and the friend goes to live on the island.
  Widget _freed(Storm storm) {
    final theme = Theme.of(context);
    final name = Strings.stormFriends[storm.friend];
    return Column(
      children: [
        Text(Strings.stormFreed(name), textAlign: TextAlign.center, style: play(25, color: theme.colorScheme.primary)),
        const SizedBox(height: 8),
        _portrait(storm.friend, 150),
        const SizedBox(height: 8),
        Text(Strings.stormHome(name), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('storm-home'),
          autofocus: true,
          onPressed: () => _build(islandKinds + storm.friend),
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16), textStyle: play(19)),
          icon: const Icon(Icons.favorite_rounded),
          label: const Text(Strings.stormBring),
        ),
      ],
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
            if (!_landed && _storm != null) _freed(_storm!) else ...[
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
          ],
        ),
      ),
    );
  }
}

/// A friend as a picture, glad to be seen.
class _FriendPainter extends CustomPainter {
  _FriendPainter(this.friend, this.clock) : super(repaint: clock);

  final int friend;
  final ValueNotifier<double> clock;

  @override
  bool shouldRepaint(_FriendPainter old) => old.friend != friend;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height);
    canvas.scale(size.height / 112);
    paintFriend(canvas, friend, clock.value);
  }
}

/// Large words over the road, for a moment.
class _Call extends StatelessWidget {
  const _Call(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(begin: 0.4, end: 1.0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: play(MediaQuery.sizeOf(context).height < 480 ? 22 : 30, color: const Color(0xFFFFF0A8), height: 1.15).copyWith(shadows: const [Shadow(color: Color(0xFF1C1147), blurRadius: 4, offset: Offset(0, 3)), Shadow(color: Color(0xFF6C2BD9), blurRadius: 14)]),
            ),
          ),
        ),
      );
}
