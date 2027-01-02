// Pictures of the city at night, to look at, not to compare. See shop_look_test.dart for how to make them.
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/night/hack.dart';
import 'package:child_treatment/night/night.dart';
import 'package:child_treatment/night/night_door.dart';
import 'package:child_treatment/night/night_screen.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

void main() {
  final skip = Platform.environment['LOOK'] == null;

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

  final api = ApiClient(baseUrl: 'http://test', tokens: MemoryTokenStore(), httpClient: MockClient((_) async => http.Response('{}', 200)));

  Future<void> pump(WidgetTester tester, Widget page, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final theme = appTheme(Look.current);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Look', fontFamilyFallback: ['LookEmoji'])),
      builder: (context, child) => DefaultTextStyle.merge(style: const TextStyle(fontFamilyFallback: ['LookEmoji']), child: child!),
      home: page,
    ));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> shot(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/night_$name.png'));

  testWidgets('a ride through the first district', skip: skip, (tester) async {
    for (final (name, size) in [('wide', const Size(1280, 760)), ('phone', const Size(412, 860)), ('low', const Size(740, 360))]) {
      await pump(tester, NightScreen(api: api, childId: 'c1', seed: 4), size);
      await shot('brief_$name');
      await tester.tap(find.byKey(const ValueKey('night-go')));
      final n = tester.state<NightScreenState>(find.byType(NightScreen)).night;
      Future<void> until(bool Function() there, [int most = 3000]) async {
        for (var i = 0; i < most && !there(); i++) {
          n
            ..safe = 1
            ..aim = n.fences.where((f) => !f.passed).firstOrNull?.gap ?? 4;
          await tester.pump(const Duration(milliseconds: 33));
        }
        expect(there(), isTrue);
      }

      await until(() => n.scouts.isNotEmpty && n.scouts.first.x < 9 && n.fences.isNotEmpty);
      await shot('ride_$name');
      for (var turn = 0; turn < 7; turn++) {
        await until(() => n.canHack);
        if (turn == 0 || turn == 4) {
          await tester.pump(const Duration(milliseconds: 900));
          await shot('meet${turn}_$name');
        }
        if (turn == 5) {
          await until(() => n.rays.isNotEmpty && n.rays.first.t > 0.8 && !n.rays.first.fires);
          await shot('ray_$name');
        }
        await tester.tap(find.byKey(const ValueKey('night-hack')));
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 33));
        }
        await shot('hack${turn}_$name');
        if (turn == 2) {
          await tester.tap(find.byKey(const ValueKey('night-fire')));
          for (var i = 0; i < 20; i++) {
            await tester.pump(const Duration(milliseconds: 33));
          }
          await shot('miss_$name');
          for (var i = 0; i < 40; i++) {
            await tester.pump(const Duration(milliseconds: 33));
          }
          await shot('hint_$name');
        }
        if (turn == 3) {
          await tester.ensureVisible(find.byKey(const ValueKey('night-help')));
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('night-help')));
          await tester.pump(const Duration(milliseconds: 100));
          await shot('steps_$name');
        }
        n.fire(Beam(n.hack.beam.m, n.hack.beam.b));
        for (var i = 0; i < 18; i++) {
          await tester.pump(const Duration(milliseconds: 33));
        }
        if (turn == 2 || turn == 4) {
          await shot('fire${turn}_$name');
        }
        if (turn == 4) {
          await until(() => n.open > 0 && n.pace > 0.9);
          await shot('open_$name');
        }
        await until(() => !n.hacking);
      }
      expect(n.phase, NightPhase.done);
      await shot('fall_$name');
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
      await shot('won_$name');
    }
  });

  testWidgets('the door, and the question that starts the bike again', skip: skip, (tester) async {
    await pump(tester, Scaffold(body: SingleChildScrollView(child: NightDoorCard(onOpen: () {}))), const Size(900, 460));
    await shot('door');
    await pump(tester, NightScreen(api: api, childId: 'c1', seed: 4), const Size(412, 860));
    await tester.tap(find.byKey(const ValueKey('night-go')));
    final state = tester.state<NightScreenState>(find.byType(NightScreen));
    for (var i = 0; i < 6000 && state.rebooting == null; i++) {
      state.night
        ..safe = 0
        ..shield = state.night.shield.clamp(0, 1)
        ..aim = 0;
      await tester.pump(const Duration(milliseconds: 33));
    }
    await shot('reboot');
  });
}
