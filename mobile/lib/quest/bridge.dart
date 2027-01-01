import 'dart:math' as math;

import '../api/models.dart';
import 'world.dart';

final _whole = RegExp(r'^\d{1,3}$');

/// Words of questions whose number is not a length of anything: an angle, or a part of a hundred.
final _noLength = RegExp('°|זווית|זוויות|מעלות|כמה אחוז|איזה אחוז');

/// The number that a bridge can be as long as, when the answer of this question is one.
int? lengthOf(PlayRound round) {
  if (_noLength.hasMatch('${round.text} ${round.math ?? ''}')) {
    return null;
  }
  final text = round.answers.where((a) => a.right).firstOrNull?.text.trim() ?? '';
  final n = _whole.hasMatch(text) ? int.parse(text) : 0;
  return n < 2 || n > 900 ? null : n;
}

/// The bridge of this question, or null when it can not be built by hand in a few jumps.
Bridge? bridgeOf(PlayRound round) {
  final goal = lengthOf(round);
  if (goal == null) {
    return null;
  }
  // The line on the road is long enough for the other answers too, so its length says nothing about the right one.
  final far = [goal, for (final a in round.answers) if (int.tryParse(a.text.trim()) case final n? when n <= goal * 5) n].reduce(math.max);
  final most = const [10, 20, 50, 100, 200, 500, 1000].firstWhere((m) => m >= far * 1.1);
  final steps = most <= 20 ? const [1, 5] : most <= 100 ? const [1, 5, 10] : const [1, 10, 100];
  var left = goal, hits = 0;
  for (final s in steps.reversed) {
    hits += left ~/ s;
    left %= s;
  }
  return hits > 18 ? null : Bridge(steps, goal, most);
}

/// What was said about this length, when it is one of the answers that are known to be met.
(int, String?) metAs(PlayRound round, int length) {
  final i = round.answers.indexWhere((a) => !a.right && a.text.trim() == '$length');
  return (i, i < 0 ? null : round.answers[i].hint);
}
