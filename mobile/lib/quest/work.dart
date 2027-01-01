import 'dart:math' as math;

import '../api/models.dart';
import '../strings.dart';
import 'world.dart';

final _whole = RegExp(r'^\d{1,3}$');
final _fraction = RegExp(r'^(\d{1,2})/(\d{1,2})$');
final _decimal = RegExp(r'^0\.(\d{1,3})$');

/// How much is some percent of a whole. The whole is a full tank.
final _percentOf = RegExp(r'כמה הם (\d+)% מתוך (\d+)');

/// Words of questions whose number is not a length of anything: a part of a hundred.
final _noLength = RegExp('כמה אחוז|איזה אחוז');

/// Two numbers are compared, and they are written only in the answers.
final _compare = RegExp('איז[הו] .*(גדול|גדולה|קטן|קטנה) יותר');

/// A question that asks for an angle. One that only tells of an angle, as of a right-angled triangle, asks for a length.
bool _angle(PlayRound round) => round.text.contains('כמה מעלות');

const _jumps = 18;

/// What is made by hand of this question, or null when a few jumps do not make it, or nothing can be as large as it.
Work? workOf(PlayRound round) {
  final text = round.answers.where((a) => a.right).firstOrNull?.text.trim() ?? '';
  final among = _compare.hasMatch(round.text) ? [for (final a in round.answers) a.text] : const <String>[];
  if (_parts(round, text) case (final some, final of)) {
    final work = Parts(some, of, Strings.tankBlocks, among: among);
    return (of - 1) ~/ 5 + (of - 1) % 5 + some > _jumps ? null : work;
  }
  if (_decimal.firstMatch(text)?.group(1) case final _?) {
    // As many places as the longest of the answers has, so the blocks do not tell which one it is.
    final places = [for (final a in round.answers) _decimal.firstMatch(a.text.trim())?.group(1)!.length ?? 0].reduce(math.max);
    final most = math.pow(10, places).toInt();
    return _fits(Work([for (var s = 1; s < most; s *= 10) s], (double.parse(text) * most).round(), most, kind: WorkKind.tank, places: places, among: among));
  }
  final goal = _whole.hasMatch(text) ? int.parse(text) : 0;
  if (goal < 2 || among.isNotEmpty) {
    return null;
  }
  if (_angle(round)) {
    return goal > 179 ? null : Work(const [1, 10, 45], goal, 180, kind: WorkKind.cannon);
  }
  if (_percentOf.firstMatch(round.text) case final m? when int.parse(m[2]!) >= goal) {
    final whole = int.parse(m[2]!);
    return _fits(Work(_steps(whole), goal, whole, kind: WorkKind.tank, note: '${m[1]}%'));
  }
  if (goal > 900 || _noLength.hasMatch('${round.text} ${round.math ?? ''}')) {
    return null;
  }
  // The line on the road is long enough for the other answers too, so its length says nothing about the right one.
  final far = [goal, for (final a in round.answers) if (int.tryParse(a.text.trim()) case final n? when n <= goal * 5) n].reduce(math.max);
  final most = const [10, 20, 50, 100, 200, 500, 1000].firstWhere((m) => m >= far * 1.1);
  return _fits(Work(_steps(most), goal, most));
}

/// Some of how many equal parts the answer is. All of it is a fraction too, where the other answers are fractions.
(int, int)? _parts(PlayRound round, String text) {
  if (text == '1' && round.answers.any((a) => _fraction.hasMatch(a.text.trim()))) {
    return (1, 1);
  }
  final m = _fraction.firstMatch(text);
  if (m == null) {
    return null;
  }
  final some = int.parse(m[1]!), of = int.parse(m[2]!);
  return some < 1 || some > of || of > Parts.most0 ? null : (some, of);
}

List<int> _steps(int most) => most <= 20 ? const [1, 5] : most <= 100 ? const [1, 5, 10] : const [1, 10, 100];

Work? _fits(Work work) {
  var left = work.goal, hits = 0;
  for (final s in work.steps.reversed) {
    hits += left ~/ s;
    left %= s;
  }
  return hits > _jumps ? null : work;
}

double? _value(String text) {
  final parts = text.trim().split('/');
  final (up, down) = (double.tryParse(parts.first), parts.length == 2 ? double.tryParse(parts[1]) : 1.0);
  return up == null || down == null || down == 0 ? null : up / down;
}

/// What was said about this much, when it is one of the answers that are known to be met.
(int, String?) metAs(PlayRound round, Work work) {
  final i = round.answers.indexWhere((a) => !a.right && ((_value(a.text) ?? -1) - work.value).abs() < 1e-9);
  return (i, i < 0 ? null : round.answers[i].hint);
}
