// Pictures of the nail studio, to look at, not to compare. See shop_look_test.dart for how to make them.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/nail_art.dart';
import 'package:child_treatment/screens/nail_studio_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _look = Platform.environment.containsKey('LOOK');

NailPaint n(int c, [int f = 0, int p = 0, List<NailGem> g = const []]) => NailPaint(color: c, finish: f, pattern: p, gems: g);

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

Widget _app(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7D7B)),
        fontFamily: 'Look',
        fontFamilyFallback: const ['LookEmoji'],
      ),
      home: home,
    );

ApiClient _api() {
  final album = <dynamic>[];
  final client = MockClient((request) async {
    final path = request.url.path;
    Object? body;
    if (path.endsWith('/studio')) {
      body = {
        'id': 'studio-day',
        'place': '',
        'products': [{'emoji': '💅', 'name': ''}],
        'customers': [
          for (var i = 0; i < 3; i++)
            {
              'kind': 'st-equation',
              'asker': 'helper',
              'face': '👩',
              'says': 'הכנו 37 מ"ל של לק קסם: 4 בקבוקים מלאים ושווים, ועוד 5 מ"ל בקערית. כמה מ"ל בכל בקבוק?',
              'meaning': '\u2066x\u2069 הוא מספר המ"ל בכל בקבוק.',
              'subtopicId': 'g7-equations-solve',
              'question': {'id': 'q$i', 'text': 'פתרו.', 'math': '4·x + 5 = 37', 'options': ['7', '8', '9']},
              'product': {'emoji': '💅', 'name': ''},
              'thanks': '',
            },
        ],
      };
    } else if (path.endsWith('/studio/album')) {
      if (request.method == 'POST') {
        album.insert(0, jsonDecode(request.body));
        return http.Response('', 204);
      }
      body = album;
    } else if (path.endsWith('/practice/check')) {
      body = {
        'same': (jsonDecode(request.body) as Map<String, dynamic>)['answer'] == '8',
        'answer': '8',
        'steps': [
          {'text': 'מחסרים 5 משני האגפים.', 'math': '4·x = 32'},
          {'text': 'מחלקים את שני האגפים ב-4.', 'math': 'x = 8'},
        ],
      };
    } else if (path.endsWith('/done')) {
      body = {'built': 1};
    } else {
      return http.Response('', 204);
    }
    return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
  });
  final tokens = MemoryTokenStore()..write(const Tokens(access: 'a', refresh: 'r'));
  return ApiClient(baseUrl: 'http://test', tokens: tokens, httpClient: client);
}

void main() {
  setUpAll(() async {
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  });

  testWidgets('the studio, as it is played', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 915 * 1.5);
    addTearDown(tester.view.reset);
    Scene.animate = true;
    await tester.runAsync(StudioPhotos.load);
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Child'});
    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> run([int ms = 1200]) async {
      for (var i = 0; i < ms ~/ 40; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    Future<void> tap(String name) async {
      await tester.ensureVisible(key(name));
      await tester.tap(key(name));
      await run();
    }

    Future<void> look(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/studio_$name.png'));

    await tester.pumpWidget(_app(Scaffold(backgroundColor: const Color(0xFFF6EFF3), body: ListView(padding: const EdgeInsets.all(14), children: [StudioDoorCard(onOpen: () {})]))));
    await run(1600);
    await look('1_door');
    await run(4000);
    await look('1b_door');

    await tester.pumpWidget(_app(NailStudioScreen(api: _api(), child: child, world: null)));
    await run();
    await look('2_start');

    final nail = tester.getRect(key('nail-2'));
    for (final i in [0, 1]) {
      await tester.tapAt(tester.getCenter(key('nail-$i')));
      await run(700);
    }
    final brush = await tester.startGesture(nail.topCenter + const Offset(-8, 14));
    for (var y = 14.0; y < 60; y += 6) {
      await brush.moveTo(nail.topCenter + Offset(-8, y));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await look('3_painting');
    await brush.up();

    await tap('studio-tab-magic');
    await look('4_question');
    await tap('studio-how');
    await run(2000);
    await look('4b_how');
    await tester.enterText(key('studio-answer'), '8');
    await tester.ensureVisible(key('studio-try'));
    await tester.tap(key('studio-try'));
    await tester.pump();
    await run(400);
    await look('5_open');
    await run(1500);
    await tap('studio-go');
    await tap('finish-11');
    for (final i in [2, 3, 4]) {
      await tester.tapAt(tester.getCenter(key('nail-$i')));
      await run(500);
    }
    await look('6_magic');
    await tap('studio-tab-gems');
    await tester.enterText(key('studio-answer'), '8');
    await tap('studio-try');
    await tap('studio-go');
    await tester.tapAt(tester.getCenter(key('nail-1')));
    await tap('gem-6');
    await tester.tapAt(tester.getCenter(key('nail-0')));
    await run(200);
    await look('7_gems');
    await tap('studio-tab-photo');
    await tester.enterText(key('studio-answer'), '8');
    await tap('studio-try');
    await tap('studio-go');
    await tap('backdrop-10');
    await tap('studio-shoot');
    await look('8_photo');
    await tap('studio-to-album');
    await look('9_album');

    tester.view.physicalSize = const Size(1280 * 1.5, 760 * 1.5);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(NailStudioScreen(api: _api(), child: child, world: null)));
    await run();
    await look('10_wide');
    await tester.pumpWidget(const SizedBox());
    Scene.animate = false;
  }, skip: !_look);

  testWidgets('the art, as it looks', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1240, 1100);
    addTearDown(tester.view.reset);
    await tester.runAsync(StudioPhotos.load);
    final t = ValueNotifier(2.3);
    final looks = [
      const NailDesign(),
      NailDesign(shape: 0, skin: 1, nails: [n(0), n(1, 1), n(0, 0, 1), n(1, 3), n(0, 0, 0, const [NailGem(0, 50, 70), NailGem(1, 50, 45), NailGem(2, 50, 22)])]),
      NailDesign(shape: 3, skin: 3, backdrop: 4, nails: [n(10, 4), n(9, 4), n(6, 2), n(10, 2, 4), n(8, 1)]),
      NailDesign(shape: 4, skin: 0, backdrop: 7, nails: [for (var i = 0; i < 5; i++) n(9, 11)]),
      NailDesign(shape: 2, skin: 5, backdrop: 2, nails: [n(2, 5), n(2, 6), n(12, 0, 8), n(13, 0, 5), n(2, 0, 2, const [NailGem(5, 50, 60)])]),
      NailDesign(shape: 1, skin: 2, backdrop: 10, nails: [n(9, 14), n(9, 14, 6), n(9, 9), n(8, 7), n(12, 0, 6, const [NailGem(6, 50, 50), NailGem(7, 50, 20)])]),
    ];
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(
        color: const Color(0xFF2A1233),
        child: Column(children: [
          SizedBox(
            height: 990,
            child: GridView.count(
              crossAxisCount: 3,
              childAspectRatio: 412 / 494,
              children: [for (final d in looks) NailLookPicture(design: d, clock: t)],
            ),
          ),
          Row(children: [
            for (var i = 0; i < 15; i++) SizedBox(width: 50, height: 74, child: CustomPaint(painter: BottlePainter(n(i % 14, i < 5 ? i : i), clock: t))),
            for (var i = 0; i < nailGems; i++) SizedBox(width: 48, height: 48, child: CustomPaint(painter: GemPainter(i, clock: t))),
          ]),
        ]),
      ),
    ));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/studio_art.png'));
  }, skip: !_look);
}
