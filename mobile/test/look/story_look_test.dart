// The drawing beside a request in the shop, with the team, and in front of a treat of the studio, to look at, not to
// compare. See shop_look_test.dart for how to make them. The days are real ones, written by the server's code:
// day-shop.json, day-equations.json, day-team.json and day-studio.json in the folder PLAY_SETS.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/studio_question.dart';
import 'package:child_treatment/screens/shop_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _sets = Platform.environment['PLAY_SETS'];

Map<String, dynamic> _day(String name) => jsonDecode(File('$_sets/day-$name.json').readAsStringSync()) as Map<String, dynamic>;

ApiClient _api(String name) => ApiClient(
      baseUrl: 'http://test',
      tokens: MemoryTokenStore()..write(const Tokens(access: 'a', refresh: 'r')),
      httpClient: MockClient((request) async {
        final path = request.url.path;
        final Object body;
        if (path.endsWith('/topics')) {
          body = {'grade': 9, 'gradeName': '', 'topics': [if (path.contains('/team')) {'id': 'a', 'symbol': '⚽', 'title': 'א', 'inShop': ''}]};
        } else if (path.endsWith('/shop') || path.endsWith('/team')) {
          body = _day(name);
        } else if (path.endsWith('/shop/places')) {
          body = <dynamic>[];
        } else if (path.endsWith('/practice/check')) {
          body = {'same': true, 'answer': (jsonDecode(request.body) as Map<String, dynamic>)['answer'], 'steps': <dynamic>[]};
        } else {
          return http.Response('', 204);
        }
        return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

void main() {
  testWidgets('the drawings of a day, as they look', skip: Platform.environment['LOOK'] == null || _sets == null, (tester) async {
    Scene.animate = false;
    Sfx.muted = true;
    await tester.runAsync(() async {
      for (final (family, files) in [('Look', ['arial.ttf', 'arialbd.ttf']), ('LookEmoji', ['seguiemj.ttf'])]) {
        final font = FontLoader(family);
        for (final f in files) {
          font.addFont(File('C:/Windows/Fonts/$f').readAsBytes().then((b) => ByteData.view(b.buffer)));
        }
        await font.load();
      }
    });
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Teen'});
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
      await tester.pumpAndSettle();
    }

    for (final (size, view) in [('phone', const Size(412, 915)), ('wide', const Size(1280, 760))]) {
      tester.view.physicalSize = view;
      for (final name in ['shop', 'equations', 'team']) {
        await open(ShopScreen(api: _api(name), child: child, world: null, guide: null, team: name == 'team'));
        if (name == 'team') {
          await tester.tap(find.byKey(const ValueKey('topic-a')));
          await tester.pumpAndSettle();
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/story_${name}_$size.png'));
        await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-give')), 120, scrollable: find.byType(Scrollable).first);
        await tester.enterText(find.byKey(const ValueKey('shop-answer')), '7');
        await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('shop-give')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('shop-picture')));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/story_${name}_${size}_done.png'));
      }
      final clock = ValueNotifier(0.0);
      await open(Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: StudioQuestion(
                api: _api('studio'),
                child: child,
                world: null,
                name: 'לק קסם',
                why: 'מכינים לק קסם',
                draw: (_, _, _) {},
                customer: ShopDay.fromJson(_day('studio')).customers.last,
                clock: clock,
                onOpened: () {},
                onDone: () {},
                onLater: () {},
              ),
            ),
          ),
        ),
      ));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/story_studio_$size.png'));
      await tester.enterText(find.byKey(const ValueKey('studio-answer')), '7');
      await tester.ensureVisible(find.byKey(const ValueKey('studio-try')));
      await tester.tap(find.byKey(const ValueKey('studio-try')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/story_studio_${size}_done.png'));
    }
  });
}
