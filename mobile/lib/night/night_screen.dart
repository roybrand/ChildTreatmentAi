import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../home/look.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/studio_parts.dart';
import 'hack.dart';
import 'night.dart';
import 'night_book.dart';
import 'night_painter.dart';

/// Code Night, for grades 7 to 9: a fast ride, and hacks in which the world almost stops. The line that is written in a
/// hack is the laser. There is no clock in a hack, and nothing can touch the learner in it.
class NightScreen extends StatefulWidget {
  const NightScreen({super.key, required this.api, required this.childId, this.seed});

  final ApiClient api;
  final String childId;
  final int? seed;

  /// The sub-topics that this district is about.
  static const topics = {'g8-linear-value', 'g8-linear-slope'};

  @override
  State<NightScreen> createState() => NightScreenState();
}

enum _Card { brief, pause, reboot, won }

class NightScreenState extends State<NightScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Night _night;
  late final Ticker _ticker = createTicker(_tick);
  final _clock = ValueNotifier(0);
  final _focus = FocusNode();
  final _random = math.Random();
  Duration _last = Duration.zero;
  bool _moves = false;

  _Card? _card = _Card.brief;
  Reboot? _reboot;
  double _lit = 0;
  int _slope = 5, _height = 3;
  Beam? _missed;
  String? _hint;
  bool _stairs = false, _steps = false;
  String? _shout, _echo;
  double _shoutFor = 0, _echoFor = 0, _music = 0, _dragged = 0, _wonIn = 0;
  int _bar = 0, _hits = 0;
  bool _newPart = false;

  @visibleForTesting
  Night get night => _night;
  @visibleForTesting
  Reboot? get rebooting => _reboot;

  Hack get _hack => _night.hack;
  Beam get _aim => Beam(Slope.all[_slope], _height);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _night = _make(false);
  }

  Night _make(bool calm) => Night(widget.seed ?? _random.nextInt(1 << 30), part: NightBook.parts.value.contains(NightBook.lines), calm: calm, beat: _beat);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _moves = Scene.animate && !MediaQuery.of(context).disableAnimations;
    if (_moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!_moves && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _clock.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---- Time ----

  void _tick(Duration now) {
    final dt = math.min((now - _last).inMicroseconds / 1e6, 0.05);
    _last = now;
    if (dt <= 0) {
      return;
    }
    if (_card == null && !(ModalRoute.of(context)?.isCurrent ?? true)) {
      // Something was opened over the ride: a break, or the way to urgent help.
      _pause();
    }
    if (_card == _Card.pause || _card == _Card.brief) {
      return;
    }
    final could = _night.canHack, busy = _night.shot != null;
    _night.step(dt);
    _lit += ((_night.hacking || _night.shot != null ? 1 : 0) - _lit) * math.min(1, dt * 9);
    if (_shout != null && (_shoutFor -= dt) <= 0) {
      setState(() => _shout = null);
    }
    if (_echo != null && !_night.hacking && (_echoFor -= dt) <= 0) {
      setState(() => _echo = null);
    }
    if (_wonIn > 0 && (_wonIn -= dt) <= 0) {
      setState(() => _card = _Card.won);
    }
    if (_night.canHack != could || (_night.shot != null) != busy) {
      setState(() {});
    }
    if ((_music -= dt) <= 0 && _card == null) {
      final mood = _night.hacking ? MusicMood.think : _night.drive > 0 || _night.open > 0 || _night.phase == NightPhase.boss ? MusicMood.rush : MusicMood.run;
      Sfx.music(_bar++, mood);
      _music = Sfx.bar(mood);
    }
    _clock.value++;
  }

  /// On a screen on which nothing moves, everything up to the next thing to do has already happened.
  void _still() {
    if (!_moves) {
      _night.settle();
      _lit = _night.hacking ? 1 : 0;
      if (_night.canHack) {
        _openHack();
      }
      _clock.value++;
    }
  }

  void _begin(bool calm) {
    setState(() {
      if (calm || !_moves) {
        _night = _make(true);
      }
      _card = null;
      _music = 0;
    });
    _focus.requestFocus();
    _still();
  }

  void _pause() {
    if (_card == null && mounted) {
      setState(() => _card = _Card.pause);
    }
  }

  void _resume() {
    setState(() => _card = null);
    _focus.requestFocus();
  }

  void _say(String words, [double seconds = 1.5]) {
    _shout = words;
    _shoutFor = seconds;
  }

  void _speak() {
    _echo = Strings.nightSays[_night.turn];
    _echoFor = 7;
  }

  void _beat(NightBeat beat) {
    switch (beat) {
      case NightBeat.near:
        Sfx.caught(_hits++ % 6);
        _say(Strings.nightNear, 0.8);
      case NightBeat.hurt:
        Sfx.oof();
      case NightBeat.scout:
        Sfx.pop();
      case NightBeat.fence:
        Sfx.caught(8);
      case NightBeat.boom:
        Sfx.slam();
      case NightBeat.arrive:
        Sfx.whoosh();
        _say(Strings.nightArrive);
        _speak();
      case NightBeat.boss:
        Sfx.slam();
        _say(Strings.nightBoss, 2.2);
        _speak();
      case NightBeat.ray:
        Sfx.tick();
      case NightBeat.rayFire:
        Sfx.zap();
      case NightBeat.hacked:
        Sfx.cheer(0.8);
        _say(Strings.nightHacked[_night.turn % Strings.nightHacked.length]);
        _record();
      case NightBeat.missed:
        Sfx.tip();
        _missed = _night.shot;
        _hint = _hack.hint(_missed!);
        _stairs = true;
      case NightBeat.drive:
        Sfx.portal();
        _say(Strings.nightDrive, 2.4);
      case NightBeat.open:
        Sfx.unlock();
        _say(Strings.nightOpened, 2);
      case NightBeat.shut:
        Sfx.tip();
        _say(Strings.nightShut);
        _speak();
      case NightBeat.crash:
        Sfx.slam();
        _reboot = Reboot.make(_random);
        _card = _Card.reboot;
      case NightBeat.done:
        Sfx.fanfare();
        _newPart = !NightBook.parts.value.contains(NightBook.lines);
        NightBook.win(NightBook.lines);
        _shout = null;
        // The keeper falls first, and then the card comes.
        _moves ? _wonIn = 1.3 : _card = _Card.won;
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _record() async {
    try {
      await widget.api.recordPractice(widget.childId, _hack.kind == HackKind.height ? 'g8-linear-value' : 'g8-linear-slope', gotIt: _night.clean);
    } catch (_) {
      // The ride goes on without it.
    }
  }

  // ---- The hack ----

  void _openHack() {
    if (!_night.canHack || _card != null) {
      return;
    }
    Sfx.portal();
    final h = _hack;
    setState(() {
      _night.startHack();
      _slope = Slope.all.indexOf(h.asksSlope ? const Slope(0) : h.beam.m);
      _height = h.asksHeight ? _night.y.round().clamp(0, Hack.top) : h.beam.b;
      if (h.solves(_aim)) {
        // It is not given away by where the bike happens to be.
        _height += _height > 4 ? -2 : 2;
      }
      _night.set = _height;
      _missed = null;
      _hint = null;
      _stairs = _steps = false;
      _shout = _echo = null;
      _music = math.min(_music, 0.4);
    });
    _focus.requestFocus();
  }

  void _leave() {
    setState(_night.leaveHack);
    _focus.requestFocus();
  }

  void _turn({int slope = 0, int height = 0}) {
    if (!_night.hacking || _night.shot != null) {
      return;
    }
    final s = _hack.asksSlope ? (_slope + slope).clamp(0, Slope.all.length - 1) : _slope;
    final b = _hack.asksHeight ? (_height + height).clamp(0, Hack.top) : _height;
    if (s != _slope || b != _height) {
      Sfx.tick();
      setState(() {
        _slope = s;
        _night.set = _height = b;
      });
    }
  }

  void _fire() {
    if (!_night.hacking || _night.shot != null) {
      return;
    }
    Sfx.zap();
    setState(() {
      _hint = null;
      _night.fire(_aim);
    });
    _focus.requestFocus();
    if (!_moves) {
      while (_night.shot != null) {
        _night.step(0.05);
      }
      _still();
      setState(() {});
    }
  }

  void _help() => setState(() {
        _steps = true;
        _stairs = true;
        // Found with help: it opens the way all the same, and only does not fill the turbo.
        _night.clean = false;
      });

  void _setFromHelp() {
    setState(() {
      _slope = Slope.all.indexOf(_hack.beam.m);
      _night.set = _height = _hack.beam.b;
      _steps = false;
    });
  }

  // ---- Hands ----

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    final k = e.logicalKey, down = e is! KeyUpEvent;
    final up = k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW, low = k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS;
    if (_card != null) {
      _night.hold = 0;
      return KeyEventResult.ignored;
    }
    if (up || low) {
      if (_night.hacking) {
        _night.hold = 0;
        if (down) {
          _turn(height: up ? 1 : -1);
        }
      } else {
        _night.hold = down ? (up ? 1 : -1) : 0;
      }
      return KeyEventResult.handled;
    }
    if (_night.hacking && down && (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight)) {
      _turn(slope: k == LogicalKeyboardKey.arrowRight ? 1 : -1);
      return KeyEventResult.handled;
    }
    // A button that is chosen by the keyboard is pressed by it too.
    if (e is! KeyDownEvent || !node.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter) {
      _night.hacking ? _fire() : _openHack();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
      _night.hacking ? _leave() : _pause();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _steer(PointerEvent e, Size size) {
    if (_card != null || _night.hacking || _night.shot != null) {
      return;
    }
    final view = NightView.riding(size);
    if (e.kind == PointerDeviceKind.mouse) {
      _night.aim = ((view.zero.dy - e.localPosition.dy) / view.unit).clamp(0.0, Hack.top.toDouble());
    } else if (e is PointerDownEvent) {
      _dragged = _night.y;
    } else if (e is PointerMoveEvent) {
      // A finger pulls the bike from wherever it is, so it never has to hide it.
      _dragged = (_dragged - e.localDelta.dy * 1.35 / view.unit).clamp(0.0, Hack.top.toDouble());
      _night.aim = _dragged;
    }
  }

  // ---- What is seen ----

  @override
  Widget build(BuildContext context) => Theme(
        data: studioDark(context, seed: const Color(0xFF7A5CFF)),
        child: Builder(builder: (context) {
          final small = MediaQuery.sizeOf(context).width < 400;
          return Scaffold(
            backgroundColor: nightInk,
            appBar: AppBar(
              backgroundColor: nightInk,
              foregroundColor: Colors.white,
              scrolledUnderElevation: 0,
              titleSpacing: 0,
              title: Text(Strings.nightTitle, style: play(20, color: Colors.white)),
              actions: [
                if (_card == null && _moves)
                  IconButton(key: const ValueKey('night-pause'), tooltip: Strings.questPaused, icon: const Icon(Icons.pause_rounded), onPressed: _pause),
                if (!small)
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
              top: false,
              child: LayoutBuilder(builder: (context, box) {
                final size = box.biggest;
                return Focus(
                  focusNode: _focus,
                  autofocus: true,
                  onKeyEvent: _key,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerHover: (e) => _steer(e, size),
                        onPointerDown: (e) {
                          _focus.requestFocus();
                          _steer(e, size);
                        },
                        onPointerMove: (e) => _steer(e, size),
                        child: Semantics(
                          label: _night.hacking ? [for (final d in _night.drones) Hack.point(d.at)].join(' ') : Strings.nightDistrict,
                          child: RepaintBoundary(
                            child: CustomPaint(
                              key: const ValueKey('night-stage'),
                              painter: NightPainter(
                                night: _night,
                                view: (s) => NightView.lerp(NightView.riding(s), NightView.hacking(s), Curves.easeInOut.transform(_lit.clamp(0, 1))),
                                hack: () => _lit,
                                aim: () => _night.hacking ? _aim : null,
                                missed: _missed,
                                stairs: _stairs,
                                repaint: _clock,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!_night.hacking && _card != _Card.brief && _card != _Card.won) _hud(),
                      if (_shout case final shout? when _card == null || _card == _Card.won)
                        Positioned(top: 46, left: 8, right: 8, child: IgnorePointer(child: _Shout(shout, key: ValueKey(shout), moves: _moves))),
                      if (_card == null) ..._over(size),
                      if (_card case final card?) _cardOf(card, size),
                    ],
                  ),
                );
              }),
            ),
          );
        }),
      );

  /// What is left of the shield, the way to the turbo, and how far along the district it is. Read from left to right, like the ride.
  Widget _hud() => Positioned(
        top: 6,
        left: 12,
        right: 12,
        child: IgnorePointer(
          child: ListenableBuilder(
            listenable: _clock,
            builder: (context, _) => Semantics(
              label: Strings.nightHud(_night.shield, _night.cells.floor()),
              excludeSemantics: true,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    for (var i = 0; i < Night.fullShield; i++) Icon(i < _night.shield ? Icons.shield_rounded : Icons.shield_outlined, size: 20, color: i < _night.shield ? neonBlue : Colors.white30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          for (var i = 0; i < _night.hacks.length; i++)
                            Flexible(
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                height: 7,
                                constraints: const BoxConstraints(maxWidth: 30),
                                decoration: BoxDecoration(
                                  color: i < _night.turn ? neonGold : i == _night.turn ? Colors.white : i < Night.waves ? Colors.white24 : neonPink.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    for (var i = 0; i < 3; i++) Icon(Icons.bolt_rounded, size: 22, color: _night.drive > 0 ? neonGold : Color.lerp(Colors.white24, neonGold, (_night.cells - i).clamp(0, 1))),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  List<Widget> _over(Size size) => [
        if (_echo case final echo? when !_night.hacking && _night.shot == null)
          Positioned(top: 84, left: 12, right: 12, child: IgnorePointer(child: Center(child: _Echo(echo)))),
        if (_night.canHack)
          Positioned(
            bottom: 18,
            left: 0,
            right: 0,
            child: Center(
              child: FilledButton.icon(
                key: const ValueKey('night-hack'),
                onPressed: _openHack,
                style: FilledButton.styleFrom(
                  backgroundColor: neonGold,
                  foregroundColor: nightInk,
                  elevation: 16,
                  shadowColor: neonGold,
                  padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 20),
                ),
                icon: const Icon(Icons.bolt_rounded, size: 30),
                label: Text(Strings.nightHack, style: play(26, color: nightInk)),
              ),
            ),
          ),
        if (_night.hacking && !_night.shotGood)
          NightView.panelAside(size)
              ? Positioned(right: 0, top: 0, bottom: 0, width: NightView.panelWidth(size), child: _panel())
              : Positioned(left: 0, right: 0, bottom: 0, height: NightView.panelHeight(size), child: _panel()),
      ];

  Widget _panel() {
    final busy = _night.shot != null;
    return Container(
      decoration: const BoxDecoration(color: Color(0xF2130A33), border: Border(top: BorderSide(color: neonBlue, width: 1.5))),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _steps
                      ? _explained()
                      : [
                          Semantics(liveRegion: true, child: Text(_hint ?? _hack.ask, key: const ValueKey('night-ask'), textAlign: TextAlign.center, style: play(17, color: _hint == null ? Colors.white : neonGold, weight: 500, height: 1.3))),
                          const SizedBox(height: 8),
                          _equation(),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _Dial(name: 'slope', label: Strings.nightSlope, about: Strings.nightSlopeIs, value: _aim.m.text, color: neonGold, locked: !_hack.asksSlope, onTurn: busy ? null : (by) => _turn(slope: by))),
                              const SizedBox(width: 10),
                              Expanded(child: _Dial(name: 'height', label: Strings.nightHeight, about: Strings.nightHeightIs, value: '$_height', color: neonBlue, locked: !_hack.asksHeight, onTurn: busy ? null : (by) => _turn(height: by))),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              TextButton.icon(key: const ValueKey('night-help'), onPressed: busy ? null : _help, icon: const Icon(Icons.lightbulb_outline, size: 20), label: const Text(Strings.nightHelp)),
                              if (_moves && !_night.calm) TextButton(key: const ValueKey('night-back'), onPressed: busy ? null : _leave, child: const Text(Strings.nightBack)),
                            ],
                          ),
                        ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: ValueKey(_steps ? 'night-set' : 'night-fire'),
                onPressed: busy ? null : _steps ? _setFromHelp : _fire,
                style: FilledButton.styleFrom(
                  backgroundColor: _steps ? neonBlue : neonPink,
                  foregroundColor: nightInk,
                  minimumSize: const Size(0, 50),
                ),
                child: Text(_steps ? Strings.nightSet : Strings.nightFire, style: play(21, color: nightInk)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _equation() => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(_aim.text, key: const ValueKey('night-line'), textDirection: TextDirection.ltr, style: play(34, color: Colors.white, height: 1.15)),
      );

  List<Widget> _explained() => [
        for (final (i, (words, line)) in _hack.steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(radius: 12, backgroundColor: neonBlue, child: Text('${i + 1}', style: play(13, color: nightInk))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(words, style: play(16, color: Colors.white, weight: 500, height: 1.3)),
                      if (line != null) Text(line, textDirection: TextDirection.ltr, style: play(20, color: neonGold, height: 1.3)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ];

  Widget _cardOf(_Card card, Size size) {
    // Where there is little room the way in stands under the card, so it is always seen.
    final low = card == _Card.brief && size.height < 560;
    return ColoredBox(
        color: nightInk.withValues(alpha: card == _Card.won ? 0.35 : 0.62),
        child: Column(children: [Expanded(child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                decoration: BoxDecoration(
                  color: const Color(0xF01A0E42),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: card == _Card.won ? neonGold : neonBlue, width: 2),
                  boxShadow: const [BoxShadow(color: Color(0x885CF2FF), blurRadius: 40, spreadRadius: -8)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: switch (card) {
                    _Card.brief => [..._brief(), if (!low) ..._start()],
                    _Card.pause => [
                        Text(Strings.questPaused, style: play(28, color: Colors.white)),
                        const SizedBox(height: 14),
                        _go('night-resume', Strings.questResume, _resume),
                      ],
                    _Card.reboot => _rebootOf(_reboot!),
                    _Card.won => _won(),
                  },
                ),
              ),
            ),
          ),
        )),
        if (low) Padding(padding: const EdgeInsets.only(bottom: 8), child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: _start())),
      ]),
    );
  }

  Widget _go(String key, String label, VoidCallback onTap) => FilledButton(
        key: ValueKey(key),
        onPressed: onTap,
        style: FilledButton.styleFrom(backgroundColor: neonGold, foregroundColor: nightInk, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16)),
        child: Text(label, style: play(21, color: nightInk)),
      );

  List<Widget> _brief() => [
        Text(Strings.nightDistrict, textAlign: TextAlign.center, style: play(30, color: neonGold, height: 1.1)),
        const SizedBox(height: 8),
        Text(Strings.nightStory, textAlign: TextAlign.center, style: play(17, color: Colors.white, weight: 500, height: 1.35)),
        const SizedBox(height: 14),
        for (final rule in Strings.nightRules)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Align(alignment: AlignmentDirectional.centerStart, child: Text(rule, style: play(16, color: const Color(0xFFD9E8FF), weight: 500, height: 1.35))),
          ),
        Text(Strings.nightStill, textAlign: TextAlign.center, style: play(16, color: neonBlue, height: 1.35)),
        if (_night.part) ...[const SizedBox(height: 8), Text(Strings.nightPartOn, textAlign: TextAlign.center, style: play(16, color: neonGold))],
        const SizedBox(height: 12),
      ];

  List<Widget> _start() => [
        _go('night-go', Strings.nightGo, () => _begin(false)),
        if (_moves) TextButton(key: const ValueKey('night-calm'), onPressed: () => _begin(true), child: const Text(Strings.nightCalm)),
      ];

  List<Widget> _rebootOf(Reboot r) => [
        Text(Strings.rebootTitle, textAlign: TextAlign.center, style: play(21, color: Colors.white, height: 1.2)),
        const SizedBox(height: 12),
        Text(r.beam.text, textDirection: TextDirection.ltr, style: play(36, color: neonGold)),
        const SizedBox(height: 4),
        Text(Strings.rebootAsk(r.x), textAlign: TextAlign.center, style: play(18, color: Colors.white, weight: 500)),
        const SizedBox(height: 12),
        if (r.full) ...[
          Text(r.line, textDirection: TextDirection.ltr, style: play(24, color: neonBlue)),
          const SizedBox(height: 6),
          Text(Strings.rebootFull, style: play(22, color: neonGold)),
          const SizedBox(height: 12),
          _go('night-reboot', Strings.questResume, () {
            setState(() {
              _night.reboot();
              _reboot = null;
              _card = null;
              _say(Strings.rebootGo);
            });
            _focus.requestFocus();
          }),
        ] else ...[
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final a in r.answers)
                OutlinedButton(
                  key: ValueKey('night-reboot-$a'),
                  onPressed: r.gone.contains(a)
                      ? null
                      : () {
                          r.choose(a);
                          r.solved ? Sfx.success() : Sfx.tip();
                          setState(() {});
                        },
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: r.gone.contains(a) ? Colors.white24 : neonBlue, width: 2), padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14)),
                  child: Text('$a', style: play(24)),
                ),
            ],
          ),
          if (r.hint case final hint?) ...[const SizedBox(height: 12), Semantics(liveRegion: true, child: Text(hint, textAlign: TextAlign.center, style: play(17, color: neonGold, weight: 500)))],
        ],
      ];

  List<Widget> _won() => [
        Text(Strings.nightWon, textAlign: TextAlign.center, style: play(28, color: neonGold, height: 1.15)),
        const SizedBox(height: 12),
        if (_newPart) ...[
          Text(Strings.nightPart, textAlign: TextAlign.center, style: play(21, color: Colors.white)),
          const SizedBox(height: 4),
          Text(Strings.nightPartWhy, textAlign: TextAlign.center, style: play(16, color: const Color(0xFFD9E8FF), weight: 500, height: 1.35)),
          const SizedBox(height: 14),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final h in _night.hacks)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(border: Border.all(color: neonPink), borderRadius: BorderRadius.circular(10)),
                child: Text(h.beam.text, textDirection: TextDirection.ltr, style: play(15, color: Colors.white)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _go('night-again', Strings.nightAgain, () {
          final calm = _night.calm;
          setState(() {
            _night = _make(calm);
            _shout = _echo = null;
            _lit = 0;
          });
          _begin(calm);
        }),
        TextButton(key: const ValueKey('night-out'), onPressed: () => Navigator.of(context).maybePop(), child: const Text(Strings.nightOut)),
      ];
}

/// One part of the line: a number, and a step to each side of it.
class _Dial extends StatelessWidget {
  const _Dial({required this.name, required this.label, required this.about, required this.value, required this.color, required this.locked, required this.onTurn});

  final String name, label, about, value;
  final Color color;
  final bool locked;
  final void Function(int by)? onTurn;

  @override
  Widget build(BuildContext context) {
    Widget step(int by, IconData icon, String tip) => IconButton(
          key: ValueKey('night-$name-${by > 0 ? 'up' : 'down'}'),
          tooltip: '$tip: $label',
          onPressed: onTurn == null ? null : () => onTurn!(by),
          icon: Icon(icon, color: color),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: locked ? 0.35 : 1), width: 1.6)),
      child: Column(
        children: [
          Text(label, style: play(16, color: color)),
          // Less is on the left and more is on the right, as on the axis.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!locked) step(-1, Icons.remove_circle_outline, Strings.nightDown),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: play(28, color: Colors.white, height: 1.2)))),
                if (!locked) step(1, Icons.add_circle_outline, Strings.nightUp) else const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.lock_outline, size: 20, color: Colors.white54)),
              ],
            ),
          ),
          Text(about, textAlign: TextAlign.center, style: play(13, color: Colors.white70, weight: 500, height: 1.2)),
        ],
      ),
    );
  }
}

class _Echo extends StatelessWidget {
  const _Echo(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xCC130A33), borderRadius: BorderRadius.circular(14), border: Border.all(color: neonBlue)),
        child: Text.rich(
          TextSpan(children: [TextSpan(text: '${Strings.nightEcho}: ', style: play(16, color: neonBlue)), TextSpan(text: words)]),
          style: play(16, color: Colors.white, weight: 500, height: 1.3),
        ),
      );
}

class _Shout extends StatelessWidget {
  const _Shout(this.words, {super.key, required this.moves});

  final String words;
  final bool moves;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: moves ? 1.5 : 1, end: 1),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, s, child) => Transform.scale(scale: s, child: child),
        child: Semantics(
          liveRegion: true,
          child: Text(words, textAlign: TextAlign.center, style: play(28, color: Colors.white, height: 1.1).copyWith(shadows: const [Shadow(color: neonPink, blurRadius: 16), Shadow(color: nightInk, blurRadius: 4)])),
        ),
      );
}
