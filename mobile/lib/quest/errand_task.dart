import 'dart:math' as math;

import '../api/models.dart';
import '../strings.dart';
import 'level.dart';
import 'world.dart';

/// What a learner is to find for someone on the way. Everything in it comes from the question itself: its answers,
/// the lines of its solution, or the words of its sentence.
class ErrandTask {
  ErrandTask._(this.kind, this.round, this._dice, this.index);

  /// [kind] is what the level wants here. A question whose solution has no number to look for becomes a hunt.
  factory ErrandTask.of(PlayRound round, ErrandKind kind, {required int index, required int seed, Set<int> gone = const {}}) {
    final task = ErrandTask._(kind, round, math.Random(seed * 31 + index), index);
    if (kind == ErrandKind.pieces) {
      if (round.words case final words? when words.length > 2) {
        task
          .._words = words
          .._texts = ([...words]..shuffle(task._dice)).cast<String?>().toList();
        return task;
      }
      task._lines = missing(round);
      if (task._lines.isNotEmpty) {
        task._cut();
        return task;
      }
      task.kind = ErrandKind.thieves;
    }
    task._texts = [for (final (i, a) in round.answers.indexed) gone.contains(i) ? null : a.text];
    return task;
  }

  ErrandKind kind;
  final PlayRound round;

  /// Which of the three on the way asked for it.
  final int index;
  final math.Random _dice;

  List<String> _words = const [];
  List<(int, String, int)> _lines = const [];
  late List<String?> _texts;
  int _at = 0;
  String? hint;

  /// What is on each thing that can be caught, and null where there is none any more.
  List<String?> get texts => _texts;
  bool get sentence => _words.isNotEmpty;
  bool get scroll => _lines.isNotEmpty;

  /// The place whose turn it is, shown after something else was tried.
  int? get lit => sentence && hint != null ? _next : null;
  int? get _next {
    for (final (i, t) in _texts.indexed) {
      if (t == _words[_at]) {
        return i;
      }
    }
    return null;
  }

  /// A place that is right now, for the test player.
  int? get right => sentence
      ? _next
      : scroll
          ? _texts.indexOf('${_lines[_at].$3}'.replaceFirst('-', '−'))
          : round.answers.indexWhere((a) => a.right);

  /// The line that is being looked for, under the two before it. They hold the numbers it is worked out from.
  List<String> get lines {
    if (sentence) {
      return ['${_words.take(_at).join(' ')} ___'.trim()];
    }
    final (now, left, _) = _lines[_at];
    final before = [
      for (final step in round.steps.take(now)) ?step.math,
    ];
    return [...before.skip(before.length > 2 ? before.length - 2 : 0), left];
  }

  /// What is done in this line, unless it gives the number away.
  String? get step {
    if (!scroll) {
      return null;
    }
    final (i, _, n) = _lines[_at];
    final text = round.steps[i].text;
    return RegExp('(^|[^0-9])${n.abs()}([^0-9]|\$)').hasMatch(text) ? null : text;
  }

  /// The lines of a solution that end with one whole number, which can be taken out: where, what is left, and the number.
  static List<(int, String, int)> missing(PlayRound round) {
    final found = <(int, String, int)>[];
    for (final (i, step) in round.steps.indexed) {
      final line = step.math;
      if (line == null || RegExp('[,±≈<>א-ת]').hasMatch(line)) {
        continue;
      }
      final m = RegExp(r'^(.*= ?)([−-]?\d{1,5})$').firstMatch(line);
      // A line that only says again what was asked has nothing to work out.
      if (m != null && line != round.math) {
        found.add((i, '${m[1]}□', int.parse(m[2]!.replaceFirst('−', '-'))));
      }
    }
    return found.length > 3 ? found.sublist(found.length - 3) : found;
  }

  void _cut() {
    final n = _lines[_at].$3;
    final near = <int>{
      // The numbers that are in sight are the ones that are easily taken instead.
      for (final m in RegExp(r'\d{1,5}').allMatches(_lines[_at].$2)) int.parse(m[0]!),
      for (final a in round.answers) ?int.tryParse(a.text.replaceFirst('−', '-')),
    }.where((v) => v != n && (v >= 0 || n < 0)).toList()
      ..shuffle(_dice);
    final others = <int>{...near.take(2)};
    for (final by in const [1, -1, 2, 10, 3]) {
      if (others.length < 2 && (n + by >= 0 || n < 0) && n + by != n) {
        others.add(n + by);
      }
    }
    _texts = [for (final v in [n, ...others.take(2)]) '$v'.replaceFirst('-', '−')]..shuffle(_dice);
  }

  /// Something was caught. Says what comes of it, and whether there are new things to look for.
  (Pick, {bool fresh, bool whole}) pick(int i) {
    final text = _texts.elementAtOrNull(i);
    if (text == null) {
      return (Pick.stays, fresh: false, whole: false);
    }
    if (sentence) {
      if (text != _words[_at]) {
        hint = _at == 0 ? Strings.skyFirstWord : Strings.skyNextWord(_words[_at - 1]);
        return (Pick.stays, fresh: false, whole: false);
      }
      hint = null;
      _texts[i] = null;
      _at++;
      return (Pick.taken, fresh: false, whole: _at == _words.length);
    }
    if (scroll) {
      if (text != '${_lines[_at].$3}'.replaceFirst('-', '−')) {
        _texts[i] = null;
        hint = Strings.errandTry(text);
        return (Pick.smoke, fresh: false, whole: false);
      }
      hint = null;
      _at++;
      if (_at < _lines.length) {
        _cut();
        return (Pick.taken, fresh: true, whole: false);
      }
      return (Pick.taken, fresh: false, whole: true);
    }
    final answer = round.answers[i];
    _texts[i] = null;
    hint = answer.right ? null : answer.hint;
    return (answer.right ? Pick.taken : Pick.smoke, fresh: false, whole: answer.right);
  }
}
