// The mission of the bridge that collapsed: every exact repair carries Pip over, and nothing else does.
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/mission/bridge.dart';
import 'package:child_treatment/mission/bridge_painter.dart';
import 'package:child_treatment/mission/bridge_screen.dart';
import 'package:child_treatment/quest/quest_book.dart';
import 'package:child_treatment/screens/crisis_screen.dart';
import 'package:child_treatment/strings.dart';
import 'package:child_treatment/widgets/crisis_button.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Finder key(String k) => find.byKey(ValueKey(k));

BridgeMission _laid() {
  final m = BridgeMission();
  for (final plank in const [2, 8, 4]) {
    m
      ..hold(plank)
      ..place(plank);
  }
  return m;
}

const _clue = ['plank-2', 'spot-2', 'plank-8', 'spot-8', 'plank-4', 'spot-4'], _sentence = ['tile-put', 'tile-new', 'tile-next', 'tile-blue', 'bridge-tell'];

BridgeMission _atRepair() => _laid()
  ..cross()
  ..think(4)
  ..touch(4)
  ..touch(2)
  ..touch(4)
  ..touch(2)
  ..touch(4)
  ..next()
  ..lift(2);

void main() {
  setUp(() {
    Sfx.muted = true;
    Scene.animate = false;
    QuestBook.store = MemoryLookStore();
    QuestBook.bridge.value = null;
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(1280, 800), double text = 1, Widget? home}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(Look.of(LookKind.meadow)),
      home: home ?? const BridgeScreen(),
    ));
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String k) async {
    await tester.tap(key(k));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> toRepair(WidgetTester tester) async {
    for (final k in [..._clue, 'bridge-cross', 'guess-2', 'cut-4', 'cut-2', 'part-4-1', 'part-2-3', 'side-4', 'bridge-next', 'laid-2']) {
      await tap(tester, k);
    }
  }

  String task(WidgetTester tester) => tester.widget<Text>(key('bridge-task')).data!;

  group('the rules', () {
    test('the bridge is an eighth short, and a quarter short without the plank that was wrong', () {
      expect(BridgeMission().gap, 2);
      expect((_atRepair().gap, _atRepair().step), (BridgeMission.missing, BridgeStep.repair));
    });

    test('every way to fill a quarter carries over, and the others are shown', () {
      final ways = BridgeMission.ways(BridgeMission.missing);
      expect(ways, [[4], [2, 2], [2, 1, 1], [1, 1, 1, 1]]);
      for (final way in ways) {
        // From the short ones on, too: the order makes no difference.
        for (final order in [way, way.reversed.toList()]) {
          final m = _atRepair();
          for (final n in order) {
            expect(m.cross(), BridgeMove.tooShort);
            m.sawInto(BridgeMission.whole ~/ n);
            expect(m.lay(), BridgeMove.done);
          }
          expect((m.gap, m.cross(), m.step), (0, BridgeMove.done, BridgeStep.tell));
          ['put', 'new', 'next', 'blue'].forEach(m.say);
          expect((m.tell(), m.step), ('done', BridgeStep.cross));
          for (var i = 0; i < m.laid.length; i++) {
            expect(m.step, BridgeStep.cross);
            m.run();
          }
          expect((m.step, m.behind, m.run()), (BridgeStep.crossed, 16, false));
          expect(m.otherWays, hasLength(ways.length - 1));
          expect(m.otherWays, isNot(contains(way)));
          for (final other in m.otherWays) {
            m.show(other);
            expect(m.gap, 0);
            expect(m.added, other);
          }
          // Another way begins at the gap, and Pip needs no second instruction.
          m
            ..again()
            ..sawInto(4)
            ..lay()
            ..cross();
          expect((m.step, m.added.length, m.reached), (BridgeStep.cross, 1, 0));
        }
      }
    });

    test('a plank that is too long does not go in, and nothing is lost', () {
      final m = _atRepair()..sawInto(2);
      expect((m.lay(), m.over, m.gap), (BridgeMove.tooLong, 8, 4));
      m.sawInto(8);
      expect(m.over, isNull);
      m.lay();
      m.sawInto(4);
      expect((m.lay(), m.gap), (BridgeMove.tooLong, 2));
      expect((m.lift(2), m.gap, m.lift(0), m.lift(1), m.gap), (BridgeMove.done, 4, BridgeMove.stays, BridgeMove.stays, 4));
    });

    test('no step can be passed over', () {
      final note = BridgeMission();
      expect((note.place(8), note.cross(), note.next()), (BridgeMove.none, BridgeMove.none, false));
      note.hold(8);
      expect((note.place(4), note.place(8), note.step), (BridgeMove.tooLong, BridgeMove.done, BridgeStep.clue));
      note.hold(2);
      expect((note.place(4), note.held, note.place(8)), (BridgeMove.tooShort, 2, BridgeMove.none));
      final m = _laid();
      expect((m.next(), m.lift(2), m.lay(), m.touch(4)), (false, BridgeMove.none, BridgeMove.none, BridgeMove.none));
      m.cross();
      // What is thought comes before what is seen.
      expect((m.next(), m.think(2), m.next()), (false, true, false));
      m
        ..touch(4)
        ..touch(4);
      expect(m.beside, isEmpty);
      m
        ..touch(2)
        ..touch(2)
        ..touch(4);
      expect((m.touch(2), m.learned, m.next()), (BridgeMove.tooShort, false, false));
      expect((m.touch(4), m.next()), (BridgeMove.done, true));
      expect((m.lift(0), m.lift(1), m.laid.length, m.lift(2)), (BridgeMove.stays, BridgeMove.stays, 3, BridgeMove.done));
    });
  });

  test('Pip does what he is told, and says what he cannot do', () {
    for (final (words, said, did) in const [
      (['put', 'new', 'next', 'red'], 'next', ('next', 8)),
      (['put', 'new', 'on', 'red'], 'on', ('on', 8)),
      (['put', 'new', 'on', 'blue'], 'on', ('on', 4)),
      (['put', 'new', 'under', 'blue'], 'under', ('under', 4)),
      (['put', 'blue', 'next', 'new'], 'fixed', null),
      (['put', 'red', 'on', 'blue'], 'fixed', null),
      (['new', 'next', 'blue'], 'unclear', null),
      (['put', 'next', 'blue', 'new'], 'unclear', null),
      (['put', 'new'], 'unclear', null),
      (['put', 'new', 'next', 'blue', 'red'], 'unclear', null),
      (<String>[], 'unclear', null),
    ]) {
      final m = _atRepair()
        ..sawInto(4)
        ..lay()
        ..cross();
      words.forEach(m.say);
      expect((m.tell(), m.did, m.step), (said, did, BridgeStep.tell), reason: '$words');
      expect(Strings.bridgeSays, contains('tell-$said'));
      // The words stay, to change one of them, and a second touch takes a word back.
      expect(m.words, words);
      [...words].forEach(m.say);
      expect(m.words, isEmpty);
    }
    expect(Strings.bridgeTiles.keys, BridgeMission.vocabulary);
  });

  group('the words', () {
    test('every word that can be touched has its Hebrew and its picture', () {
      final used = <String>{};
      for (final (english, hebrew) in Strings.bridgeSays.values) {
        expect(hebrew, matches(RegExp('[א-ת]')));
        used.addAll(RegExp(r'\[([^\]]+)\]').allMatches(english).map((m) => m[1]!.toLowerCase()));
      }
      expect(Strings.bridgeWords.keys.toSet(), used);
    });

    test('a question is asked only where it can be answered', () {
      for (final text in [
        Strings.bridgeClue, Strings.bridgeClueLong, Strings.bridgeClueShort, Strings.bridgeFell, Strings.bridgeNoReach, Strings.bridgeCut, Strings.bridgeBeside, Strings.bridgeWhich, Strings.bridgeShorter, //
        Strings.bridgeLearned, Strings.bridgeTake, Strings.bridgeStays, Strings.bridgeRepair, Strings.bridgeMore, Strings.bridgeStill, Strings.bridgeTooLong, Strings.bridgeFull, Strings.bridgeTell, Strings.bridgeTellOn,
        Strings.bridgeTellUnder, Strings.bridgeTellNext, Strings.bridgeTellFixed, Strings.bridgeTellUnclear, Strings.bridgeRun, Strings.bridgeCrossed,
        for (final hints in Strings.bridgeHints.values) ...hints,
        for (var left = 1; left < 4; left++) ...Strings.bridgeRest(left),
      ]) {
        expect(text, isNot(contains('?')));
      }
    });

    test('nothing is called a mistake, and nothing hurries', () {
      for (final text in [
        Strings.bridgeCardBody.replaceAll('בלי שעון', ''), Strings.bridgeFell, Strings.bridgeNoReach, Strings.bridgeCut, Strings.bridgeBeside, Strings.bridgeWhich, Strings.bridgeShorter, Strings.bridgeLearned, //
        Strings.bridgeClue, Strings.bridgeClueLong, Strings.bridgeClueShort, Strings.bridgeTell, Strings.bridgeTellOn, Strings.bridgeTellUnder, Strings.bridgeTellNext, Strings.bridgeTellFixed, Strings.bridgeTellUnclear, Strings.bridgeGuessed(2),
        ...Strings.bridgeDo.values, Strings.bridgeTake, Strings.bridgeStays, Strings.bridgeRepair, Strings.bridgeMore, Strings.bridgeStill, Strings.bridgeTooLong, Strings.bridgeFull, Strings.bridgeCrossed,
        for (final hints in Strings.bridgeHints.values) ...hints,
        for (var left = 1; left < 4; left++) ...Strings.bridgeRest(left),
        for (final (_, hebrew) in Strings.bridgeSays.values) hebrew,
      ]) {
        expect(text, isNot(matches(RegExp(r'טעות|טעית|לא נכון|הפסד|(^|\s)מהר($|\s)|שעון|נכשל'))), reason: text);
      }
    });
  });

  testWidgets('the whole way by touch, with two eighths', (tester) async {
    await open(tester);
    expect(key('bridge-next'), findsNothing);
    await toRepair(tester);
    expect(task(tester), Strings.bridgeRepair);
    await tap(tester, 'saw-8');
    await tap(tester, 'bench-5');
    expect(task(tester), Strings.bridgeMore);
    await tap(tester, 'bridge-cross');
    expect(task(tester), Strings.bridgeStill);
    await tap(tester, 'bench-0');
    expect(task(tester), Strings.bridgeFull);
    await tap(tester, 'bridge-give');
    for (final k in ['tile-put', 'tile-new', 'tile-next', 'tile-red', 'bridge-tell']) {
      await tap(tester, k);
    }
    expect(task(tester), Strings.bridgeTellNext);
    for (final k in ['tile-red', 'tile-blue', 'bridge-tell', 'run', 'run', 'run']) {
      await tap(tester, k);
    }
    expect((task(tester), QuestBook.bridge.value), (Strings.bridgeRun, null));
    await tap(tester, 'run');
    expect(task(tester), Strings.bridgeCrossed);
    expect(QuestBook.bridge.value, [8, 4, 2, 2]);
    expect(key('bridge-kingdom'), findsOneWidget);
    await tester.ensureVisible(key('way-2'));
    expect(key('way-2'), findsOneWidget);
    expect(key('way-3'), findsNothing);
    await tester.ensureVisible(key('way-0'));
    await tap(tester, 'way-0');
    expect(task(tester), Strings.bridgeCrossed);
    // To look at another way does not rebuild the kingdom.
    expect(QuestBook.bridge.value, [8, 4, 2, 2]);
    await tap(tester, 'bridge-again');
    expect(task(tester), Strings.bridgeRepair);
  });

  testWidgets('what to do now is said over the picture, and Pip himself can be touched', (tester) async {
    await open(tester);
    String now() => tester.widget<Text>(key('bridge-do')).data!;
    expect((now(), key('bridge-hand').evaluate().length), (Strings.bridgeDo['clue'], 1));
    await tap(tester, 'plank-8');
    expect((now(), key('bridge-hand').evaluate().length), (Strings.bridgeDo['clue-held'], 0));
    await tap(tester, 'spot-2');
    expect(now(), Strings.bridgeDo['clue-long']);
    for (final k in ['spot-8', ..._clue.take(2), ..._clue.skip(4)]) {
      await tap(tester, k);
    }
    expect((now(), key('bridge-hand').evaluate().length), (Strings.bridgeDo['fell'], 1));
    // The question mark is part of it, since it asks to be touched.
    await tester.tapAt(tester.getRect(key('pip')).bottomRight - const Offset(20, 10));
    await tester.pump(const Duration(milliseconds: 400));
    expect(now(), Strings.bridgeDo['short']);
    await tap(tester, 'guess-2');
    expect(task(tester), startsWith(Strings.bridgeGuessed(2)));
    await tap(tester, 'cut-2');
    expect(now(), Strings.bridgeDo['cut-4']);
    await tap(tester, 'cut-4');
    await tap(tester, 'part-4-1');
    expect(now(), Strings.bridgeDo['beside-2']);
    await tap(tester, 'part-2-0');
    // The hand never points at what is asked.
    expect((now(), key('bridge-hand').evaluate().length), (Strings.bridgeDo['which'], 0));
    await tap(tester, 'side-4');
    await tap(tester, 'bridge-next');
    expect((now(), key('bridge-hand').evaluate().length), (Strings.bridgeDo['take'], 0));
    await tap(tester, 'laid-2');
    expect(now(), Strings.bridgeDo['saw']);
    await tap(tester, 'saw-4');
    expect(now(), Strings.bridgeDo['repair']);
    await tap(tester, 'pip');
    expect(task(tester), Strings.bridgeStill);
    await tap(tester, 'bench-2');
    expect(now(), Strings.bridgeDo['full']);
    await tap(tester, 'pip');
    expect(now(), Strings.bridgeDo['tell']);
  });

  testWidgets('a plank can be carried, and one that is only nudged stays', (tester) async {
    await open(tester);
    await tester.dragFrom(tester.getCenter(key('plank-8')), const Offset(5, 90));
    await tester.pump();
    expect(key('plank-8'), findsOneWidget);
    final plan = BridgePlan(tester.getSize(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BridgePainter)), BridgeStep.clue);
    await tester.dragFrom(tester.getCenter(key('plank-8')), plan.spot(8).center - plan.bundle(8).center);
    await tester.pump();
    expect(key('plank-8'), findsNothing);
    await open(tester);
    await toRepair(tester);
    await tap(tester, 'saw-4');
    final at = tester.getCenter(key('bench-1'));
    await tester.dragFrom(at, const Offset(25, 0));
    await tester.pump();
    expect(task(tester), Strings.bridgeRepair);
    await tester.dragFrom(at, const Offset(200, -250));
    await tester.pump();
    expect(task(tester), Strings.bridgeFull);
  });

  testWidgets('the keyboard alone is enough', (tester) async {
    await open(tester);
    Future<void> press(String k) async {
      for (var i = 0; i < 60; i++) {
        final on = FocusManager.instance.primaryFocus?.context;
        var found = false;
        on?.visitAncestorElements((e) {
          found = found || e.widget.key == ValueKey(k);
          return !found && e.widget is! BridgeScreen;
        });
        if (found) {
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pump(const Duration(milliseconds: 400));
          return;
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      fail('$k cannot be reached');
    }

    for (final k in [..._clue, 'bridge-cross', 'guess-4', 'cut-4', 'cut-2', 'part-4-0', 'part-2-0', 'side-4', 'bridge-next', 'laid-2', 'saw-4', 'bench-0', 'bridge-give', ..._sentence, 'run', 'run', 'run']) {
      await press(k);
    }
    expect(task(tester), Strings.bridgeCrossed);
  });

  testWidgets('hints come one at a time, and by themselves after two tries', (tester) async {
    await open(tester);
    await toRepair(tester);
    final hints = Strings.bridgeHints['repair']!;
    await tap(tester, 'saw-2');
    await tap(tester, 'bench-0');
    expect((task(tester), key('bridge-hint').evaluate().length), (Strings.bridgeTooLong, 0));
    await tap(tester, 'bench-1');
    expect(find.text(hints[0]), findsOneWidget);
    await tap(tester, 'bridge-help');
    expect(find.text(hints[0]), findsNothing);
    await tap(tester, 'bridge-help');
    expect(find.text(hints[2]), findsOneWidget);
    await tap(tester, 'bridge-help');
    expect(find.text(hints[0]), findsOneWidget);
    // With a part of the gap filled, the hints speak of what is left.
    await tap(tester, 'saw-16');
    await tap(tester, 'bench-0');
    expect(key('bridge-hint'), findsNothing);
    await tap(tester, 'bridge-help');
    await tap(tester, 'bridge-help');
    expect(find.text(Strings.bridgeRest(3)[1]), findsOneWidget);
  });

  testWidgets('a word opens its Hebrew, and the sentence has one too', (tester) async {
    await open(tester);
    await tester.tap(find.text('one eighth'));
    await tester.pump();
    expect(find.descendant(of: key('word-card'), matching: find.textContaining('שמינית')), findsOneWidget);
    await tap(tester, 'bridge-in-hebrew');
    expect(key('bridge-hebrew'), findsOneWidget);
    await tap(tester, 'plank-2');
    expect(key('word-card'), findsNothing);
  });

  for (final (size, text) in const [(Size(1920, 1000), 1.0), (Size(930, 927), 1.0), (Size(932, 733), 1.0), (Size(1024, 768), 1.3), (Size(412, 860), 1.0), (Size(360, 640), 1.3), (Size(860, 412), 1.0)]) {
    testWidgets('it all fits ${size.width.toInt()} by ${size.height.toInt()} at $text', (tester) async {
      await open(tester, size: size, text: text);
      Future<void> see() async {
        expect(tester.takeException(), isNull);
        expect(find.byType(CrisisButton).hitTestable(), findsOneWidget);
        expect(key('bridge-help').hitTestable(), findsOneWidget);
        await tap(tester, 'bridge-help');
        expect(tester.takeException(), isNull);
        // The end of the hint is in view, without looking for it.
        expect(tester.getRect(key('bridge-hint')).bottom, lessThanOrEqualTo(tester.getRect(key('bridge-help')).top + 1));
      }

      await see();
      for (final k in [..._clue, 'bridge-cross', 'guess-2', 'cut-4', 'cut-2', 'part-4-3', 'part-2-7', 'side-2', 'side-4', 'bridge-next', 'laid-0', 'laid-2', 'saw-8', 'bench-7', 'saw-16', 'bench-0', 'bench-15', 'bridge-give', ..._sentence, 'run', 'run', 'run', 'run', 'run']) {
        await tester.ensureVisible(key(k));
        await tap(tester, k);
        await see();
      }
      expect(task(tester), Strings.bridgeCrossed);
    });
  }

  test('the pieces on the table are of the same scale as the bridge', () {
    for (final step in BridgeStep.values) {
      final p = BridgePlan(const Size(400, 300), step);
      expect(p.onBench(4, 0).width, moreOrLessEquals(p.from(12, 4).width));
      expect(p.side(4).width, moreOrLessEquals(p.side(2).width * 2));
      expect((p.onBench(1, 0).left, p.onBench(1, 0).right), (p.from(0, 16).left, p.from(0, 16).right));
    }
  });

  test('the repaired bridge is kept in the book of this device', () async {
    QuestBook.store = MemoryLookStore();
    QuestBook.build([8, 4, 2, 1, 1]);
    await Future<void>.delayed(Duration.zero);
    QuestBook.bridge.value = null;
    await QuestBook.restore();
    expect(QuestBook.bridge.value, [8, 4, 2, 1, 1]);
  });

  testWidgets('it moves, and the door opens it with help at hand', (tester) async {
    Scene.animate = true;
    await open(tester, size: const Size(360, 740), text: 1.5, home: const Scaffold(body: SingleChildScrollView(child: BridgeDoorCard())));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(key('bridge-open'));
    await tester.tap(key('bridge-open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    for (final k in [..._clue, 'bridge-cross']) {
      await tap(tester, k);
    }
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(CrisisButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CrisisScreen), findsOneWidget);
  });
}
