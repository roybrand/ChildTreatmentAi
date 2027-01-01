// The drawing of each question about a shape, before and after it is solved, to look at, not to compare.
// See shop_look_test.dart for how to make them. figures.json is written by the server's code.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/widgets/visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sets = Platform.environment['PLAY_SETS'];

  testWidgets('the drawings of the questions', skip: Platform.environment['LOOK'] == null || sets == null, (tester) async {
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final font = FontLoader('Look');
      for (final f in ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']) {
        font.addFont(File(f).readAsBytes().then((b) => ByteData.view(b.buffer)));
      }
      await font.load();
    });
    final all = (jsonDecode(File('$sets/figures.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    const each = 24;
    for (var sheet = 0; sheet * each < all.length; sheet++) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(6 * 256, 4 * 215);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Look', colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7D7B))),
        home: Scaffold(
          body: Wrap(children: [
            for (final (i, one) in all.skip(sheet * each).take(each).indexed)
              SizedBox(
                width: 256,
                height: 215,
                child: Column(children: [
                  SizedBox(height: 40, child: Text('${one['text']} ${one['math'] ?? ''}', textDirection: TextDirection.rtl, maxLines: 3, style: const TextStyle(fontSize: 10))),
                  Container(
                    decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
                    child: QuestionPicture(SolutionVisual.fromJson(one['picture'] as Map<String, dynamic>), height: 165, answer: i % 3 == 2 ? one['answer'] as String : null),
                  ),
                ]),
              ),
          ]),
        ),
      ));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/figures_$sheet.png'));
    }
  });
}
