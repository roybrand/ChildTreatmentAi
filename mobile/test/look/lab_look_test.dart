// Pictures of the lab, to look at, not to compare. See shop_look_test.dart for how to make them. The sets are
// real ones, written by the server's code: lab-math.json and lab-english.json in the folder PLAY_SETS.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/lab_art.dart';
import 'package:child_treatment/games/nail_art.dart';
import 'package:child_treatment/screens/lab_screen.dart';
import 'package:child_treatment/screens/nail_studio_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _sets = Platform.environment['PLAY_SETS'];

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

Map<String, dynamic> _set(String subject) => jsonDecode(File('$_sets/lab-$subject.json').readAsStringSync()) as Map<String, dynamic>;

final _shelf = [
  for (final (k, a, b, t) in [(0, 0, 3, 0), (1, 1, 2, 1), (2, 2, 3, 2), (3, 0, 2, 3), (0, 2, 4, 5), (1, 0, 1, 4)]) {'kind': k, 'first': a, 'second': b, 'topping': t},
];

ApiClient _api() => ApiClient(
      baseUrl: 'http://test',
      tokens: MemoryTokenStore()..write(const Tokens(access: 'a', refresh: 'r')),
      httpClient: MockClient((request) async {
        final path = request.url.path;
        final Object body;
        if (path.contains('/play/')) {
          body = _set(request.url.queryParameters['subject']!);
        } else if (path.endsWith('/studio')) {
          body = {'id': 'x', 'place': '', 'products': <dynamic>[], 'customers': <dynamic>[]};
        } else if (path.endsWith('/lab/shelf') && request.method == 'GET') {
          body = _shelf;
        } else {
          return http.Response('', 204);
        }
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

void main() {
  testWidgets('the lab, as it looks', (tester) async {
    await tester.runAsync(() async {
      Sfx.muted = true;
      await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
      await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
      await StudioPhotos.load();
    });
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 915 * 1.5);
    addTearDown(tester.view.reset);
    Scene.animate = true;
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Child'});
    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> run([int ms = 1200]) async {
      for (var i = 0; i < ms ~/ 40; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    Future<void> tap(String name, [int ms = 1200]) async {
      await tester.ensureVisible(key(name));
      await tester.tap(key(name));
      await run(ms);
    }

    Future<void> look(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/lab_$name.png'));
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

    Future<void> fill(int round, {bool rightly = true}) async {
      final glass = tester.getRect(key('lab-glass'));
      final scale = glass.height / (glassRect.height + 20);
      final set = (round == 1 ? _set('math')['easier'][0] : _set('math')['rounds'][round]) as Map<String, dynamic>;
      final amount = rightly ? set['pours'][0]['amount'] as int : int.parse(set['answers'][1]['text'] as String);
      await tester.tapAt(Offset(glass.center.dx, glass.bottom - (10 + glassRect.height * amount / (set['most'] as int)) * scale));
      await run();
    }

    await open(Scaffold(body: ListView(padding: const EdgeInsets.all(14), children: [LabDoorCard(onOpen: () {})])));
    await run(3600);
    await look('0_door');
    final lab = LabScreen(api: _api(), child: child, world: null);
    await open(lab);
    await look('1_teach');
    await tap('play-start');
    await look('2_kinds');
    await tap('lab-kind-1');
    await fill(0, rightly: false);
    await tap('lab-check');
    await look('3_miss');
    await fill(0);
    await tap('lab-check', 480);
    await look('4_pour');
    await run(1600);
    await look('5_color');
    await tap('lab-color-0');
    await fill(1);
    await tap('lab-check', 2000);
    await tap('lab-color-2');
    await look('6_mixed');
    await fill(2);
    await tap('lab-check', 2000);
    await look('7_top');
    await tap('lab-top-2');
    final table = tester.getCenter(key('lab-table'));
    final finger = await tester.startGesture(table);
    for (var i = 0; i < 16; i++) {
      await finger.moveTo(table + Offset.fromDirection(i * 0.6, 60));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await look('8_stir');
    await finger.up();
    for (var i = 0; i < 5 && key('lab-stir-button').evaluate().isNotEmpty && key('lab-result').evaluate().isEmpty; i++) {
      await tap('lab-stir-button', 300);
    }
    await look('9_made');

    await open(lab);
    await tap('play-subject-english');
    await look('10_words');
    await tap('play-start');
    await tap('lab-kind-2');
    for (final pour in _set('english')['rounds'][0]['pours'] as List) {
      for (var i = 0; i < (pour['amount'] as int); i++) {
        await tap('lab-item-${pour['item']}', 200);
      }
    }
    await run();
    await look('11_english');

    await open(LabShelfScreen(shelf: [for (final m in _shelf) LabMix.fromJson(m)], onTry: (_) async {}));
    await look('12_shelf');
    for (final (k, mix) in [const LabMix(kind: 1, first: 0, second: 2, topping: 2), const LabMix(kind: 2, first: 2, second: 3, topping: 1), const LabMix(kind: 3, first: 0, second: 3, topping: 0)].indexed) {
      await open(LabTryScreen(mix: mix));
      final area = tester.getRect(key('lab-try-area'));
      final hand = await tester.startGesture(area.center - const Offset(0, 100));
      for (var i = 0; i < 40; i++) {
        await hand.moveTo(area.center + Offset((i * 53) % 260 - 130.0, (i * 31) % 300 - 150.0));
        await tester.pump(const Duration(milliseconds: 40));
      }
      await hand.up();
      await run(200);
      await look('${13 + k}_try');
    }
    await open(NailStudioScreen(api: _api(), child: child, world: null, mix: const LabMix(kind: 0, first: 0, second: 3, topping: 1)));
    for (final i in [1, 2, 3]) {
      await tester.tapAt(tester.getCenter(key('nail-$i')));
      await run(700);
    }
    await look('16_studio');

    tester.view.physicalSize = const Size(1280 * 1.5, 760 * 1.5);
    await open(lab);
    await tap('play-start');
    await tap('lab-kind-0');
    await fill(0);
    await look('17_wide');
    tester.view.physicalSize = const Size(360 * 1.5, 640 * 1.5);
    await open(lab);
    await tap('play-start');
    await tap('lab-kind-0');
    await fill(0);
    await look('18_small');
    await tester.pumpWidget(const SizedBox());
    Scene.animate = false;
  }, skip: _sets == null);
}
