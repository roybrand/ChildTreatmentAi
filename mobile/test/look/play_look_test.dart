// Pictures of what is learned in the arena and the studio, to look at, not to compare. See shop_look_test.dart
// for how to make them. The sets are real ones, written by the server's code.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/nail_art.dart';
import 'package:child_treatment/games/sport_art.dart';
import 'package:child_treatment/screens/arena_screen.dart';
import 'package:child_treatment/screens/nail_studio_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A folder with arena-math.json, arena-english.json, studio-math.json and studio-english.json.
final _sets = Platform.environment['PLAY_SETS'];

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

Map<String, dynamic> _set(String game, String subject) =>
    jsonDecode(File('$_sets/$game-$subject.json').readAsStringSync()) as Map<String, dynamic>;

ApiClient _api() => ApiClient(
      baseUrl: 'http://test',
      tokens: MemoryTokenStore()..write(const Tokens(access: 'a', refresh: 'r')),
      httpClient: MockClient((request) async {
        final path = request.url.path;
        final Object body;
        if (path.contains('/play/')) {
          body = _set(path.split('/').last, request.url.queryParameters['subject']!);
        } else if (path.endsWith('/arena') || path.endsWith('/studio')) {
          body = {'id': 'x', 'place': '', 'products': <dynamic>[], 'customers': <dynamic>[]};
        } else {
          return http.Response('', 204);
        }
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

void main() {
  setUpAll(() async {
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  });

  testWidgets('learning by playing, as it looks', (tester) async {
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

    Future<void> look(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/play_$name.png'));
    Future<void> open(Widget home) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7D7B)), fontFamily: 'Look', fontFamilyFallback: const ['LookEmoji']),
        home: home,
      ));
      await run();
    }

    int answer(String game, String subject, {required bool right}) =>
        (_set(game, subject)['rounds'][0]['answers'] as List).indexWhere((a) => a['right'] == right);

    await open(ArenaScreen(api: _api(), child: child, world: null));
    await look('1_teach');
    await tap('play-start');
    await look('2_ask');
    await tester.tapAt(tester.getCenter(key('answer-${answer('arena', 'math', right: false)}')));
    await run(3000);
    await look('3_miss');
    await tester.tapAt(tester.getCenter(key('answer-${answer('arena', 'math', right: true)}')));
    await run(1100);
    await look('4_goal');
    await run(3000);

    await open(ArenaScreen(api: _api(), child: child, world: null));
    await tap('play-subject-english');
    await look('5_words');
    await tap('play-start');
    await tap('arena-tab-ball');
    await tap('sport-1');
    await tap('arena-tab-ball');
    await look('6_hoop');

    await open(NailStudioScreen(api: _api(), child: child, world: null));
    await tap('play-start');
    for (final i in [1, 2, 3]) {
      await tester.tapAt(tester.getCenter(key('nail-$i')));
      await run(700);
    }
    await look('7_count');
    await open(NailStudioScreen(api: _api(), child: child, world: null));
    await tap('play-subject-english');
    await tap('play-start');
    await tester.tapAt(tester.getCenter(key('nail-1')));
    await run(900);
    await look('8_order');

    tester.view.physicalSize = const Size(1280 * 1.5, 760 * 1.5);
    await open(ArenaScreen(api: _api(), child: child, world: null));
    await tap('play-start');
    await look('9_wide');
    await open(NailStudioScreen(api: _api(), child: child, world: null));
    await tap('play-start');
    await look('10_wide_studio');
    await tester.pumpWidget(const SizedBox());
    Scene.animate = false;
  }, skip: _sets == null);
}
