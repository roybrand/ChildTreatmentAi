// Pictures of the flight in the sky, to look at, not to compare. See shop_look_test.dart for how to make them.
// The sets are real ones, written by the server's code: curriculum.json, <sub-topic>.json and help-<sub-topic>.json
// in the folder SKY_SETS.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/sky/garage.dart';
import 'package:child_treatment/sky/island_art.dart';
import 'package:child_treatment/sky/island_screen.dart';
import 'package:child_treatment/sky/missions_screen.dart';
import 'package:child_treatment/sky/sky_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:child_treatment/sky/storm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _sets = Platform.environment['SKY_SETS'];

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

String _read(String name) => File('$_sets/$name.json').readAsStringSync();

void main() {
  final skip = Platform.environment['LOOK'] == null || _sets == null;

  setUpAll(() async {
    if (skip) {
      return;
    }
    Scene.animate = false;
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
    await _font('Fredoka', ['assets/fonts/play/Fredoka.ttf']);
    await _font('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  const child = Child(id: 'c1', nickname: 'נועה', age: 13, isTeen: true, grade: 7);

  ApiClient client(List<IslandPiece> island) => ApiClient(
        baseUrl: 'http://test',
        tokens: MemoryTokenStore(),
        httpClient: MockClient((request) async {
          final path = request.url.path;
          final body = path.endsWith('/play/sky')
              ? _read(request.url.queryParameters['topic']!)
              : path.contains('/help/')
                  ? _read('help-${Uri.decodeComponent(path.split('/').last).split(':').first}')
                  : path.endsWith('/sky/island') && request.method == 'GET'
                      ? jsonEncode([for (final p in island) p.toJson()])
                      : null;
          return http.Response.bytes(utf8.encode(body ?? '[]'), body == null ? 404 : 200, headers: {'content-type': 'application/json; charset=utf-8'});
        }),
      );

  Future<void> pump(WidgetTester tester, Widget Function(ApiClient) page, Size size, {LookKind look = LookKind.meadow, List<IslandPiece> island = const [], bool settle = true}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    Look.chosen.value = look;
    final theme = appTheme(Look.current);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Look', fontFamilyFallback: ['LookEmoji'])),
      builder: (context, child) => DefaultTextStyle.merge(style: const TextStyle(fontFamilyFallback: ['LookEmoji']), child: child!),
      home: page(client(island)),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  Future<void> shot(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/sky_$name.png'));

  Widget ride(ApiClient api, String topic, {bool english = false}) => SkyScreen(api: api, child: child, world: null, subject: english ? 'english' : 'math', topic: topic);

  Future<void> right(WidgetTester tester, Map<String, dynamic> set, int turn) =>
      tap(tester, 'sky-gate-${(set['rounds'][turn]['answers'] as List).indexWhere((a) => a['right'] == true)}');

  const phone = Size(412, 860), wide = Size(1280, 760);

  testWidgets('the map of missions', skip: skip, (tester) async {
    Widget map(ApiClient api) => MissionsScreen(
          api: api,
          child: child,
          world: null,
          grade: 7,
          been: const {'g7-equations-solve', 'g7-signed-add'},
          subjects: [for (final s in jsonDecode(_read('curriculum')) as List) CurriculumSubject.fromJson(s as Map<String, dynamic>)],
        );
    await pump(tester, map, wide);
    await shot('map_wide');
    await pump(tester, map, phone, look: LookKind.space);
    await shot('map_phone');
    await tap(tester, 'sky-subject-english');
    await shot('map_english');
  });

  testWidgets('a flight over mathematics', skip: skip, (tester) async {
    for (final (name, size) in [('phone', phone), ('wide', wide), ('short', const Size(860, 400))]) {
      await pump(tester, (api) => ride(api, 'g7-equations-solve'), size);
      if (name != 'short') {
        await shot('teach_$name');
      }
      await tap(tester, 'play-start');
      await shot('lock_$name');
      await tap(tester, 'sky-pass');
      await shot('gates_$name');
      final set = jsonDecode(_read('g7-equations-solve')) as Map<String, dynamic>;
      await tap(tester, 'sky-gate-${(set['rounds'][0]['answers'] as List).indexWhere((a) => a['right'] == false)}');
      await shot('cloud_$name');
      await right(tester, set, 0);
      await shot('solved_$name');
    }
  });

  for (final (name, topic, size) in const [('phone', 'g7-areas-triangle', phone), ('wide', 'g7-equations-solve', wide), ('low', 'en7-comparative', Size(860, 412))]) {
    testWidgets('the storm, $name', skip: skip, timeout: const Timeout(Duration(minutes: 2)), (tester) async {
      Scene.animate = true;
      addTearDown(() => Scene.animate = false);
      await pump(tester, (api) => ride(api, topic, english: topic.startsWith('en')), size, look: LookKind.values[name.length], settle: false);
      Future<void> fly(double seconds) async {
        for (var i = 0; i < seconds * 30; i++) {
          await tester.pump(const Duration(milliseconds: 33));
        }
      }

      await fly(1);
      await tester.ensureVisible(find.byKey(const ValueKey('play-start')));
      await tester.tap(find.byKey(const ValueKey('play-start')));
      await fly(1);
      await shot('storm_${name}_1');
      await tester.tap(find.byKey(const ValueKey('storm-go')));
      final screen = tester.state(find.byType(SkyScreen)) as dynamic;
      final storm = screen.storm as Storm;
      await fly(3.2);
      await shot('storm_${name}_2');
      Future<void> until(bool Function() there) async {
        for (var i = 0; i < 1500 && !there(); i++) {
          storm.safe = 1;
          await tester.pump(const Duration(milliseconds: 33));
        }
      }

      await until(() => !storm.chasing);
      await fly(1.2);
      await shot('storm_${name}_3');
      if (find.byKey(const ValueKey('sky-pass')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const ValueKey('sky-pass')));
        await fly(1.2);
        await shot('storm_${name}_3b');
      }
      final set = jsonDecode(_read(topic)) as Map<String, dynamic>;
      await tester.tap(find.byKey(ValueKey('sky-gate-${(set['rounds'][0]['answers'] as List).indexWhere((a) => a['right'] == true)}')));
      await fly(1.6);
      await shot('storm_${name}_4');
      await tester.ensureVisible(find.byKey(const ValueKey('play-next')));
      await tester.tap(find.byKey(const ValueKey('play-next')));
      await until(() => storm.bolts.isNotEmpty && storm.bolts.first.t > 0.7);
      await shot('storm_${name}_5');
      await until(() => storm.bolts.isNotEmpty && storm.bolts.first.struck);
      await shot('storm_${name}_6');
      await until(() => storm.phase == StormPhase.charge && storm.charged > 0.55);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await fly(0.2);
      await shot('storm_${name}_7');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a flight over shapes', skip: skip, (tester) async {
    for (final (name, size) in [('phone', phone), ('wide', wide), ('short', const Size(860, 400))]) {
      await pump(tester, (api) => ride(api, 'g7-areas-triangle'), size);
      await shot('shape_teach_$name');
      await tap(tester, 'play-start');
      await tap(tester, 'sky-pass');
      await shot('shape_gates_$name');
      await right(tester, jsonDecode(_read('g7-areas-triangle')) as Map<String, dynamic>, 0);
      await shot('shape_solved_$name');
    }
  });

  testWidgets('a flight over English, and its gift', skip: skip, (tester) async {
    final set = jsonDecode(_read('en7-comparative')) as Map<String, dynamic>;
    await pump(tester, (api) => ride(api, 'en7-comparative', english: true), phone, look: LookKind.candy);
    await tap(tester, 'play-start');
    await shot('english_gates');
    for (var turn = 0; turn < (set['rounds'] as List).length; turn++) {
      if (find.byKey(const ValueKey('sky-sentence')).evaluate().isNotEmpty) {
        final words = (set['rounds'][turn]['words'] as List).cast<String>();
        if (turn == 1) {
          await shot('sentence');
        }
        for (final (i, word) in words.indexed) {
          await tester.tap(find.widgetWithText(FilledButton, word).hitTestable().first);
          await tester.pumpAndSettle();
          if (turn == 1 && i == 1) {
            await shot('sentence_half');
          }
        }
        if (turn == 1) {
          await shot('sentence_gate');
        }
        await tap(tester, 'sky-gate-0');
      } else {
        await right(tester, set, turn);
      }
      await tap(tester, 'play-next');
    }
    await shot('gift');
    await tap(tester, 'sky-piece-1');
    await shot('island_first');
  });

  testWidgets('a full island, and the boards', skip: skip, (tester) async {
    final pieces = <IslandPiece>[];
    for (var i = 0; i < islandKinds; i++) {
      pieces.add(freePlace(i, pieces));
    }
    await pump(tester, (api) => IslandScreen(api: api, child: child), wide, island: pieces);
    await shot('island_wide');
    await pump(tester, (api) => IslandScreen(api: api, child: child), phone, island: pieces, look: LookKind.sea);
    await shot('island_phone');
    await pump(tester, (api) => Scaffold(body: Garage(look: Look.current, clock: ValueNotifier(8.3))), const Size(720, 860));
    await shot('garage');
  });
}
