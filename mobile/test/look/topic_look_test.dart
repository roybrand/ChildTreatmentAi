// Every picture of the topics that are more than one sum, at each of its places, to look at, not to compare.
// See shop_look_test.dart for how to make them. kinds.json is written by the server's code.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/games/help_pictures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sets = Platform.environment['PLAY_SETS'];
  final skip = Platform.environment['LOOK'] == null || sets == null;

  testWidgets('the pictures of the topics', skip: skip, (tester) async {
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final font = FontLoader('Look');
      for (final f in ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']) {
        font.addFont(File(f).readAsBytes().then((b) => ByteData.view(b.buffer)));
      }
      await font.load();
    });
    final all = (jsonDecode(File('$sets/kinds.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    const old = {'groups', 'walk', 'scales', 'graph', 'cut-rect', 'towers', 'side-squares', 'parallelogram', 'square'};
    final seen = <String>{};
    final shots = <(String, HelpTry, double)>[];
    for (final one in all) {
      final move = HelpTry.fromJson(one['help']['try'] as Map<String, dynamic>);
      final extra = switch (move.kind) { 'parallel' => move.numbers[1], 'congruent' => move.numbers[0], 'hundred' => move.numbers[2], _ => 0 };
      if (!old.contains(move.kind) && seen.add('${move.kind}$extra')) {
        for (final at in {0, 1, 2, move.goal}.where((a) => a < move.frames.length)) {
          shots.add((move.kind, move, at.toDouble()));
        }
        shots.add((move.kind, move, move.goal - 0.5));
      }
      if (one['picture'] case final Map<String, dynamic> json) {
        final p = SolutionVisual.fromJson(json);
        if (seen.add('? ${p.kind} $extra')) {
          shots.add(('? ${p.kind}', HelpTry(kind: p.kind, numbers: p.numbers, labels: p.labels, task: '', found: '', start: 0, goal: 0, frames: List.filled(p.frames, const HelpFrame(say: ''))), p.at.toDouble()));
        }
      }
    }
    const each = 48;
    for (var sheet = 0; sheet * each < shots.length; sheet++) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(8 * 246, 6 * 190);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Look', colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7D7B))),
        home: Scaffold(
          body: Wrap(
            children: [
              for (final (name, move, at) in shots.skip(sheet * each).take(each))
                SizedBox(
                  width: 246,
                  height: 190,
                  child: Column(children: [
                    Text('$name $at ${move.numbers.take(8).join(',')}', style: const TextStyle(fontSize: 11)),
                    Container(
                      width: 240,
                      height: 170,
                      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
                      child: Builder(builder: (context) => CustomPaint(painter: HelpPainter(move, at, HelpColors.of(Theme.of(context)), DefaultTextStyle.of(context).style))),
                    ),
                  ]),
                ),
            ],
          ),
        ),
      ));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/topics_$sheet.png'));
    }
  });
}
