import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/nail_art.dart';
import '../games/play_learning.dart';
import '../games/sport_art.dart';
import '../games/studio_question.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/sparkles.dart';
import '../widgets/speaker.dart';
import '../widgets/studio_parts.dart';
import '../widgets/supports.dart';

const _accent = [Color(0xFF4FC3FF), Color(0xFF1666E8)];
const _seed = Color(0xFF2E8BFF);
const _night = Color(0xFF080F2A);

/// The arena: the learner makes a shirt and a ball, and plays with them by hand.
///
/// A swipe of the finger sends the ball to a goal or a hoop, and a swipe in a curve makes it spin and bend.
/// The playing is the learning: a question of the class is asked over the pitch, its answers hang in the goal,
/// and the ball is sent to the right one. A ball that meets another answer brings back what that answer really
/// is, and another ball. Between sets three stars wait to be hit. Nobody stands in the way and no shot is
/// counted. Three treats open along the way, or with a story question of the class each: the magic balls, the stadiums, and
/// the card to keep. The rest is free from the first moment.
class ArenaScreen extends StatefulWidget {
  const ArenaScreen({super.key, required this.api, required this.child, required this.world});

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

enum _Tab { shirt, ball, magic, stadium, card }

/// A ball on its way, from [start] to [end], which is in the plane of the goal or the hoop.
class _Shot {
  _Shot(this.start, this.end, this.bend, {required this.high, required this.long, required this.fits, this.off = 0, this.answer});

  final Spot3 start;
  final Spot3 end;

  /// How far it bends to the side on its way, in metres.
  final double bend;
  final double high;

  /// How many seconds it is on its way.
  final double long;

  /// Whether it goes in.
  final bool fits;

  /// For a ball that touches the hoop and leaves it: to which side.
  final double off;

  /// The answer it was sent to, when one was asked for. An answer that is not the right one sends it back.
  final int? answer;

  double age = 0;
  bool landed = false;

  Spot3 at(double u) {
    final arc = 4 * u * (1 - u);
    return Spot3(start.x + (end.x - start.x) * u + bend * arc, start.y + (end.y - start.y) * u + high * arc, end.z * u);
  }

  /// Where it is [s] seconds after it came to the end of its way.
  Spot3 after(double s, bool hoop) {
    // It falls, and jumps once.
    final fall = math.sqrt(2 * math.max(0, end.y - ballRadius) / 9.8);
    final y = s < fall ? end.y - 4.9 * s * s : ballRadius + math.max(0, 2.6 * (s - fall) - 4.9 * (s - fall) * (s - fall));
    if (hoop) {
      return fits ? Spot3(end.x, y, end.z) : off != 0 ? Spot3(end.x + off * 2.4 * s, y + 1.1 * math.sin(math.min(1, s / 0.6) * math.pi), end.z - 2.5 * s) : Spot3(end.x + (end.x - start.x) * s, y, end.z + 5 * s);
    }
    if (!fits && answer != null) {
      return Spot3(end.x * (1 - 0.3 * s), y, end.z - 5 * s);
    }
    return fits ? Spot3(end.x, y, end.z + 1.2 * (1 - math.exp(-s * 7))) : Spot3(end.x + (end.x - start.x) * s * 0.8, y, end.z + 11 * s);
  }
}

class _ArenaScreenState extends State<ArenaScreen> with SingleTickerProviderStateMixin {
  final _clock = ValueNotifier(0.0);
  final _loud = ValueNotifier(0.0);
  final _changed = ValueNotifier(0);
  late final _sparks = Sparkles(moves: () => _moves);
  final _screenKey = GlobalKey();
  final _fieldKey = GlobalKey();
  final _random = math.Random();
  late final Ticker _ticker = createTicker(_onFrame);
  Duration _last = Duration.zero;

  ShopDay? _day;
  SportDesign _design = const SportDesign();
  _Tab _tab = _Tab.ball;

  /// Which part of the shirt and of the ball is being made.
  int _shirtPart = 0;
  int _ballPart = 0;

  final _open = <int>{};
  late final _play = PlayLearning(widget.api, widget.child.id, 'arena')..addListener(_onPlay);

  /// The answers as they are drawn, laid out once for each round.
  final _signs = <TextPainter>[];
  PlayRound? _signsOf;

  /// The shelf is closed while a question is asked, so the pitch has the room.
  bool _shelfOpen = true;
  int? _asking;

  // The play.
  Spot3 _ball = const Spot3(0, ballRadius, 0);
  final Turn _turn = Turn()..by((1, 0, 0), 0.45);
  _Shot? _shot;
  final _tail = <Spot3>[];
  final _swipe = <(Offset, Duration?)>[];
  Spot3? _hit;
  double _push = 0;
  late List<Spot3> _stars = _formation();
  final _popped = <int>{};
  String? _say;
  double _sayUntil = 0;
  bool _touched = false;
  bool _spinTold = false;
  late int _idea = _random.nextInt(Strings.arenaIdeas.length);

  SportDesign? _made;
  bool? _saved;
  bool _finished = false;
  double _flash = 0;

  bool get _moves => Scene.animate && mounted && !MediaQuery.of(context).disableAnimations;
  bool get _hoop => _design.sport == 1;
  bool get _playing => _tab != _Tab.shirt && _tab != _Tab.card;

  /// The answers hang in the goal now.
  bool get _asked => _play.asking && _playing;

  @override
  void initState() {
    super.initState();
    Future.wait([StudioPhotos.load(), arenaPhotos.load()]).then((_) {
      if (mounted) {
        setState(() {});
      }
    });
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!_moves && _ticker.isActive) {
      _ticker.stop();
      // What was in the air when the screen became calm lands now.
      if (_shot != null) {
        _settle();
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _play.dispose();
    for (final sign in _signs) {
      sign.dispose();
    }
    _clock.dispose();
    _loud.dispose();
    _changed.dispose();
    _sparks.dispose();
    Speaker.stop();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final day = await widget.api.arena(widget.child.id);
      if (mounted) {
        setState(() => _day = day);
        _play.load();
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
        Navigator.of(context).pop();
      }
    }
  }

  void _onFrame(Duration elapsed) {
    final dt = math.min(0.05, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    _fly(dt);
    _loud.value = math.max(0, _loud.value - dt * 0.45);
    _push = math.max(0, _push - dt * 1.1);
    _sparks.step(dt);
    if (_flash > 0) {
      setState(() => _flash = math.max(0, _flash - dt * 1.8));
    }
    if (_say != null && _clock.value > _sayUntil) {
      setState(() => _say = null);
    }
    _clock.value += dt;
  }

  // ---- What is asked ----

  void _onPlay() {
    if (!mounted) {
      return;
    }
    setState(() {
      final round = _play.round;
      if (!identical(round, _signsOf)) {
        _signsOf = round;
        for (final sign in _signs) {
          sign.dispose();
        }
        _signs.clear();
        if (round != null) {
          _say = null;
          _shelfOpen = false;
          _tab = _Tab.ball;
          final family = Theme.of(context).textTheme.bodyMedium;
          for (final answer in round.answers) {
            _signs.add(TextPainter(
              text: TextSpan(
                text: answer.text,
                style: TextStyle(fontFamily: family?.fontFamily, fontFamilyFallback: family?.fontFamilyFallback, color: const Color(0xFF10204F), fontSize: answer.text.length < 5 ? 30 : 19, fontWeight: FontWeight.w900, height: 1.1),
              ),
              textAlign: TextAlign.center,
              textDirection: answer.text.contains(RegExp('[א-ת]')) ? TextDirection.rtl : TextDirection.ltr,
              maxLines: 2,
            )..layout(maxWidth: 104));
          }
          if (Support.on(Support.readAloud)) {
            readLines(playLines(round, english: _play.subject == 'english'), context: context);
          }
        }
      }
    });
    _changed.value++;
  }

  /// Where an answer hangs: in the goal, or on both sides of the hoop and under it.
  Spot3 _signAt(int i) {
    final side = i - (_play.round!.answers.length - 1) / 2;
    return _hoop ? Spot3(side * 2.75, side.abs() < 0.4 ? 1.35 : 2.2, hoopFar) : Spot3(side * 2.62, 1.35, goalFar);
  }

  static const _signSize = Size(96, 46);

  /// The ball came to an answer.
  void _met(int answer, Offset at) {
    final met = _play.round!.answers[answer];
    if (!met.right) {
      Sfx.drop();
      setState(() => _tell(Strings.arenaNotThis));
      _play.miss(answer, met.hint);
      if (met.hint != null && Support.on(Support.readAloud)) {
        readLines([SpokenLine(met.hint!, 'he-IL')], context: context);
      }
      return;
    }
    final line = _play.round!.steps.last;
    _play.solve();
    // An English sentence or word is heard once it is whole.
    if (_play.subject == 'english' && !Sfx.muted && line.math != null) {
      readLines([SpokenLine(line.math!, 'en-US')]);
    }
    _sparks.burst(at, count: 60, speed: 340);
    _openNext();
  }

  /// Every two rounds open a treat, and put it in the learner's hands.
  void _openNext() {
    final treat = _play.done ~/ 2 - 1;
    if (_play.done.isOdd || treat > 2 || _open.contains(treat)) {
      return;
    }
    Sfx.unlock();
    setState(() {
      _open.add(treat);
      _equip(treat);
      _tell(Strings.playOpened(Strings.arenaTreats[treat]), long: 4);
    });
    _sparks.confetti(_screen);
  }

  void _equip(int treat) {
    if (treat == 0 && _design.magic == 0) {
      _design = _design.copyWith(magic: 1);
    }
    if (treat == 1 && _design.stadium == 0) {
      _design = _design.copyWith(stadium: 1);
    }
  }

  // ---- The ball ----

  /// Three places for the stars, apart from each other.
  List<Spot3> _formation() => _hoop
      ? const [Spot3(-1.05, 5.33, hoopFar), Spot3(0, 5.33, hoopFar), Spot3(1.05, 5.33, hoopFar)]
      : [for (final x in [-2.75, 0.0, 2.75]) Spot3(x + _random.nextDouble() * 1.1 - 0.55, 0.65 + _random.nextDouble() * 1.45, goalFar)];

  void _fly(double dt) {
    final shot = _shot;
    if (shot == null) {
      return;
    }
    final before = _ball;
    shot.age += dt;
    if (shot.age < shot.long) {
      _ball = shot.at(shot.age / shot.long);
      if (_design.magic > 0) {
        final trail = ballMagics[_design.magic].trail;
        _sparks.trail(_onScreen(_ball.board), trail[1 + _random.nextInt(trail.length - 1)]);
      }
    } else {
      if (!shot.landed) {
        _land();
      }
      _ball = shot.after(shot.age - shot.long, _hoop);
    }
    _tail.add(before);
    if (_tail.length > 16) {
      _tail.removeAt(0);
    }
    _turn
      ..by((1, 0, 0), dt * (_hoop ? -7 : 11) * (shot.landed ? 0.4 : 1))
      ..by((0, 1, 0), dt * shot.bend * 9);
    if (shot.age > shot.long + (shot.fits ? 1.15 : 0.75)) {
      setState(_nextBall);
    }
  }

  /// The ball came to the goal or to the hoop.
  void _land() {
    final shot = _shot!..landed = true;
    final bent = shot.bend.abs() > 0.45 && !_spinTold;
    if (shot.answer case final answer? when !shot.fits) {
      _met(answer, _onScreen(shot.end.board));
      return;
    }
    if (!shot.fits) {
      setState(() => _tell(shot.off != 0 ? Strings.arenaRim : Strings.arenaMissed[_random.nextInt(Strings.arenaMissed.length)]));
      Sfx.drop();
      return;
    }
    _hit = shot.end;
    _push = 1;
    final at = _onScreen(shot.end.board);
    int? star;
    final free = _play.round == null || !_playing;
    if (!free) {
      // The answers hang here now, and not the stars.
    } else if (_hoop) {
      star = [0, 1, 2].where((i) => !_popped.contains(i)).firstOrNull;
    } else {
      for (var i = 0; i < _stars.length; i++) {
        final (dx, dy) = (_stars[i].x - shot.end.x, _stars[i].y - shot.end.y);
        if (!_popped.contains(i) && dx * dx + dy * dy < 1.1) {
          star = i;
        }
      }
    }
    setState(() {
      if (star != null) {
        _popped.add(star);
      }
      final all = _popped.length == 3;
      _tell(all
          ? Strings.arenaTriple
          : bent
              ? Strings.arenaSpin
              : star != null && !_hoop
                  ? Strings.arenaStar
                  : (_hoop ? Strings.arenaBaskets : Strings.arenaGoals)[_random.nextInt(3)], long: bent ? 5 : 1.8);
      _spinTold |= bent;
      _loud.value = all ? 1.4 : 1;
    });
    final colors = _design.magic > 0 ? ballMagics[_design.magic].trail : Sparkles.bright;
    _sparks.burst(at, count: 46, speed: 280, colors: colors);
    if (star != null) {
      _sparks.burst(_onScreen(_stars[star].board), count: 40, speed: 330);
    }
    if (_popped.length == 3) {
      _sparks.confetti(_screen);
    }
    Sfx.cheer(_popped.length == 3 ? 1 : 0.3);
    if (shot.answer case final answer?) {
      _met(answer, at);
    }
  }

  void _tell(String words, {double long = 1.8}) {
    _say = words;
    _sayUntil = _clock.value + long;
  }

  void _nextBall() {
    _shot = null;
    _tail.clear();
    // While a question is asked the ball waits in the middle, as far from one answer as from another.
    _ball = Spot3(_play.round != null ? 0 : const [-0.6, 0.0, 0.6][_random.nextInt(3)], ballRadius, 0);
    if (_popped.length == 3) {
      _popped.clear();
      _stars = _formation();
    }
    _changed.value++;
  }

  /// Everything the shot does, at once: for a still screen.
  void _settle() {
    if (!_shot!.landed) {
      _land();
    }
    setState(_nextBall);
    _push = 0;
  }

  void _shoot(Offset target, {double bend = 0}) {
    if (_shot != null || !_playing) {
      return;
    }
    if (_play.teaching || _play.explaining) {
      return;
    }
    // The answer nearest to where the ball was sent. Aiming exactly is not what is being learned.
    int? answer;
    if (_asked) {
      final count = _play.round!.answers.length;
      for (var i = 0; i < count; i++) {
        if (!_play.gone.contains(i) && (_signAt(i).board.dx - target.dx).abs() < 66) {
          answer = answer == null || (_signAt(i).board.dx - target.dx).abs() < (_signAt(answer).board.dx - target.dx).abs() ? i : answer;
        }
      }
    }
    final right = answer != null && _play.round!.answers[answer].right;
    final _Shot shot;
    if (answer != null) {
      final sign = _signAt(answer);
      final end = !_hoop
          ? Spot3(sign.x, sign.y, goalFar)
          : right
              ? const Spot3(0, hoopHigh, hoopFar)
              : Spot3(sign.x, sign.y, hoopFar);
      shot = _Shot(_ball, end, bend, high: _hoop ? 2.1 : 0.7, long: _hoop ? 1.05 : 0.8, fits: right, answer: answer);
    } else if (_hoop) {
      final off = target.dx - 200;
      final rim = const Spot3(0, hoopHigh, hoopFar);
      final fits = off.abs() < 46;
      final near = off.abs() < 96;
      shot = _Shot(
        _ball,
        fits ? rim : near ? Spot3(off.sign * hoopWide, hoopHigh + 0.2, hoopFar) : Spot3(off / rim.scale, hoopHigh - 0.4, hoopFar),
        bend * 0.6,
        high: 2.1,
        long: 1.05,
        fits: fits,
        off: near ? off.sign : 0,
      );
    } else {
      final end = aimAt(target, goalFar);
      final spot = Spot3(end.x, math.max(ballRadius, end.y), goalFar);
      shot = _Shot(_ball, spot, bend, high: 0.7, long: 0.8, fits: spot.x.abs() < goalHalf - 0.15 && spot.y < goalHigh - 0.12);
    }
    Sfx.kick();
    setState(() {
      _touched = true;
      _shelfOpen = _shelfOpen && !_asked;
      _say = null;
      _shot = shot;
    });
    _sparks.burst(_onScreen(_ball.board), count: 10, speed: 130);
    if (!_moves) {
      _settle();
    }
  }

  /// The finger left the screen: where it was going, and how curved its way was, make the shot.
  void _release() {
    final way = [..._swipe];
    _swipe.clear();
    _changed.value++;
    if (way.length < 2 || way.first.$1.dy - way.last.$1.dy < 28) {
      return;
    }
    final (from, to) = (way.first.$1, way.last.$1);
    // The last moments of the swipe tell how fast it was.
    var speed = Offset.zero;
    if (way.last.$2 case final now?) {
      final (at, then) = way.firstWhere((p) => p.$2 != null && now - p.$2! < const Duration(milliseconds: 90), orElse: () => way.last);
      final time = (now - then!).inMicroseconds / 1e6;
      if (time > 0.01) {
        speed = (to - at) / time;
      }
    }
    var target = to + speed * 0.08;
    // A short swipe is carried on along its line, up to the goal or the hoop. The direction is the learner's.
    final far = _hoop ? const Spot3(0, hoopHigh, hoopFar).board.dy : 215.0;
    if (_hoop || target.dy > 258) {
      final start = _ball.board;
      final line = target - from;
      target = Offset(start.dx + line.dx / math.max(20, -line.dy) * (start.dy - far), far);
    }
    if (!_hoop && target.dy < 172) {
      // A strong swipe goes over only when it is very strong.
      target = Offset(target.dx, 172 - (172 - target.dy) * 0.12);
    }
    // The bend: how far the way was from a straight line.
    final long = (to - from).distance;
    var bend = 0.0;
    for (final (p, _) in way) {
      final side = ((to.dx - from.dx) * (p.dy - from.dy) - (to.dy - from.dy) * (p.dx - from.dx)) / long;
      if (side.abs() > bend.abs()) {
        bend = side;
      }
    }
    bend = bend.abs() < 9 ? 0 : (bend * 0.035).clamp(-2.2, 2.2);
    _shoot(target, bend: bend);
  }

  Size get _screen => (_screenKey.currentContext?.findRenderObject() as RenderBox?)?.size ?? Size.zero;

  Offset _onScreen(Offset board) {
    final field = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final screen = _screenKey.currentContext?.findRenderObject() as RenderBox?;
    return field == null || screen == null ? Offset.zero : field.localToGlobal(board, ancestor: screen);
  }

  // ---- Making ----

  void _make(SportDesign next) {
    Sfx.pick();
    setState(() {
      final other = next.sport != _design.sport;
      _design = next;
      if (other) {
        _popped.clear();
        _stars = _formation();
        _nextBall();
      }
    });
  }

  /// A look by surprise, from everything that is open.
  void _dice() {
    int any(int count) => _random.nextInt(count);
    final shirt = any(sportColors.length);
    final ball = any(sportColors.length);
    _make(_design.copyWith(
      shirt: shirt,
      trim: (shirt + 1 + any(sportColors.length - 1)) % sportColors.length,
      pattern: any(shirtPatterns),
      number: 1 + any(99),
      ball: ball,
      panels: (ball + 1 + any(sportColors.length - 1)) % sportColors.length,
      magic: _open.contains(0) ? any(ballMagics.length) : null,
      stadium: _open.contains(1) ? any(stadiums.length) : null,
      frame: _open.contains(2) ? any(cardFrames) : null,
    ));
    _sparks.burst(Offset(_screen.width / 2, _screen.height * 0.35), count: 50, speed: 300);
  }

  // ---- Treats ----

  int? _treatOf(_Tab tab) => switch (tab) { _Tab.magic => 0, _Tab.stadium => 1, _Tab.card => 2, _ => null };

  bool _locked(_Tab tab) => switch (_treatOf(tab)) { final treat? => !_open.contains(treat), null => false };

  String get _hint => switch (_tab) {
        _Tab.ball => Strings.arenaHints[_hoop ? 5 : 1],
        _Tab.magic when _design.magic > 0 => Strings.arenaMagicFacts[_design.magic],
        _Tab.stadium => Strings.arenaStadiumFacts[_design.stadium],
        _ => Strings.arenaHints[_tab.index],
      };

  void _choose(_Tab tab) {
    Sfx.pick();
    if (_locked(tab)) {
      setState(() => _asking = _treatOf(tab));
      return;
    }
    setState(() {
      _shelfOpen = !_shelfOpen || tab != _tab || !_asked;
      _tab = tab;
    });
    _readHint();
  }

  void _readHint() {
    if (Support.on(Support.readAloud)) {
      readLines([SpokenLine(_hint, 'he-IL')], context: context);
    }
  }

  void _opened() {
    setState(() => _open.add(_asking!));
    _sparks.burst(Offset(_screen.width / 2, _screen.height * 0.3), count: 110, speed: 420);
  }

  void _enterTreat() {
    final treat = _asking!;
    setState(() {
      _asking = null;
      // What was opened is in the learner's hands at once.
      _equip(treat);
    });
    _choose(const [_Tab.magic, _Tab.stadium, _Tab.card][treat]);
  }

  // ---- The card ----

  Future<void> _print() async {
    Sfx.shutter();
    final card = _design;
    setState(() {
      _made = card;
      _saved = null;
      _flash = _moves ? 1 : 0;
    });
    _sparks.confetti(_screen);
    try {
      await widget.api.addCard(widget.child.id, card);
      if (mounted) {
        setState(() => _saved = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saved = false);
      }
    }
    if (!_finished) {
      _finished = true;
      // The day is done once, however many cards are made.
      widget.api.episodeDone(widget.child.id, _day!.id).then((_) {}, onError: (_) {});
    }
  }

  Future<void> _album() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => CardAlbumScreen(api: widget.api, child: widget.child)),
      );

  // ---- What is seen ----

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context);
    final explain = _play.set != null && (_play.teaching || _play.explaining);
    final overlay = _asking != null || _made != null || explain;
    return ListenableBuilder(
      listenable: Support.current,
      builder: (context, _) => Theme(
        data: studioDark(context, seed: _seed),
        child: Scaffold(
          backgroundColor: _night,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: const Color(0x59080F2A),
            scrolledUnderElevation: 0,
            title: const Text(Strings.arenaTitle),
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
              if (_day == null)
                const Center(child: CircularProgressIndicator())
              else
                SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ExcludeFocus(
                        excluding: overlay,
                        child: Column(children: [Expanded(child: _stage()), _tray()]),
                      ),
                    ),
                  ),
                ),
              if (overlay) const ModalBarrier(dismissible: false, color: Color(0x99000000)),
              if (_asking case final treat?)
                SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        // The question is read on a light page, like every other question.
                        child: Theme(
                          data: page,
                          child: Arrive(
                            child: StudioQuestion(
                              key: ValueKey('treat-$treat'),
                              api: widget.api,
                              child: widget.child,
                              world: widget.world,
                              name: Strings.arenaTreats[treat],
                              why: Strings.arenaTreatWhy[treat],
                              draw: (canvas, i, t) => _drawTreat(canvas, treat, i, t, _design, _clock),
                              customer: _day!.customers[treat],
                              clock: _clock,
                              onOpened: _opened,
                              onDone: _enterTreat,
                              onLater: () => setState(() => _asking = null),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (explain && _asking == null && _made == null)
                SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Theme(
                          data: page,
                          child: Arrive(
                            child: PlayExplain(
                              key: ValueKey((_play.set, _play.teaching, _play.turn)),
                              play: _play,
                              world: widget.world,
                              onLater: () {
                                _play.start();
                                _choose(_Tab.shirt);
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_made case final card?) SafeArea(child: Center(child: _result(card))),
              IgnorePointer(child: CustomPaint(painter: SparklesPainter(_sparks))),
              if (_flash > 0) IgnorePointer(child: ColoredBox(color: Colors.white.withValues(alpha: Curves.easeIn.transform(_flash)))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stage() => LayoutBuilder(builder: (context, box) => _scene(box.biggest));

  Widget _scene(Size stage) {
    // The question ends where the answers begin, also on a small screen, and scrolls inside when it is long.
    final scale = math.min(stage.width / pitchBoard.width, (stage.height - 44) / pitchBoard.height);
    final room = stage.height - (pitchBoard.height - (_hoop ? 148 : 188)) * scale - 66;
    final screen = MediaQuery.sizeOf(context);
    final side = math.max(0.0, (screen.width - 640) / 2);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          top: 44,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: PitchPainter(
                design: _design,
                clock: _clock,
                excited: _loud,
                // The place goes on behind the bar at the top, the shelves, and the sides of a wide screen.
                bleed: EdgeInsets.fromLTRB(side, 44 + kToolbarHeight + MediaQuery.paddingOf(context).top, side, screen.height),
              ),
            ),
          ),
        ),
        Positioned.fill(
          top: 44,
          child: FittedBox(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              key: const ValueKey('arena-field'),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: (d) {
                // A touch on the goal, or anywhere around the hoop, sends the ball there.
                if (d.localPosition.dy < 285) {
                  _shoot(d.localPosition);
                }
              },
              onPanStart: (d) {
                _swipe
                  ..clear()
                  ..add((d.localPosition, d.sourceTimeStamp));
              },
              onPanUpdate: (d) {
                _swipe.add((d.localPosition, d.sourceTimeStamp));
                _changed.value++;
              },
              onPanEnd: (_) => _release(),
              onPanCancel: _swipe.clear,
              child: SizedBox.fromSize(
                key: _fieldKey,
                size: pitchBoard,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: _PlayPainter(this))),
                    // The aims for whoever does not see them, or uses a keyboard or a switch.
                    if (_playing)
                      if (_play.round != null) ...[
                        if (_asked)
                          for (final (i, answer) in _play.round!.answers.indexed)
                            if (!_play.gone.contains(i))
                              Positioned.fromRect(
                                rect: Rect.fromCenter(center: _signAt(i).board, width: _signSize.width, height: 60),
                                child: Semantics(
                                  key: ValueKey('answer-$i'),
                                  button: true,
                                  label: Strings.arenaAnswerSign(answer.text),
                                  onTap: () => _shoot(_signAt(i).board),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                      ] else
                        for (final (i, star) in (_hoop ? const [Spot3(0, hoopHigh, hoopFar)] : _stars).indexed)
                        Positioned.fromRect(
                          rect: Rect.fromCenter(center: star.board, width: 48, height: 48),
                          child: Semantics(
                            key: ValueKey('aim-$i'),
                            button: true,
                            label: _hoop ? Strings.arenaHoop : Strings.arenaAim(i + 1),
                            onTap: () => _shoot(star.board),
                            child: const SizedBox.expand(),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_tab == _Tab.shirt)
          Positioned.fill(
            top: 60,
            bottom: 14,
            child: IgnorePointer(child: CustomPaint(key: const ValueKey('arena-shirt'), painter: ShirtPainter(_design, clock: _clock))),
          ),
        if (_tab == _Tab.card)
          Positioned.fill(
            top: 62,
            bottom: 14,
            child: Center(
              child: AspectRatio(
                aspectRatio: CardPainter.shape.aspectRatio,
                child: CustomPaint(key: const ValueKey('arena-card'), painter: CardPainter(_design, clock: _clock)),
              ),
            ),
          ),
        // The question of the round, over the pitch.
        if (_playing && !_play.teaching)
          Positioned(
            top: 62,
            left: 10,
            right: 10,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: math.max(96, room)),
              child: PlayBanner(
                play: _play,
                tint: const Color(0xE6101C4A),
                accent: _accent.first,
                how: _play.asking ? (_hoop ? Strings.arenaAnswerHoop : Strings.arenaAnswer) : null,
              ),
            ),
          ),
        if (_say case final words? when _playing)
          Positioned(
            left: 16,
            right: 16,
            bottom: 118,
            child: IgnorePointer(
              child: Semantics(
                liveRegion: true,
                child: Arrive(
                  key: ValueKey(words),
                  child: Text(
                    words,
                    key: const ValueKey('arena-say'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: words.length > 40 ? 19 : 36,
                      height: 1.3,
                      fontWeight: FontWeight.w900,
                      shadows: const [Shadow(color: Color(0xE6001040), blurRadius: 14), Shadow(color: Color(0xCC001040), blurRadius: 3, offset: Offset(0, 2))],
                    ),
                  ),
                ),
              ),
            ),
          ),
        PositionedDirectional(
          top: 6,
          start: 10,
          end: 10,
          child: Row(
            children: [
              GlassButton(
                key: const ValueKey('arena-album'),
                label: Strings.arenaAlbum,
                onTap: _album,
                tint: const Color(0xA6101C4A),
                child: const Icon(Icons.style_outlined, color: Colors.white),
              ),
              Expanded(
                child: Center(
                  child: Tooltip(
                    message: Strings.arenaIdea,
                    child: ActionChip(
                      key: const ValueKey('arena-idea'),
                      backgroundColor: const Color(0xA6101C4A),
                      side: const BorderSide(color: Color(0x669CCBFF)),
                      shape: const StadiumBorder(),
                      label: Text(Strings.arenaIdeas[_idea], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      onPressed: () {
                        Sfx.tick();
                        setState(() => _idea = (_idea + 1) % Strings.arenaIdeas.length);
                      },
                    ),
                  ),
                ),
              ),
              GlassButton(
                key: const ValueKey('arena-dice'),
                label: Strings.studioDice,
                onTap: _dice,
                tint: const Color(0xA6101C4A),
                child: const Text('🎲', style: TextStyle(fontSize: 22)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tray() {
    final icons = ['👕', _hoop ? '🏀' : '⚽', '🔥', '🏟️', '🏆'];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xF0173A8C), Color(0xFA0A1437)]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0x99A6D4FF), width: 1.4)),
        boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final tab in _Tab.values)
                Expanded(
                  child: StudioTab(
                    key: ValueKey('arena-tab-${tab.name}'),
                    icon: icons[tab.index],
                    label: Strings.arenaTabs[tab.index],
                    chosen: tab == _tab,
                    locked: _locked(tab),
                    accent: _accent,
                    onTap: () => _choose(tab),
                  ),
                ),
            ],
          ),
          if (_shelfOpen) ...[
          const SizedBox(height: 8),
          Text(
            _hint,
            key: const ValueKey('arena-hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFDDEBFF), fontSize: 15, height: 1.35),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 132,
            width: double.infinity,
            child: SingleChildScrollView(
              key: ValueKey('arena-shelf-${_tab.name}'),
              padding: const EdgeInsets.only(top: 5),
              child: Column(
                children: [
                  if (_tab == _Tab.shirt) _parts(Strings.arenaShirtParts, _shirtPart, (i) => _shirtPart = i),
                  if (_tab == _Tab.ball) _parts(Strings.arenaBallParts, _ballPart, (i) => _ballPart = i),
                  Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: _shelf()),
                ],
              ),
            ),
          ),
          ],
        ],
      ),
    );
  }

  /// What of the shirt or of the ball is being made now.
  Widget _parts(List<String> names, int chosen, void Function(int) set) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final (i, name) in names.indexed)
              ChoiceChip(
                key: ValueKey('part-$i'),
                label: Text(name),
                selected: chosen == i,
                showCheckmark: false,
                labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                backgroundColor: const Color(0x26FFFFFF),
                selectedColor: _accent.last,
                side: BorderSide(color: chosen == i ? _accent.first : const Color(0x40FFFFFF)),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (_) {
                  Sfx.tick();
                  setState(() => set(i));
                },
              ),
          ],
        ),
      );

  List<Widget> _shelf() => switch ((_tab, _shirtPart, _ballPart)) {
        (_Tab.shirt, 0, _) => _colors(_design.shirt, (i) => _design.copyWith(shirt: i)),
        (_Tab.shirt, 1, _) => _colors(_design.trim, (i) => _design.copyWith(trim: i)),
        (_Tab.shirt, 2, _) => [
            for (var i = 0; i < shirtPatterns; i++)
              StudioItem(
                key: ValueKey('pattern-$i'),
                label: Strings.studioPattern(i + 1),
                chosen: _design.pattern == i,
                onTap: () => _make(_design.copyWith(pattern: i)),
                size: const Size(62, 66),
                child: Padding(padding: const EdgeInsets.all(5), child: CustomPaint(painter: ShirtPainter(_design.copyWith(pattern: i)))),
              ),
          ],
        (_Tab.shirt, _, _) => [
            for (var i = 0; i < 10; i++)
              StudioItem(
                key: ValueKey('digit-$i'),
                label: '$i',
                chosen: false,
                // The last two digits that were touched are the number.
                onTap: () => _make(_design.copyWith(number: _design.number % 10 * 10 + i)),
                size: const Size(48, 48),
                child: DecoratedBox(
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: _accent, begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: Center(
                    child: ExcludeSemantics(
                      child: Text('$i', textScaler: TextScaler.noScaling, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ),
          ],
        (_Tab.ball, _, 0) => [
            for (var i = 0; i < 2; i++)
              StudioItem(
                key: ValueKey('sport-$i'),
                label: Strings.arenaSports[i],
                chosen: _design.sport == i,
                onTap: () {
                  _make(_design.copyWith(sport: i, ball: i == 1 ? 4 : 13, panels: 12));
                  _readHint();
                },
                size: const Size(74, 74),
                child: Padding(padding: const EdgeInsets.all(4), child: CustomPaint(painter: BallPainter(_design.copyWith(sport: i, ball: i == _design.sport ? null : i == 1 ? 4 : 13, panels: i == _design.sport ? null : 12, magic: 0), clock: _clock))),
              ),
          ],
        (_Tab.ball, _, 1) => _colors(_design.ball, (i) => _design.copyWith(ball: i, magic: 0)),
        (_Tab.ball, _, _) => _colors(_design.panels, (i) => _design.copyWith(panels: i, magic: 0)),
        (_Tab.magic, _, _) => [
            for (var i = 0; i < ballMagics.length; i++)
              StudioItem(
                key: ValueKey('magic-$i'),
                label: Strings.arenaMagics[i],
                chosen: _design.magic == i,
                onTap: () {
                  _make(_design.copyWith(magic: i));
                  _readHint();
                },
                size: const Size(62, 62),
                child: Padding(padding: const EdgeInsets.all(5), child: CustomPaint(painter: BallPainter(_design.copyWith(magic: i), clock: _clock))),
              ),
          ],
        (_Tab.stadium, _, _) => [
            for (var i = 0; i < stadiums.length; i++)
              StudioItem(
                key: ValueKey('stadium-$i'),
                label: Strings.arenaStadiums[i],
                chosen: _design.stadium == i,
                onTap: () {
                  _make(_design.copyWith(stadium: i));
                  _readHint();
                },
                size: const Size(62, 62),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: CustomPaint(painter: PitchPainter(design: _design.copyWith(stadium: i), lines: false))),
                ),
              ),
          ],
        (_Tab.card, _, _) => [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('arena-print'),
                  onPressed: _print,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFB627),
                    foregroundColor: const Color(0xFF2A1700),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text(Strings.arenaPrint),
                ),
              ),
            ),
            for (var i = 0; i < cardFrames; i++)
              StudioItem(
                key: ValueKey('frame-$i'),
                label: Strings.arenaFrames[i],
                chosen: _design.frame == i,
                onTap: () => _make(_design.copyWith(frame: i)),
                size: const Size(52, 68),
                child: Center(child: SizedBox(width: 42, height: 58.8, child: CustomPaint(painter: CardPainter(_design.copyWith(frame: i))))),
              ),
          ],
      };

  List<Widget> _colors(int now, SportDesign Function(int) made) => [
        for (final (i, color) in sportColors.indexed)
          StudioItem(
            key: ValueKey('color-$i'),
            label: Strings.arenaColor(i + 1),
            chosen: now == i,
            onTap: () => _make(made(i)),
            size: const Size(48, 48),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x80FFFFFF)),
                  gradient: RadialGradient(center: const Alignment(-0.4, -0.4), colors: [Color.lerp(color, Colors.white, 0.4)!, color]),
                ),
              ),
            ),
          ),
      ];

  /// The card that was just made.
  Widget _result(SportDesign card) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          key: const ValueKey('arena-result'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Strings.arenaWow[(card.number + card.shirt) % Strings.arenaWow.length],
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Arrive(turn: 0.5, child: SportCardPicture(design: card, width: 280, clock: _clock)),
            const SizedBox(height: 14),
            Text(
              switch (_saved) { true => '💾 ${Strings.arenaSaved}', false => Strings.arenaNotSaved, null => '' },
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  key: const ValueKey('arena-again'),
                  onPressed: () => setState(() {
                    _made = null;
                    _tab = _Tab.shirt;
                    _idea = (_idea + 1) % Strings.arenaIdeas.length;
                  }),
                  icon: const Text('👕', style: TextStyle(fontSize: 18)),
                  label: const Text(Strings.arenaAgain),
                ),
                FilledButton.tonal(
                  key: const ValueKey('arena-play'),
                  onPressed: () => setState(() {
                    _made = null;
                    _tab = _Tab.ball;
                  }),
                  child: const Text(Strings.arenaPlay),
                ),
                FilledButton.tonalIcon(
                  key: const ValueKey('arena-to-album'),
                  onPressed: _album,
                  icon: const Icon(Icons.style_outlined),
                  label: const Text(Strings.arenaAlbum),
                ),
              ],
            ),
          ],
        ),
      );
}

/// What moves on the field: the goal or the hoop, the stars, the ball, and the line of the finger.
class _PlayPainter extends CustomPainter {
  _PlayPainter(this.play) : super(repaint: Listenable.merge([play._clock, play._changed]));

  final _ArenaScreenState play;

  @override
  void paint(Canvas canvas, Size size) {
    final t = play._clock.value;
    final design = play._design;
    final hoop = design.sport == 1;
    paintTarget(canvas, design, hit: play._hit, push: play._push * (0.75 + 0.25 * math.cos(t * 16)), t: t);
    if (!play._playing) {
      if (hoop) {
        paintRim(canvas, 0, t);
      }
      return;
    }
    if (play._asked) {
      for (final (i, sign) in play._signs.indexed) {
        if (!play._play.gone.contains(i)) {
          paintSign(canvas, play._signAt(i).board, _ArenaScreenState._signSize, sign, i, t);
        }
      }
    }
    for (final (i, star) in play._stars.indexed) {
      if (play._play.round == null && !play._popped.contains(i)) {
        paintAim(canvas, star.board, hoop ? 9 : 14, i, t);
      }
    }
    final shot = play._shot;
    // The rim is in front of a ball that is on its way down through it, and behind one that is still coming.
    final through = shot != null && shot.landed && shot.fits;
    if (hoop && !through) {
      paintRim(canvas, play._push, t);
    }
    final ball = play._ball;
    paintPlayBall(canvas, ball, design, play._turn, t, tail: play._tail);
    if (hoop && through) {
      paintRim(canvas, play._push, t);
    }
    // The way of the finger, or a hint of it until the first shot.
    final way = play._swipe;
    if (way.length > 1) {
      final path = Path()..moveTo(way.first.$1.dx, way.first.$1.dy);
      for (final (p, _) in way) {
        path.lineTo(p.dx, p.dy);
      }
      for (final (w, c) in [(18.0, const Color(0x4D7FD4FF)), (9.0, const Color(0x99B8E8FF)), (3.5, Colors.white)]) {
        canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..color = c);
      }
    } else if (!play._touched && shot == null) {
      final (from, to) = (ball.board - const Offset(0, 62), hoop ? const Offset(200, 160) : const Offset(200, 228));
      for (var i = 0; i < 9; i++) {
        final u = i / 8;
        final near = 1 - ((t * 0.9) % 1.4 - u).abs() * 3;
        final c = Offset.lerp(from, to, u)! + Offset(26 * math.sin(u * math.pi), 0);
        canvas.drawCircle(c, 5.5 - 2.5 * u + 2.5 * math.max(0, near), Paint()..color = Colors.white.withValues(alpha: (0.45 + 0.55 * near).clamp(0.35, 1)));
      }
    }
  }

  @override
  bool shouldRepaint(_PlayPainter old) => true;
}

/// A ball on the field or above it, with its shadow, and the light behind a magic one.
void paintPlayBall(Canvas canvas, Spot3 ball, SportDesign design, Turn turn, double t, {List<Spot3> tail = const []}) {
  final shade = Spot3(ball.x, 0, ball.z);
  final s = shade.scale * ballRadius;
  final up = (ball.y - ballRadius).clamp(0.0, 4.0);
  canvas.drawOval(
    Rect.fromCenter(center: shade.board, width: s * (2.3 - up * 0.2), height: s * 0.62),
    Paint()..color = Color.fromRGBO(0, 0, 16, 0.5 - up * 0.07)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  final trail = ballMagics[design.magic].trail;
  for (final (i, spot) in tail.indexed) {
    final u = (i + 1) / tail.length;
    final color = trail[((1 - u) * trail.length).floor().clamp(0, trail.length - 1)];
    canvas.drawCircle(spot.board, spot.scale * ballRadius * (0.35 + 0.6 * u), Paint()..color = color.withValues(alpha: (design.magic > 0 ? 0.55 : 0.18) * u));
  }
  paintBall(canvas, ball.board, ball.scale * ballRadius, design, turn, t: t);
}

/// A card, with its shadow.
class SportCardPicture extends StatelessWidget {
  const SportCardPicture({super.key, required this.design, required this.width, this.clock});

  final SportDesign design;
  final double width;
  final ValueNotifier<double>? clock;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: Strings.arenaCard(design.number),
        child: Container(
          width: width,
          height: width / CardPainter.shape.aspectRatio,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(width * 0.07), boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 22, offset: Offset(0, 10))]),
          child: RepaintBoundary(child: CustomPaint(painter: CardPainter(design, clock: clock))),
        ),
      );
}

/// Every card the learner made. Nothing is counted and nothing is ranked.
class CardAlbumScreen extends StatefulWidget {
  const CardAlbumScreen({super.key, required this.api, required this.child});

  final ApiClient api;
  final Child child;

  @override
  State<CardAlbumScreen> createState() => _CardAlbumScreenState();
}

class _CardAlbumScreenState extends State<CardAlbumScreen> {
  late final Future<List<SportDesign>> _album = widget.api.arenaAlbum(widget.child.id);

  @override
  void initState() {
    super.initState();
    Future.wait([StudioPhotos.load(), arenaPhotos.load()]).then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: studioDark(context, seed: _seed),
        child: Scaffold(
          backgroundColor: _night,
          appBar: AppBar(backgroundColor: _night, scrolledUnderElevation: 0, title: const Text(Strings.arenaAlbum), actions: const [CrisisButton()]),
          body: DecoratedBox(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_night, Color(0xFF1B3C8F)])),
            child: SafeArea(
              child: FutureBuilder(
                future: _album,
                builder: (context, album) {
                  final cards = album.data ?? const <SportDesign>[];
                  if (album.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (cards.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(Strings.arenaAlbumEmpty, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 18)),
                      ),
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(18),
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, childAspectRatio: CardPainter.shape.aspectRatio, mainAxisSpacing: 16, crossAxisSpacing: 16),
                    itemCount: cards.length,
                    itemBuilder: (_, i) => LayoutBuilder(builder: (_, box) => Center(child: SportCardPicture(design: cards[i], width: box.maxWidth))),
                  );
                },
              ),
            ),
          ),
        ),
      );
}

/// The way in, on the home page: a stadium at night where a ball flies into the goal again and again.
class ArenaDoorCard extends StatefulWidget {
  const ArenaDoorCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<ArenaDoorCard> createState() => _ArenaDoorCardState();
}

class _ArenaDoorCardState extends State<ArenaDoorCard> with SingleTickerProviderStateMixin {
  // A still card shows the ball in the air.
  final _clock = ValueNotifier(0.95);
  late final Ticker _ticker = createTicker((t) => _clock.value = t.inMicroseconds / 1e6);

  @override
  void initState() {
    super.initState();
    Future.wait([StudioPhotos.load(), arenaPhotos.load()]).then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moves = Scene.animate && !MediaQuery.of(context).disableAnimations;
    if (moves && !_ticker.isActive) {
      _ticker.start();
    } else if (!moves && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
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
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _DoorPainter(_clock, Directionality.of(context))))),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [Color(0xE6080F2A), Color(0xA6080F2A), Color(0x00080F2A)],
                    stops: [0, 0.38, 0.62],
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 250),
              child: FractionallySizedBox(
                widthFactor: 0.5,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 22, 0, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(Strings.arenaCardTitle, style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.15)),
                      const SizedBox(height: 8),
                      Text(Strings.arenaCardBody, style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFFDDEBFF))),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const ValueKey('arena-open'),
                        onPressed: widget.onOpen,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFFB627),
                          foregroundColor: const Color(0xFF2A1700),
                          elevation: 8,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        ),
                        child: const Text(Strings.arenaOpen),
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

class _DoorPainter extends CustomPainter {
  _DoorPainter(this.clock, this.direction) : super(repaint: clock);

  final ValueNotifier<double> clock;
  final TextDirection direction;
  final _loud = ValueNotifier(0.0);

  static const _looks = [
    SportDesign(magic: 1),
    SportDesign(sport: 1, shirt: 0, trim: 4, ball: 4, magic: 3, stadium: 1),
    SportDesign(shirt: 1, magic: 4, stadium: 5),
    SportDesign(shirt: 8, magic: 2, stadium: 4),
  ];
  static const _aims = [Spot3(2.4, 1.9, goalFar), Spot3(0, hoopHigh, hoopFar), Spot3(-2.2, 1.7, goalFar), Spot3(1.8, 1.2, goalFar)];

  @override
  void paint(Canvas canvas, Size size) {
    const each = 3.2;
    const wait = 0.5;
    final t = clock.value;
    final i = (t ~/ each) % _looks.length;
    final design = _looks[i];
    final s = t % each - wait;
    final hoop = design.sport == 1;
    final shot = _Shot(const Spot3(0, ballRadius, 0), _aims[i], hoop ? 0 : -1.3, high: hoop ? 2.1 : 0.8, long: 1, fits: true);
    // The field is on the far side, so the words keep theirs.
    canvas.clipRect(Offset.zero & size);
    final scale = math.max(size.height / 400, size.width * 0.62 / 400);
    final field = Size(400 * scale, 500 * scale);
    final center = size.width * (direction == TextDirection.rtl ? 0.28 : 0.72);
    canvas.translate(center - field.width / 2, size.height - field.height + 40 * scale);
    _loud.value = s > 1 ? math.max(0, 1.6 - s * 0.6) : 0;
    PitchPainter(design: design, clock: clock, excited: _loud, bleed: EdgeInsets.all(size.width)).paint(canvas, field);
    canvas.scale(scale);
    final landed = s - 1;
    paintTarget(canvas, design, hit: _aims[i], push: landed > 0 ? math.exp(-landed * 2) : 0, t: t);
    final turn = Turn()
      ..by((1, 0, 0), 0.5 + math.max(0, s) * 9)
      ..by((0, 1, 0), 0.3);
    Spot3 at(double s) => s <= 0 ? shot.start : s < 1 ? shot.at(s) : shot.after(s - 1, hoop);
    if (hoop && landed <= 0) {
      paintRim(canvas, 0, t);
    }
    paintPlayBall(canvas, at(s), design, turn, t, tail: [if (s > 0) for (var k = 12; k > 0; k--) at(s - k * 0.025)]);
    if (hoop && landed > 0) {
      paintRim(canvas, math.exp(-landed * 2), t);
    }
  }

  @override
  bool shouldRepaint(_DoorPainter old) => old.direction != direction;
}

/// What waits behind a lock: balls, stadiums, or cards.
void _drawTreat(Canvas canvas, int treat, int i, double t, SportDesign design, ValueNotifier<double> clock) {
  switch (treat) {
    case 0:
      paintBall(
        canvas,
        Offset.zero,
        32,
        design.copyWith(magic: const [1, 4, 5][i]),
        Turn()
          ..by((1, 0, 0), 0.4)
          ..by((0, 1, 0), t + i),
        t: t,
      );
    case 1:
      const frame = Rect.fromLTWH(-36, -40, 72, 80);
      canvas.drawRRect(RRect.fromRectAndRadius(frame, const Radius.circular(8)), Paint()..color = Colors.white);
      canvas.save();
      canvas.translate(-32, -36);
      canvas.clipRect(const Rect.fromLTWH(0, 0, 64, 72));
      PitchPainter(design: design.copyWith(stadium: const [5, 4, 1][i]), clock: clock).paint(canvas, const Size(64, 72));
      canvas.restore();
    default:
      canvas.save();
      canvas.translate(-33, -46);
      CardPainter(design.copyWith(frame: const [0, 2, 3][i]), clock: clock).paint(canvas, const Size(66, 92.4));
      canvas.restore();
  }
}
