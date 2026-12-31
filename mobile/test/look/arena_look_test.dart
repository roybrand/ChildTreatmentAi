// Pictures of the arena, to look at, not to compare. See shop_look_test.dart for how to make them.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/nail_art.dart';
import 'package:child_treatment/games/sport_art.dart';
import 'package:child_treatment/screens/arena_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _look = Platform.environment.containsKey('LOOK');

class _Scene extends CustomPainter {
  _Scene(this.d, this.clock);
  final SportDesign d;
  final ValueNotifier<double> clock;
  @override
  void paint(Canvas canvas, Size size) {
    PitchPainter(design: d, clock: clock).paint(canvas, size);
    canvas.scale(size.width / 400);
    paintTarget(canvas, d, hit: const Spot3(2, 1.6, goalFar), push: 0.8, t: 2);
    if (d.sport == 1) {
      paintRim(canvas, 0, 2);
    } else {
      paintAim(canvas, const Spot3(-2.8, 1.9, goalFar).board, 15, 0, 2);
      paintAim(canvas, const Spot3(0, 0.9, goalFar).board, 15, 1, 2);
    }
    const ball = Spot3(0, ballRadius, 0);
    paintBall(canvas, ball.board, ballRadius * ball.scale, d, Turn()..by((1, 0, 0), 0.5)..by((0, 1, 0), 0.4), t: 2);
  }

  @override
  bool shouldRepaint(_Scene old) => true;
}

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
    if (path.endsWith('/arena')) {
      body = {
        'id': 'arena-day',
        'place': '',
        'products': [{'emoji': '⚽', 'name': ''}],
        'customers': [
          for (var i = 0; i < 3; i++)
            {
              'kind': 'fd-crates',
              'asker': 'helper',
              'face': '👩',
              'says': 'הגיעו 37 כדורי קסם: 4 ארגזים מלאים ושווים, ועוד 5 כדורים בתיק. כמה כדורים בכל ארגז?',
              'meaning': '\u2066x\u2069 הוא מספר הכדורים בכל ארגז.',
              'subtopicId': 'g7-equations-solve',
              'question': {'id': 'q$i', 'text': 'פתרו.', 'math': '4·x + 5 = 37', 'options': ['7', '8', '9']},
              'product': {'emoji': '⚽', 'name': ''},
              'thanks': '',
            },
        ],
      };
    } else if (path.endsWith('/arena/album')) {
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
    await _font('Arial', ['C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  });

  testWidgets('the arena, as it is drawn', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1240, 1430);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await StudioPhotos.load();
      await arenaPhotos.load();
    });
    final t = ValueNotifier(2.3);
    const d = SportDesign();
    final scenes = [
      d,
      d.copyWith(sport: 1, ball: 4, panels: 12),
      d.copyWith(stadium: 1, magic: 3, sport: 1),
      d.copyWith(stadium: 2, magic: 1),
      d.copyWith(stadium: 4, magic: 2),
      d.copyWith(stadium: 5, magic: 5),
      d.copyWith(stadium: 6, magic: 4),
      d.copyWith(stadium: 7, magic: 8),
    ];
    final cards = [
      d,
      d.copyWith(shirt: 0, trim: 13, pattern: 1, number: 10, magic: 1, stadium: 3, frame: 3),
      d.copyWith(shirt: 1, trim: 11, pattern: 7, number: 23, magic: 4, stadium: 5, frame: 2),
      d.copyWith(sport: 1, shirt: 12, trim: 4, pattern: 6, number: 8, ball: 3, magic: 0, stadium: 1, frame: 1),
      d.copyWith(shirt: 13, trim: 8, pattern: 5, number: 99, magic: 6, stadium: 8, frame: 0),
    ];
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Look'),
      home: Material(
        color: const Color(0xFF101530),
        child: Column(children: [
          Wrap(children: [for (final s in scenes) SizedBox(width: 310, height: 387, child: CustomPaint(painter: _Scene(s, t)))]),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [for (final c in cards) SizedBox(width: 225, height: 315, child: CustomPaint(painter: CardPainter(c, clock: t)))]),
          const SizedBox(height: 10),
          Row(children: [for (var i = 0; i < ballMagics.length; i++) SizedBox(width: 120, height: 110, child: CustomPaint(painter: BallPainter(d.copyWith(magic: i), clock: t)))]),
        ]),
      ),
    ));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/arena_art.png'));
  }, skip: !_look);

  testWidgets('the arena, as it is played', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 915 * 1.5);
    addTearDown(tester.view.reset);
    Scene.animate = true;
    await tester.runAsync(() async {
      await StudioPhotos.load();
      await arenaPhotos.load();
    });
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

    Future<void> open(String tab) async {
      await tap('arena-tab-$tab');
      await tester.enterText(key('studio-answer'), '8');
      await tap('studio-try');
      await tap('studio-go');
    }

    Future<void> look(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/arena_$name.png'));

    await tester.pumpWidget(_app(Scaffold(backgroundColor: const Color(0xFFF6EFF3), body: ListView(padding: const EdgeInsets.all(14), children: [ArenaDoorCard(onOpen: () {})]))));
    await run(1200);
    await look('1_door');
    await run(3400);
    await look('1b_door');

    await tester.pumpWidget(_app(ArenaScreen(api: _api(), child: child, world: null)));
    await run();
    await look('2_start');
    final field = tester.getRect(key('arena-field'));
    // A swipe in a curve.
    final finger = await tester.startGesture(field.bottomCenter - const Offset(0, 70));
    for (var i = 1; i <= 12; i++) {
      await finger.moveBy(Offset(9.0 - i * 1.1, -11), timeStamp: Duration(milliseconds: i * 16));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await look('3_swipe');
    await finger.up();
    await run(480);
    await look('4_flight');
    await run(560);
    await look('5_goal');
    await run(3000);
    await tap('arena-tab-shirt');
    await tap('part-2');
    await tap('pattern-1');
    await look('6_shirt');
    await tap('arena-tab-magic');
    await look('7_question');
    await tester.enterText(key('studio-answer'), '8');
    await tap('studio-try');
    await tap('studio-go');
    await tester.tapAt(tester.getCenter(key('aim-2')));
    await run(560);
    await look('8_fire');
    await run(3000);
    await tap('arena-tab-ball');
    await tap('sport-1');
    await look('9_hoop');
    await tester.tapAt(tester.getCenter(key('aim-0')));
    await run(600);
    await look('9b_flight');
    await run(680);
    await look('9c_basket');
    await run(3000);
    await open('stadium');
    await tap('stadium-5');
    await look('10_stadium');
    await open('card');
    await tap('frame-2');
    await look('11_card');
    await tap('arena-print');
    await look('12_result');
    await tap('arena-to-album');
    await look('13_album');

    tester.view.physicalSize = const Size(1280 * 1.5, 760 * 1.5);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(ArenaScreen(api: _api(), child: child, world: null)));
    await run();
    await look('14_wide');
    await tester.pumpWidget(const SizedBox());
    Scene.animate = false;
  }, skip: !_look);
}
