import 'dart:math' as math;

import 'level.dart';
import 'world.dart';

/// Plays by itself: in the little window of the door, and in the tests, where it shows that a level can be finished.
class Bot {
  Bot(this.world, this.right, [this.find]);

  final World world;

  /// The answer to hit now.
  final int? Function() right;

  /// What to catch now for somebody on the way. Without it this player runs by.
  final int? Function()? find;
  final pad = Pad();
  double _tries = 0;
  double _tap = 0;

  void think(double dt) {
    final h = world.hero;
    _tap -= dt;
    pad
      ..left = false
      ..right = false
      ..fire = false
      ..jump = pad.jump && _tap > 0;
    void jump([double hold = 0.3]) {
      if (_tap < -0.05) {
        pad.jump = true;
        _tap = hold;
      }
    }

    void go(double x) {
      pad.right = x > h.x + 0.15;
      pad.left = x < h.x - 0.15;
    }

    final boss = world.boss;
    final goal = right();
    final target = world.crystals.where((c) => c.index == goal && !c.gone && c.fly < 0).firstOrNull;
    if (target != null) {
      go(target.x);
      if ((target.x - h.x).abs() < 0.5) {
        // Up, and up again from the top.
        h.grounded ? jump(0.25) : (h.vy < 4 && h.jumps == 1 ? jump() : null);
      }
    } else if (_look() case final k?) {
      _tries += dt;
      go(k.x);
      final far = (k.x - h.x).abs();
      if (world.errand!.kind == ErrandKind.thieves ? far < 2 && h.grounded : far < 0.5) {
        h.grounded ? jump(0.25) : (h.vy < 4 && h.jumps == 1 && h.y + 1.6 < k.y && world.errand!.kind == ErrandKind.pieces ? jump() : null);
      }
    } else if (boss.state == BossState.dizzy || boss.state == BossState.angry) {
      final away = boss.x > world.level.stops.last.middle ? -4.0 : 4.0;
      go(boss.state == BossState.dizzy ? boss.x + away : world.level.stops.last.middle + math.sin(world.t) * 4);
      if (!pad.left && !pad.right) {
        h.face = boss.x > h.x ? 1 : -1;
      }
      pad.fire = true;
      return;
    } else if (world.asking == null && !world.done && boss.state == BossState.away) {
      pad.right = true;
      // Over a pit, and up a step.
      final ahead = world.level.top(h.x + 1.1);
      if (h.grounded) {
        if (ahead > h.y + 0.1 || (ahead < 0 && !_bridged(h.x + 1))) {
          jump();
        }
      } else if (h.vy < 1 && h.jumps < 2 && (world.level.top(h.x + 0.8) < 0 || world.level.top(h.x + 0.8) > h.y) && !_over(h)) {
        jump();
      }
      // Over what has thorns, and out of the way of what flies.
      if (h.grounded && world.level.foes.any((f) => !f.gone && f.x > h.x && f.x - h.x < 1.8 && (f.y - h.y).abs() < 1)) {
        jump(0.2);
      }
    }
    pad.fire |= world.level.foes.any((f) => !f.gone && f.awake && (f.x - h.x) * h.face > 0 && (f.x - h.x).abs() < 8 && (f.y - h.y).abs() < 2.5);
  }

  /// It gives up after a while, as anyone may.
  Token? _look() {
    final goal = world.errand == null || _tries > 90 ? null : find?.call();
    return goal == null ? null : world.tokens.where((k) => k.index == goal && !k.gone).firstOrNull;
  }

  bool _bridged(double x) => world.level.ledges.any((l) => l.there && l.x0 <= x && x <= l.x1 && (l.at(world.t) - world.hero.y).abs() < 0.2);

  /// A ledge is right under, so there is nothing to do but land.
  bool _over(Hero h) => world.level.ledges.any((l) => l.there && h.x > l.x0 - 0.1 && h.x + h.vx * 0.15 < l.x1 && l.at(world.t) < h.y + 0.05);
}

/// A level is played to its end, or not, within [minutes] of game time.
bool canFinish(World world, int? Function() right, {int? Function()? find, double minutes = 8, void Function(Stop?)? at}) {
  final bot = Bot(world, right, find);
  for (var i = 0; i < minutes * 3600 && !world.done; i++) {
    bot.think(1 / 60);
    world.step(1 / 60, bot.pad);
    at?.call(world.asking);
  }
  return world.done;
}
