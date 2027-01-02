import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/play_learning.dart';
import '../home/look.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/speaker.dart';
import '../widgets/studio_parts.dart';
import '../widgets/visuals.dart';
import '../widgets/supports.dart';
import 'work.dart';
import 'errand_task.dart';
import 'kingdom.dart';
import 'level.dart';
import 'quest_book.dart';
import 'quest_painter.dart';
import 'revive.dart';
import 'world.dart';
import 'write_card.dart';

/// An adventure over one topic. The game never stops for a question: the answers hang over the road, and hitting the
/// right one builds the bridge, frees a friend, and breaks the shield of the big one at the end.
class QuestScreen extends StatefulWidget {
  const QuestScreen({super.key, required this.api, required this.child, required this.world, this.subject = 'math', this.topic, this.seed, this.onMap});

  final ApiClient api;
  final Child child;
  final LessonWorld? world;
  final String subject;

  /// The sub-topic that was chosen. Without one, the server chooses what is next for this learner.
  final String? topic;

  /// The level, for tests.
  final int? seed;

  /// The map of topics, when it is not where the learner came from.
  final VoidCallback? onMap;

  @override
  State<QuestScreen> createState() => _QuestScreenState();
}

class _QuestScreenState extends State<QuestScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _play = PlayLearning(widget.api, widget.child.id, 'sky')..addListener(_changed);
  late final Ticker _ticker = createTicker(_tick);
  final _focus = FocusNode();
  final _pad = Pad();
  final _keys = <LogicalKeyboardKey>{};
  final _fingers = <String>{};
  final _camera = Camera();
  final _hud = ValueNotifier(0);

  Duration _last = Duration.zero;
  bool _moves = false;
  late World _game;
  late LookKind _place;
  int _worlds = 0;

  /// On the road, and not on a card before or after it.
  bool _on = false;
  bool _paused = false;

  /// The question is seen large, and everything waits.
  bool _zoom = false;

  /// The answer that is being written, and everything waits for it too.
  Written? _written;
  bool _touch = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
  bool _wantsMore = false, _explained = false;

  /// What was just found, written out whole.
  MathLine? _told;

  /// The question it belongs to, so its drawing is seen filled in.
  PlayRound? _solved;

  /// All that were solved on this road.
  final _past = <PlayRound>[];

  /// What is said after what is being said.
  String? _then;

  /// The lights that came back in this game, and how many there were before it.
  int _lit = 0, _litBefore = 0;
  double _toldFor = 0;
  String? _shout;
  double _shoutFor = 0;
  int _tune = 0, _bar = 0;
  double _music = 0;
  Set<int>? _won;

  /// What is looked for now, or was last, and for whom the screen shows it.
  ErrandTask? _task;
  Errand? _met;
  bool _record = false;

  /// What is asked to fill the hearts, when none are left.
  Revive? _revive;
  int _revived = 0;

  @visibleForTesting
  World get game => _game;
  @visibleForTesting
  Revive? get revive => _revive;
  @visibleForTesting
  Pad get pad => _pad;

  /// The answer that is right now, for the test player.
  @visibleForTesting
  int? Function() get find => () => _game.errand == null ? null : _task?.right;
  @visibleForTesting
  int? Function() get round => () => _play.solved ? null : _game.work != null ? _game.work!.next : _play.round?.answers.indexWhere((a) => a.right);

  static const _bossAt = [LookKind.world, LookKind.meadow, LookKind.sea, LookKind.space, LookKind.candy, LookKind.snow];
  String get _bossName => Strings.questBosses[_bossAt.indexOf(_place)];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _newGame();
    _play.load(subject: widget.subject, topic: widget.topic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.of(context);
    // Whoever asks for less motion, or listens to the screen, plays without running.
    _moves = Scene.animate && !media.disableAnimations && !media.accessibleNavigation;
    if (_moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!_moves && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _running) {
      _pause(true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _play.dispose();
    _game.dispose();
    _hud.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---- The game ----

  void _newGame() {
    if (_worlds > 0) {
      _game.dispose();
    }
    final name = widget.topic ?? widget.subject;
    final from = name.codeUnits.fold(0, (a, b) => a + b);
    // Every world comes before any comes back.
    _place = const [LookKind.meadow, LookKind.space, LookKind.candy, LookKind.sea, LookKind.snow, LookKind.world][(from + _worlds) % 6];
    _game = World(widget.seed ?? math.Random().nextInt(1 << 30))
      ..onBeat = _beat
      ..onAsk = _ask
      ..onChoose = _choose
      ..onErrand = _ask
      ..onPick = _pick
      ..onEmpty = _empty
      ..onWork = _sent
      ..stillAsks = _stillAsks
      ..onDone = _finish;
    _worlds++;
    _camera.follow(_game, 0, still: true);
    _on = false;
    _won = null;
    _revive = null;
    _zoom = false;
    _written = null;
    _task = null;
    _met = null;
    _told = null;
    _solved = null;
    _past.clear();
    _shout = null;
    _then = null;
    _lit = 0;
    _litBefore = QuestBook.lights.value;
    _bar = 0;
    _music = 0;
  }

  bool get _running => _on && !_paused && !_zoom && _written == null && !_play.explaining && !_play.teaching && _revive == null && _won == null;

  void _tick(Duration now) {
    final dt = math.min((now - _last).inMicroseconds / 1e6, 0.05);
    _last = now;
    if (dt <= 0) {
      return;
    }
    if (!_running) {
      return;
    }
    _game.step(dt, _pad);
    _camera.follow(_game, dt);
    if (_game.errand != _met) {
      setState(() => _met = _game.errand);
    }
    if (_toldFor > 0 && (_toldFor -= dt) <= 0) {
      setState(() => _told = null);
    }
    if (_shoutFor > 0 && (_shoutFor -= dt) <= 0) {
      if (_then case final then?) {
        _say(then, 2.2);
      } else {
        setState(() => _shout = null);
      }
    }
    _music -= dt;
    if (_music <= 0) {
      final mood = (_game.crystals.isNotEmpty || _game.tokens.isNotEmpty) && _game.pace < 0.2
          ? MusicMood.think
          : _game.chaser != null || _game.inArena
              ? MusicMood.rush
              : MusicMood.run;
      Sfx.music(_bar++, mood);
      _music = Sfx.bar(mood);
    }
    _hud.value++;
  }

  void _say(String words, [double seconds = 1.9]) {
    _shoutFor = seconds;
    _then = null;
    setState(() => _shout = words);
  }

  /// Something was solved: the whole of it is shown, and it is one light more in the kingdom, for good.
  void _found(PlayRound round) {
    _told = round.steps.last;
    _solved = round;
    _past.add(round);
    _toldFor = _drawn(round) ? 14 : 9;
    _lit++;
    QuestBook.shine();
  }

  /// What came back to this place with the last light.
  void _brighter() => _then = Strings.lightBack[(_game.lights - 1).clamp(0, Strings.lightBack.length - 1)];

  void _beat(Beat beat) {
    switch (beat) {
      case Beat.jump:
        Sfx.jump();
      case Beat.leap:
        Sfx.leap();
      case Beat.fire:
        Sfx.zap();
      case Beat.pop:
        Sfx.caught(_game.combo);
      case Beat.gem:
        Sfx.star(_tune++);
      case Beat.box:
        Sfx.gem();
      case Beat.spring:
        Sfx.whoosh();
      case Beat.mega:
        Sfx.unlock();
      case Beat.star:
        Sfx.fanfare();
        _say(Strings.questStar);
      case Beat.hurt:
        Sfx.oof();
      case Beat.bubble:
        Sfx.oof();
        _say(Strings.questBubble);
      case Beat.ask:
        Sfx.portal();
      case Beat.errand:
        Sfx.portal();
        _say(Strings.errandNew);
      case Beat.helped:
        Sfx.cheer(0.7);
        _say(Strings.errandGot(_task!.index));
        _brighter();
      case Beat.open:
        Sfx.unlock();
        _say(Strings.questOpened[_game.level.stops.where((s) => s.open).length - 1]);
        _brighter();
      case Beat.chase:
        Sfx.slam();
        _say(Strings.questChase);
      case Beat.first:
        Sfx.cheer(0.7);
        _say(Strings.questFirst, 2.4);
      case Beat.shield:
        Sfx.slam();
        _say(_game.boss.broken > 0 ? Strings.questShield : _game.helped > 0 ? Strings.errandBoss : Strings.questBoss);
      case Beat.struck:
        Sfx.slam();
        _say(Strings.questStruck);
      case Beat.slam:
        Sfx.drop();
      case Beat.win:
        Sfx.fanfare();
        _say(Strings.questWin, 3);
      case Beat.laid:
        Sfx.star(_tune++);
      case Beat.sent:
        Sfx.whoosh();
      case Beat.fits:
        Sfx.cheer(0.7);
        _say(switch (_game.work!.kind) {
          WorkKind.bridge => Strings.bridgeFits,
          WorkKind.cannon => Strings.cannonFits,
          WorkKind.tank => Strings.tankFits,
          WorkKind.sling => Strings.slingFits,
        });
      case Beat.falls:
        Sfx.drop();
        _say(_off(_game.work!));
      case Beat.land || Beat.choose:
        break;
    }
  }

  /// The game came to a place where something is asked.
  void _ask() {
    if (_play.solved) {
      _play.next();
    }
    if (_play.finished) {
      // There are more places than questions: another set on the same topic.
      _wantsMore = true;
      _play.load(subject: widget.subject, topic: _play.set?.subtopicId ?? widget.topic);
      return;
    }
    _hang();
  }

  void _hang() {
    if (_play.round case final round? when !_play.solved) {
      if (_game.errand case final errand?) {
        final task = _task;
        if (task == null || task.index != errand.index || !identical(task.round, round)) {
          _task = ErrandTask.of(round, errand.kind, index: errand.index, seed: _game.seed, gone: _play.gone);
        }
        _lay();
      } else {
        if (_task case final task? when task.sentence || task.scroll) {
          // What was said about a piece says nothing about the answers.
          _play.say(null);
        }
        if (_workHere(round) case final work?) {
          _game.build(work);
        } else {
          _game.hang(round.answers.length);
          for (final c in _game.crystals) {
            c.gone = _play.gone.contains(c.index);
          }
        }
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// No hearts are left. One question fills them, and the road goes on from the same spot.
  void _empty() {
    final set = _play.set;
    final now = _play.round;
    // While another set is on its way there is nothing to ask, and then the hearts just come back.
    final round = set == null || _play.loading ? null : Revive.pick(set, now: now, before: _past, times: _revived);
    Sfx.oof();
    if (round == null) {
      _game.revive();
      return;
    }
    _revived++;
    _let();
    setState(() => _revive = Revive(round));
    _focus.requestFocus();
  }

  void _fill(int i) {
    final revive = _revive;
    if (revive == null || revive.full || revive.gone.contains(i) || i >= revive.round.answers.length) {
      return;
    }
    setState(() => revive.choose(i));
    revive.solved ? Sfx.success() : Sfx.tip();
    _focus.requestFocus();
  }

  void _showFill() {
    setState(() => _revive!.shown = true);
    _focus.requestFocus();
  }

  void _filled() {
    setState(() => _revive = null);
    _game.revive();
    Sfx.unlock();
    _focus.requestFocus();
  }

  /// What is made of the answer here, where there is movement and nobody asked for answers to choose from. Any place
  /// can have a cannon or a tank. Only the first gate has a pit for a bridge, and at the big one a star is thrown.
  Work? _workHere(PlayRound round) {
    final kind = _game.asking?.kind;
    if (!_moves || Support.on(Support.chooseAnswers) || kind == null) {
      return null;
    }
    final work = workOf(round);
    return work?.kind != WorkKind.bridge || kind == StopKind.bridge ? work : kind == StopKind.boss ? work!.thrown() : null;
  }

  String _off(Work work) => switch ((work.kind, work.short)) {
        (WorkKind.bridge, true) => Strings.bridgeShort,
        (WorkKind.bridge, false) => Strings.bridgeLong,
        (WorkKind.cannon, true) => Strings.cannonLow,
        (WorkKind.cannon, false) => Strings.cannonHigh,
        (WorkKind.tank, true) => Strings.tankLow,
        (WorkKind.tank, false) => Strings.tankHigh,
        (WorkKind.sling, true) => Strings.slingShort,
        (WorkKind.sling, false) => Strings.slingLong,
      };

  /// Who helped Poppy has the planks. How many are needed is still a question, a small one, and it is one more.
  bool _stillAsks(Stop stop) {
    final set = _play.set;
    if (stop.kind != StopKind.bridge || !_moves || Support.on(Support.chooseAnswers) || set == null || _play.loading || _play.finished || !_play.solved) {
      return false;
    }
    final fit = set.easier.where((r) => workOf(r) != null).lastOrNull;
    if (fit == null) {
      return false;
    }
    _play.also(fit);
    return true;
  }

  int _misses = 0;
  PlayRound? _missed;

  /// Nobody knows how this number came to be, so the solution is told from its beginning: one step more after each
  /// miss, and never the one with the answer.
  String _next(PlayRound round) {
    if (!identical(_missed, round)) {
      _missed = round;
      _misses = 0;
    }
    final right = round.answers.firstWhere((a) => a.right).text.trim();
    bool tells(String? words) => words != null && RegExp('(^|[^0-9./])${RegExp.escape(right)}(?![0-9]|[./][0-9])').hasMatch(words.split('=').last);
    final steps = [
      for (final s in round.steps.take(math.max(1, round.steps.length - 1)))
        if (!tells(s.math) && !RegExp('= *${RegExp.escape(right)}(?![0-9])').hasMatch(s.text)) s,
    ];
    if (steps.isEmpty) {
      return Strings.questMore;
    }
    final step = steps[math.min(_misses++, steps.length - 1)];
    return step.math == null ? step.text : '${step.text} \u2066${step.math}\u2069';
  }

  /// What was made was sent on its way.
  void _sent(Work work, bool fits) {
    final round = _play.round;
    if (round == null || _play.solved) {
      return;
    }
    if (fits) {
      Sfx.success();
      _found(round);
      _play.solve();
    } else {
      final (i, why) = metAs(round, work);
      _play.miss(i, [_off(work), why ?? _next(round)].join(' '));
    }
  }

  void _choose(int i) {
    final round = _play.round;
    if (round == null || _play.solved || i >= round.answers.length || _play.gone.contains(i)) {
      return;
    }
    final answer = round.answers[i];
    _game.answer(i, answer.right);
    if (answer.right) {
      Sfx.success();
      _found(round);
      _play.solve();
    } else {
      Sfx.tip();
      _play.miss(i, answer.hint);
    }
  }

  void _lay() {
    final task = _task!, texts = task.texts;
    _game.errand?.kind = task.kind;
    _game.lay(texts.length, gone: {
      for (final (i, t) in texts.indexed)
        if (t == null) i,
    });
  }

  /// Something was caught for somebody on the way.
  void _pick(int i) {
    final task = _task, round = _play.round;
    if (task == null || round == null || _play.solved || _game.errand == null) {
      return;
    }
    final (what, :fresh, :whole) = task.pick(i);
    _game.picked(i, what);
    if (whole) {
      if (task.sentence || task.scroll) {
        // The way was shown line by line, so this says nothing yet about what is known without it.
        _play.show();
      }
      Sfx.success();
      _found(round);
      _play.solve();
      _game.help();
    } else if (what == Pick.taken) {
      _play.say(null);
      if (fresh) {
        _lay();
      }
    } else if (task.hint case final hint?) {
      Sfx.tip();
      // A word for later is only a word for later.
      task.sentence ? _play.say(hint) : _play.miss(task.scroll ? -1 : i, hint);
    }
  }

  void _finish() {
    final done = {
      if (_game.popped >= 15) 0,
      if (_game.gems >= 60) 1,
      if (_game.star) 2,
      if (_game.first) 3,
      if (_game.helped == 3) 4,
    };
    final topic = _play.set?.subtopicId ?? widget.topic ?? widget.subject;
    _record = QuestBook.write(topic, _game.score, done);
    Sfx.fanfare();
    _let();
    setState(() => _won = done);
  }

  void _changed() {
    if (_wantsMore && _play.set != null && !_play.loading && _play.teaching) {
      _wantsMore = false;
      _play.start();
      _hang();
    }
    if (_play.explaining) {
      _let();
      _explained = true;
    } else if (_explained) {
      // The card took the keyboard with it. The road gets it back.
      _explained = false;
      _focus.requestFocus();
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _start() {
    Sfx.whoosh();
    _play.start();
    setState(() => _on = true);
    _focus.requestFocus();
    if (!_moves) {
      _game.arriveStill();
      _camera.follow(_game, 0, still: true);
    }
  }

  void _pause(bool on) {
    _let();
    setState(() => _paused = on);
    if (!on) {
      _focus.requestFocus();
    }
  }

  void _large(bool on) {
    _let();
    setState(() => _zoom = on);
    if (!on) {
      _focus.requestFocus();
    }
  }

  /// An answer is made here, and nothing is on its way yet.
  bool get _writes => _running && _moves && !(_game.work?.sent ?? true);

  void _write([int? digit]) {
    if (!_writes) {
      return;
    }
    _let();
    setState(() {
      _written = Written.of(_game.work!);
      if (digit != null) {
        _touch = false;
        _written!.digit(digit);
      }
    });
    _focus.requestFocus();
  }

  void _unwrite() {
    _let();
    setState(() => _written = null);
    _focus.requestFocus();
  }

  /// What was written is made at once, and sent.
  void _sendWritten() {
    final written = _written!, work = _game.work;
    if (!written.whole) {
      return;
    }
    _unwrite();
    if (work is Parts) {
      work.write(written.some, written.of);
    } else {
      work?.measure(written.number);
    }
    _game.send();
  }

  /// The keys while an answer is written. Null for one that means nothing here.
  VoidCallback? _writeKey(KeyEvent event, bool focused) {
    final written = _written!, k = event.logicalKey;
    if (digitOf(event) case final d?) {
      return () => written.digit(d);
    }
    if (written.point && isPoint(event)) {
      return written.dot;
    }
    if (!written.fraction && (isLine(event) || k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.arrowUp)) {
      return () {};
    }
    if (isLine(event) || k == LogicalKeyboardKey.arrowDown) {
      return () => written.low = true;
    }
    if (k == LogicalKeyboardKey.arrowUp) {
      return () => written.low = false;
    }
    if (k == LogicalKeyboardKey.backspace) {
      return written.erase;
    }
    if (k == LogicalKeyboardKey.escape) {
      return _unwrite;
    }
    if ((k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) && focused) {
      return written.whole ? _sendWritten : () => written.low = written.fraction && written.top.isNotEmpty;
    }
    return null;
  }

  /// The question with its drawing as large as the screen has room for.
  Widget _closer(ThemeData page, PlayRound round, Size size) => Card(
        key: const ValueKey('quest-closer'),
        margin: EdgeInsets.zero,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(round.text, textAlign: TextAlign.center, style: page.textTheme.titleMedium?.copyWith(height: 1.35)),
              if (round.math case final line?) PlayLine(line, size: 26),
              const SizedBox(height: 10),
              QuestionPicture(round.picture!, height: math.min(300, math.min(size.height * 0.5, (math.min(size.width, 560) - 80) / 1.3)), width: math.min(430, math.min(size.width, 560) - 76), plate: true),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(key: const ValueKey('quest-closer-go'), autofocus: true, onPressed: () => _large(false), child: const Text(Strings.questResume)),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      _large(false);
                      _play.explain(true);
                    },
                    icon: const Icon(Icons.lightbulb_outline),
                    label: Text(_play.subject == 'english' ? Strings.playHelp : Strings.shopHow),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  /// Another world: a new level in a new place, on the same topic or on the next one.
  void _another({required bool same}) {
    final topic = same ? _play.set?.subtopicId ?? widget.topic : null;
    setState(_newGame);
    _play.load(subject: _play.subject, topic: topic);
  }

  // ---- The hands ----

  static final _leftKeys = {LogicalKeyboardKey.arrowLeft}, _rightKeys = {LogicalKeyboardKey.arrowRight};

  /// The letters are told by their place, so they work with any language of the keyboard.
  void _readKeys(Set<PhysicalKeyboardKey> held) {
    bool any(Iterable<PhysicalKeyboardKey> keys) => keys.any(held.contains);
    _pad
      ..left = _leftKeys.any(_keys.contains) || any(const [PhysicalKeyboardKey.keyA]) || _fingers.contains('left')
      ..right = _rightKeys.any(_keys.contains) || any(const [PhysicalKeyboardKey.keyD]) || _fingers.contains('right')
      ..jump = _keys.contains(LogicalKeyboardKey.arrowUp) || _keys.contains(LogicalKeyboardKey.space) || any(const [PhysicalKeyboardKey.keyW]) || _fingers.contains('jump')
      ..fire = any(const [PhysicalKeyboardKey.keyX, PhysicalKeyboardKey.keyF, PhysicalKeyboardKey.controlLeft, PhysicalKeyboardKey.controlRight]) || _fingers.contains('fire');
  }

  final _held = <PhysicalKeyboardKey>{};

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (_written != null && !_play.explaining) {
      final does = event is KeyUpEvent ? null : _writeKey(event, node.hasPrimaryFocus);
      if (does == null) {
        return KeyEventResult.ignored;
      }
      setState(does);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && _writes) {
      if (digitOf(event) case final d?) {
        _write(d);
        return KeyEventResult.handled;
      }
    }
    // Enter goes on from every card, also when none of its buttons was reached with the keyboard.
    if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter) && node.hasPrimaryFocus && !_showExample && !_play.explaining && _play.set != null && !_play.loading) {
      if (_won != null) {
        _another(same: false);
      } else if (!_on) {
        _start();
      } else if (_paused) {
        _pause(false);
      } else if (_zoom) {
        _large(false);
      } else if (_revive?.full ?? false) {
        _filled();
      } else if (_running && _game.work != null) {
        _game.send();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && (_running || _revive != null && !_paused)) {
      // Only the first five are under something.
      final i = (digitOf(event) ?? 0) - 1;
      if (i >= 0 && i < 5) {
        _revive == null ? _number(i) : _fill(i);
        return KeyEventResult.handled;
      }
    }
    if (!_moves || !_on) {
      return KeyEventResult.ignored;
    }
    if (event is KeyUpEvent) {
      _keys.remove(event.logicalKey);
      _held.remove(event.physicalKey);
      _readKeys(_held);
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.escape || event.physicalKey == PhysicalKeyboardKey.keyP) && _won == null && !_play.explaining) {
      _zoom ? _large(false) : _pause(!_paused);
      return KeyEventResult.handled;
    }
    if (!_running || !node.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    _keys.add(event.logicalKey);
    _held.add(event.physicalKey);
    _readKeys(_held);
    return KeyEventResult.handled;
  }

  /// The number under an answer sends a star to it, from wherever the hero stands.
  void _number(int i) {
    if (!_moves) {
      _choose0(i);
      return;
    }
    if (_touch) {
      setState(() => _touch = false);
    }
    final c = _game.crystals.where((c) => c.index == i && !c.gone && c.fly < 0).firstOrNull;
    if (c != null) {
      _game.fire(to: c);
    }
  }

  void _let() {
    _keys.clear();
    _held.clear();
    _fingers.clear();
    _pad.clear();
  }

  void _finger(String what, bool down) {
    down ? _fingers.add(what) : _fingers.remove(what);
    _readKeys(_held);
  }

  /// A touch on an answer sends a star to it. Anywhere else, the star goes where the hero looks.
  void _tapped(PointerDownEvent e, Size size) {
    if (e.kind == PointerDeviceKind.touch && !_touch) {
      setState(() => _touch = true);
    }
    _focus.requestFocus();
    if (!_running || !_moves) {
      return;
    }
    final (x, y) = QuestView(size, _camera).back(e.localPosition);
    final reach = Stop.field / math.max(1, _game.crystals.length) / 2;
    for (final c in _game.crystals) {
      if (!c.gone && c.fly < 0 && (c.x - x).abs() < reach && y > c.y - 0.3 && y < c.y + Crystal.high + 0.3) {
        _game.fire(to: c);
        return;
      }
    }
    if (_game.hero.cool <= 0) {
      _game.fire();
    }
  }

  // ---- What is seen ----

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context);
    final set = _play.set;
    final ready = set != null && !_play.loading;
    final example = ready && _play.teaching && _showExample;
    final overlay = !_on || _paused || _won != null || _revive != null || _zoom || _written != null || _play.explaining;
    return Theme(
      data: studioDark(context, seed: const Color(0xFF6C7BFF)),
      child: Scaffold(
        backgroundColor: const Color(0xFF120B38),
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: const Color(0x80120B38),
          foregroundColor: Colors.white,
          scrolledUnderElevation: 0,
          toolbarHeight: 48,
          titleSpacing: 8,
          // On a phone the race is under the bar, where it has room.
          title: _on && _won == null && MediaQuery.sizeOf(context).width < 620 ? null : _on && _won == null ? _Race(game: _game, hero: Look.current, hud: _hud) : Text(Strings.questTitle, style: play(20, color: Colors.white)),
          actions: [
            if (_on && _won == null && _moves)
              IconButton(
                key: const ValueKey('quest-pause'),
                tooltip: _paused ? Strings.questResume : Strings.questPaused,
                icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                onPressed: () => _pause(!_paused),
              ),
            if (!_narrow) _sound(),
            IconButton(
              key: const ValueKey('calm-break'),
              tooltip: Strings.breakLabel,
              icon: const Icon(Icons.self_improvement),
              onPressed: () {
                if (_running) {
                  _pause(true);
                }
                CalmBreakScreen.open(context);
              },
            ),
            // The bar never grows past the screen, so that this one is always on it.
            MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: const CrisisButton()),
          ],
        ),
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _key,
          onFocusChange: (on) {
            if (!on) {
              _let();
            }
          },
          child: LayoutBuilder(
            builder: (context, box) {
              final size = box.biggest;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Listener(
                    key: const ValueKey('quest-field'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _tapped(e, size),
                    child: ExcludeSemantics(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: QuestPainter(
                            world: _game,
                            camera: _camera,
                            look: Look.of(_place),
                            friend: Look.current,
                            answers: [for (final a in _play.round?.answers ?? const <PlayAnswer>[]) a.text],
                            signs: _touch ? Strings.questTouch : Strings.questKeys,
                            calm: !_moves,
                            keys: !_touch,
                            task: _game.errand == null ? null : _task,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
                  if (_on && _won == null) ...[
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 4,
                      left: 10,
                      right: _wide(size) ? null : 10,
                      child: IgnorePointer(
                        child: Column(
                          children: [
                            _Hud(game: _game, hud: _hud),
                            if (size.width < 620) _Race(game: _game, hero: Look.current, hud: _hud),
                          ],
                        ),
                      ),
                    ),
                    ..._panel(size),
                    if (_moves && (_touch || size.width < 620)) _Pads(onFinger: _finger),
                    if (_shout case final shout? when _revive == null)
                      IgnorePointer(
                        child: Align(
                          // Never over what there is to catch, or over what was made.
                          alignment: Alignment(0, (_game.work?.kind ?? WorkKind.bridge) != WorkKind.bridge ? (size.width > size.height ? 0.84 : 0.7) : _game.errand != null ? (size.width > size.height ? -0.4 : -0.1) : size.width > size.height ? 0.3 : 0.12),
                          child: _Shout(shout, key: ValueKey(shout), size: size.height < 480 ? 24 : 34),
                        ),
                      ),
                  ],
                  if (overlay) const ModalBarrier(dismissible: false, color: Color(0x66000000)),
                  if (example || _play.explaining)
                    _card(
                      page,
                      // Starting from the example goes straight to the road.
                      PlayExplain(key: ValueKey((set, _play.teaching, _play.turn)), play: _play, world: widget.world),
                    )
                  else if (_won != null)
                    _card(page, _result(page))
                  else if (_paused)
                    _card(
                      page,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(Strings.questPaused, style: play(26, color: page.colorScheme.primary)),
                              const SizedBox(height: 14),
                              FilledButton.icon(key: const ValueKey('quest-resume'), autofocus: true, onPressed: () => _pause(false), icon: const Icon(Icons.play_arrow_rounded), label: const Text(Strings.questResume)),
                              TextButton(key: const ValueKey('quest-leave'), onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.questDoor)),
                              if (_narrow) _sound(),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (_play.round case final round? when _zoom && round.picture != null)
                    _card(page, _closer(page, round, size))
                  else if ((_written, _play.round, _game.work) case (final written?, final round?, final work?))
                    _card(
                      page,
                      WriteCard(
                        round: round,
                        work: work,
                        written: written,
                        hint: _play.hint,
                        onChange: () {
                          _focus.requestFocus();
                          setState(() {});
                        },
                        onSend: _sendWritten,
                        onClose: _unwrite,
                        onExplain: () {
                          _unwrite();
                          _play.explain(true);
                        },
                      ),
                    )
                  else if (_revive case final revive?)
                    _card(
                      page,
                      ReviveCard(
                        key: ObjectKey(revive),
                        revive: revive,
                        english: _play.subject == 'english',
                        keys: !_touch,
                        seen: revive.full && _drawn(revive.round) ? _Seen(round: revive.round, small: size.height < 800) : null,
                        onChoose: _fill,
                        onShow: _showFill,
                        onGo: _filled,
                      ),
                    )
                  else if (!_on)
                    ready ? _card(page, _intro(page, set)) : Center(child: _play.loading ? const CircularProgressIndicator() : _card(page, _retry())),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// On a small phone the sound is turned on and off from the cards, and the bar keeps what must be in it.
  bool get _narrow => MediaQuery.sizeOf(context).width < 400;

  Widget _sound() => IconButton(
        key: const ValueKey('quest-sound'),
        tooltip: Sfx.muted ? Strings.soundOn : Strings.soundOff,
        icon: Icon(Sfx.muted ? Icons.volume_off_outlined : Icons.volume_up_outlined),
        onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
      );

  bool _showExample = false;

  Widget _card(ThemeData page, Widget child) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 54, 14, 14),
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Theme(data: page, child: Arrive(child: child))),
          ),
        ),
      );

  Widget _retry() => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(Strings.questRetry, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(key: const ValueKey('quest-retry'), onPressed: () => _play.load(subject: widget.subject, topic: widget.topic), child: const Text(Strings.skyTryAgain)),
            ],
          ),
        ),
      );

  /// The story of this world, and what can be won in it.
  Widget _intro(ThemeData page, PlaySet set) {
    final scheme = page.colorScheme;
    final done = QuestBook.pages.value[set.subtopicId]?.done ?? const <int>{};
    return Card(
      key: const ValueKey('quest-intro'),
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
                children: [
                  ExcludeSemantics(child: SizedBox(height: 120, width: 210, child: CustomPaint(painter: _Portrait(_place)))),
                  Text(_bossName, style: play(28, color: scheme.primary)),
                  const SizedBox(height: 4),
                  Text(Strings.questStory(_bossName), textAlign: TextAlign.center, style: page.textTheme.titleMedium?.copyWith(height: 1.35)),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(16)),
                    child: Text(Strings.questTopic(set.title), textAlign: TextAlign.center, style: play(16, color: scheme.onPrimaryContainer)),
                  ),
                  const SizedBox(height: 10),
                  for (final (i, text) in _goals) _Goal(text, done: done.contains(i)),
                  const SizedBox(height: 8),
                  Text('⏸ ${Strings.questFreeze}', textAlign: TextAlign.center, style: page.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  key: const ValueKey('quest-go'),
                  autofocus: true,
                  onPressed: _start,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18), textStyle: play(20)),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text(Strings.questGo),
                ),
                TextButton(key: const ValueKey('quest-teach'), onPressed: _example, child: const Text(Strings.questTeach)),
                if (widget.onMap case final map?) TextButton(key: const ValueKey('quest-map'), onPressed: map, child: const Text(Strings.questMap)),
                if (_narrow) _sound(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _example() {
    setState(() => _showExample = true);
    // Its own button closes the example, and then the road begins.
    void watch() {
      if (!_play.teaching) {
        _play.removeListener(watch);
        _showExample = false;
        if (!_on) {
          _start();
        }
      }
    }

    _play.addListener(watch);
  }

  /// The room beside the answers, when they hang in the middle.
  double _side(Size size) => QuestView.side(size, QuestView(size, _camera).tile);
  bool _wide(Size size) => QuestView.beside(size, QuestView(size, _camera).tile);

  /// The question beside the road, or over it on a narrow screen.
  List<Widget> _panel(Size size) {
    final round = _play.round;
    final task = _game.errand == null ? null : _task;
    final asking = (_game.asking != null || task != null) && round != null && !_play.solved;
    if (!asking && _told == null) {
      return const [];
    }
    final view = QuestView(size, _camera);
    final side = _side(size), wide = _wide(size);
    // The bar and what is counted are over it, and on a phone the race is too.
    final top = MediaQuery.paddingOf(context).top + 48 + (size.width < 620 ? 80 : 38);
    final over = view.base - (_game.inArena ? 9.3 : 6.2) * view.tile;
    final panel = _Panel(
      key: const ValueKey('quest-panel'),
      play: _play,
      told: _told,
      solved: _solved,
      kind: asking ? _game.asking?.kind : null,
      task: asking && _game.asking == null ? task : null,
      game: _game,
      hud: _hud,
      still: !_moves,
      keys: !_touch,
      onChoose: _choose0,
      onLarge: () => _large(true),
      onWrite: _write,
      small: !wide || size.height < 480,
    );
    return [
      if (wide)
        Positioned(left: 10, top: top, width: math.min(side, 360), child: ConstrainedBox(constraints: BoxConstraints(maxHeight: size.height - top - (_touch && _moves ? 104 : 20)), child: panel))
      else
        Positioned(
          left: 8,
          right: 8,
          top: top,
          child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: 560, maxHeight: _moves ? math.max(size.width < 620 ? 150 : 196, over - top) : size.height * 0.6), child: panel)),
        ),
    ];
  }

  /// An answer that was touched on a screen without movement.
  void _choose0(int i) {
    final before = _play.solved;
    _choose(i);
    if (!before && _play.solved) {
      _game.arriveStill();
      _camera.follow(_game, 0, still: true);
      setState(() {});
    }
  }

  Widget _result(ThemeData page) {
    final scheme = page.colorScheme;
    final won = _won!;
    return Card(
      key: const ValueKey('quest-won'),
      margin: EdgeInsets.zero,
      elevation: 16,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Strings.questWin, style: play(34, color: scheme.primary)),
                  Text(Strings.questWon, style: page.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  KingdomView(key: const ValueKey('quest-kingdom'), lights: QuestBook.lights.value, before: _litBefore, height: MediaQuery.sizeOf(context).height < 560 ? 130 : 190),
                  const SizedBox(height: 8),
                  Text('☀️ ${Strings.lightWon(_lit)}', key: const ValueKey('quest-lit'), textAlign: TextAlign.center, style: play(22, color: scheme.primary)),
                  if (_play.set case final set?) Text(Strings.lightBy(set.title), textAlign: TextAlign.center, style: page.textTheme.titleMedium?.copyWith(height: 1.35)),
                  if (kingdomBuilt(QuestBook.lights.value) > kingdomBuilt(_litBefore))
                    Text('🏗 ${Strings.lightBuilt(Strings.kingdomThings[kingdomBuilt(QuestBook.lights.value) - 1])}', key: const ValueKey('quest-built'), textAlign: TextAlign.center, style: play(18, color: scheme.tertiary)),
                  const SizedBox(height: 10),
                  // On a screen without movement nothing was collected, so nothing is counted.
                  if (_moves) ...[
                    Text(Strings.questScore(_game.score), style: play(28, color: scheme.onSurface)),
                    if (_record) Text('🏆 ${Strings.questRecord}', key: const ValueKey('quest-record'), style: play(20, color: scheme.tertiary)),
                    const SizedBox(height: 8),
                    for (final (i, text) in _goals) _Goal(text, done: won.contains(i)),
                  ],
                ],
              ),
            ),
          ),
          // The way on is always seen, however much there is over it.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(key: const ValueKey('quest-next'), onPressed: () => _another(same: false), icon: const Icon(Icons.bolt_rounded), label: const Text(Strings.questNext)),
                FilledButton.tonal(key: const ValueKey('quest-again'), onPressed: () => _another(same: true), child: const Text(Strings.questAgain)),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.questDoor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What can be done in a level, each by its number in the book.
final _goals = [(4, Strings.errandGoal), ...[...Strings.questSide, Strings.questRace].indexed];

class _Goal extends StatelessWidget {
  const _Goal(this.text, {required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(done ? Icons.star_rounded : Icons.star_outline_rounded, color: done ? const Color(0xFFFFB300) : Theme.of(context).colorScheme.outline, size: 24),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
          ],
        ),
      );
}

class _Portrait extends CustomPainter {
  const _Portrait(this.kind);

  final LookKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height * 0.56);
    canvas.scale(size.height / 3.6);
    paintBoss(canvas, kind, 1.2, angry: true);
  }

  @override
  bool shouldRepaint(_Portrait old) => old.kind != kind;
}

/// How far the hero and the one who runs the same way are, on one line.
class _Race extends StatelessWidget {
  const _Race({required this.game, required this.hero, required this.hud});

  final World game;
  final Look hero;
  final ValueNotifier<int> hud;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(height: 44, child: RepaintBoundary(child: CustomPaint(size: const Size(double.infinity, 44), painter: _RacePainter(game, hero, hud)))),
        ),
      );
}

class _RacePainter extends CustomPainter {
  _RacePainter(this.game, this.hero, this.hud) : super(repaint: hud);

  final World game;
  final Look hero;
  final ValueNotifier<int> hud;

  @override
  bool shouldRepaint(_RacePainter old) => old.game != game;

  @override
  void paint(Canvas canvas, Size size) {
    const edge = 20.0;
    final y = size.height * 0.72, wide = size.width - 2 * edge;
    final line = Paint()
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(edge, y), Offset(edge + wide, y), line..color = const Color(0x55FFFFFF));
    canvas.drawLine(Offset(edge, y), Offset(edge + wide * game.way, y), line..color = const Color(0xFFFFC53D));
    for (final s in game.level.stops) {
      canvas.drawCircle(Offset(edge + wide * s.start / game.bossX, y), 6, Paint()..color = s.open ? const Color(0xFF7CFFB2) : const Color(0xFFB9A9FF));
    }
    for (final (at, rival) in [(game.rivalWay, true), (game.way, false)]) {
      canvas.save();
      canvas.translate(edge + wide * at, y + 3);
      canvas.scale(26);
      rival ? paintRival(canvas, 0, false) : paintQuestHero(canvas, hero, 1);
      canvas.restore();
    }
  }
}

/// Hearts, gems and the side quests, small at the top.
class _Hud extends StatelessWidget {
  const _Hud({required this.game, required this.hud});

  final World game;
  final ValueNotifier<int> hud;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: hud,
        builder: (context, _) {
          final shown = (game.hero.hearts, game.popped, game.gems, game.star, game.score);
          final gifts = [for (final e in game.level.errands) e.done];
          return _HudRow(shown, gifts, game.lights, key: const ValueKey('quest-hud'));
        },
      );
}

class _HudRow extends StatelessWidget {
  const _HudRow(this.shown, this.gifts, this.lights, {super.key});

  /// How much of the light is back.
  final int lights;

  /// What was given by those who were helped.
  final List<bool> gifts;

  final (int, int, int, bool, int) shown;

  @override
  Widget build(BuildContext context) {
    final (hearts, popped, gems, star, score) = shown;
    Widget bit(String text, {bool done = false}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(text, textDirection: TextDirection.ltr, style: play(15, color: done ? const Color(0xFFFFE27A) : Colors.white)),
        );
    return Semantics(
      label: Strings.questHearts(hearts),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: const Color(0x99120B38), borderRadius: BorderRadius.circular(18)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < World.fullHearts; i++) Icon(Icons.favorite, size: 20, color: i < hearts ? const Color(0xFFFF4D6D) : const Color(0x44FFFFFF)),
                const SizedBox(width: 8),
                CustomPaint(size: const Size(28, 28), painter: SunPainter(lights)),
                const SizedBox(width: 4),
                for (final (i, on) in gifts.indexed) Padding(padding: const EdgeInsets.symmetric(horizontal: 1), child: CustomPaint(size: const Size(24, 24), painter: GiftPainter(i, on))),
                bit('👾 $popped${popped < 15 ? '/15' : ' ✓'}', done: popped >= 15),
                bit('💎 $gems${gems < 60 ? '/60' : ' ✓'}', done: gems >= 60),
                bit(star ? '⭐ ✓' : '⭐ ?', done: star),
                bit('$score'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _why = play(14, color: const Color(0xFF8FE3FF));

/// What is asked now, and what was just found. The world around it goes on.
class _Panel extends StatelessWidget {
  const _Panel({super.key, required this.play, required this.told, required this.solved, required this.kind, this.task, required this.game, required this.hud, required this.still, required this.keys, required this.onChoose, required this.onLarge, required this.onWrite, required this.small});

  final VoidCallback onLarge, onWrite;
  final PlayLearning play;
  final MathLine? told;
  final PlayRound? solved;
  final StopKind? kind;

  /// Who asks, when it is somebody on the way.
  final ErrandTask? task;
  final World game;
  final ValueNotifier<int> hud;
  final bool still, keys, small;
  final ValueChanged<int> onChoose;

  static String _ask(Work work) => switch (work.kind) {
        WorkKind.bridge => Strings.bridgeAsk,
        WorkKind.cannon => Strings.cannonAsk,
        WorkKind.tank => work is Parts ? Strings.partsAsk : Strings.tankAsk,
        WorkKind.sling => Strings.slingAsk,
      };

  static String _make(Work work, bool keys) => work is Parts ? (keys ? Strings.partsHowKeys : Strings.partsHow) : switch ((work.kind, keys)) {
        (WorkKind.tank, true) => Strings.tankHowKeys,
        (WorkKind.tank, false) => Strings.tankHow,
        (WorkKind.bridge, true) => Strings.bridgeHowKeys,
        (WorkKind.bridge, false) => Strings.bridgeHow,
        (WorkKind.cannon, true) => Strings.cannonHowKeys,
        (WorkKind.cannon, false) => Strings.cannonHow,
        (WorkKind.sling, true) => Strings.slingHowKeys,
        (WorkKind.sling, false) => Strings.slingHow,
      };

  static String _how(ErrandTask task) => task.sentence
      ? Strings.errandSentenceHow
      : task.scroll
          ? Strings.errandScrollHow
          : task.kind == ErrandKind.chests
              ? Strings.errandChestsHow
              : Strings.errandThievesHow;

  @override
  Widget build(BuildContext context) {
    final round = kind == null && task == null ? null : play.round;
    const white = Colors.white;
    final hint = play.hint == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Semantics(liveRegion: true, child: Text('💡 ${play.hint}', key: const ValueKey('quest-hint'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFE9A8), fontSize: 15, height: 1.3))),
          );
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(
        color: const Color(0xEB1C1147),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: round == null ? const Color(0xFFFFD36B) : const Color(0xFF8FE3FF), width: 1.6),
        boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 16)],
      ),
      // The way to get help is always seen, however long the question is.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: _Scroll(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (told case final told? when !still || round == null || play.gone.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: LayoutBuilder(builder: (context, box) {
                  final words = Semantics(
                    liveRegion: true,
                    child: Column(
                      key: const ValueKey('quest-told'),
                      children: [
                        Text('✨ ${told.text}', textAlign: TextAlign.center, style: TextStyle(color: const Color(0xFFFFE9A8), fontSize: round == null && !small ? 16 : 14, height: 1.3)),
                        if (told.math case final math?) PlayLine(math, size: round == null && !small ? 24 : 18, color: const Color(0xFFFFE08A)),
                      ],
                    ),
                  );
                  // The next question has its own picture, and needs the room.
                  final seen = solved != null && round == null && _drawn(solved!) ? solved : null;
                  if (seen == null) {
                    return words;
                  }
                  final picture = _Seen(key: ObjectKey(seen), round: seen, small: small);
                  // On a phone it stands beside the words, so the road, and the one who waits at its end, stay in sight.
                  return small && box.maxWidth > 300
                      ? Row(children: [Expanded(child: words), const SizedBox(width: 8), SizedBox(width: 166, child: picture)])
                      : Column(children: [words, const SizedBox(height: 6), picture]);
                }),
              ),
            if (round != null) ...[
              // Where there is little room, what was just said stands over the question, in the place of who asks.
              if (small && hint != null)
                hint
              else if (task case final task?)
                Text('📜 ${Strings.errandFrom(task.index)}', key: const ValueKey('quest-errand'), textAlign: TextAlign.center, style: _why)
              else if (game.work != null)
                // In one line, since the room is for the question.
                FittedBox(fit: BoxFit.scaleDown, child: Text(_ask(game.work!), key: const ValueKey('quest-bridge'), textAlign: TextAlign.center, style: _why.copyWith(fontSize: 16)))
              else if (!small)
                Text('⚡ ${Strings.questAsk[kind!.index]}', textAlign: TextAlign.center, style: _why),
              const SizedBox(height: 4),
              // A sentence that is put together is asked by its words alone.
              if (task?.sentence != true) LayoutBuilder(
                builder: (context, box) {
                  // The exercise stands under its words, so a drawing never pushes it out of sight.
                  final words = Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(round.text, textAlign: TextAlign.center, style: TextStyle(color: white, fontSize: round.text.length > 120 || small ? 15 : 17, height: 1.3, fontWeight: FontWeight.w600)),
                    if (round.math case final line?) PlayLine(line, key: const ValueKey('quest-exercise'), size: small ? 22 : 28, color: white),
                  ]);
                  final picture = round.picture;
                  // A touch makes it large.
                  Widget seen(Widget drawing) => Semantics(
                        button: true,
                        hint: Strings.questZoom,
                        child: GestureDetector(
                          key: const ValueKey('quest-zoom'),
                          onTap: onLarge,
                          child: Stack(
                            alignment: Alignment.bottomLeft,
                            children: [drawing, const Padding(padding: EdgeInsets.all(3), child: Icon(Icons.zoom_in_rounded, size: 20, color: Color(0xFF6A55B8)))],
                          ),
                        ),
                      );
                  // On a phone a picture stands beside its words, so both are seen over the road.
                  return picture == null
                      ? words
                      : box.maxWidth > 290 && small
                          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: words), const SizedBox(width: 8), seen(QuestionPicture(picture, height: 88, width: (box.maxWidth * (round.text.length > 90 ? 0.38 : 0.46)).clamp(125, 190), plate: true))])
                          : Column(children: [words, const SizedBox(height: 6), seen(QuestionPicture(picture, height: math.min(165, (box.maxWidth - 16) / 1.45), width: box.maxWidth - 16, plate: true))]);
                },
              ),
              // What is compared is seen also when it does not hang over the road.
              if (game.work case Work(among: [final a, ...final rest]) when task == null) PlayLine([a, ...rest].join('   ?   '), key: const ValueKey('quest-among'), size: small ? 22 : 28, color: white),
              if (task case final task? when task.scroll || task.sentence) ...[
                if (task.step case final step?) Padding(padding: const EdgeInsets.only(top: 4), child: Text(step, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFDCE3FF), fontSize: 15, height: 1.3))),
                for (final line in task.lines) PlayLine(line, size: small ? 20 : 24, color: const Color(0xFFFFE08A)),
              ],
              if (!small) ?hint,
              if (still)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (i, a) in round.answers.indexed)
                        FilledButton(
                          key: ValueKey('quest-answer-$i'),
                          onPressed: play.gone.contains(i) ? null : () => onChoose(i),
                          child: PlayLine(a.text, size: 20),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                      still ? Strings.questHowStill : game.work != null ? _make(game.work!, keys) : task != null ? _how(task!) : keys ? Strings.questHowKeys(round.answers.length) : Strings.questHow,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFDCE3FF), fontSize: 14, height: 1.3),
                    ),
            ],
          ],
          ))),
          if (round != null)
            MediaQuery.withClampedTextScaling(maxScaleFactor: small ? 1.15 : 1.5, child:
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  if (!still && game.work != null && task == null)
                    FilledButton(
                      key: const ValueKey('quest-write-button'),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8FF6FF), foregroundColor: const Color(0xFF2A1E5C), visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 14)),
                      onPressed: onWrite,
                      child: Text(game.work is Parts ? Strings.writeFraction : Strings.writeNumber),
                    ),
                  // On a small screen the drawing may be below what is seen, so the way to it is here too.
                  if (small && round.picture != null)
                    IconButton(key: const ValueKey('quest-zoom-button'), tooltip: Strings.questZoom, visualDensity: VisualDensity.compact, onPressed: onLarge, icon: const Icon(Icons.zoom_in_rounded, color: white))
                  else if (!still && game.work == null)
                    ListenableBuilder(
                      listenable: hud,
                      builder: (context, _) => Opacity(
                        opacity: game.pace < 0.2 ? 1 : 0,
                        child: const Text(Strings.questWaits, style: TextStyle(color: Color(0xFFB9C7FF), fontSize: 13)),
                      ),
                    ),
                  if (Speaker.available)
                    IconButton(
                      tooltip: Strings.readAloud,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => readLines(playLines(round, english: play.subject == 'english'), context: context),
                      icon: const Icon(Icons.volume_up_outlined, color: white),
                    ),
                  FilledButton.icon(
                    key: const ValueKey('quest-how'),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFC53D), foregroundColor: const Color(0xFF2A1E5C), visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 14)),
                    onPressed: () => play.explain(true),
                    icon: const Icon(Icons.lightbulb_outline),
                    // Where there is little room both buttons stand in one row, so the question is seen.
                    label: Text(play.subject == 'english' ? Strings.playHelp : game.work != null && MediaQuery.sizeOf(context).width < 400 ? Strings.writeHelp : Strings.shopHow),
                  ),
                ],
              )),
        ],
      ),
    );
  }
}

/// What may be longer than its place. When it is, a bar at its side says that there is more.
class _Scroll extends StatefulWidget {
  const _Scroll({required this.child});

  final Widget child;

  @override
  State<_Scroll> createState() => _ScrollState();
}

class _ScrollState extends State<_Scroll> {
  final _at = ScrollController();

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawScrollbar(
        controller: _at,
        thumbVisibility: true,
        thumbColor: const Color(0xFF8FE3FF),
        radius: const Radius.circular(4),
        thickness: 5,
        child: SingleChildScrollView(controller: _at, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: widget.child)),
      );
}

bool _drawn(PlayRound round) => round.picture?.kind == 'figure' || round.visual != null;

/// What was just solved, to see: the drawing of the question with the answer where the question mark was, and then the
/// solution as it happens. Where there is room both are seen, and on a phone one comes after the other.
class _Seen extends StatefulWidget {
  const _Seen({super.key, required this.round, required this.small});

  final PlayRound round;
  final bool small;

  @override
  State<_Seen> createState() => _SeenState();
}

class _SeenState extends State<_Seen> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 5600));
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = !Scene.animate || MediaQuery.of(context).disableAnimations;
    if (_still) {
      _run.value = 1;
    } else if (_run.value == 0) {
      _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final round = widget.round, moving = round.visual;
        final figure = round.picture?.kind == 'figure' ? round.picture : null;
        final height = math.min(widget.small ? 100.0 : 165.0, (box.maxWidth - 16) / 1.45);
        final answer = round.answers.firstWhere((a) => a.right).text;
        final both = figure != null && moving != null && !widget.small;
        return AnimatedBuilder(
          animation: _run,
          builder: (context, _) {
            // With both on one place the drawing is first, and then the solution plays.
            final wait = figure == null ? 0.0 : 0.36;
            final play = ((_run.value - wait) / (0.92 - wait)).clamp(0.0, 1.0);
            final pop = _still ? 1.0 : Curves.easeOutBack.transform((_run.value / 0.09).clamp(0.0, 1.0));
            final first = figure == null ? null : Transform.scale(scale: 0.86 + 0.14 * pop, child: QuestionPicture(figure, height: height, plate: true, answer: answer));
            final second = switch (moving) {
              null => null,
              // These play by themselves from the moment they are seen.
              SolutionVisual(caption: null) => Theme(
                  data: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C4AB6)), fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily),
                  child: Container(
                    height: height + 16,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFFFDFBFF), borderRadius: BorderRadius.circular(18)),
                    child: FittedBox(child: SizedBox(width: 320, child: SolutionPicture(visual: moving, world: null))),
                  ),
                ),
              _ => QuestionPicture(moving, height: height, plate: true, at: moving.at * Curves.easeInOut.transform(play)),
            };
            if (both) {
              return Column(children: [first!, const SizedBox(height: 6), second!]);
            }
            return second == null || (first != null && play == 0) ? first! : second;
          },
        );
      });
}

/// A few big words that come and go while the game runs on.
class _Shout extends StatelessWidget {
  const _Shout(this.text, {super.key, required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(begin: 0.4, end: 1.0),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: play(size, color: const Color(0xFFFFF0A8), height: 1.15).copyWith(shadows: const [Shadow(color: Color(0xFF1C1147), blurRadius: 4, offset: Offset(0, 3)), Shadow(color: Color(0xFF6C2BD9), blurRadius: 14)]),
            ),
          ),
        ),
      );
}

/// The buttons under the thumbs.
class _Pads extends StatelessWidget {
  const _Pads({required this.onFinger});

  final void Function(String what, bool down) onFinger;

  Widget _pad(String what, String label, IconData icon, double size, Color color) => Semantics(
        button: true,
        label: label,
        child: Listener(
          key: ValueKey('quest-$what'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => onFinger(what, true),
          onPointerUp: (_) => onFinger(what, false),
          onPointerCancel: (_) => onFinger(what, false),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.55),
              border: Border.all(color: Colors.white70, width: 2.5),
            ),
            child: Icon(icon, color: Colors.white, size: size * 0.56),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // All four fit on the smallest phone, with room between the two hands.
    final k = math.min(1.0, (MediaQuery.sizeOf(context).width - 28) / 340);
    return SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _pad('left', Strings.questLeft, Icons.arrow_left_rounded, 68 * k, const Color(0xFF3A2C6E)),
                  const SizedBox(width: 12),
                  _pad('right', Strings.questRight, Icons.arrow_right_rounded, 68 * k, const Color(0xFF3A2C6E)),
                  const Spacer(),
                  _pad('fire', Strings.questFire, Icons.star_rounded, 64 * k, const Color(0xFFE0A100)),
                  const SizedBox(width: 12),
                  _pad('jump', Strings.questJump, Icons.keyboard_double_arrow_up_rounded, 80 * k, const Color(0xFF2E7BF6)),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
