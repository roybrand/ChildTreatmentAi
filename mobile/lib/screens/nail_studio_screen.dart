import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/lab_art.dart';
import '../games/nail_art.dart';
import '../games/play_learning.dart';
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
import 'lab_screen.dart';

/// The nail studio of a beauty world: the learner makes something beautiful by hand.
///
/// A large hand waits under the lights. The learner chooses a shape, paints each nail with a brush that
/// follows the finger, adds patterns and gems, chooses what is behind it, and takes a picture for the album.
/// The painting is also the learning: an order says what to paint, as a question whose answer is a number of
/// nails, or as a sentence in English. Three treats open along the way, or with a story question each: the magic
/// polishes, the gems, and the photo corner. The rest is free from the first moment, nothing is timed, and nothing is judged.
class NailStudioScreen extends StatefulWidget {
  const NailStudioScreen({super.key, required this.api, required this.child, required this.world, this.mix});

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  /// A polish that was just mixed in the lab, to paint with now. Going back leads to the lab.
  final LabMix? mix;

  /// Whether this is a world the studio belongs to.
  static bool fits(LessonWorld? world) =>
      world != null &&
      (['💅', '💄'].any('${world.emoji}${world.decor}'.contains) ||
          ['יופי', 'ציפורני', 'מניקור', 'איפור'].any(world.world.contains) ||
          _polish.hasMatch(world.world));

  // The word for polish by itself, and not the end of another word.
  static final _polish = RegExp(r'(^|\s)[הלו]?ה?לק(\s|$)');

  @override
  State<NailStudioScreen> createState() => _NailStudioScreenState();
}

enum _Tab { shape, polish, magic, gems, photo }

class _NailStudioScreenState extends State<NailStudioScreen> with SingleTickerProviderStateMixin {
  final _clock = ValueNotifier(0.0);
  late final _sparks = Sparkles(moves: () => _moves);
  final _brush = ValueNotifier<Offset?>(null);
  final _painted = ValueNotifier(0);
  final _screenKey = GlobalKey();
  final _handKey = GlobalKey();
  final _random = math.Random();
  late final Ticker _ticker = createTicker(_onFrame);
  Duration _last = Duration.zero;

  ShopDay? _day;
  NailDesign _design = const NailDesign();
  _Tab _tab = _Tab.polish;

  /// The treats that are open: the magic polishes, the gems, the photo corner.
  final _open = <int>{};
  int? _asking;

  // What is held now.
  int _color = 1;
  int _finish = 0;
  int? _pattern;
  int? _gem = 0;

  /// The pattern that is inside a polish from the lab.
  int? _drawn;

  /// The polishes the learner mixed in the lab, the newest first.
  List<NailPaint> _mixed = const [];

  late final _play = PlayLearning(widget.api, widget.child.id, 'studio')..addListener(_onPlay);
  PlayRound? _orderOf;

  /// The nails that were painted for the order, in turn.
  final _done = <int>[];

  final _wet = <int, WetPaint>{};
  final _covered = <int, Set<int>>{};
  int? _onNail;
  Offset? _lastLocal;
  double _lastSound = 0;
  bool _touched = false;
  late int _idea = _random.nextInt(Strings.studioIdeas.length);

  NailDesign? _photo;
  bool? _saved;
  bool _finished = false;
  double _flash = 0;

  bool get _moves => Scene.animate && mounted && !MediaQuery.of(context).disableAnimations;

  @override
  void initState() {
    super.initState();
    StudioPhotos.load().then((_) {
      if (mounted) {
        setState(() {});
      }
    });
    if (widget.mix case final mix?) {
      _take(mixPaint(mix));
    }
    _load();
  }

  void _take(NailPaint polish) {
    _color = polish.color;
    _finish = polish.finish;
    _drawn = polish.pattern;
  }

  /// The lab's polishes stand first on the shelf. Without them the studio is as it was.
  Future<void> _loadMixed() async {
    try {
      final shelf = await widget.api.labShelf(widget.child.id);
      final seen = <(int, int, int)>{};
      if (mounted) {
        setState(() => _mixed = [
              for (final m in [?widget.mix, ...shelf])
                if (m.kind == 0)
                  if (mixPaint(m) case final p when seen.add((p.color, p.finish, p.pattern))) p,
            ]);
      }
    } catch (_) {
      if (mounted && widget.mix != null) {
        setState(() => _mixed = [mixPaint(widget.mix!)]);
      }
    }
  }

  Future<void> _toLab() async {
    _dryAll();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LabScreen(api: widget.api, child: widget.child, world: widget.world)));
    await _loadMixed();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!_moves && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _play.dispose();
    _clock.dispose();
    _sparks.dispose();
    _brush.dispose();
    _painted.dispose();
    Speaker.stop();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final day = await widget.api.studio(widget.child.id);
      if (mounted) {
        setState(() => _day = day);
        _loadMixed();
        // Whoever comes from the lab came to paint.
        if (widget.mix == null) {
          _play.load();
        }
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
    _clock.value += dt;
    _sparks.step(dt);
    if (_flash > 0) {
      setState(() => _flash = math.max(0, _flash - dt * 1.8));
    }
    for (final i in _wet.keys.toList()) {
      final wet = _wet[i]!;
      if (wet.spread != 0) {
        wet.spread += dt * 2.6;
        if (wet.spread >= 1) {
          _dry(i);
        }
      }
    }
  }

  // ---- The order ----

  void _onPlay() {
    if (!mounted) {
      return;
    }
    setState(() {
      final round = _play.round;
      if (!identical(round, _orderOf)) {
        _orderOf = round;
        _done.clear();
        if (round != null) {
          if (!_brushing) {
            _tab = _Tab.polish;
            _finish = _drawn == null ? 0 : _finish;
          }
          if (Support.on(Support.readAloud)) {
            readLines(playLines(round, english: _play.subject == 'english'), context: context);
          }
        }
      }
    });
  }

  /// A nail was painted while an order waits.
  void _paintedForOrder(int i, int color) {
    if (!_play.asking) {
      return;
    }
    final round = _play.round!;
    if (round.targets.isEmpty) {
      // As many nails as the answer: they are counted as they are painted, and checked when the learner says so.
      setState(() => color < 0 ? _done.remove(i) : _done.contains(i) ? null : _done.add(i));
      _play.say(null);
      return;
    }
    if (color < 0) {
      return;
    }
    final name = _play.set!.nails[i];
    final said = '\u2066${name.math}\u2069 = ${name.text}';
    final target = round.targets.where((t) => t.nail == i).firstOrNull;
    if (target == null || !target.colors.contains(color)) {
      // Paint what was meant is still open: the name of what was painted helps to find it.
      _play.miss(i, target == null ? said : target.hint);
      return;
    }
    setState(() => _done.contains(i) ? null : _done.add(i));
    if (_done.length == round.targets.length) {
      _solved();
    } else {
      _play.say('✔ $said, ${target.hint}');
    }
  }

  void _checkCount() {
    _dryAll();
    final count = _done.length;
    if (count == 0) {
      return;
    }
    final answer = _play.round!.answers[count - 1];
    if (answer.right) {
      _solved();
    } else {
      Sfx.drop();
      _play.miss(count, Strings.studioCounted(count, answer.hint));
      if (Support.on(Support.readAloud)) {
        readLines([SpokenLine(_play.hint!, 'he-IL')], context: context);
      }
    }
  }

  void _solved() {
    final line = _play.round!.steps.last;
    _play.solve();
    if (_play.subject == 'english' && !Sfx.muted && line.math != null) {
      readLines([SpokenLine(line.math!, 'en-US')]);
    }
    Sfx.success();
    for (final i in _done) {
      _sparks.burst(_onScreen(fingers[i].toBoard(fingers[i].rect.center)), count: 26, speed: 260);
    }
    // Every two orders open a treat.
    final treat = _play.done ~/ 2 - 1;
    if (_play.done.isEven && treat <= 2 && !_open.contains(treat)) {
      Sfx.unlock();
      setState(() => _open.add(treat));
      _sparks.confetti((_screenKey.currentContext!.findRenderObject()! as RenderBox).size);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Strings.playOpened(Strings.studioTreats[treat]))));
    }
  }

  // ---- Painting ----

  NailPaint _held(NailPaint nail) => nail.copyWith(color: _color, finish: _color < 0 ? 0 : _finish, pattern: _color < 0 ? 0 : _drawn);

  bool get _brushing => _tab == _Tab.polish || _tab == _Tab.magic;

  static bool _same(NailPaint a, NailPaint b) => a.color == b.color && a.finish == b.finish && a.pattern == b.pattern;

  /// The polish on this nail finishes by itself, from [local].
  void _spread(int i, Offset local, {double wait = 0}) {
    final wet = _wet[i]!;
    if (wet.spread != 0) {
      return;
    }
    wet.spreadFrom = local;
    if (_moves) {
      // Below zero it is still waiting its turn.
      wet.spread = wait > 0 ? -wait : 0.02;
    } else {
      _dry(i);
    }
  }

  void _dry(int i) {
    final wet = _wet.remove(i);
    _covered.remove(i);
    if (wet == null) {
      return;
    }
    setState(() => _design = _design.withNail(i, wet.after.copyWith(gems: _design.nails[i].gems)));
    Sfx.nail(i);
    _sparks.burst(_onScreen(fingers[i].toBoard(fingers[i].rect.center)), count: 18, speed: 150);
    _paintedForOrder(i, wet.after.color);
  }

  void _dryAll() => _wet.keys.toList().forEach(_dry);

  /// Something else is picked up: what was started is finished first.
  void _hold(VoidCallback change) {
    _dryAll();
    Sfx.pick();
    setState(change);
  }

  WetPaint? _wetAt(int i) {
    final after = _held(_design.nails[i]);
    if (_wet[i] == null && _same(after, _design.nails[i])) {
      return null;
    }
    return _wet.putIfAbsent(i, () => WetPaint(_design.nails[i], after));
  }

  void _drag(Offset board) {
    _brush.value = board;
    final i = nailAt(board);
    if (!_brushing || i == null) {
      _onNail = null;
      return;
    }
    final local = fingers[i].toLocal(board);
    final wet = _wetAt(i);
    if (wet == null || wet.spread != 0) {
      if (wet == null && _onNail != i) {
        // It has this colour already, and that counts as painted.
        _onNail = i;
        _paintedForOrder(i, _color);
      }
      return;
    }
    if (_onNail != i || wet.strokes.isEmpty) {
      wet.strokes.add([local]);
      _lastLocal = local;
    } else {
      wet.strokes.last.add(local);
    }
    _onNail = i;
    // How much of the nail the brush went over: a grid of small squares.
    const across = 6;
    const along = 10;
    final r = fingers[i].rect;
    final covered = _covered.putIfAbsent(i, () => {});
    final from = _lastLocal ?? local;
    for (var x = 0; x < across; x++) {
      for (var y = 0; y < along; y++) {
        final cell = Offset(r.left + (x + 0.5) * r.width / across, r.top + (y + 0.5) * r.height / along);
        if (_distance(cell, from, local) <= brushWidth / 2 + 3) {
          covered.add(y * across + x);
        }
      }
    }
    _lastLocal = local;
    _painted.value++;
    _sparks.trail(_onScreen(board), nailColors[math.max(0, _color)]);
    if (_clock.value - _lastSound > 0.09) {
      _lastSound = _clock.value;
      Sfx.brush();
    }
    if (covered.length >= across * along * 0.62) {
      _spread(i, local);
    }
  }

  static double _distance(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final long = ab.distanceSquared;
    final along = long == 0 ? 0.0 : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / long).clamp(0.0, 1.0);
    return (p - (a + ab * along)).distance;
  }

  void _touch() {
    if (!_touched) {
      setState(() => _touched = true);
    }
  }

  void _tap(Offset board) {
    _touch();
    final i = nailAt(board);
    if (i == null) {
      _sparks.burst(_onScreen(board), count: 8, speed: 90);
      return;
    }
    final f = fingers[i];
    _use(i, f.toLocal(board));
  }

  /// What is held is used on a nail, at a place on it.
  void _use(int i, Offset local) {
    if (_brushing) {
      if (_wetAt(i) != null) {
        _spread(i, local);
      } else {
        _paintedForOrder(i, _color);
      }
      return;
    }
    if (_tab != _Tab.gems) {
      return;
    }
    final (r, nail) = (fingers[i].rect, _design.nails[i]);
    if (_pattern case final pattern?) {
      Sfx.nail(i);
      // A pattern needs something to be drawn on.
      final next = nail.copyWith(color: nail.bare ? 5 : null, pattern: nail.pattern == pattern ? 0 : pattern);
      setState(() => _design = _design.withNail(i, next));
    } else if (_gem case final gem?) {
      final near = nail.gems.indexWhere((g) => (Offset(r.left + r.width * g.x / 100, r.top + r.height * g.y / 100) - local).distance < 9);
      if (near >= 0) {
        Sfx.drop();
        setState(() => _design = _design.withNail(i, nail.copyWith(gems: [...nail.gems]..removeAt(near))));
        return;
      }
      if (nail.gems.length >= 12) {
        return;
      }
      Sfx.gem();
      final at = NailGem(gem, ((local.dx - r.left) / r.width * 100).round().clamp(14, 86), ((local.dy - r.top) / r.height * 100).round().clamp(10, 90));
      setState(() => _design = _design.withNail(i, nail.copyWith(gems: [...nail.gems, at])));
    }
    _sparks.burst(_onScreen(fingers[i].toBoard(local)), count: 12, speed: 120);
  }

  /// A look by surprise, from everything that is open.
  void _dice() {
    _touch();
    _dryAll();
    Sfx.pick();
    final base = _random.nextInt(firstMixed);
    final second = _random.nextInt(firstMixed);
    final magic = _open.contains(0);
    final picture = nailFinishes + _random.nextInt(studioPhotos.length);
    for (var i = 0; i < fingers.length; i++) {
      final after = NailPaint(
        color: i.isEven ? base : second,
        finish: !magic ? 0 : i == 3 ? picture : _random.nextInt(nailFinishes),
        pattern: _open.contains(1) && _random.nextInt(3) == 0 ? 1 + _random.nextInt(nailPatterns - 1) : 0,
      );
      _wet[i] = WetPaint(_design.nails[i], after);
      _spread(i, Offset.zero, wait: 0.3 * i);
    }
  }

  Offset _onScreen(Offset board) {
    final hand = _handKey.currentContext?.findRenderObject() as RenderBox?;
    final screen = _screenKey.currentContext?.findRenderObject() as RenderBox?;
    return hand == null || screen == null ? Offset.zero : hand.localToGlobal(board, ancestor: screen);
  }

  // ---- Treats ----

  int? _treatOf(_Tab tab) => switch (tab) { _Tab.magic => 0, _Tab.gems => 1, _Tab.photo => 2, _ => null };

  bool _locked(_Tab tab) => switch (_treatOf(tab)) { final treat? => !_open.contains(treat), null => false };

  void _choose(_Tab tab) {
    if (_locked(tab)) {
      _dryAll();
      Sfx.pick();
      setState(() => _asking = _treatOf(tab));
      return;
    }
    _hold(() {
      _tab = tab;
      if (_drawn != null && tab == _Tab.magic) {
        _drawn = null;
        _finish = 0;
      }
      if (tab == _Tab.magic && _finish == 0) {
        _finish = 1;
        _color = math.max(0, _color);
      }
      if (tab == _Tab.polish && _drawn == null) {
        _finish = 0;
      }
    });
    if (Support.on(Support.readAloud)) {
      readLines([SpokenLine(Strings.studioHints[tab.index], 'he-IL')], context: context);
    }
  }

  void _opened() {
    final size = (_screenKey.currentContext?.findRenderObject() as RenderBox?)?.size ?? Size.zero;
    setState(() => _open.add(_asking!));
    _sparks.burst(Offset(size.width / 2, size.height * 0.3), count: 110, speed: 420);
  }

  void _enterTreat() {
    final tab = const [_Tab.magic, _Tab.gems, _Tab.photo][_asking!];
    setState(() => _asking = null);
    _choose(tab);
  }

  // ---- The picture ----

  Future<void> _shoot() async {
    _dryAll();
    if (_design.nails.every((n) => n.bare)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(Strings.studioPaintFirst)));
      return;
    }
    Sfx.shutter();
    final photo = _design;
    setState(() {
      _photo = photo;
      _saved = null;
      _flash = _moves ? 1 : 0;
    });
    _sparks.confetti((_screenKey.currentContext!.findRenderObject()! as RenderBox).size);
    try {
      await widget.api.addToAlbum(widget.child.id, photo);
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
      // The day is done once, however many pictures are taken.
      widget.api.episodeDone(widget.child.id, _day!.id).then((_) {}, onError: (_) {});
    }
  }

  Future<void> _album() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => NailAlbumScreen(api: widget.api, child: widget.child)),
      );

  // ---- What is seen ----

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context);
    final dark = studioDark(context);
    final explain = _play.set != null && (_play.teaching || _play.explaining);
    final overlay = _asking != null || _photo != null || explain;
    return ListenableBuilder(
      listenable: Support.current,
      builder: (context, _) => Theme(
        data: dark,
        child: Scaffold(
          backgroundColor: studioNight,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: const Text(Strings.studioTitle),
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
              RepaintBoundary(child: CustomPaint(painter: BackdropPainter(_design.backdrop, clock: _clock))),
              if (_day == null)
                const Center(child: CircularProgressIndicator())
              else
                SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ExcludeFocus(
                        excluding: overlay,
                        child: Column(children: [if (!_play.teaching && _tab != _Tab.photo) _order(), Expanded(child: _stage()), _tray()]),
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
                              name: Strings.studioTreats[treat],
                              why: Strings.studioTreatWhy[treat],
                              draw: (canvas, i, t) => _drawTreat(canvas, treat, i, t, _clock),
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
              if (explain && _asking == null && _photo == null)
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
                                _choose(_Tab.shape);
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_photo case final photo?) SafeArea(child: Center(child: _result(photo))),
              IgnorePointer(child: CustomPaint(painter: SparklesPainter(_sparks))),
              if (_flash > 0) IgnorePointer(child: ColoredBox(color: Colors.white.withValues(alpha: Curves.easeIn.transform(_flash)))),
            ],
          ),
        ),
      ),
    );
  }

  /// The order, above the hand.
  Widget _order() {
    final counting = _play.asking && _play.round!.targets.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.max(130, MediaQuery.sizeOf(context).height * (_play.round?.picture == null ? 0.28 : 0.32))),
        child: PlayBanner(
          play: _play,
          tint: const Color(0xD9341046),
          accent: const Color(0xFFFF86BE),
          how: counting ? Strings.studioCount : null,
          below: counting && _done.isNotEmpty
              ? Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    FilledButton(key: const ValueKey('studio-check'), onPressed: _checkCount, child: const Text(Strings.studioReady)),
                    TextButton(key: const ValueKey('studio-clear'), onPressed: () => setState(_done.clear), child: const Text(Strings.studioClear)),
                  ],
                )
              : null,
        ),
      ),
    );
  }

  Widget _stage() => Stack(
        children: [
          Positioned.fill(
            // An order has the room of the idea, which waits until it is done.
            top: _play.asking ? 0 : 34,
            child: FittedBox(
              alignment: Alignment.bottomCenter,
              child: GestureDetector(
                key: const ValueKey('studio-hand'),
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onTapUp: (d) => _tap(d.localPosition),
                onPanStart: (d) {
                  _touch();
                  _onNail = null;
                  _drag(d.localPosition);
                },
                onPanUpdate: (d) => _drag(d.localPosition),
                onPanEnd: (_) => _lift(),
                onPanCancel: _lift,
                child: SizedBox.fromSize(
                  key: _handKey,
                  size: handBoard,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(child: CustomPaint(painter: HandPainter(_design.skin))),
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: NailsPainter(
                            design: _design,
                            clock: _clock,
                            wet: _wet,
                            glow: _touched ? null : 2,
                            repaint: _painted,
                          ),
                        ),
                      ),
                      // The nails for whoever does not see them, or uses a keyboard or a switch.
                      for (final (i, f) in fingers.indexed)
                        Positioned.fromRect(
                          rect: Rect.fromCenter(center: f.toBoard(f.rect.center), width: f.rect.width, height: f.rect.height),
                          child: Semantics(
                            key: ValueKey('nail-$i'),
                            button: true,
                            label: Strings.studioNail(i + 1),
                            onTap: () => _use(i, f.rect.center),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      // The nails that count for the order.
                      if (_play.asking)
                        for (final (n, i) in _done.indexed)
                          Positioned.fromRect(
                            rect: Rect.fromCenter(center: fingers[i].toBoard(fingers[i].rect.bottomCenter + const Offset(0, 20)), width: 32, height: 32),
                            child: IgnorePointer(
                              child: DecoratedBox(
                                key: ValueKey('counted-$i'),
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFD36B), boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 5)]),
                                child: Center(
                                  child: Text(_play.round!.targets.isEmpty ? '${n + 1}' : '✓',
                                      textScaler: TextScaler.noScaling, style: const TextStyle(color: Color(0xFF3A1030), fontSize: 19, fontWeight: FontWeight.w900)),
                                ),
                              ),
                            ),
                          ),
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _BrushPainter(
                            at: _brush,
                            clock: _clock,
                            shows: _brushing,
                            demo: !_touched && _brushing && _moves,
                            polish: NailPaint(color: _color, finish: _finish),
                          ),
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
                GlassButton(
                  key: const ValueKey('studio-album'),
                  label: Strings.studioAlbum,
                  onTap: _album,
                  child: const Icon(Icons.photo_library_outlined, color: Colors.white),
                ),
                if (_play.asking) const Spacer() else Expanded(
                  child: Center(
                    child: Tooltip(
                      message: Strings.studioIdea,
                      child: ActionChip(
                        key: const ValueKey('studio-idea'),
                        backgroundColor: const Color(0x8C2A0F3A),
                        side: const BorderSide(color: Color(0x66FFD3EA)),
                        shape: const StadiumBorder(),
                        label: Text(Strings.studioIdeas[_idea], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        onPressed: () {
                          Sfx.tick();
                          setState(() => _idea = (_idea + 1) % Strings.studioIdeas.length);
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.mix == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: GlassButton(
                      key: const ValueKey('studio-to-lab'),
                      label: Strings.labFromStudio,
                      tint: const Color(0xD98E35D6),
                      onTap: _toLab,
                      child: const Text('🧪', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                // A surprise paints every nail, which is no answer to an order.
                if (!_play.asking) GlassButton(
                  key: const ValueKey('studio-dice'),
                  label: Strings.studioDice,
                  onTap: _dice,
                  child: const Text('🎲', style: TextStyle(fontSize: 22)),
                ),
              ],
            ),
          ),
        ],
      );

  void _lift() {
    _brush.value = null;
    _onNail = null;
    _lastLocal = null;
  }

  Widget _tray() {
    const icons = ['✋', '💅', '✨', '💎', '📸'];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xE6431552), Color(0xF21C0A2C)]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0x80FFB3DA), width: 1.4)),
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
                    key: ValueKey('studio-tab-${tab.name}'),
                    icon: icons[tab.index],
                    label: Strings.studioTabs[tab.index],
                    chosen: tab == _tab,
                    locked: _locked(tab),
                    onTap: () => _choose(tab),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _tab == _Tab.magic && _finish > 0 ? Strings.studioFacts[_finish] : Strings.studioHints[_tab.index],
            key: const ValueKey('studio-hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFFE3F1), fontSize: 15, height: 1.35),
          ),
          const SizedBox(height: 4),
          SizedBox(
            // On a low screen the hand needs the room more than the shelf does, which scrolls.
            height: _play.asking && MediaQuery.sizeOf(context).height < 820 ? 84 : 132,
            width: double.infinity,
            child: SingleChildScrollView(
              key: ValueKey('studio-shelf-${_tab.name}'),
              padding: const EdgeInsets.only(top: 5),
              child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 8, children: _shelf()),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _shelf() => switch (_tab) {
        _Tab.shape => [
            for (var i = 0; i < nailShapes; i++)
              StudioItem(
                key: ValueKey('shape-$i'),
                label: Strings.studioShape[i],
                chosen: _design.shape == i,
                onTap: () => _hold(() => _design = _design.copyWith(shape: i)),
                size: const Size(46, 60),
                child: Padding(padding: const EdgeInsets.all(6), child: CustomPaint(painter: NailTipPainter(i, const NailPaint(color: 1)))),
              ),
            for (final (i, skin) in nailSkins.indexed)
              StudioItem(
                key: ValueKey('skin-$i'),
                label: Strings.studioSkin(i + 1),
                chosen: _design.skin == i,
                onTap: () => _hold(() => _design = _design.copyWith(skin: i)),
                size: const Size(48, 48),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(center: const Alignment(-0.4, -0.4), colors: [Color.lerp(skin, Colors.white, 0.35)!, skin]),
                  ),
                ),
              ),
          ],
        _Tab.polish => [
            if (widget.mix == null)
              StudioItem(
                key: const ValueKey('studio-lab'),
                label: Strings.labFromStudio,
                chosen: false,
                onTap: _toLab,
                size: const Size(68, 68),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(colors: [Color(0xFF8E35D6), Color(0xFFFF4F9A), Color(0xFFFFB627)]),
                  ),
                  child: const Center(child: Text('🧪', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 32))),
                ),
              ),
            for (final p in _mixed) _bottle(p, Strings.studioColor(p.color + 1), mixed: true),
            for (var i = 0; i < firstMixed; i++) _bottle(NailPaint(color: i), Strings.studioColor(i + 1)),
            _bottle(const NailPaint(), Strings.studioRemover),
          ],
        _Tab.magic => [
            // The four made in code take the colour that was held; the others are pictures.
            for (var f = 1; f < nailFinishes + studioPhotos.length; f++)
              _bottle(NailPaint(color: math.max(0, _color), finish: f), Strings.studioFinishes[f]),
          ],
        _Tab.gems => [
            for (var i = 0; i < nailGems; i++)
              StudioItem(
                key: ValueKey('gem-$i'),
                label: Strings.studioGems[i],
                chosen: _gem == i,
                onTap: () => _hold(() {
                  _gem = i;
                  _pattern = null;
                }),
                size: const Size(50, 50),
                child: CustomPaint(painter: GemPainter(i, clock: _clock)),
              ),
            for (var i = 1; i < nailPatterns; i++)
              StudioItem(
                key: ValueKey('pattern-$i'),
                label: Strings.studioPattern(i),
                chosen: _pattern == i,
                onTap: () => _hold(() {
                  _pattern = i;
                  _gem = null;
                }),
                size: const Size(44, 60),
                child: Padding(padding: const EdgeInsets.all(5), child: CustomPaint(painter: NailTipPainter(_design.shape, NailPaint(color: 1, pattern: i)))),
              ),
          ],
        _Tab.photo => [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('studio-shoot'),
                  onPressed: _shoot,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4F9A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text(Strings.studioShoot),
                ),
              ),
            ),
            for (var i = 0; i <= studioPhotos.length; i++)
              StudioItem(
                key: ValueKey('backdrop-$i'),
                label: i == 0 ? Strings.studioTitle : Strings.studioFinishes[nailFinishes + i - 1],
                chosen: _design.backdrop == i,
                onTap: () => _hold(() => _design = _design.copyWith(backdrop: i)),
                size: const Size(56, 56),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: CustomPaint(painter: BackdropPainter(i))),
                ),
              ),
          ],
      };

  Widget _bottle(NailPaint nail, String label, {bool mixed = false}) {
    final chosen = nail.bare ? _color < 0 : _finish == nail.finish && _color == nail.color && (_drawn ?? 0) == nail.pattern;
    return StudioItem(
      key: ValueKey(mixed ? 'mixed-${nail.color}-${nail.finish}-${nail.pattern}' : nail.finish > 0 ? 'finish-${nail.finish}' : 'color-${nail.color}'),
      label: label,
      chosen: chosen,
      onTap: () {
        _hold(() {
          _color = nail.color;
          _finish = nail.finish;
          _drawn = mixed ? nail.pattern : null;
        });
        if (nail.finish > 0 && !mixed && Support.on(Support.readAloud)) {
          readLines([SpokenLine(Strings.studioFacts[nail.finish], 'he-IL')], context: context);
        }
      },
      size: const Size(48, 68),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: nail.bare
            ? Stack(
                fit: StackFit.expand,
                children: [CustomPaint(painter: BottlePainter(nail)), const Align(alignment: Alignment(0, 0.7), child: Text('🧽', style: TextStyle(fontSize: 18)))],
              )
            : CustomPaint(painter: BottlePainter(nail, clock: _tab == _Tab.magic || mixed ? _clock : null)),
      ),
    );
  }

  /// The picture that was just taken.
  Widget _result(NailDesign photo) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          key: const ValueKey('studio-result'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Strings.studioWow[photo.nails.fold(0, (sum, n) => sum + n.color + n.finish) % Strings.studioWow.length],
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Arrive(turn: 0.35, child: Polaroid(design: photo, width: 290, clock: _clock)),
            const SizedBox(height: 14),
            Text(
              switch (_saved) { true => '💾 ${Strings.studioSaved}', false => Strings.studioNotSaved, null => '' },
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
                  key: const ValueKey('studio-again'),
                  onPressed: () => setState(() {
                    _photo = null;
                    // The treats stay open for as long as the learner is here.
                    _design = NailDesign(shape: photo.shape, skin: photo.skin);
                    _tab = _Tab.polish;
                    _finish = _drawn == null ? 0 : _finish;
                    _idea = (_idea + 1) % Strings.studioIdeas.length;
                  }),
                  icon: const Text('🎨', style: TextStyle(fontSize: 18)),
                  label: const Text(Strings.studioAgain),
                ),
                FilledButton.tonal(
                  key: const ValueKey('studio-keep'),
                  onPressed: () => setState(() => _photo = null),
                  child: const Text(Strings.studioKeep),
                ),
                FilledButton.tonalIcon(
                  key: const ValueKey('studio-to-album'),
                  onPressed: _album,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text(Strings.studioAlbum),
                ),
              ],
            ),
          ],
        ),
      );
}

/// A photo in a white frame, a little askew.
class Polaroid extends StatelessWidget {
  const Polaroid({super.key, required this.design, required this.width, this.clock, this.tilt = -0.03});

  final NailDesign design;
  final double width;
  final ValueNotifier<double>? clock;
  final double tilt;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: tilt,
        child: Container(
          width: width,
          padding: EdgeInsets.fromLTRB(width * 0.05, width * 0.05, width * 0.05, width * 0.15),
          decoration: const BoxDecoration(
            color: Color(0xFFFFFBF7),
            borderRadius: BorderRadius.all(Radius.circular(6)),
            boxShadow: [BoxShadow(color: Color(0x8C000000), blurRadius: 22, offset: Offset(0, 10))],
          ),
          child: AspectRatio(aspectRatio: 0.92, child: NailLookPicture(design: design, clock: clock)),
        ),
      );
}

/// Everything the learner made here. Nothing is counted and nothing is ranked.
class NailAlbumScreen extends StatefulWidget {
  const NailAlbumScreen({super.key, required this.api, required this.child});

  final ApiClient api;
  final Child child;

  @override
  State<NailAlbumScreen> createState() => _NailAlbumScreenState();
}

class _NailAlbumScreenState extends State<NailAlbumScreen> {
  late final Future<List<NailDesign>> _album = widget.api.studioAlbum(widget.child.id);

  @override
  void initState() {
    super.initState();
    StudioPhotos.load().then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: studioDark(context),
        child: Scaffold(
          backgroundColor: studioNight,
          extendBodyBehindAppBar: true,
          appBar: AppBar(backgroundColor: Colors.transparent, scrolledUnderElevation: 0, title: const Text(Strings.studioAlbum), actions: const [CrisisButton()]),
          body: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: BackdropPainter(0)),
              SafeArea(
                child: FutureBuilder(
                  future: _album,
                  builder: (context, album) {
                    final looks = album.data ?? const <NailDesign>[];
                    if (album.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (looks.isEmpty) {
                      return const Center(
                        child: Text(Strings.studioAlbumEmpty, style: TextStyle(color: Colors.white, fontSize: 18)),
                      );
                    }
                    return GridView.builder(
                      padding: const EdgeInsets.all(18),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, childAspectRatio: 0.74, mainAxisSpacing: 16, crossAxisSpacing: 16),
                      itemCount: looks.length,
                      itemBuilder: (_, i) => LayoutBuilder(
                        builder: (_, box) => Center(child: Polaroid(design: looks[i], width: box.maxWidth, tilt: const [-0.035, 0.025, 0.04, -0.02][i % 4])),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
}

/// The way in, on the home page of a beauty world: a hand under the lights whose nails keep changing.
class StudioDoorCard extends StatefulWidget {
  const StudioDoorCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<StudioDoorCard> createState() => _StudioDoorCardState();
}

class _StudioDoorCardState extends State<StudioDoorCard> with SingleTickerProviderStateMixin {
  final _clock = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker((t) {
    _clock.value = t.inMicroseconds / 1e6;
    if (_clock.value ~/ 4 != _look) {
      setState(() => _look = _clock.value ~/ 4);
    }
  });
  int _look = 0;

  static final _looks = [
    NailDesign(skin: 1, nails: const [NailPaint(color: 1, finish: 1), NailPaint(color: 1, finish: 3), NailPaint(color: 0, pattern: 1), NailPaint(color: 1, finish: 1), NailPaint(color: 13, pattern: 5)]),
    NailDesign(skin: 3, shape: 3, backdrop: 10, nails: [for (var i = 0; i < 5; i++) NailPaint(color: 9, finish: i.isEven ? 14 : 4, gems: i == 3 ? const [NailGem(7, 50, 40)] : const [])]),
    NailDesign(skin: 0, shape: 1, backdrop: 2, nails: const [NailPaint(color: 2, finish: 6), NailPaint(color: 2, pattern: 2), NailPaint(color: 2, finish: 6), NailPaint(color: 1, finish: 2), NailPaint(color: 2, gems: [NailGem(5, 50, 45)])]),
    NailDesign(skin: 4, shape: 0, backdrop: 4, nails: const [NailPaint(color: 6, finish: 2), NailPaint(color: 7, finish: 9), NailPaint(color: 6, finish: 1), NailPaint(color: 12, pattern: 8), NailPaint(color: 6, finish: 4)]),
  ];

  @override
  void initState() {
    super.initState();
    StudioPhotos.load().then((_) {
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
    final design = _looks[_look % _looks.length];
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 10,
      color: studioNight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: InkWell(
        onTap: widget.onOpen,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                child: Stack(
                  key: ValueKey(design),
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: BackdropPainter(design.backdrop, clock: _clock))),
                    // The hand reaches in from the far side, so the words keep theirs.
                    Align(
                      alignment: AlignmentDirectional.bottomEnd,
                      child: FractionallySizedBox(
                        widthFactor: 0.55,
                        heightFactor: 0.97,
                        child: FittedBox(
                          alignment: Alignment.topCenter,
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox.fromSize(
                            size: handBoard,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                RepaintBoundary(child: CustomPaint(painter: HandPainter(design.skin))),
                                RepaintBoundary(child: CustomPaint(painter: NailsPainter(design: design, clock: _clock))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [Color(0xE6170A26), Color(0xA6170A26), Color(0x00170A26)],
                          stops: [0, 0.38, 0.62],
                        ),
                      ),
                    ),
                  ],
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
                      Text(Strings.studioCardTitle, style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.15)),
                      const SizedBox(height: 8),
                      Text(Strings.studioCardBody, style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFFFFE3F1))),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const ValueKey('studio-open'),
                        onPressed: widget.onOpen,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF4F9A),
                          foregroundColor: Colors.white,
                          elevation: 8,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        ),
                        child: const Text(Strings.studioOpen),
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

/// The brush that follows the finger. Until the first touch it shows by itself what to do.
class _BrushPainter extends CustomPainter {
  _BrushPainter({required this.at, required this.clock, required this.shows, required this.demo, required this.polish})
      : super(repaint: Listenable.merge([at, if (demo) clock]));

  final ValueNotifier<Offset?> at;
  final ValueNotifier<double> clock;
  final bool shows;
  final bool demo;
  final NailPaint polish;

  @override
  void paint(Canvas canvas, Size size) {
    if (!shows) {
      return;
    }
    final t = clock.value;
    final r = fingers[2].rect;
    final point = at.value ??
        (demo ? fingers[2].toBoard(r.center + Offset(math.sin(t * 5) * r.width * 0.22, math.sin(t * 1.6) * r.height * 0.32)) : null);
    if (point == null) {
      return;
    }
    canvas.save();
    canvas.translate(point.dx, point.dy);
    canvas.rotate(0.62);
    final color = nailColors[math.max(0, polish.color)];
    // Above the finger, so it is not hidden by it: bristles, a stem, and a dark cap.
    canvas.drawPath(
      Path()..moveTo(-3, -26)..quadraticBezierTo(-9, -8, 0, 2)..quadraticBezierTo(9, -8, 3, -26)..close(),
      Paint()..color = color,
    );
    canvas.drawRect(const Rect.fromLTWH(-2.6, -50, 5.2, 26), Paint()..color = const Color(0xFFDDD6E3));
    final cap = RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -128, 20, 80), const Radius.circular(5));
    canvas.drawRRect(cap.shift(const Offset(5, 6)), Paint()..color = const Color(0x59000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawRRect(cap, Paint()..shader = const LinearGradient(colors: [Color(0xFF0B080E), Color(0xFF7A7286), Color(0xFF1D1823), Color(0xFF060508)], stops: [0, 0.3, 0.5, 1]).createShader(cap.outerRect));
    canvas.drawRect(const Rect.fromLTWH(-10.5, -54, 21, 6), Paint()..shader = const LinearGradient(colors: [Color(0xFFA86F12), Color(0xFFFFF0B5), Color(0xFF8F5A0B)]).createShader(cap.outerRect));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrushPainter old) => true;
}

/// What waits behind a lock: bottles, gems, or pictures.
void _drawTreat(Canvas canvas, int treat, int i, double t, ValueNotifier<double> clock) {
  switch (treat) {
    case 0:
      canvas.translate(-30, -44);
      BottlePainter([const NailPaint(color: 1, finish: 1), const NailPaint(color: 9, finish: 11), const NailPaint(color: 10, finish: 3)][i], clock: clock, place: 1).paint(canvas, const Size(60, 88));
    case 1:
      paintGem(canvas, const [1, 0, 6][i], Offset.zero, i == 1 ? 34 : 27, t: t);
    default:
      const frame = Rect.fromLTWH(-34, -42, 68, 82);
      canvas.drawRRect(RRect.fromRectAndRadius(frame.shift(const Offset(0, 5)), const Radius.circular(4)), Paint()..color = const Color(0x80000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawRRect(RRect.fromRectAndRadius(frame, const Radius.circular(4)), Paint()..color = Colors.white);
      canvas.save();
      canvas.translate(-28, -36);
      BackdropPainter(const [2, 4, 10][i], clock: clock).paint(canvas, const Size(56, 56));
      canvas.restore();
  }
}
