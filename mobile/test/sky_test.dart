import 'dart:convert';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/sky/gates.dart';
import 'package:child_treatment/sky/island_art.dart';
import 'package:child_treatment/sky/island_screen.dart';
import 'package:child_treatment/sky/missions_screen.dart';
import 'package:child_treatment/sky/ride.dart';
import 'package:child_treatment/sky/rider.dart';
import 'package:child_treatment/sky/sky_screen.dart';
import 'package:child_treatment/sky/storm.dart';
import 'package:child_treatment/quest/revive.dart';
import 'package:child_treatment/strings.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:child_treatment/widgets/supports.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _round(int n, {bool help = false, List<String>? words}) => {
      'text': 'חשבו.',
      'math': '$n + 2',
      'answers': [
        {'text': '${n + 1}', 'right': false, 'hint': 'זה $n ועוד 1.'},
        {'text': '${n + 2}', 'right': true},
        {'text': '${n + 3}', 'right': false, 'hint': 'זה $n ועוד 3.'},
      ],
      'steps': [
        {'text': 'מוסיפים 2.', 'math': '$n + 2 = ${n + 2}'},
      ],
      if (help) 'helpId': 'g3-add-subtract:$n',
      'words': ?words,
    };

Map<String, dynamic> _set({bool help = false, List<String>? words, int rounds = 6}) => {
      'subtopicId': 'g3-add-subtract',
      'title': 'חיבור',
      'teach': {
        'text': 'חשבו.',
        'math': '5 + 2',
        'steps': [
          {'text': 'מוסיפים 2.', 'math': '5 + 2 = 7'},
        ],
        'answer': '7',
      },
      'rounds': [for (var i = 0; i < rounds; i++) _round(10 + i, help: help, words: words)],
    };

const _help = {
  'ask': {'text': 'חשבו.', 'math': '10 + 2'},
  'try': {
    'kind': 'walk',
    'numbers': [10, 11, 12],
    'task': 'הולכים עד הסוף.',
    'found': 'מצאנו: 12.',
    'start': 0,
    'goal': 2,
    'frames': [
      {'math': '10', 'say': 'ההתחלה'},
      {'math': '11', 'say': 'צעד'},
      {'math': '12', 'say': 'הסוף'},
    ],
  },
  'similar': {'id': 'g3-add-subtract:99', 'text': 'חשבו.', 'math': '20 + 2'},
};

const _child = Child(id: 'c1', nickname: 'נועה', age: 9, isTeen: false, grade: 3);

Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  final asked = <String>[];
  final recorded = <bool>[];
  List<dynamic>? saved;
  var refuse = false;

  setUp(() {
    Scene.animate = false;
    Sfx.muted = true;
    asked.clear();
    recorded.clear();
    saved = null;
    refuse = false;
    Look.chosen.value = LookKind.meadow;
    SkyStyle.chosen.value = const SkyStyle(0, 0);
    Support.current.value = {};
  });

  ApiClient client({Map<String, dynamic>? set, List<IslandPiece> island = const []}) => ApiClient(
        baseUrl: 'http://test',
        tokens: MemoryTokenStore(),
        httpClient: MockClient((request) async {
          final path = request.url.path;
          http.Response json(Object? body, [int status = 200]) =>
              http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json; charset=utf-8'});
          if (refuse) {
            return json(null, 500);
          }
          if (path.endsWith('/play/sky')) {
            asked.add(request.url.queryParameters['topic'] ?? '-');
            return json(set ?? _set());
          }
          if (path.contains('/help/')) {
            return json(_help);
          }
          if (path.endsWith('/sky/island')) {
            if (request.method == 'PUT') {
              saved = jsonDecode(request.body) as List;
              return http.Response('', 204);
            }
            return json([for (final p in island) p.toJson()]);
          }
          if (path.endsWith('/result')) {
            recorded.add((jsonDecode(request.body) as Map)['gotIt'] as bool);
            return http.Response('', 204);
          }
          return json([], 404);
        }),
      );

  Future<void> open(WidgetTester tester, Widget page, {Size size = const Size(412, 860), double text = 1, bool calm = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(Look.current),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text), disableAnimations: calm), child: child!),
      home: page,
    ));
  }

  SkyScreen ride(ApiClient api, {String subject = 'math'}) => SkyScreen(api: api, child: _child, world: null, subject: subject, topic: 'g3-add-subtract');

  Future<void> press(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name));
    await tester.pumpAndSettle();
    await tester.tap(key(name));
    await tester.pumpAndSettle();
  }

  /// Lets the flight go on for a while.
  Future<void> fly(WidgetTester tester, double seconds) async {
    for (var i = 0; i < seconds * 30; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
  }

  testWidgets('a flight is on the topic that was chosen, and ends with something new on the island', (tester) async {
    await open(tester, ride(client()));
    await tester.pumpAndSettle();
    expect(asked, ['g3-add-subtract']);
    // The topic was chosen on the map, so nothing here offers another.
    expect(key('play-other'), findsNothing);
    expect(key('play-subject-math'), findsNothing);
    await press(tester, 'play-start');

    // A gate that is not it turns into a cloud, says what it is, and the others stay.
    await press(tester, 'sky-gate-0');
    expect(tester.widget<SkyGate>(key('sky-gate-0')).cloud, isTrue);
    expect(tester.widget<Text>(key('play-hint')).data, contains('זה 10 ועוד 1.'));
    expect(key('play-solved'), findsNothing);
    expect(recorded, isEmpty);

    await press(tester, 'sky-gate-1');
    expect(key('play-solved'), findsOneWidget);
    await press(tester, 'play-next');
    for (var i = 1; i < 6; i++) {
      await press(tester, 'sky-gate-1');
      await press(tester, 'play-next');
    }
    expect(recorded, [false, true, true, true, true, true]);

    expect(key('sky-gift'), findsOneWidget);
    await press(tester, 'sky-piece-2');
    expect(find.byType(IslandScreen), findsOneWidget);
    expect(saved, hasLength(1));
    await press(tester, 'sky-back');
    // Another flight is offered, and none is asked for.
    expect(key('sky-map'), findsOneWidget);
    await press(tester, 'sky-again');
    expect(asked, ['g3-add-subtract', 'g3-add-subtract']);
    expect(key('play-explain'), findsOneWidget);
  });

  testWidgets('a picture unlocks the gates, and what it showed is not counted', (tester) async {
    await open(tester, ride(client(set: _set(help: true))));
    await tester.pumpAndSettle();
    await press(tester, 'play-start');
    expect(key('sky-lock'), findsOneWidget);
    expect(key('sky-gate-1'), findsNothing);
    await press(tester, 'help-forward');
    expect(key('sky-unlock'), findsNothing);
    await press(tester, 'help-forward');
    await press(tester, 'sky-unlock');
    await press(tester, 'sky-gate-1');
    expect(recorded, isEmpty);
    // The next one is asked with gates alone, and is the learner's own.
    await press(tester, 'play-next');
    expect(key('sky-lock'), findsNothing);
    await press(tester, 'sky-gate-1');
    expect(recorded, [true]);
  });

  testWidgets('the gates can be tried without the picture', (tester) async {
    await open(tester, ride(client(set: _set(help: true))));
    await tester.pumpAndSettle();
    await press(tester, 'play-start');
    await press(tester, 'sky-pass');
    await press(tester, 'sky-gate-1');
    expect(recorded, [true]);
  });

  testWidgets('a sentence is built from its words, and its gate lights', (tester) async {
    await open(tester, ride(client(set: _set(words: ['She', 'plays', 'with', 'the ball.'])), subject: 'english'));
    await tester.pumpAndSettle();
    await press(tester, 'play-start');
    await press(tester, 'sky-gate-1');
    await press(tester, 'play-next');
    Future<void> word(String text) async {
      await tester.tap(find.widgetWithText(FilledButton, text));
      await tester.pumpAndSettle();
    }

    await word('with');
    expect(tester.widget<Text>(key('play-hint')).data, contains(Strings.skyFirstWord));
    await word('She');
    await word('the ball.');
    expect(tester.widget<Text>(key('play-hint')).data, contains(Strings.skyLastWord));
    await word('plays');
    await word('with');
    await word('the ball.');
    expect(tester.widget<SkyGate>(key('sky-gate-0')).text, 'She plays with the ball.');
    await press(tester, 'sky-gate-0');
    expect(key('play-solved'), findsOneWidget);
    // Word order is not what the topic asks.
    expect(recorded, [true]);
  });

  testWidgets('on a moving screen the rider flies into the gate and the world changes', (tester) async {
    Scene.animate = true;
    await open(tester, ride(client()), size: const Size(1200, 760));
    await fly(tester, 1);
    await tester.tap(key('play-start'));
    await fly(tester, 1.2);
    // Without the storm the road is as calm as before.
    await tester.tap(key('storm-calm'));
    await fly(tester, 1.2);

    Ride flight() => (tester.widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is RidePainter)).painter as RidePainter).ride;
    expect(flight().free, isFalse);
    final before = flight().look;

    // Nothing hurries: after a long while the same gates are there.
    await fly(tester, 8);
    expect(key('sky-gate-0'), findsOneWidget);

    // A cloud lets the rider back to the road, in the same world.
    await tester.tap(key('sky-gate-0'));
    await fly(tester, 1.5);
    expect(flight().look, before);
    expect(flight().fly, 0);
    expect(tester.widget<SkyGate>(key('sky-gate-0')).cloud, isTrue);

    // The arrow keys choose a gate, and up goes through it. The middle one is the answer.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await fly(tester, 2);
    expect(key('play-solved'), findsOneWidget);
    expect(flight().look, isNot(before));
    expect(flight().next, isNull);
    expect(flight().free, isTrue);

    // Free on the road: a touch makes a trick, and the next question can come right in the middle of it.
    await tester.tapAt(const Offset(600, 700));
    await tester.pump(const Duration(milliseconds: 100));
    expect(flight().trick, lessThan(1));
    await tester.tap(key('play-next'));
    await fly(tester, 1);
    await tester.tap(key('sky-gate-1'));
    await fly(tester, 0.6);
    expect(key('play-solved'), findsOneWidget);
    await tester.tap(key('play-next'));
    await fly(tester, 1.2);
    expect(flight().next, isNull);
    expect(key('sky-gate-1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 640), 1.25), (Size(740, 360), 1.25), (Size(1280, 760), 1.0)]) {
    testWidgets('a storm is flown after from the first lock to the last, $size', timeout: const Timeout(Duration(minutes: 2)), (tester) async {
      Scene.animate = true;
      await open(tester, ride(client()), size: size, text: text);
      await fly(tester, 0.5);
      await tester.ensureVisible(key('play-start'));
      await tester.tap(key('play-start'));
      await fly(tester, 0.6);
      final screen = tester.state(find.byType(SkyScreen)) as dynamic;
      final storm = screen.storm as Storm, flight = screen.flight as Ride;
      expect(key('sky-story'), findsOneWidget);
      // Nothing begins by itself.
      expect(storm.chasing, isFalse);
      await tester.tap(key('storm-go').hitTestable());
      await fly(tester, 0.3);
      expect(storm.chasing, isTrue);
      expect(key('sky-gate-1'), findsNothing);

      // A pause stops all of it.
      await tester.tap(key('sky-pause'));
      await fly(tester, 0.2);
      final left = storm.left;
      await fly(tester, 1);
      expect(storm.left, left);
      await tester.tap(key('sky-resume'));

      // The last heart: one answer mends the board, and it is not written down.
      storm
        ..hearts = 1
        ..safe = 0
        ..stones.add(Stone(flight.d + SkyView.riderZ + 0.6, 1));
      flight
        ..x = 0
        ..aim = 0
        ..trick = 1;
      await fly(tester, 0.4);
      expect(find.text(Strings.stormRepair), findsOneWidget);
      final right = (screen.revive as Revive).round.answers.indexWhere((a) => a.right);
      await tester.ensureVisible(key('revive-answer-$right'));
      await tester.tap(key('revive-answer-$right'));
      await fly(tester, 0.3);
      await tester.tap(key('revive-go'));
      await fly(tester, 0.1);
      expect(storm.hearts, Storm.fullHearts);
      expect(recorded, isEmpty);

      for (var turn = 0; turn < 6; turn++) {
        for (var i = 0; i < 1600 && storm.chasing; i++) {
          storm.safe = 1;
          storm.stars = 9;
          flight.aim = storm.x;
          if (storm.phase == StormPhase.charge && (flight.x - storm.x).abs() < 0.2) {
            await tester.sendKeyEvent(LogicalKeyboardKey.space);
          }
          await tester.pump(const Duration(milliseconds: 33));
        }
        await fly(tester, 1);
        // While something is asked nothing moves on, and no heart is at stake.
        expect(storm.phase, StormPhase.away);
        final hearts = storm.hearts;
        if (turn == 1) {
          await fly(tester, 5);
          await tester.tap(key('sky-gate-0').hitTestable());
          await fly(tester, 1.2);
          expect((storm.hearts, storm.ahead), (hearts, 1));
        }
        await tester.tap(key('sky-gate-1').hitTestable());
        await fly(tester, 1.4);
        expect(storm.broken, turn + 1);
        await tester.ensureVisible(key('play-next'));
        await tester.tap(key('play-next').hitTestable());
        await fly(tester, 0.2);
        expect(tester.takeException(), isNull);
      }
      expect(recorded, [true, false, true, true, true, true]);
      await fly(tester, 0.6);
      expect(find.text(Strings.stormFreed(Strings.stormFriends[storm.friend])), findsOneWidget);
      await tester.ensureVisible(key('storm-home'));
      await tester.tap(key('storm-home'));
      await fly(tester, 1);
      expect(find.byType(IslandScreen), findsOneWidget);
      expect((saved!.single as Map)['kind'], islandKinds + storm.friend);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a break that is opened in the middle of a chase stops it until the learner goes on', (tester) async {
    Scene.animate = true;
    await open(tester, ride(client()));
    await fly(tester, 0.5);
    await tester.tap(key('play-start'));
    await fly(tester, 0.6);
    await tester.tap(key('storm-go'));
    await fly(tester, 0.5);
    final storm = (tester.state(find.byType(SkyScreen)) as dynamic).storm as Storm;
    await tester.tap(key('calm-break'));
    await fly(tester, 1);
    final left = storm.left;
    await fly(tester, 3);
    Navigator.of(tester.element(find.byType(SkyScreen, skipOffstage: false))).pop();
    await fly(tester, 2);
    expect(storm.left, left);
    await tester.tap(key('sky-resume'));
    await fly(tester, 0.5);
    expect(storm.left, lessThan(left));
    await tester.pumpWidget(const SizedBox());
  });

  test('the words of the storm blame nobody and hurry no thinking', () {
    for (final text in [Strings.stormBrief('גלי'), Strings.stormMission(6), ...Strings.stormRules, Strings.stormStill, Strings.stormFar, Strings.stormCharge, Strings.stormSlam, Strings.stormRepair, Strings.stormNeed(1), Strings.stormNeed(3), Strings.stormAim]) {
      expect(text, isNot(matches(RegExp('טעות|לא נכון|הפסד|מהר|זמן|נכשל'))), reason: text);
    }
    expect(Strings.stormFriends, hasLength(islandAll - islandKinds));
  });

  testWidgets('everything fits a small phone with large text, and a calm screen stands still', (tester) async {
    Scene.animate = true;
    for (final size in const [Size(360, 640), Size(740, 360)]) {
      await open(tester, KeyedSubtree(key: ValueKey(size), child: ride(client(set: _set(help: true, words: ['She', 'plays', 'with', 'the ball.'])))), size: size, text: 1.25, calm: true);
      await tester.pumpAndSettle();
      await press(tester, 'play-start');
      await press(tester, 'sky-pass');
      await press(tester, 'sky-gate-0');
      await press(tester, 'sky-gate-1');
      expect(key('play-solved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('without a network the flight can be tried again', (tester) async {
    refuse = true;
    await open(tester, ride(client()));
    await tester.pumpAndSettle();
    refuse = false;
    await press(tester, 'sky-retry');
    expect(key('play-explain'), findsOneWidget);
  });

  testWidgets('the map shows every topic of a class that can be played, in both subjects, and flies to it', (tester) async {
    Map<String, dynamic> grade(int n, String id) => {
          'grade': n,
          'name': 'כיתה $n',
          'topics': [
            {
              'title': 'נושא',
              'domain': 'number',
              'subtopics': [
                {'id': 'g$n-$id', 'title': 'חיבור $n', 'generator': 'x'},
                {'id': 'g$n-later', 'title': 'בהמשך'},
              ],
            },
          ],
        };
    final subjects = [
      for (final s in [
        {'subject': 'mathematics', 'grades': [grade(3, 'add-subtract'), grade(4, 'multiply')]},
        {'subject': 'english', 'grades': [grade(5, 'can')]},
      ])
        CurriculumSubject.fromJson(s),
    ];
    await open(tester, MissionsScreen(api: client(), child: _child, world: null, subjects: subjects, grade: 3));
    await tester.pumpAndSettle();
    expect(key('mission-g3-add-subtract'), findsOneWidget);
    expect(key('mission-g3-later'), findsNothing);
    await press(tester, 'sky-class-4');
    expect(key('mission-g4-multiply'), findsOneWidget);
    // English begins later, and the words of the learner's world are there for every class.
    await press(tester, 'sky-subject-english');
    expect(key('mission-en-words-1'), findsOneWidget);
    await press(tester, 'mission-en-words-1');
    expect(asked, ['en-words-1']);
    expect(find.byType(SkyScreen), findsOneWidget);
  });

  testWidgets('things on the island are moved, put away and kept', (tester) async {
    await open(tester, IslandScreen(api: client(island: const [IslandPiece(0, 500, 500)]), child: _child));
    await tester.pumpAndSettle();
    final view = IslandView(tester.getSize(key('sky-island')));
    final corner = tester.getTopLeft(key('sky-island'));
    final at = corner + view.at(const IslandPiece(0, 500, 500)) - const Offset(0, 20);
    await tester.dragFrom(at, Offset(-view.r * 0.5, 0));
    await tester.pumpAndSettle();
    expect((saved!.single as Map)['x'] as int, lessThan(400));
    // Nothing falls over the edge.
    final edge = placed(0, 5, 0);
    expect(edge.x, lessThanOrEqualTo(960));
    await press(tester, 'sky-away');
    expect(saved, isEmpty);
  });

  test('each new piece has a place of its own', () {
    final pieces = <IslandPiece>[];
    for (var i = 0; i < IslandPiece.most; i++) {
      final next = freePlace(i % islandKinds, pieces);
      for (final p in pieces) {
        expect((p.x, p.y), isNot((next.x, next.y)));
      }
      pieces.add(next);
    }
  });

  test('the choice of a board is kept, and a broken one is not', () async {
    SkyStyle.store = MemoryLookStore();
    await SkyStyle.choose(board: 3, trail: 2);
    SkyStyle.chosen.value = const SkyStyle(0, 0);
    await SkyStyle.restore();
    expect(SkyStyle.chosen.value.board, 3);
    expect(SkyStyle.chosen.value.trail, 2);
    await SkyStyle.store.write('99,x');
    await SkyStyle.restore();
    expect(SkyStyle.chosen.value.board, 3);
  });

  test('the words of the sky speak to everyone, and there is a name for each thing', () {
    final words = [
      Strings.skyCardBody, Strings.skyGarageWhy, Strings.skyMore, Strings.skyHow, Strings.skyOneGate, Strings.skyBuild, Strings.skyFirstWord, Strings.skyLastWord, //
      Strings.skyNextWord('She'), Strings.skyLock, Strings.skyFree, Strings.skyGift, Strings.skyBuilt, Strings.skyRetry, Strings.skyIslandEmpty, Strings.skyIslandHow, Strings.skyNotSaved,
    ].join(' ').split(RegExp(r'[\s,.!?:]+'));
    for (final word in ['צריכה', 'צריך', 'אתה', 'מוכן', 'מוכנה', 'אלוף', 'אלופה', 'בחר', 'בחרי', 'לוקח', 'לוקחת', 'טעות', 'טעית', 'נכשל', 'SPACE']) {
      expect(words, isNot(contains(word)));
    }
    expect(Strings.skyPieces.length, islandKinds);
    expect(Strings.skyBoards.length, SkyStyle.boards);
    expect(Strings.skyTrails.length, SkyStyle.trails);
    expect(boardColors.length, SkyStyle.boards);
  });
}
