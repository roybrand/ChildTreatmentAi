// Pictures of the adventure, to look at, not to compare. See shop_look_test.dart for how to make them. The sets are
// real ones, written by the server's code: <sub-topic>.json in the folder QUEST_SETS.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/quest/bot.dart';
import 'package:child_treatment/quest/kingdom.dart';
import 'package:child_treatment/quest/level.dart';
import 'package:child_treatment/quest/quest_book.dart';
import 'package:child_treatment/quest/quest_door.dart';
import 'package:child_treatment/quest/quest_screen.dart';
import 'package:child_treatment/quest/world.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _sets = Platform.environment['QUEST_SETS'];

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

void main() {
  final skip = Platform.environment['LOOK'] == null || _sets == null;

  setUpAll(() async {
    if (skip) {
      return;
    }
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
    await _font('Fredoka', ['assets/fonts/play/Fredoka.ttf']);
    await _font('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  const child = Child(id: 'c1', nickname: 'נועה', age: 13, isTeen: true, grade: 7);

  Future<void> pump(WidgetTester tester, Widget Function(ApiClient) page, Size size, {LookKind look = LookKind.meadow}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    Look.chosen.value = look;
    final theme = appTheme(Look.current);
    final api = ApiClient(
      baseUrl: 'http://test',
      tokens: MemoryTokenStore(),
      httpClient: MockClient((request) async => request.url.path.endsWith('/play/sky')
          ? http.Response.bytes(File('$_sets/${request.url.queryParameters['topic']!}.json').readAsBytesSync(), 200, headers: {'content-type': 'application/json; charset=utf-8'})
          : http.Response.bytes(utf8.encode('[]'), 404)),
    );
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Look', fontFamilyFallback: ['LookEmoji'])),
      builder: (context, child) => DefaultTextStyle.merge(style: const TextStyle(fontFamilyFallback: ['LookEmoji']), child: child!),
      home: page(api),
    ));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> shot(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/quest_$name.png'));

  /// Plays by itself until [when], and then as many frames more.
  Future<void> until(WidgetTester tester, bool Function(World) when, {int more = 0, bool help = false}) async {
    final screen = tester.state(find.byType(QuestScreen)) as dynamic;
    final game = screen.game as World;
    final pad = screen.pad as Pad;
    final round = screen.round as int? Function();
    final bot = Bot(game, round, help ? screen.find as int? Function() : null);
    for (var i = 0; i < 9000 && (more > 0); i++) {
      if (screen.revive != null) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        final right = (screen.revive?.round.answers as List?)?.indexWhere((a) => a.right) ?? -1;
        if (right >= 0) {
          await tester.sendKeyEvent([LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3, LogicalKeyboardKey.digit4][right]);
        }
      }
      bot.think(1 / 60);
      pad
        ..left = bot.pad.left
        ..right = bot.pad.right
        ..jump = bot.pad.jump
        ..fire = bot.pad.fire;
      await tester.pump(const Duration(microseconds: 16667));
      if (when(game)) {
        more--;
      }
    }
    pad.clear();
  }

  for (final (name, topic, size) in const [
    ('wide', 'g8-systems-word', Size(1280, 720)),
    ('phone', 'g7-angles-parallel', Size(412, 860)),
    ('low', 'en7-reported', Size(860, 412)),
  ]) {
    testWidgets('the adventure, $name', skip: skip, timeout: const Timeout(Duration(minutes: 3)), (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, subject: topic.startsWith('en') ? 'english' : 'math', topic: topic, seed: 21), size, look: LookKind.values[name.length]);
      await shot('${name}_0');
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      await until(tester, (w) => w.hero.x > 3, more: 10);
      await shot('${name}_1');
      await until(tester, (w) => w.hero.x > 32, more: 2);
      await shot('${name}_2');
      await until(tester, (w) => w.asking != null && w.crystals.isNotEmpty, more: 28);
      await shot('${name}_3');
      await until(tester, (w) => w.level.stops[0].open, more: 40);
      await shot('${name}_4');
      await until(tester, (w) => w.asking?.kind == StopKind.cage, more: 24);
      await shot('${name}_5');
      await until(tester, (w) => w.chaser != null, more: 130);
      await shot('${name}_6');
      await until(tester, (w) => w.boss.state == BossState.shielded, more: 60);
      await shot('${name}_7');
      await until(tester, (w) => w.boss.state == BossState.dizzy, more: 50);
      await shot('${name}_8');
      await until(tester, (w) => w.done, more: 30);
      await shot('${name}_9');
    });
  }

  for (final (name, topic, size) in const [
    ('wide', 'g7-equations-solve', Size(1280, 720)),
    ('phone', 'en7-comparative', Size(412, 860)),
    ('low', 'g7-signed-axes', Size(860, 412)),
    ('shape', 'g7-areas-quadrilaterals', Size(1280, 720)),
    ('kite', 'g9-kite-isosceles-proofs', Size(412, 860)),
  ]) {
    testWidgets('the missions, $name', skip: skip, timeout: const Timeout(Duration(minutes: 3)), (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, subject: topic.startsWith('en') ? 'english' : 'math', topic: topic, seed: 21), size, look: LookKind.values[name.length]);
      await shot('${name}_e0');
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      for (var i = 0; i < 3; i++) {
        await until(tester, (w) => w.errand?.index == i && w.tokens.isNotEmpty, more: 45, help: true);
        await shot('${name}_e${i * 2 + 1}');
        await until(tester, (w) => w.level.errands[i].done, more: 25, help: true);
        await shot('${name}_e${i * 2 + 2}');
      }
      await until(tester, (w) => w.boss.state == BossState.shielded, more: 60, help: true);
      await shot('${name}_e7');
      await until(tester, (w) => w.done, more: 40, help: true);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await shot('${name}_e8');
    });
  }

  for (final (name, topic, size) in const [
    ('wide', 'g7-areas-quadrilaterals', Size(1280, 720)),
    ('phone', 'g9-kite-isosceles-proofs', Size(412, 860)),
    ('low', 'en7-comparative', Size(860, 412)),
  ]) {
    testWidgets('the hearts, $name', skip: skip, (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, subject: topic.startsWith('en') ? 'english' : 'math', topic: topic, seed: 21), size);
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      await until(tester, (w) => w.hero.x > 8, more: 1);
      final screen = tester.state(find.byType(QuestScreen)) as dynamic;
      (screen.game as World).hero
        ..hearts = 1
        ..y = -20;
      Future<void> wait() async {
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 30));
        }
      }

      await wait();
      await shot('${name}_h1');
      final answers = screen.revive.round.answers as List;
      await tester.tap(find.byKey(ValueKey('revive-answer-${answers.indexWhere((a) => !a.right)}')));
      await wait();
      await shot('${name}_h2');
      await tester.tap(find.byKey(ValueKey('revive-answer-${answers.indexWhere((a) => a.right)}')));
      await wait();
      await shot('${name}_h3');
      await tester.tap(find.byKey(const ValueKey('revive-go')));
      await wait();
      await shot('${name}_h4');
    });
  }

  for (final (name, topic, size) in const [
    ('wide', 'g8-probability', Size(1280, 720)),
    ('phone', 'g8-probability', Size(412, 860)),
    ('small', 'g4-fraction-compare', Size(320, 568)),
    ('low', 'g8-probability', Size(860, 412)),
    ('long', 'g7-areas-quadrilaterals', Size(1280, 720)),
    ('angle', 'g7-angles-parallel', Size(412, 860)),
    ('point', 'g5-decimals', Size(860, 412)),
    ('percent', 'g6-percent-of', Size(412, 860)),
    ('little', 'g7-equations-word', Size(320, 568)),
  ]) {
    testWidgets('writing a fraction, $name', skip: skip, (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, topic: topic, seed: 21), size);
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      await tester.pump();
      final w = (tester.state(find.byType(QuestScreen)) as dynamic).game as World;
      w.hero
        ..x = w.level.stops.first.start + 5
        ..y = w.level.stops.first.y;
      Future<void> wait(double seconds) async {
        for (var i = 0; i < seconds * 60; i++) {
          await tester.pump(const Duration(microseconds: 16667));
        }
      }

      await wait(2);
      await shot('${name}_w1');
      await tester.tap(find.byKey(const ValueKey('quest-write-button')));
      await wait(1);
      await shot('${name}_w2');
      for (final name in w.work is Parts ? const ['7', 'bottom', '1', '6'] : w.work!.places > 0 ? const ['dot', '4'] : const ['1', '6']) {
        await tester.tap(find.byKey(ValueKey('write-$name')));
        await wait(0.3);
      }
      await shot('${name}_w3');
      await tester.tap(find.byKey(const ValueKey('write-send')));
      await wait(1.9);
      await shot('${name}_w4');
    });
  }

  for (final (name, topic, size) in const [
    ('wide', 'g7-areas-quadrilaterals', Size(1280, 720)),
    ('phone', 'g7-equations-word', Size(412, 860)),
    ('low', 'g3-add-subtract', Size(860, 412)),
    ('turned', 'g7-angles-parallel', Size(1280, 720)),
    ('held', 'g7-angles-adjacent', Size(412, 860)),
    ('flat', 'g8-isosceles', Size(860, 412)),
    ('parts', 'g4-fraction-compare', Size(412, 860)),
    ('sum', 'g6-fractions-operations', Size(1280, 720)),
    ('point', 'g5-decimals', Size(860, 412)),
    ('percent', 'g6-percent-of', Size(412, 860)),
    ('chance', 'g8-probability', Size(1280, 720)),
    ('square', 'square', Size(930, 927)),
  ]) {
    testWidgets('the bridge, $name', skip: skip, (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, topic: topic, seed: 21), size);
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      await tester.pump();
      final w = (tester.state(find.byType(QuestScreen)) as dynamic).game as World;
      w.hero
        ..x = w.level.stops.first.start + 5
        ..y = w.level.stops.first.y;
      Future<void> wait(double seconds) async {
        for (var i = 0; i < seconds * 60; i++) {
          await tester.pump(const Duration(microseconds: 16667));
        }
      }

      Future<void> hit(int block) async {
        w.fire(to: w.crystals[block]);
        await wait(0.7);
      }

      await wait(2);
      await shot('${name}_b1');
      for (var k = w.work!.next; k < w.work!.blocks - 1; k = w.work!.next) {
        await hit(k);
      }
      // One piece too few, and then one too many.
      final last = w.work!.laid.last;
      await hit(0);
      await shot('${name}_b2');
      w.send();
      await wait(2);
      await shot('${name}_b3');
      await wait(0.9);
      await shot('${name}_b4');
      await wait(1.5);
      await shot('${name}_b5');
      final one = w.work is Parts ? last : 1 + w.work!.steps.indexOf(last);
      await hit(one);
      await hit(one);
      w.send();
      await wait(2);
      await shot('${name}_b6');
      await wait(2);
      await hit(0);
      w.send();
      await wait(2);
      await shot('${name}_b7');
      await wait(0.8);
      w.hero.x = w.level.stops.first.wall + 4;
      await wait(1);
      await shot('${name}_b8');
    });
  }

  for (final (name, topic, size) in const [
    ('wide', 'g7-areas-quadrilaterals', Size(1280, 720)),
    ('phone', 'g7-equations-word', Size(412, 860)),
    ('low', 'g3-add-subtract', Size(860, 412)),
    ('turned', 'g7-angles-parallel', Size(1280, 720)),
    ('held', 'g7-angles-adjacent', Size(412, 860)),
    ('sum', 'g6-fractions-operations', Size(1280, 720)),
    ('percent', 'g6-percent-of', Size(412, 860)),
    ('square', 'square', Size(930, 927)),
  ]) {
    testWidgets('the giant, $name', skip: skip, (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, topic: topic, seed: 21), size, look: LookKind.values[name.length % 6]);
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      await tester.pump();
      final w = (tester.state(find.byType(QuestScreen)) as dynamic).game as World;
      for (final s in w.level.stops.take(3)) {
        s.open = true;
      }
      w.hero
        ..x = w.level.stops.last.start + 2
        ..y = w.level.stops.last.y;
      Future<void> wait(double seconds) async {
        for (var i = 0; i < seconds * 60; i++) {
          await tester.pump(const Duration(microseconds: 16667));
        }
      }

      Future<void> hit(int block) async {
        w.fire(to: w.crystals[block]);
        await wait(0.7);
      }

      await wait(0.3);
      // The big one comes down while the hero moves.
      for (var i = 0; i < 150; i++) {
        w.hero.vx = i.isEven ? 2 : -2;
        await wait(0.01);
      }
      await wait(1);
      for (var k = w.work!.next; k < w.work!.blocks - 1; k = w.work!.next) {
        await hit(k);
      }
      final last = w.work!.laid.last;
      await hit(0);
      await shot('${name}_g1');
      w.send();
      await wait(0.9);
      await shot('${name}_g2');
      await wait(1.2);
      await shot('${name}_g3');
      await wait(1.6);
      final one = w.work is Parts ? last : 1 + w.work!.steps.indexOf(last);
      await hit(one);
      await hit(one);
      w.send();
      await wait(2);
      await shot('${name}_g4');
      await wait(2);
      await hit(0);
      w.send();
      await wait(1.9);
      await shot('${name}_g5');
      await wait(0.5);
      await shot('${name}_g6');
      await wait(0.9);
      await shot('${name}_g7');
    });
  }

  for (final (name, topic, size) in const [
    ('area', 'g7-areas-triangle', Size(412, 860)),
    ('median', 'g9-rectangle-proofs', Size(412, 860)),
    ('similar', 'g8-similar-side', Size(930, 927)),
    ('middle', 'g9-midsegment', Size(1280, 720)),
    ('square2', 'g8-technique', Size(932, 733)),
  ]) {
    testWidgets('a triangle, $name', skip: skip, (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => QuestScreen(api: api, child: child, world: null, topic: topic, seed: 21), size);
      await tester.tap(find.byKey(const ValueKey('quest-go')));
      await tester.pump();
      final w = (tester.state(find.byType(QuestScreen)) as dynamic).game as World;
      w.hero
        ..x = w.level.stops.first.start + 5
        ..y = w.level.stops.first.y;
      Future<void> wait(double seconds) async {
        for (var i = 0; i < seconds * 60; i++) {
          await tester.pump(const Duration(microseconds: 16667));
        }
      }

      await wait(2);
      await shot('${name}_t1');
      w.fire(to: w.crystals[1]);
      await wait(0.7);
      w.send();
      await wait(4);
      await shot('${name}_t2');
      await tester.tap(find.byKey(const ValueKey('quest-zoom')));
      await wait(0.6);
      await shot('${name}_t3');
    });
  }

  testWidgets('the kingdom', skip: skip, (tester) async {
    for (final n in const [0, 1, 9, 30, 60, 110]) {
      QuestBook.lights.value = n;
      await pump(tester, (_) => const KingdomScreen(), n == 30 ? const Size(412, 860) : const Size(900, 700));
      await shot('kingdom_$n');
    }
    QuestBook.lights.value = 0;
  });

  testWidgets('the door', skip: skip, (tester) async {
    await pump(tester, (_) => Scaffold(body: Center(child: SizedBox(width: 860, child: QuestDoorCard(onOpen: () {}, onMap: () {})))), const Size(900, 460));
    await shot('door');
  });
}
