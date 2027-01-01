import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/quest/bot.dart';
import 'package:child_treatment/quest/errand_task.dart';
import 'package:child_treatment/quest/level.dart';
import 'package:child_treatment/quest/world.dart';
import 'package:flutter_test/flutter_test.dart';

PlayRound _math() => PlayRound.fromJson({
      'text': 'מהו x?',
      'math': '2·x + 7 = 11',
      'answers': [
        {'text': '2', 'right': true},
        {'text': '4', 'right': false, 'hint': 'חצי מהדרך.'},
        {'text': '9', 'right': false, 'hint': 'מחסרים 7.'},
      ],
      'steps': [
        {'text': 'מחסרים 7 משני האגפים.', 'math': '2·x = 4'},
        {'text': 'מחלקים ב-2.', 'math': 'x = 2'},
      ],
    });

PlayRound _english(List<String> words) => PlayRound.fromJson({
      'text': 'בחרו',
      'math': 'The ___',
      'answers': [
        {'text': 'a', 'right': true},
        {'text': 'b', 'right': false, 'hint': 'ב'},
      ],
      'steps': [
        {'text': 'המשפט', 'math': words.join(' ')},
      ],
      'words': words,
    });

/// A whole game whose questions are made up, played the way the screen plays it.
class _Game {
  _Game(int seed, PlayRound Function(int) make) : world = World(seed) {
    world
      ..onErrand = () {
        final e = world.errand!;
        task = tasks[e.index] ??= ErrandTask.of(make(e.index), e.kind, index: e.index, seed: seed);
        e.kind = task!.kind;
        _lay();
      }
      ..onPick = (i) {
        picks++;
        final (what, :fresh, :whole) = task!.pick(i);
        world.picked(i, what);
        whole ? world.help() : fresh ? _lay() : null;
      }
      ..onAsk = () {
        asked++;
        world.hang(3);
      }
      ..onChoose = (i) => world.answer(i, i == 1);
  }

  final World world;
  final tasks = <int, ErrandTask>{};
  ErrandTask? task;
  int asked = 0, picks = 0;

  void _lay() => world.lay(task!.texts.length, gone: {
        for (final (i, t) in task!.texts.indexed)
          if (t == null) i,
      });
}

void _run(World world, double seconds, [void Function(Pad pad)? hold]) {
  final pad = Pad();
  for (var i = 0; i < seconds * 60; i++) {
    hold?.call(pad);
    world.step(1 / 60, pad);
  }
}

void _to(World world, ErrandKind kind) {
  final e = world.level.errands.firstWhere((e) => e.kind == kind);
  for (final s in world.level.stops.take(e.index)) {
    s.open = true;
  }
  world.hero
    ..x = e.start + 1
    ..y = e.y;
  _run(world, 0.8);
}

void main() {
  test('in every level all three can be helped, and then only the big one asks', () {
    final failed = <String>[];
    for (var seed = 0; seed < 40; seed++) {
      final game = _Game(seed, (i) => i.isEven ? _math() : _english(const ['The red', 'car', 'is', 'bigger', 'than', 'the', 'blue', 'car.']));
      final w = game.world;
      expect(w.level.errands.map((e) => e.kind).toSet(), hasLength(3));
      final done = canFinish(w, () => 1, find: () => game.task?.right);
      if (!done || w.helped < 3) {
        failed.add('$seed: $done ${[for (final e in w.level.errands) (e.kind.name, e.met, e.done)]}');
      } else {
        expect(game.asked, 3, reason: '$seed');
        expect(w.level.stops.every((s) => s.open), isTrue);
      }
    }
    expect(failed, isEmpty);
  });

  test('whoever runs by is asked at the gate, and nobody is held', () {
    final game = _Game(3, (_) => _math());
    expect(canFinish(game.world, () => 1), isTrue);
    expect(game.world.helped, lessThan(3));
    expect(game.asked, 6 - game.world.helped);
  });

  test('the field waits for whoever stands still, and a wrong catch costs nothing', () {
    for (final kind in ErrandKind.values) {
      final game = _Game(5, (_) => _math());
      final w = game.world;
      _to(w, kind);
      expect(w.tokens, hasLength(3), reason: '$kind');
      _run(w, 1);
      final (t, rival, hearts, score) = (w.t, w.rival, w.hero.hearts, w.score);
      final places = [for (final k in w.tokens) k.x];
      _run(w, 60);
      expect((w.pace, w.rival, w.hero.hearts), (0, rival, hearts));
      expect(w.t, closeTo(t, 0.01));
      expect([for (final k in w.tokens) k.x], places);
      final other = [0, 1, 2].firstWhere((i) => i != game.task!.right);
      w.onPick!(other);
      expect(w.tokens[other].gone, isTrue);
      expect((w.hero.hearts, w.score), (hearts, score));
      expect(game.task!.hint, isNotNull);
      expect(w.errand, isNotNull);
    }
  });

  test('walking past catches nothing', () {
    for (final kind in ErrandKind.values) {
      final game = _Game(6, (_) => _math());
      _to(game.world, kind);
      _run(game.world, 4, (pad) => pad.right = true);
      expect(game.picks, 0, reason: '$kind');
    }
  });

  test('a scroll is mended line by line, and a number that does not fit turns to smoke', () {
    final task = ErrandTask.of(_math(), ErrandKind.pieces, index: 0, seed: 1);
    expect(task.scroll, isTrue);
    expect(task.lines, ['2·x = □']);
    expect(task.step, 'מחסרים 7 משני האגפים.');
    expect(task.texts.toSet(), hasLength(3));
    final other = [0, 1, 2].firstWhere((i) => i != task.right);
    expect(task.pick(other), (Pick.smoke, fresh: false, whole: false));
    expect(task.texts[task.right!], '4');
    expect(task.pick(task.right!), (Pick.taken, fresh: true, whole: false));
    expect(task.lines, ['2·x = 4', 'x = □']);
    // The words of this step hold the number, so they wait.
    expect(task.step, isNull);
    expect(task.pick(task.right!), (Pick.taken, fresh: false, whole: true));
  });

  test('a sentence is put together in order, and a word that comes twice may be either one', () {
    final task = ErrandTask.of(_english(const ['the', 'cat', 'and', 'the', 'dog.']), ErrandKind.pieces, index: 1, seed: 2);
    expect(task.sentence, isTrue);
    final late = task.texts.indexOf('dog.');
    expect(task.pick(late).$1, Pick.stays);
    expect(task.hint, isNotNull);
    expect(task.texts[task.lit!], 'the');
    final twice = [for (final (i, t) in task.texts.indexed) if (t == 'the') i];
    expect(task.pick(twice.last).$1, Pick.taken);
    expect(task.lines, ['the ___']);
    for (var i = 0; i < 3; i++) {
      expect(task.pick(task.right!).whole, isFalse);
    }
    expect(task.pick(task.right!).whole, isTrue);
  });

  test('a question with nothing to take out becomes a hunt, and what was tried stays away', () {
    final round = PlayRound.fromJson({
      'text': 'מה גדול יותר?',
      'answers': [
        {'text': '3/5', 'right': true},
        {'text': '2/5', 'right': false, 'hint': 'קטן'},
      ],
      'steps': [
        {'text': 'משווים', 'math': '3/5 > 2/5'},
      ],
    });
    final task = ErrandTask.of(round, ErrandKind.pieces, index: 0, seed: 1, gone: const {1});
    expect(task.kind, ErrandKind.thieves);
    expect(task.texts, ['3/5', null]);
  });
}
