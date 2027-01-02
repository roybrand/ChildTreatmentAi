// Pictures of the main page in every look, to look at, not to compare. See shop_look_test.dart for how to
// make them.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/home/home_hub.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/screens/lessons_screen.dart';
import 'package:child_treatment/screens/practice_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _look = Platform.environment.containsKey('LOOK');

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

final _world = LessonWorld.fromJson({
  'world': 'סטודיו ללק',
  'scene': '',
  'request': '',
  'ingredientA': {'name': 'ורוד', 'color': '#E85D9A'},
  'ingredientB': {'name': 'לבן', 'color': '#FFFFFF'},
  'smallLabel': '',
  'bigLabel': '',
  'resultWord': '',
  'whyNeeded': '',
  'emoji': '💅',
  'decor': '💅💄✨🌸',
  'greeting': 'איזה יופי שבאת!',
});

final _guide = WorldGuide.fromJson({
  'people': [
    {'name': 'מיכל', 'role': 'מנהלת הסטודיו', 'emoji': '👩'},
  ],
  'words': [
    {'id': 'w1', 'circle': 1, 'en': 'lipstick', 'he': 'שפתון', 'emoji': '💄', 'sentence': 'The lipstick is on the table.'},
  ],
  'openCircle': 1,
});

Map<String, dynamic> _grade(int n, String domain) => {
      'grade': n,
      'name': 'כיתה ${'אבגדהוזחט'[n - 1]}',
      'topics': [
        for (final title in ['מספרים מכוונים', 'משוואות'])
          {
            'title': title,
            'domain': domain,
            'subtopics': [
              {'id': n == 5 && domain == 'algebra' && title == 'משוואות' ? 'g5-fractions-equal' : '$n-$domain-$title', 'title': '$title: צעד ראשון', 'generator': 'x', 'hasQuestions': true},
              {'id': '$n-$domain-$title-2', 'title': '$title: צעד שני', 'hasQuestions': false},
            ],
          },
      ],
    };

void main() {
  setUpAll(() async {
    if (!_look) {
      return;
    }
    Scene.animate = false;
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
    await _font('Fredoka', ['assets/fonts/play/Fredoka.ttf']);
    await _font('MaterialIcons', ['${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  Future<void> pump(WidgetTester tester, LookKind kind, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    Look.world.value = _world;
    Look.chosen.value = kind;
    final api = ApiClient(
      baseUrl: 'http://test',
      tokens: MemoryTokenStore(),
      httpClient: MockClient((request) async {
        final body = request.url.path == '/api/curriculum'
            ? [
                {'subject': 'mathematics', 'grades': [for (var n = 3; n <= 9; n++) _grade(n, 'algebra')]},
                {'subject': 'english', 'grades': [for (var n = 5; n <= 9; n++) _grade(n, 'grammar')]},
              ]
            : null;
        return http.Response.bytes(utf8.encode(jsonEncode(body ?? [])), body == null ? 404 : 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Teen', 'grade': 7});
    final theme = appTheme(Look.current);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'Look', fontFamilyFallback: ['LookEmoji']),
      ),
      home: Scaffold(
        body: DefaultTextStyle.merge(
          style: const TextStyle(fontFamilyFallback: ['LookEmoji']),
          child: PracticeScreen(api: api, child: child, world: _world, guide: _guide, header: WelcomeHeader(api: api, child: child, world: _world, guide: _guide, onWorldChanged: () {})),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final kind in LookKind.values) {
    testWidgets('the main page on a computer: ${kind.name}', skip: !_look, (tester) async {
      await pump(tester, kind, const Size(1200, 760));
      await expectLater(find.byType(PracticeScreen), matchesGoldenFile('goldens/home_wide_${kind.name}.png'));
    });
  }

  testWidgets('the main page on a phone, a subject, and the looks', skip: !_look, (tester) async {
    await pump(tester, LookKind.world, const Size(412, 1180));
    await expectLater(find.byType(PracticeScreen), matchesGoldenFile('goldens/home_phone.png'));
    await tester.tap(find.byKey(const ValueKey('class-0')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(PracticeScreen), matchesGoldenFile('goldens/home_phone_class3.png'));
    await pump(tester, LookKind.sea, const Size(1200, 760));
    await tester.tap(find.byKey(const ValueKey('door-mathematics')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(PracticeScreen), matchesGoldenFile('goldens/home_subject.png'));
    await pump(tester, LookKind.meadow, const Size(1200, 900));
    chooseLook(tester.element(find.byType(PracticeScreen)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home_looks.png'));
  });

  testWidgets('the games beside each topic', skip: !_look, (tester) async {
    for (final (name, size) in const [('wide', Size(1200, 760)), ('phone', Size(412, 860))]) {
      await pump(tester, LookKind.meadow, size);
      await tester.tap(find.byKey(const ValueKey('class-2')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('door-mathematics')));
      await tester.tap(find.byKey(const ValueKey('door-mathematics')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('bridge-g5-fractions-equal')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(PracticeScreen), matchesGoldenFile('goldens/home_topic_games_$name.png'));
    }
  });

  testWidgets('the games on a computer', skip: !_look, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      for (final kind in LookKind.values) {
        await pump(tester, kind, const Size(1600, 900));
        await tester.tap(find.byKey(const ValueKey('door-games')));
        await tester.pumpAndSettle();
        await expectLater(find.byType(PracticeScreen), matchesGoldenFile('goldens/home_games_${kind.name}.png'));
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
