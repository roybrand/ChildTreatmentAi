import 'dart:convert';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/quest/bot.dart';
import 'package:child_treatment/quest/work.dart';
import 'package:child_treatment/quest/kingdom.dart';
import 'package:child_treatment/quest/quest_book.dart';
import 'package:child_treatment/quest/level.dart';
import 'package:child_treatment/quest/quest_door.dart';
import 'package:child_treatment/quest/quest_screen.dart';
import 'package:child_treatment/quest/world.dart';
import 'package:child_treatment/quest/write_card.dart';
import 'package:child_treatment/sky/missions_screen.dart';
import 'package:child_treatment/strings.dart';
import 'package:child_treatment/widgets/crisis_button.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:child_treatment/widgets/visuals.dart';
import 'package:child_treatment/widgets/supports.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _child = Child(id: 'c1', nickname: 'נועה', age: 9, isTeen: false, grade: 3);

/// The right answer is always the second.
Map<String, dynamic> _round(int n, {bool picture = false, bool figure = false, bool length = false, bool angle = false}) => {
      // Most of these games choose an answer: nothing is as large as "x = 12", so nothing is built of it.
      'text': picture ? 'מהם השיעורים של הנקודה?' : length ? 'חשבו.' : angle ? 'בת כמה מעלות הזווית?' : 'מהו הפתרון?',
      if (!picture) 'math': '$n + 2',
      if (picture) 'picture': {'kind': 'plane', 'numbers': [3, 4], 'labels': <String>[], 'caption': 'נקודה, 3 ימינה ו-4 למעלה.', 'at': 0, 'frames': 1},
      if (figure) ...{
        // A line, and a number that is looked for.
        'picture': {'kind': 'figure', 'numbers': [1, 0, 0, 0, 1000, 0, 2, 500, 100, 0, 1], 'labels': ['?'], 'caption': 'ציור: קו.', 'at': 0, 'frames': 1},
        'visual': {'kind': 'groups', 'numbers': [3, 4], 'labels': <String>[], 'caption': 'שלוש קבוצות.', 'at': 3, 'frames': 4},
      },
      'answers': [
        {'text': '${length || angle ? '' : 'x = '}${n + 1}', 'right': false, 'hint': 'זה $n ועוד 1.'},
        {'text': '${length || angle ? '' : 'x = '}${n + 2}', 'right': true},
        {'text': '${length || angle ? '' : 'x = '}${n + 3}', 'right': false, 'hint': 'זה $n ועוד 3.'},
      ],
      'steps': [
        {'text': 'מוסיפים 2.', 'math': '$n + 2 = ${n + 2}'},
      ],
    };

const _chance = {
  'text': 'ההסתברות לקלוע לסל בזריקה אחת היא 1/4. זורקים פעמיים. מהי ההסתברות לקלוע לפחות פעם אחת? כותבים שבר.',
  'answers': [
    {'text': '7/16', 'right': true},
    {'text': '1/2', 'right': false, 'hint': 'זה 1/4 ועוד 1/4.'},
    {'text': '1/16', 'right': false, 'hint': 'זו ההסתברות לקלוע פעמיים.'},
  ],
  'steps': [
    {'text': 'מוסיפים 2.'},
    {'text': 'מחסרים מ-1.', 'math': '1 − 9/16 = 7/16'},
  ],
};

Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  final asked = <String>[];
  final recorded = <bool>[];
  var refuse = false, rounds = 6, picture = false, figure = false, build = false, angle = false, chance = false;

  setUp(() {
    Scene.animate = false;
    Sfx.muted = true;
    asked.clear();
    recorded.clear();
    refuse = false;
    rounds = 6;
    picture = false;
    figure = false;
    build = false;
    angle = false;
    chance = false;
    QuestBook.lights.value = 0;
    Look.chosen.value = LookKind.meadow;
    QuestBook.store = MemoryLookStore();
    QuestBook.pages.value = const {};
    Support.current.value = {};
  });
  tearDown(() => Scene.animate = false);

  ApiClient client() => ApiClient(
        baseUrl: 'http://test',
        tokens: MemoryTokenStore(),
        httpClient: MockClient((request) async {
          http.Response json(Object? body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json; charset=utf-8'});
          final path = request.url.path;
          if (refuse) {
            return json(null, 500);
          }
          if (path.endsWith('/play/sky')) {
            asked.add('${request.url.queryParameters['subject']}:${request.url.queryParameters['topic'] ?? '-'}');
            return json({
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
              'rounds': [for (var i = 0; i < rounds; i++) chance ? _chance : _round(10 + i, picture: picture, figure: figure, length: build, angle: angle)],
              if (build) 'easier': [_round(3, length: true)],
            });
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
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Widget quest(ApiClient api, {String? topic, VoidCallback? onMap}) => QuestScreen(api: api, child: _child, world: null, topic: topic, seed: 5, onMap: onMap);
  World game(WidgetTester tester) => (tester.state(find.byType(QuestScreen)) as dynamic).game as World;
  Pad pad(WidgetTester tester) => (tester.state(find.byType(QuestScreen)) as dynamic).pad as Pad;

  Future<void> run(WidgetTester tester, double seconds) async {
    for (var i = 0; i < seconds * 60; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
  }

  /// A star is sent to a block.
  Future<void> hit(WidgetTester tester, int block) async {
    final w = game(tester);
    w.fire(to: w.crystals[block]);
    await run(tester, 0.7);
  }

  /// Puts the hero at the first place where something is asked.
  Future<void> atFirst(WidgetTester tester) async {
    final w = game(tester);
    w.hero
      ..x = w.level.stops.first.start + 1
      ..y = w.level.stops.first.y;
    await run(tester, 1);
  }

  /// Takes the last heart.
  Future<void> empty(WidgetTester tester) async {
    final w = game(tester);
    w.hero
      ..hearts = 1
      ..safe = 0
      ..y = -20;
    await run(tester, 0.6);
  }

  testWidgets('no hearts left is a question that fills them, with the keyboard, and the road goes on from there', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await run(tester, 0.5);
    await empty(tester);
    final w = game(tester);
    expect(key('quest-revive'), findsOneWidget);
    expect(find.text(Strings.reviveAsk), findsOneWidget);
    expect(find.byType(CrisisButton), findsOneWidget);
    final x = w.hero.x;
    // Not this one: it says what it is, takes nothing, and the others stay.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await run(tester, 0.3);
    expect(key('revive-hint'), findsOneWidget);
    expect(tester.widget<FilledButton>(key('revive-answer-0')).onPressed, isNull);
    expect(w.empty, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await run(tester, 0.3);
    expect(find.text(Strings.reviveFull), findsOneWidget);
    expect(find.text('15 + 2 = 17'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await run(tester, 0.3);
    expect(key('quest-revive'), findsNothing);
    expect(w.hero.hearts, World.fullHearts);
    expect(w.hero.x, closeTo(x, 1));
    // It is there to go on with. It says nothing about what is known, and the hero can run again at once.
    expect(recorded, isEmpty);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await run(tester, 0.5);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(w.hero.x, greaterThan(x + 1));
  });

  testWidgets('whoever asks to see the way gets the hearts too, on a small phone with big letters', (tester) async {
    Scene.animate = true;
    figure = true;
    await open(tester, quest(client()), size: const Size(360, 640), text: 1.6);
    await tester.tap(key('quest-go'));
    await run(tester, 0.5);
    await empty(tester);
    await tester.tap(key('revive-how'));
    await run(tester, 0.5);
    expect(find.text('15 + 2 = 17'), findsOneWidget);
    await tester.tap(key('revive-go'));
    await run(tester, 0.3);
    expect(key('quest-revive'), findsNothing);
    expect(game(tester).hero.hearts, World.fullHearts);
    // Another time it is another question, and never the one that is asked on the road.
    await empty(tester);
    expect(find.text('14 + 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without movement the whole adventure is played by touching answers', (tester) async {
    await open(tester, quest(client()));
    expect(key('quest-intro'), findsOneWidget);
    expect(find.byType(CrisisButton), findsOneWidget);
    await tester.tap(key('quest-go'));
    await tester.pumpAndSettle();
    // Not this one: what it is, and it can not be touched again. Nothing says "wrong".
    await tester.tap(key('quest-answer-0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('זה 10 ועוד 1.'), findsOneWidget);
    expect(tester.widget<FilledButton>(key('quest-answer-0')).onPressed, isNull);
    for (var i = 0; i < 6; i++) {
      expect(find.text('${10 + i} + 2'), findsOneWidget, reason: '$i');
      await tester.ensureVisible(key('quest-answer-1'));
      await tester.tap(key('quest-answer-1'));
      await tester.pumpAndSettle();
      if (i < 5) {
        expect(find.text('${10 + i} + 2 = ${12 + i}'), findsOneWidget);
      }
    }
    expect(key('quest-won'), findsOneWidget);
    expect(recorded, [false, true, true, true, true, true]);
    expect(QuestBook.pages.value.keys, ['g3-add-subtract']);
    // Every answer that was found is a light that stays, also the one that was found on a second try.
    expect(QuestBook.lights.value, 6);
    expect(find.text('☀️ ${Strings.lightWon(6)}'), findsOneWidget);
    expect(find.text('🏗 ${Strings.lightBuilt(Strings.kingdomThings[1])}'), findsOneWidget);
    expect(key('quest-kingdom'), findsOneWidget);
    // Nothing was collected on a still screen, so no points are told.
    expect(find.textContaining('נקודות'), findsNothing);
    await tester.ensureVisible(key('quest-next'));
    await tester.tap(key('quest-next'));
    await tester.pumpAndSettle();
    expect(key('quest-intro'), findsOneWidget);
    expect(asked, ['math:-', 'math:-']);
  });

  testWidgets('a real level is played to its end, and the record is kept', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client(), topic: 'g3-add-subtract'), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await tester.pump();
    final w = game(tester);
    final bot = Bot(w, () => 1);
    for (var i = 0; i < 60 * 150 && !w.done; i++) {
      bot.think(1 / 60);
      pad(tester)
        ..right = bot.pad.right
        ..left = bot.pad.left
        ..jump = bot.pad.jump
        ..fire = bot.pad.fire;
      await tester.pump(const Duration(microseconds: 16667));
    }
    expect(w.done, isTrue);
    await run(tester, 0.5);
    expect(key('quest-won'), findsOneWidget);
    expect(recorded, List.filled(6, true));
    expect(QuestBook.pages.value['g3-add-subtract']!.best, w.score);
    // The first time there was nothing to beat.
    expect(key('quest-record'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  /// The code that plays the real screen, and helps whoever is on the way.
  Future<void> playUntil(WidgetTester tester, bool Function(World w) when, {bool help = true}) async {
    final w = game(tester);
    final screen = tester.state(find.byType(QuestScreen)) as dynamic;
    final bot = Bot(w, screen.round as int? Function(), help ? screen.find as int? Function() : null);
    for (var i = 0; i < 60 * 200 && !when(w); i++) {
      bot.think(1 / 60);
      pad(tester)
        ..right = bot.pad.right
        ..left = bot.pad.left
        ..jump = bot.pad.jump
        ..fire = bot.pad.fire;
      await tester.pump(const Duration(microseconds: 16667));
    }
    expect(when(w), isTrue);
    pad(tester).clear();
  }

  testWidgets('at the first gate the answer is built: too short falls and says why, and the right one is crossed', (tester) async {
    Scene.animate = true;
    build = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    final w = game(tester);
    expect(find.text(Strings.bridgeAsk), findsOneWidget);
    expect(w.crystals, hasLength(4));
    Future<void> press(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await run(tester, 0.7);
    }

    // 5 + 5 + 1 is one of the answers that are known to be met, and its own words come.
    await hit(tester, 2);
    await hit(tester, 2);
    await hit(tester, 1);
    expect(w.work!.length, 11);
    expect(find.text(Strings.bridgeHow), findsOneWidget);
    await press(LogicalKeyboardKey.enter);
    await run(tester, 3.5);
    expect(tester.widget<Text>(key('quest-hint')).data, '💡 ${Strings.bridgeShort} זה 10 ועוד 1.');
    expect(w.level.stops.first.open, isFalse);
    await hit(tester, 1);
    await hit(tester, 3);
    await run(tester, 3);
    expect(w.level.stops.first.open, isTrue);
    expect(key('quest-told'), findsOneWidget);
    expect(recorded, [false]);
    // At the two gates after it there is no pit, and the answers hang.
    await playUntil(tester, (w) => w.asking != null && w.crystals.isNotEmpty, help: false);
    expect(w.work, isNull);
    expect(w.crystals, hasLength(3));
    // And each shield of the big one is broken by a star that is thrown as far as the answer.
    final thrown = <int>{};
    await playUntil(tester, (w) {
      if (w.work?.kind == WorkKind.sling) {
        thrown.add(w.boss.broken);
      }
      return w.done;
    }, help: false);
    expect(thrown, {0, 1, 2});
    expect(recorded, [false, true, true, true, true, true]);
    expect(tester.takeException(), isNull);
  });

  for (final (size, text) in const [(Size(930, 927), 1.0), (Size(1024, 768), 1.0), (Size(932, 733), 1.0), (Size(412, 860), 1.0), (Size(360, 640), 1.3), (Size(860, 412), 1.0)]) {
    testWidgets('the way to get help is always seen, at a gate and at the big one, $size', (tester) async {
      Scene.animate = true;
      build = true;
      figure = true;
      await open(tester, quest(client()), size: size, text: text);
      await tester.tap(key('quest-go'));
      await run(tester, 0.2);
      final w = game(tester);
      Future<void> help() async {
        expect(key('quest-how').hitTestable(), findsOneWidget);
        // The exercise is whole over the button, and not behind it.
        final line = tester.getRect(key('quest-exercise')), panel = tester.getRect(key('quest-panel'));
        expect(line.top >= panel.top && line.bottom <= tester.getRect(key('quest-how')).top + 2, isTrue, reason: '$line in $panel');
        await tester.tap(key('quest-how'));
        await run(tester, 0.6);
        expect(find.text('מוסיפים 2.'), findsOneWidget);
        await tester.ensureVisible(key('play-start'));
        await tester.tap(key('play-start'));
        await run(tester, 0.3);
      }

      await atFirst(tester);
      await help();
      // The drawing is seen large, and everything waits until it is closed.
      final button = key('quest-zoom-button');
      await tester.tap(button.evaluate().isEmpty ? key('quest-zoom') : button);
      await run(tester, 0.4);
      expect(key('quest-closer'), findsOneWidget);
      final t = w.hero.x;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await run(tester, 0.3);
      expect(key('quest-closer'), findsNothing);
      expect(w.hero.x, t);
      for (final s in w.level.stops.take(3)) {
        s.open = true;
      }
      w.hero
        ..x = w.level.stops.last.start + 2
        ..y = w.level.stops.last.y;
      w.asking = null;
      await run(tester, 2);
      expect(w.work?.kind, WorkKind.sling);
      await help();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a length that no mistake explains is helped by the solution, and never by the answer', (tester) async {
    Scene.animate = true;
    build = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    await hit(tester, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await run(tester, 4);
    // The only step there is holds the answer, so it points to the explanation.
    expect(tester.widget<Text>(key('quest-hint')).data, '💡 ${Strings.bridgeShort} ${Strings.questMore}');
  });

  testWidgets('whoever has the planks is still asked how long, with one question more, and the level ends', (tester) async {
    Scene.animate = true;
    build = true;
    await open(tester, quest(client()), size: const Size(412, 860));
    await tester.tap(key('quest-go'));
    await tester.pump();
    await playUntil(tester, (w) => w.work != null);
    final w = game(tester);
    expect(w.level.errands.first.done, isTrue);
    expect(find.text('3 + 2'), findsOneWidget);
    await playUntil(tester, (w) => w.done);
    expect(w.built, 5);
    expect(QuestBook.lights.value, 7);
    expect(asked, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an angle is turned to on a cannon, at every gate and at the big one', (tester) async {
    Scene.animate = true;
    angle = true;
    await open(tester, quest(client()), size: const Size(412, 860));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    final w = game(tester);
    expect(find.text(Strings.cannonAsk), findsOneWidget);
    Future<void> press(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await run(tester, 0.7);
    }

    // 10 + 1 + 1 + 1: too far, by one of the answers that are known to be met.
    for (final block in const [2, 1, 1, 1, 4]) {
      await hit(tester, block);
    }
    await run(tester, 3.5);
    expect(tester.widget<Text>(key('quest-hint')).data, '💡 ${Strings.cannonHigh} זה 10 ועוד 3.');
    await hit(tester, 0);
    await press(LogicalKeyboardKey.enter);
    await run(tester, 2.5);
    expect(w.level.stops.first.open, isTrue);
    expect(w.built, isNull);
    expect(recorded, [false]);
    final kinds = <StopKind>{};
    await playUntil(tester, (w) {
      if (w.work?.kind == WorkKind.cannon) {
        kinds.add(w.asking!.kind);
      }
      return w.done;
    }, help: false);
    expect(kinds, {StopKind.cage, StopKind.forge, StopKind.boss});
    expect(tester.takeException(), isNull);
  });

  test('a fraction, a decimal and a percent of something fill a tank', () {
    PlayRound round(String text, List<String> answers) =>
        PlayRound(text: text, steps: const [], answers: [for (final (i, a) in answers.indexed) PlayAnswer(text: a, right: i == 0, hint: 'רמז על $a')]);
    void play(Work work) {
      for (var i = 0; i < 20 && !work.fits; i++) {
        expect(work.add(work.next), isTrue);
      }
      expect(work.next, work.blocks - 1);
    }

    final half = round('חשבו. אפשר לכתוב את התשובה כשבר.', ['1/2', '1/3', '2/9']);
    final tank = workOf(half)! as Parts;
    // Two parts of four are a half too.
    for (final block in [1, 1, 1, 3, 3]) {
      tank.add(block);
    }
    expect((tank.label, tank.fits, tank.next), ('2/4', true, 4));
    // And two of six are the third that is known to be met.
    tank.add(1);
    tank.add(1);
    expect((tank.short, metAs(half, tank)), (true, (1, 'רמז על 1/3')));
    for (final right in ['1', '5/6', '6/11', '9/25']) {
      play(workOf(round('חשבו.', [right, '1/3']))!);
    }
    final decimal = workOf(round('חשבו.', ['0.33', '0.15', '0.213']))!;
    expect(decimal.signs, ['−', '+0.001', '+0.01', '+0.1']);
    expect((decimal.goalLevel, decimal.say(0), decimal.say(1000)), (0.33, '0', '1'));
    play(decimal);
    expect(decimal.label, '0.33');
    final percent = workOf(round('כמה הם 20% מתוך 80?', ['16', '64', '1600']))!;
    expect((percent.kind, percent.most, percent.goalLevel, percent.note), (WorkKind.tank, 80, 0.2, '20%'));
    play(percent);
    // What is compared is written only in the answers, so it goes with the question.
    expect(workOf(round('איזה שבר גדול יותר?', ['2/4', '2/6']))!.among, ['2/4', '2/6']);
  });

  testWidgets('a fraction is written with the keyboard, and the tank fills by it', (tester) async {
    Scene.animate = true;
    chance = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    final w = game(tester), t = w.work! as Parts;
    expect(find.text(Strings.partsHow), findsOneWidget);
    Future<void> type(List<LogicalKeyboardKey> keys) async {
      for (final k in keys) {
        await tester.sendKeyEvent(k);
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    const enter = LogicalKeyboardKey.enter, line = LogicalKeyboardKey.slash;
    // A half is one of the answers that are known to be met. Any way to write it is.
    await type(const [LogicalKeyboardKey.digit2]);
    expect(key('quest-write'), findsOneWidget);
    await type(const [line, LogicalKeyboardKey.digit4]);
    await run(tester, 1);
    expect(t.laid, isEmpty);
    await type(const [enter]);
    expect(find.text(Strings.partsHowKeys), findsOneWidget);
    expect((key('quest-write').evaluate().isEmpty, t.label, t.sent), (true, '2/4', true));
    // Nothing more is written while it is on its way.
    await type(const [LogicalKeyboardKey.digit5]);
    expect(key('quest-write'), findsNothing);
    await run(tester, 3.6);
    expect(tester.widget<Text>(key('quest-hint')).data, '💡 ${Strings.tankHigh} זה 1/4 ועוד 1/4.');
    // The mistake can be taken back, and Enter leads to what is missing.
    await type(const [LogicalKeyboardKey.numpad7, LogicalKeyboardKey.numpad9, LogicalKeyboardKey.backspace, enter, LogicalKeyboardKey.numpad0, LogicalKeyboardKey.numpad1, LogicalKeyboardKey.numpad6, enter]);
    expect((t.label, t.fits), ('7/16', true));
    await run(tester, 3);
    expect(w.level.stops.first.open, isTrue);
    expect(recorded, [false]);
    expect(tester.takeException(), isNull);
  });

  for (final (size, text, turned) in const [(Size(1280, 720), 1.0, false), (Size(320, 568), 1.0, false), (Size(360, 740), 2.0, true), (Size(740, 360), 1.3, true), (Size(740, 360), 1.3, false)]) {
    testWidgets('a ${turned ? 'angle' : 'length'} is written, by touch and by keyboard, $size with text $text', (tester) async {
      Scene.animate = true;
      build = !turned;
      angle = turned;
      await open(tester, quest(client()), size: size, text: text);
      await tester.tap(key('quest-go'));
      await run(tester, 0.2);
      await atFirst(tester);
      final w = game(tester);
      Future<void> press(String name) async {
        await tester.ensureVisible(key(name));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(key(name));
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(key('quest-how').hitTestable(), findsOneWidget);
      await tester.tap(key('quest-write-button').hitTestable());
      await run(tester, 0.6);
      // 11 is one of the answers that are known to be met.
      await press('write-1');
      await press('write-1');
      await press('write-send');
      expect((w.work!.length, w.work!.sent), (11, true));
      await run(tester, 3.6);
      expect(tester.widget<Text>(key('quest-hint')).data, '💡 ${turned ? Strings.cannonLow : Strings.bridgeShort} זה 10 ועוד 1.');
      // Far too much: a bridge is seen to be too long, and a cannon says how far it turns.
      for (final k in const [LogicalKeyboardKey.digit9, LogicalKeyboardKey.digit0, LogicalKeyboardKey.digit0, LogicalKeyboardKey.enter]) {
        await tester.sendKeyEvent(k);
        await tester.pump(const Duration(milliseconds: 50));
      }
      if (turned) {
        expect(find.text(Strings.writeMost(180)), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else {
        await run(tester, 3.6);
        expect((w.work!.sent, w.work!.empty), (false, true));
      }
      await run(tester, 0.2);
      for (final k in const [LogicalKeyboardKey.numpad1, LogicalKeyboardKey.numpad2, LogicalKeyboardKey.numpadEnter]) {
        await tester.sendKeyEvent(k);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await run(tester, 3);
      expect(w.level.stops.first.open, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  test('a number is written with a point only where one is asked, and becomes the same blocks', () {
    final whole = Written();
    for (final d in const [0, 1, 5, 0]) {
      whole.digit(d);
    }
    whole.dot();
    expect((whole.top, whole.whole), ('150', true));
    final tank = Work(const [1, 10], 33, 100, kind: WorkKind.tank, places: 2), point = Written.of(tank);
    point.digit(0);
    point.digit(3);
    expect((point.top, point.whole), ('0', false));
    point.dot();
    for (final d in const [3, 3, 3]) {
      point.digit(d);
    }
    expect(point.top, '0.33');
    tank.measure(point.number);
    expect((tank.length, tank.label, tank.fits), (33, '0.33', true));
    tank.measure(0.3);
    expect((tank.label, tank.short), ('0.3', true));
    tank.measure(12.5);
    expect((tank.value, tank.level, tank.short), (12.5, 1.0, false));
    for (final n in const [1, 9, 10, 57, 354, 900, 1600]) {
      final bridge = Work(const [1, 10, 100], 354, 500)..measure(n.toDouble());
      expect(bridge.length, n);
    }
  });

  test('any equal fraction that is written fits, also with more parts than the blocks cut', () {
    final tank = Parts(7, 16, Strings.tankBlocks);
    for (final (some, of, fits) in const [(7, 16, true), (14, 32, true), (28, 64, true), (42, 96, true), (16, 7, false), (1, 1, false), (7, 15, false)]) {
      tank.write(some, of);
      expect((tank.full, tank.parts, tank.fits), (some, of, fits));
    }
  });

  for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 740), 2.0), (Size(412, 860), 1.0), (Size(740, 360), 1.3), (Size(1024, 768), 1.0)]) {
    testWidgets('a fraction is written by touch, at a gate and at the big one, $size with text $text', (tester) async {
      Scene.animate = true;
      chance = true;
      await open(tester, quest(client()), size: size, text: text);
      await tester.tap(key('quest-go'));
      await run(tester, 0.2);
      final w = game(tester);
      Future<void> press(String name) async {
        await tester.ensureVisible(key(name));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(key(name));
        await tester.pump(const Duration(milliseconds: 50));
      }

      Future<void> write() async {
        // The way to write and the way to get help are both seen, whatever the size.
        expect(key('quest-write-button').hitTestable(), findsOneWidget);
        expect(key('quest-how').hitTestable(), findsOneWidget);
        await tester.tap(key('quest-write-button'));
        await run(tester, 0.6);
        expect(key('write-send').hitTestable(), findsOneWidget);
        // It is closed without a trace, and opened again.
        await tester.tap(key('write-close'));
        await run(tester, 0.3);
        expect((key('quest-write').evaluate().isEmpty, w.work!.empty, w.work!.sent), (true, true, false));
        await tester.tap(key('quest-write-button'));
        await run(tester, 0.6);
        await press('write-7');
        await press(text == 1 ? 'write-line' : 'write-bottom');
        await press('write-1');
        await press('write-6');
        expect(w.work!.empty, isTrue);
        await tester.tap(key('write-send'));
        await run(tester, 3);
        expect(tester.takeException(), isNull);
      }

      await atFirst(tester);
      await write();
      expect(w.level.stops.first.open, isTrue);
      for (final s in w.level.stops.take(3)) {
        s.open = true;
      }
      w.hero
        ..x = w.level.stops.last.start + 2
        ..y = w.level.stops.last.y;
      w.asking = null;
      await run(tester, 2);
      expect(w.work, isA<Parts>());
      await write();
      expect(w.boss.state, BossState.dizzy);
    });
  }

  testWidgets('whoever chooses answers chooses them at the bridge too', (tester) async {
    Scene.animate = true;
    build = true;
    Support.current.value = {Support.chooseAnswers};
    await open(tester, quest(client()));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    expect(game(tester).work, isNull);
    expect(game(tester).crystals, hasLength(3));
  });

  test('a bridge is only for a number that can be a length, and a few jumps build it', () {
    Work? of(String text, List<String> answers) =>
        workOf(PlayRound(text: text, steps: const [], answers: [for (final (i, a) in answers.indexed) PlayAnswer(text: a, right: i == 0)]));
    expect(of('מהו שטח המשולש בסמ"ר?', ['15', '30', '11'])!.most, 50);
    expect(of('חשבו.', ['354', '353', '355'])!.steps, [1, 10, 100]);
    final turned = of('זווית היא בת 30°. בת כמה מעלות הזווית הצמודה לה?', ['150', '149'])!;
    expect((turned.kind, turned.goal, turned.most), (WorkKind.cannon, 150, 180));
    // A right angle in the story is not what is asked.
    expect(of('במשולש ישר זווית, הניצבים הם 5 ס"מ ו-12 ס"מ. מהו אורך היתר?', ['13', '12'])!.kind, WorkKind.bridge);
    // The line does not tell the size of an answer that is far off.
    expect(of('כמה ילדים?', ['16', '64', '1600'])!.most, 100);
    for (final (text, right) in const [('בת כמה מעלות הזווית?', '180'), ('כמה אחוזים זה?', '38'), ('חשבו.', '-4'), ('חשבו.', '7/5'), ('מה ההסתברות?', '9/49'), ('איזה מספר גדול יותר?', '5'), ('חשבו.', '1'), ('חשבו.', '999')]) {
      expect(of(text, [right, '3']), isNull, reason: right);
    }
  });

  testWidgets('a touch on an answer hits it, and the game goes on around the question', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    final w = game(tester);
    expect(w.crystals, hasLength(3));
    expect(key('quest-panel'), findsOneWidget);
    expect(find.text(Strings.questWaits), findsOneWidget);
    // The answers hang across the middle of a phone, the first on the left.
    final field = tester.getRect(key('quest-field'));
    await run(tester, 1);
    final y = field.top + field.height * 0.77 - 5 * (412 / 11.4);
    await tester.tapAt(Offset(412 / 2 - 412 / 11.4 * 3.4, y));
    await run(tester, 1.2);
    expect(w.crystals[0].gone, isTrue);
    expect(key('quest-hint'), findsOneWidget);
    expect(w.hero.hearts, World.fullHearts);
    await tester.tapAt(Offset(412 / 2, y));
    await run(tester, 2);
    expect(w.level.stops.first.open, isTrue);
    expect(key('quest-told'), findsOneWidget);
    expect(recorded, [false]);
  });

  testWidgets('the keys run, jump and pause, in any language of the keyboard', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await run(tester, 0.2);
    final w = game(tester), from = w.hero.x;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await run(tester, 0.5);
    expect(w.hero.x, greaterThan(from + 2));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await run(tester, 0.1);
    expect(w.hero.grounded, isFalse);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await run(tester, 0.3);
    final t = w.t;
    await run(tester, 1);
    expect(w.t, t);
    expect(key('quest-resume'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await run(tester, 0.5);
    expect(w.t, greaterThan(t));
  });

  testWidgets('three on the way are helped, and what they give opens the gates', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client(), topic: 'g3-add-subtract'), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await tester.pump();
    await playUntil(tester, (w) => w.tokens.isNotEmpty);
    await run(tester, 0.5);
    expect(key('quest-errand'), findsOneWidget);
    expect(find.text('10 + 2'), findsOneWidget);
    await playUntil(tester, (w) => w.done);
    await run(tester, 0.5);
    expect(game(tester).helped, 3);
    expect(key('quest-won'), findsOneWidget);
    expect(QuestBook.pages.value['g3-add-subtract']!.done, contains(4));
    // The scroll showed the way line by line, so it says nothing about what is known.
    expect(recorded, List.filled(5, true));
    expect(tester.takeException(), isNull);
  });

  testWidgets('whoever leaves a mission is asked the same at the gate', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await tester.pump();
    await playUntil(tester, (w) => w.tokens.isNotEmpty);
    final text = game(tester).errand!;
    await playUntil(tester, (w) => w.asking != null, help: false);
    await run(tester, 1);
    expect(text.done, isFalse);
    expect(key('quest-errand'), findsNothing);
    expect(find.text('10 + 2'), findsOneWidget);
    expect(game(tester).crystals, hasLength(3));
    expect(recorded, isEmpty);
  });

  testWidgets('the numbers on the keyboard choose an answer, also after a pause and an explanation', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await run(tester, 0.2);
    await atFirst(tester);
    final w = game(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await run(tester, 1.2);
    expect(w.crystals[0].gone, isTrue);
    expect(key('quest-hint'), findsOneWidget);
    expect(find.text(Strings.questHowKeys(3)), findsOneWidget);
    // Nothing is chosen behind a card.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await run(tester, 0.3);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await run(tester, 1);
    expect(w.level.stops.first.open, isFalse);
    await tester.tap(key('quest-resume'));
    await run(tester, 0.2);
    await tester.tap(key('quest-how'));
    await run(tester, 0.5);
    await tester.tap(key('play-start'));
    await run(tester, 0.5);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad2);
    await run(tester, 2);
    expect(w.level.stops.first.open, isTrue);
    expect(recorded, [false]);
    final from = w.hero.x;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await run(tester, 0.4);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    expect(w.hero.x, lessThan(from - 1));
  });

  testWidgets('without movement the numbers choose too', (tester) async {
    await open(tester, quest(client()));
    await tester.tap(key('quest-go'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(find.text('10 + 2 = 12'), findsOneWidget);
  });

  testWidgets('the thumbs have buttons, and more than one can be held', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    final right = await tester.startGesture(tester.getCenter(key('quest-right')));
    await run(tester, 0.3);
    final jump = await tester.startGesture(tester.getCenter(key('quest-jump')), pointer: 7);
    await run(tester, 0.1);
    final w = game(tester);
    expect((w.hero.vx > 3, w.hero.grounded), (true, false));
    await jump.up();
    await right.up();
    await run(tester, 1);
    expect(pad(tester).still, isTrue);
  });

  testWidgets('the way to solve it is a touch away, and the world waits for it', (tester) async {
    Scene.animate = true;
    await open(tester, quest(client()), size: const Size(1280, 720));
    await tester.tap(key('quest-go'));
    await run(tester, 0.2);
    await atFirst(tester);
    await tester.tap(key('quest-how'));
    await run(tester, 0.5);
    expect(key('play-explain'), findsOneWidget);
    final t = game(tester).t;
    await run(tester, 1);
    expect(game(tester).t, t);
    await tester.tap(key('play-start'));
    await run(tester, 0.5);
    expect(key('play-explain'), findsNothing);
    expect(game(tester).crystals, hasLength(3));
  });

  testWidgets('an example first, and from it straight to the road', (tester) async {
    await open(tester, quest(client()));
    await tester.ensureVisible(key('quest-teach'));
    await tester.tap(key('quest-teach'));
    await tester.pumpAndSettle();
    expect(key('play-explain'), findsOneWidget);
    await tester.tap(key('play-start'));
    await tester.pumpAndSettle();
    expect(key('quest-answer-1'), findsOneWidget);
  });

  testWidgets('a set that is too short brings another, and the game goes on', (tester) async {
    rounds = 2;
    await open(tester, quest(client()));
    await tester.tap(key('quest-go'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.ensureVisible(key('quest-answer-1'));
      await tester.tap(key('quest-answer-1'));
      await tester.pumpAndSettle();
    }
    expect(key('quest-won'), findsOneWidget);
    expect(asked, ['math:-', 'math:g3-add-subtract', 'math:g3-add-subtract']);
  });

  testWidgets('when the server is away there is another try', (tester) async {
    refuse = true;
    await open(tester, quest(client()));
    expect(key('quest-retry'), findsOneWidget);
    refuse = false;
    await tester.tap(key('quest-retry'));
    await tester.pumpAndSettle();
    expect(key('quest-intro'), findsOneWidget);
  });

  for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 740), 2.0), (Size(740, 360), 1.3), (Size(1600, 900), 1.0)]) {
    testWidgets('everything fits on ${size.width.round()}x${size.height.round()} with text $text', (tester) async {
      picture = true;
      Scene.animate = true;
      await open(tester, quest(client(), onMap: () {}), size: size, text: text);
      expect(tester.takeException(), isNull);
      await tester.tap(key('quest-go'));
      await run(tester, 0.2);
      for (final e in game(tester).level.errands) {
        for (final s in game(tester).level.stops.take(e.index)) {
          s.open = true;
        }
        game(tester).hero
          ..x = e.start + 1
          ..y = e.y;
        await run(tester, 0.6);
        expect(key('quest-errand'), findsOneWidget);
        expect(tester.takeException(), isNull);
        game(tester).hero.x = e.start - 2;
        await run(tester, 0.1);
      }
      for (final s in game(tester).level.stops) {
        s.open = false;
      }
      await atFirst(tester);
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('נקודה, 3 ימינה ו-4 למעלה.'), findsOneWidget);
      // The answers are never behind the question.
      final panel = tester.getRect(key('quest-panel'));
      final field = tester.getRect(key('quest-field'));
      final tile = [size.width / 11.4, field.height * (size.width > size.height ? 0.8 : 0.77) / 8.6].reduce((a, b) => a < b ? a : b);
      final left = size.width / 2 - 5.2 * tile, top = field.top + field.height * (size.width > size.height ? 0.8 : 0.77) - 5.8 * tile;
      expect(panel.right <= left + 1 || panel.bottom <= top + 26, isTrue, reason: '$panel, answers from $left, $top');
    });
  }

  testWidgets('the map leads into the adventure, and remembers what was won', (tester) async {
    QuestBook.write('g3-add-subtract', 300, {0, 2});
    expect(QuestBook.write('g3-add-subtract', 200, {1}), isFalse);
    expect(QuestBook.write('g3-add-subtract', 400, {}), isTrue);
    expect(QuestBook.pages.value['g3-add-subtract']!.done, {0, 1, 2});
    await QuestBook.restore();
    expect(QuestBook.pages.value['g3-add-subtract']!.best, 400);
    const subject = CurriculumSubject(subject: 'mathematics', grades: [
      CurriculumGrade(grade: 3, name: 'כיתה ג', topics: [
        CurriculumTopic(title: 'נושא', domain: 'number', subtopics: [Subtopic(id: 'g3-add-subtract', title: 'חיבור', hasQuestions: true)]),
      ]),
    ]);
    await open(tester, MissionsScreen(api: client(), child: _child, world: null, subjects: const [subject], grade: 3, quest: true));
    expect(find.text(Strings.questTitle), findsOneWidget);
    expect(key('sky-garage'), findsNothing);
    final mission = tester.widget<MissionIsland>(key('mission-g3-add-subtract')).mission;
    expect((mission.been, mission.stars), (true, 3));
    await tester.tap(key('mission-g3-add-subtract'));
    await tester.pumpAndSettle();
    expect(key('quest-intro'), findsOneWidget);
    expect(asked, ['math:g3-add-subtract']);
  });

  for (final size in const [Size(1280, 720), Size(412, 860), Size(320, 568), Size(740, 360)]) {
    testWidgets('a drawing is filled in once it is solved, on ${size.width.round()}x${size.height.round()}', (tester) async {
      Scene.animate = true;
      figure = true;
      await open(tester, quest(client()), size: size);
      await tester.tap(key('quest-go'));
      await run(tester, 0.2);
      await atFirst(tester);
      await run(tester, 1);
      Iterable<QuestionPicture> pictures() => tester.widgetList<QuestionPicture>(find.byType(QuestionPicture));
      // While it is asked there is only the question, and no answer on it.
      expect(pictures().map((p) => (p.picture.kind, p.answer)), [('figure', null)]);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await run(tester, 1.5);
      expect(QuestBook.lights.value, 1);
      expect(pictures().first.picture.kind, 'figure');
      expect(pictures().first.answer, 'x = 12');
      // And then the solution plays, to its end.
      await run(tester, 5);
      expect((pictures().last.picture.kind, pictures().last.at), ('groups', 3.0));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the kingdom grows, keeps what it has, and says so in words', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final n in [0, 1, 45, 400]) {
      QuestBook.lights.value = n;
      await open(tester, KingdomScreen(key: ValueKey(n)), size: const Size(320, 568), text: 1.5);
      expect(find.byType(CrisisButton), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(n == 0 ? Strings.kingdomDark : Strings.kingdomLights(n))), findsWidgets);
      expect(find.byType(Chip), findsNWidgets(kingdomBuilt(n)));
      expect(tester.takeException(), isNull);
    }
    expect(Strings.kingdomThings, hasLength(kingdomAt.length));
    semantics.dispose();
    // It is there the next day too, beside what was won. What was kept before there were lights is still read.
    QuestBook.write('g3-add-subtract', 300, {0});
    QuestBook.shine();
    QuestBook.lights.value = 0;
    QuestBook.pages.value = const {};
    await QuestBook.restore();
    expect((QuestBook.lights.value, QuestBook.pages.value.keys.single), (401, 'g3-add-subtract'));
    await QuestBook.store.write('{"g3-add-subtract":[250,0,2]}');
    QuestBook.lights.value = 0;
    await QuestBook.restore();
    expect((QuestBook.lights.value, QuestBook.pages.value['g3-add-subtract']!.best), (0, 250));
  });

  testWidgets('the door shows a real level that plays by itself', (tester) async {
    Scene.animate = true;
    var opened = 0, map = 0;
    await open(tester, Scaffold(body: SingleChildScrollView(child: QuestDoorCard(onOpen: () => opened++, onMap: () => map++))), size: const Size(360, 740), text: 1.5);
    await run(tester, 3);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(key('quest-topics'));
    await tester.tap(key('quest-open'));
    await tester.tap(key('quest-topics'));
    expect((opened, map), (1, 1));
  });

  test('no word of the adventure hurries or measures the one who thinks', () {
    for (final text in [Strings.questCardBody, ...Strings.lightBack, Strings.lightWon(3), Strings.lightBy('חיבור'), Strings.kingdomKept, Strings.kingdomDark, Strings.questFreeze, Strings.questHow, ...Strings.questAsk, ...Strings.questOpened, Strings.questBubble, Strings.questFirst, Strings.questShield, Strings.errandScroll, Strings.errandSentence, Strings.errandThievesHow, Strings.errandChestsHow, Strings.errandScrollHow, Strings.errandSentenceHow, Strings.errandTry('3'), for (var i = 0; i < 3; i++) ...[Strings.errandThieves(i), Strings.errandChests(i), Strings.errandGot(i)]]) {
      expect(text, isNot(matches(RegExp('טעות|לא נכון|הפסד|מהר|זמן|נכשל'))), reason: text);
    }
  });
}
