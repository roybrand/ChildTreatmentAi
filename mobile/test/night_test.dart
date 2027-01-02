import 'dart:math' as math;

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/night/hack.dart';
import 'package:child_treatment/night/night.dart';
import 'package:child_treatment/night/night_book.dart';
import 'package:child_treatment/night/night_screen.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Rides by what is seen: through the gaps, out of the lines that are about to fire, and away from the orbs.
double ride(Night n) {
  double danger(double y) {
    var bad = (y - 4).abs() * 0.02 + (y - n.y).abs() * 0.05;
    for (final f in n.fences) {
      if (!f.passed && f.x < 7) {
        bad += math.max(0, (y - f.gap).abs() - 0.5) * (8 - f.x) * 3;
      }
    }
    for (final r in n.rays) {
      if (!r.fires) {
        bad += math.max(0, 1.4 - (r.beam.b - y).abs()) * 20;
      }
    }
    for (final o in n.orbs) {
      if (o.x > 0 && o.x < 6) {
        final at = o.y + o.vy * (o.x / -o.vx);
        bad += math.max(0, 1.2 - (at - y).abs()) * (7 - o.x) * 2;
      }
    }
    for (final s in n.scouts) {
      if (s.x > -0.5 && s.x < 2.5) {
        bad += math.max(0, 1.2 - (s.y - y).abs()) * 8;
      }
    }
    return bad;
  }

  return [for (var y = 0.0; y <= 8; y += 0.25) y].reduce((a, b) => danger(a) <= danger(b) ? a : b);
}

void main() {
  test('every line that is asked for passes through its drones, and is the only one that can be set', () {
    for (var seed = 0; seed < 400; seed++) {
      final hacks = Hack.district(seed);
      expect(hacks, hasLength(7));
      for (final h in hacks) {
        expect(h.solves(h.beam), isTrue, reason: '$seed ${h.beam.text}');
        expect(Slope.all.contains(h.beam.m) && h.beam.b >= 0 && h.beam.b <= 8, isTrue);
        for (final (x, y) in [...h.targets, ...h.friends]) {
          expect(x >= 1 && x <= 10 && y >= 0 && y <= 8, isTrue, reason: '$seed $x $y');
        }
        // What is given is not changed, and a line that is parallel has its slope given in words.
        final fit = [
          for (final m in h.kind == HackKind.height || h.kind == HackKind.parallel ? [h.beam.m] : Slope.all)
            for (var b = 0; b <= 8; b++)
              if ((h.kind != HackKind.slope || b == h.beam.b) && h.solves(Beam(m, b))) Beam(m, b).text,
        ];
        expect(fit, [h.beam.text], reason: '$seed ${h.kind}');
        expect(h.steps.last.$2, h.beam.text);
        // Every other line is met with something true.
        for (final m in Slope.all) {
          for (var b = 0; b <= 8; b++) {
            if (!h.solves(Beam(m, b))) {
              expect(h.hint(Beam(m, b)), isNotEmpty);
            }
          }
        }
      }
    }
  });

  test('every sum in the steps is right', () {
    num value(String s) {
      if (s.contains('·')) {
        final p = s.split('·');
        return value(p[0]) * value(p[1]);
      }
      final plain = s.replaceAll('−', '').trim(), sign = s.contains('−') ? -1 : 1;
      return sign * (plain.endsWith('½') ? (num.tryParse(plain.replaceAll('½', '')) ?? 0) + 0.5 : num.parse(plain));
    }

    var sums = 0;
    for (var seed = 0; seed < 300; seed++) {
      for (final h in Hack.district(seed)) {
        for (final (_, line) in h.steps) {
          final m = RegExp(r'^(\S+) ([−+:]) (\S+) = (.+)$').firstMatch(line ?? '');
          if (m != null && m[1] != 'y') {
            sums++;
            final a = value(m[1]!), b = value(m[3]!);
            expect(switch (m[2]) { '+' => a + b, '−' => a - b, _ => a / b }, closeTo(value(m[4]!).toDouble(), 1e-9), reason: line);
          }
        }
      }
      expect(sums, greaterThan(seed * 10));
      final r = Reboot.make(math.Random(seed));
      expect(r.answers.toSet(), hasLength(3));
      expect(r.answers, contains(r.right));
    }
  });

  test('a line is written as in a book', () {
    expect([for (final (m, b) in const [(Slope(2), 1), (Slope(1), 0), (Slope(-1), 4), (Slope(0), 3), (Slope(-1, 2), 5), (Slope(3, 2), 0)]) Beam(m, b).text], ['y = 2x + 1', 'y = x', 'y = −x + 4', 'y = 3', 'y = −½x + 5', 'y = 1½x']);
  });

  test('a ride ends, whoever looks out is hardly hit, and hacking is always possible', () {
    var hits = 0;
    for (var seed = 0; seed < 40; seed++) {
      final n = Night(seed);
      var time = 0.0;
      while (n.phase != NightPhase.done && time < 400) {
        final before = n.shield;
        n.aim = ride(n);
        if (n.canHack) {
          n
            ..startHack()
            ..fire(n.hack.beam);
        }
        n.step(1 / 60);
        time += 1 / 60;
        hits += before - n.shield;
        if (n.crashed) {
          n.reboot();
        }
      }
      expect(n.phase, NightPhase.done, reason: 'seed $seed');
      expect(time, inInclusiveRange(60, 200));
    }
    // ignore: avoid_print
    print('hits in 40 rides: $hits');
    expect(hits / 40, lessThan(1));
  });

  test('nothing can touch whoever is in a hack, for as long as it takes, and a miss costs nothing', () {
    final n = Night(3);
    while (!n.canHack) {
      n
        ..safe = 1
        ..step(1 / 60);
    }
    n.startHack();
    for (var i = 0; i < 60 * 300; i++) {
      n
        ..safe = 0
        ..step(1 / 60);
    }
    expect((n.shield, n.hacking, n.canHack), (Night.fullShield, true, false));
    final wrong = Beam(n.hack.beam.m, (n.hack.beam.b + 1) % 9);
    n.fire(wrong);
    for (var i = 0; i < 120; i++) {
      n.step(1 / 60);
    }
    expect((n.turn, n.hacking, n.clean, n.shield), (0, true, false, Night.fullShield));
    n.fire(n.hack.beam);
    for (var i = 0; i < 120; i++) {
      n.step(1 / 60);
    }
    expect((n.turn, n.hacking, n.cells < 1), (1, false, true));
  });

  test('a group can be beaten without a line too, and the keeper cannot', () {
    final n = Night(5);
    for (var i = 0; i < 60 * 400 && !n.atBoss; i++) {
      final d = n.drones.where((d) => !d.gone && !d.friend && d.there).firstOrNull;
      n
        ..safe = 1
        ..aim = d?.y ?? 4
        ..step(1 / 60);
    }
    expect(n.atBoss, isTrue);
    for (var i = 0; i < 60 * 60; i++) {
      n
        ..safe = 1
        ..aim = 4
        ..step(1 / 60);
    }
    expect((n.phase, n.turn), (NightPhase.boss, 4));
  });

  group('the screen', () {
    final sent = <String>[];
    setUp(() {
      Sfx.muted = true;
      sent.clear();
      NightBook.store = MemoryLookStore();
      NightBook.parts.value = const {};
    });

    Future<NightScreenState> open(WidgetTester tester, Size size, {double text = 1, bool still = false, int seed = 4}) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final api = ApiClient(
        baseUrl: 'http://test',
        tokens: MemoryTokenStore(),
        httpClient: MockClient((r) async {
          sent.add('${r.url.path} ${r.body}');
          return http.Response('{}', 200);
        }),
      );
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text), disableAnimations: still), child: child!),
        home: Builder(builder: (context) => TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NightScreen(api: api, childId: 'c1', seed: seed))), child: const Text('in'))),
      ));
      await tester.tap(find.text('in'));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return tester.state<NightScreenState>(find.byType(NightScreen));
    }

    Future<void> tap(WidgetTester tester, String key) async {
      final it = find.byKey(ValueKey(key));
      await tester.ensureVisible(it);
      await tester.pump();
      await tester.tap(it);
      await tester.pump(const Duration(milliseconds: 20));
    }

    Future<void> until(WidgetTester tester, bool Function() there, {void Function()? each}) async {
      for (var i = 0; i < 2500 && !there(); i++) {
        each?.call();
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(there(), isTrue);
    }

    /// Sets the line by its buttons alone.
    Future<void> set(WidgetTester tester, Night n) async {
      for (var i = 0; i < 12; i++) {
        final now = tester.widget<Text>(find.byKey(const ValueKey('night-line'))).data;
        if (now == n.hack.beam.text) {
          return;
        }
        if (n.hack.asksHeight && n.set != n.hack.beam.b) {
          await tap(tester, 'night-height-${n.set < n.hack.beam.b ? 'up' : 'down'}');
        } else {
          await tap(tester, 'night-slope-${n.hack.beam.m.up > 0 ? 'up' : 'down'}');
        }
      }
      fail('the line cannot be set');
    }

    for (final (size, text) in const [(Size(320, 568), 1.0), (Size(360, 640), 1.25), (Size(740, 360), 1.25), (Size(1280, 760), 1.0)]) {
      testWidgets('the whole district can be played by its buttons on $size', (tester) async {
        final state = await open(tester, size, text: text);
        final n = state.night;
        await tap(tester, 'night-go');
        for (var turn = 0; turn < 7; turn++) {
          await until(tester, () => n.canHack, each: () => n.safe = 1);
          expect(n.turn, turn);
          await tester.pump();
          await tap(tester, 'night-hack');
          expect(find.byKey(const ValueKey('night-fire')).hitTestable(), findsOneWidget);
          if (turn == 2) {
            // A miss costs nothing, says something, and the buttons work again.
            await tap(tester, 'night-fire');
            await until(tester, () => n.shot == null);
            await tester.pump();
            expect(n.hacking, isTrue);
            expect(tester.widget<FilledButton>(find.byKey(const ValueKey('night-fire'))).onPressed, isNotNull);
          }
          if (turn == 3) {
            await tap(tester, 'night-help');
            await tap(tester, 'night-set');
          }
          await set(tester, n);
          await tap(tester, 'night-fire');
          await until(tester, () => !n.hacking);
        }
        await until(tester, () => find.byKey(const ValueKey('night-again')).evaluate().isNotEmpty);
        expect(NightBook.parts.value, {NightBook.lines});
        expect(sent, hasLength(7));
        expect(sent.where((s) => s.contains('false')), hasLength(2));
        expect(sent.where((s) => s.contains('/practice/g8-linear-')), hasLength(7));
        await tap(tester, 'night-again');
        expect((state.night.turn, state.night.part), (0, true));
      });
    }

    testWidgets('where nothing moves the hacks follow one another', (tester) async {
      final state = await open(tester, const Size(360, 640), still: true);
      await tap(tester, 'night-go');
      for (var turn = 0; turn < 7; turn++) {
        expect((state.night.turn, state.night.hacking, state.night.shield), (turn, true, Night.fullShield));
        await set(tester, state.night);
        await tap(tester, 'night-fire');
      }
      expect(find.byKey(const ValueKey('night-again')), findsOneWidget);
    });

    testWidgets('by keyboard, and with a pause', (tester) async {
      final state = await open(tester, const Size(1280, 760));
      await tap(tester, 'night-go');
      final n = state.night, y = n.y;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowUp);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowUp);
      expect(n.y, greaterThan(y + 1));
      await tap(tester, 'night-pause');
      final at = n.way;
      await tester.pump(const Duration(seconds: 1));
      expect(n.way, at);
      await tap(tester, 'night-resume');
      await until(tester, () => n.canHack, each: () => n.safe = 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(n.hacking, isTrue);
      while (n.set != n.hack.beam.b) {
        await tester.sendKeyEvent(n.set < n.hack.beam.b ? LogicalKeyboardKey.arrowUp : LogicalKeyboardKey.arrowDown);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await until(tester, () => n.turn == 1);
      // Something that opens over the ride stops it.
      await until(tester, () => !n.hacking && n.pace > 0.9);
      await tester.tap(find.byKey(const ValueKey('calm-break')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final way = n.way;
      await tester.pump(const Duration(seconds: 1));
      expect(n.way, way);
    });

    testWidgets('a shield that is used up asks one question, and the ride goes on from there', (tester) async {
      final state = await open(tester, const Size(320, 568));
      await tap(tester, 'night-go');
      final n = state.night;
      await until(tester, () => state.rebooting != null, each: () => n..safe = 0..aim = 0);
      await tester.pump();
      final r = state.rebooting!, turn = n.turn, left = n.left;
      await tap(tester, 'night-reboot-${r.answers.firstWhere((a) => a != r.right)}');
      expect(r.hint, isNotNull);
      await tap(tester, 'night-reboot-${r.right}');
      await tap(tester, 'night-reboot');
      expect((n.shield, n.turn), (Night.fullShield, turn));
      expect(n.left, closeTo(left, 0.2));
    });
  });
}
