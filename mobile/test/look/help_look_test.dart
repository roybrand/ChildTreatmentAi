// Pictures of the help for a solution that did not make it clear, to look at, not to compare. See
// shop_look_test.dart for how to make them. The help is real, written by the server's code, for every topic.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/explain_dialogue.dart';
import 'package:child_treatment/games/help_ladder.dart';
import 'package:child_treatment/games/help_pictures.dart';
import 'package:child_treatment/learning/glossary.dart';
import 'package:child_treatment/widgets/cartoon.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:child_treatment/widgets/visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A folder with help.json: a list of {id, generator, help, check}.
final _sets = Platform.environment['PLAY_SETS'];

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

void main() {
  final skip = Platform.environment['LOOK'] == null || _sets == null;
  final all = skip ? <Map<String, dynamic>>[] : (jsonDecode(File('$_sets/help.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  setUpAll(() async {
    if (skip) {
      return;
    }
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  });

  Widget page(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7D7B)), fontFamily: 'Look', fontFamilyFallback: const ['LookEmoji']),
        home: Scaffold(body: home),
      );

  testWidgets('every help picture, on its way and when it was found', skip: skip, (tester) async {
    addTearDown(tester.view.reset);
    final seen = <Object?>{};
    final topics = [for (final h in all) if (seen.add(h['generator'])) h];
    const each = 14;
    for (var sheet = 0; sheet * each < topics.length; sheet++) {
      final part = topics.skip(sheet * each).take(each).toList();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(1400, 300.0 * (part.length / 2).ceil());
      await tester.pumpWidget(page(Builder(
        builder: (context) => Wrap(
          textDirection: TextDirection.ltr,
          children: [
            for (final topic in part)
              for (final (move, goal) in [(HelpTry.fromJson(topic['help']['try'] as Map<String, dynamic>), false), (HelpTry.fromJson(topic['help']['try'] as Map<String, dynamic>), true)])
                Builder(builder: (context) {
                  final at = goal ? move.goal : ((move.start + move.goal) / 2).ceil();
                  final frame = move.frames[at];
                  return SizedBox(
                    width: 350,
                    height: 300,
                    child: Column(children: [
                      Text('${topic['generator']} $at', style: const TextStyle(fontSize: 11)),
                      Container(
                        width: 338,
                        height: 210,
                        decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
                        child: CustomPaint(painter: HelpPainter(move, at.toDouble(), HelpColors.of(Theme.of(context)), DefaultTextStyle.of(context).style)),
                      ),
                      Text(frame.math ?? '', textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(goal ? move.found : frame.say, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
                    ]),
                  );
                }),
          ],
        ),
      )));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/help_all_$sheet.png'));
    }

    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpWidget(page(Wrap(children: [
      for (final word in glossary)
        if (wordPictures.containsKey(word.term)) Padding(padding: const EdgeInsets.all(10), child: Column(children: [WordPicture(word), Text(word.term)])),
    ])));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/help_words.png'));
  });

  testWidgets('the help for the parabola, as it looks on a phone', skip: skip, (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 915 * 1.5);
    addTearDown(tester.view.reset);
    final topic = all.firstWhere((h) => h['generator'] == 'parabola-vertex');
    final api = ApiClient(
      baseUrl: 'http://test',
      tokens: MemoryTokenStore()..write(const Tokens(access: 'a', refresh: 'r')),
      httpClient: MockClient((request) async {
        final Object? body = request.url.path.contains('/help/') ? topic['help'] : topic['check'];
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    await tester.pumpWidget(page(Builder(builder: (context) => Center(child: TextButton(onPressed: () => showHelp(context, api: api, questionId: 'g9:1', canEase: true), child: const Text('open'))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> tap(String name) async {
      await tester.ensureVisible(key(name));
      await tester.tap(key(name));
      await tester.pumpAndSettle();
    }

    Future<void> look(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/help_$name.png'));
    await look('1_words');
    await tap('help-still');
    await look('2_move');
    await tap('help-forward');
    await look('3_found');
    await tap('help-still');
    await tap('help-option-0');
    await look('4_small');
    await tap('help-still');
    await look('5_similar');
    await tap('help-still');
    await look('6_rest');
  });

  testWidgets('every solution of grade 9, told to its end, as it looks on a phone', skip: skip, (tester) async {
    addTearDown(tester.view.reset);
    final seen = <Object?>{};
    final topics = [for (final h in all) if ('${h['id']}'.startsWith('g9-') && seen.add(h['generator'])) h];
    for (var sheet = 0; sheet * 3 < topics.length; sheet++) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412 * 3, 2700);
      await tester.pumpWidget(page(Row(
        key: ValueKey(sheet),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (ask, check) in topics.skip(sheet * 3).take(3).map((h) => ((h['help'] as Map)['ask'] as Map, PracticeCheck.fromJson(h['check'] as Map<String, dynamic>))))
            SizedBox(
              width: 412,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  Text('${ask['text']}'),
                  Text('${ask['math'] ?? ''}', textDirection: TextDirection.ltr),
                  ExplainDialogue(
                    steps: check.steps,
                    answer: check.answer,
                    revealed: check.steps.length,
                    onNext: () {},
                    asker: Voice(figure: figureOf('', 3, '👧')),
                    helper: Voice(figure: figureOf('', 0, '👩')),
                    picture: check.visual == null ? null : SolutionPicture(visual: check.visual!, world: null),
                  ),
                ]),
              ),
            ),
        ],
      )));
      // The figures never stand still, so this waits for a time and not for rest.
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/help_grade9_$sheet.png'));
    }
  });
}
