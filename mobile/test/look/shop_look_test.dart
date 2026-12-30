// Pictures of the shop, to look at, not to compare. They use the fonts of the Windows computer they run on,
// so they are not part of the usual test run. To make them:
//
//     $env:LOOK = 1; flutter test --no-pub test/look --update-goldens
//
// The pictures are written to test/look/goldens/ and are not committed.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/shop_stage.dart';
import 'package:child_treatment/games/team_stage.dart';
import 'package:child_treatment/screens/arrange_shop_screen.dart';
import 'package:child_treatment/screens/shop_screen.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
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
});

final _guide = WorldGuide.fromJson({
  'people': [
    {'name': 'מיכל', 'role': 'מנהלת הסטודיו', 'emoji': '👩'},
  ],
  'words': <dynamic>[],
  'openCircle': 1,
});

final _day = {
  'id': 'shop-day',
  'place': 'סטודיו ללק',
  'products': [
    {'emoji': '💄', 'name': 'שפתון'},
    {'emoji': '💅', 'name': 'לק'},
    {'emoji': '🧴', 'name': 'קרם'},
    {'emoji': '🪞', 'name': 'מראה'},
  ],
  'customers': [
    for (final (i, face) in ['👩', '🧑', '👧', '👨', '👵'].indexed)
      {
        'kind': 'buy',
        'asker': 'customer',
        'face': face,
        'says': 'אפשר 3 כאלה 💄? כל יחידה עולה 7 שקלים. כמה לשלם?',
        'subtopicId': 'g3-times',
        'question': {'id': 'shop-buy:$i:e', 'text': 'חשבו.', 'math': '3·7', 'options': ['20', '21', '22']},
        'product': {'emoji': '💄', 'name': 'שפתון'},
        'carry': 3,
        'paid': 21,
        'thanks': 'תודה רבה! 💖',
      },
  ],
};

/// What the server says for each surprise, copied from `Shop.cs` with real numbers.
const _surprises = {
  'vip': ('ביקור מיוחד בחנות! פורסים את השטיח האדום.', ['על התג של 💄 כתוב 240 שקלים, ולכבוד הביקור יש 25% הנחה. כמה לשלם?']),
  'party': (
    'מתכננים מסיבה גדולה! ההזמנה באה ב-3 חלקים.',
    [
      'במסיבה יהיו 4 שולחנות, ועל כל שולחן 6 כאלה 💄. כמה להכין?',
      'למסיבה אפשר 4 מארזים 💄? כל מארז עולה 23 שקלים. כמה לשלם על הכול?',
      'עכשיו אורזים למסיבה 24 כאלה 💄 ב-4 קופסאות שוות. כמה ייכנסו לכל קופסה?',
    ],
  ),
  'delivery': (
    'הגיע משלוח! פותחים את הארגז וממלאים את המדפים.',
    ['בארגז יש 24 כאלה 💄. מסדרים שווה בשווה על 4 מדפים. כמה על כל מדף?'],
  ),
};

Map<String, dynamic> _dayWith(String kind) {
  final (says, lines) = _surprises[kind]!;
  final customers = [for (final c in _day['customers']! as List) {...c as Map<String, dynamic>}];
  for (final (i, line) in lines.indexed) {
    customers[i + 1]['says'] = line;
    customers[i + 1]['kind'] = kind;
    customers[i + 1]['asker'] = kind == 'delivery' ? 'courier' : 'customer';
    customers[i + 1]['paid'] = kind == 'vip' ? 21 : 0;
  }
  return {
    ..._day,
    'customers': customers,
    'surprise': {
      'kind': kind,
      'says': says,
      'customers': [for (var i = 1; i <= lines.length; i++) i],
    },
  };
}

ApiClient _api([Map<String, dynamic>? day, List<Map<String, String>> topics = const []]) {
  // A shop with every spot full but the window, and one thing in the cupboard.
  const spots = ['counter', 'counter', 'counter', 'counter', 'window', 'window', 'door', 'door', 'door', 'shelf', 'shelf', 'cupboard'];
  List<dynamic> places = [for (final (i, spot) in spots.indexed) {'thing': i, 'spot': spot}];
  final client = MockClient((request) async {
    final path = request.url.path;
    Object? body;
    if (path.endsWith('/topics')) {
      body = {'grade': 7, 'gradeName': 'כיתה ז', 'topics': topics};
    } else if (path.endsWith('/shop') || path.endsWith('/team')) {
      body = day ?? _day;
    } else if (path.endsWith('/shop/places')) {
      if (request.method == 'PUT') {
        places = jsonDecode(request.body) as List;
      }
      body = places;
    } else if (path.endsWith('/done')) {
      body = {'built': places.length};
    } else if (path.endsWith('/practice/check')) {
      final answer = (jsonDecode(request.body) as Map<String, dynamic>)['answer'];
      body = {
        'same': answer == '21' || answer == '52' || answer == '125',
        'answer': '21',
        'steps': [
          {'text': 'כופלים את מספר היחידות במחיר של כל אחת.', 'math': '3·7 = 21'},
        ],
        'hint': answer == '10' ? 'נראה שהמספרים חוברו. בכפל לוקחים 3 קבוצות, ובכל אחת 7.' : null,
      };
    } else {
      return http.Response('', 204);
    }
    return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
  });
  final tokens = MemoryTokenStore();
  tokens.write(const Tokens(access: 'a', refresh: 'r'));
  return ApiClient(baseUrl: 'http://test', tokens: tokens, httpClient: client);
}

Widget _app(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F7D7B)),
        fontFamily: 'Look',
        fontFamilyFallback: const ['LookEmoji'],
      ),
      home: home,
    );

void main() {
  setUpAll(() async {
    Scene.animate = false;
    Sfx.muted = true;
    await _font('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']);
    await _font('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  });

  testWidgets('the shop, as it looks', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 1250 * 1.5);
    addTearDown(tester.view.reset);
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2016, 'age': 10, 'mode': 'Child'});
    await tester.pumpWidget(_app(ShopScreen(api: _api(), child: child, world: _world, guide: _guide)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/shop_1_customer.png'));

    await tester.enterText(find.byKey(const ValueKey('shop-answer')), '10');
    await tester.tap(find.byKey(const ValueKey('shop-give')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/shop_2_hint.png'));

    await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
    await tester.tap(find.byKey(const ValueKey('shop-give')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/shop_3_flying.png'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/shop_4_served.png'));
  }, skip: !_look);

  for (final kind in _surprises.keys) {
    testWidgets('a surprise, as it looks: $kind', (tester) async {
      tester.view.devicePixelRatio = 1.5;
      tester.view.physicalSize = const Size(412 * 1.5, 1050 * 1.5);
      addTearDown(tester.view.reset);
      final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2016, 'age': 10, 'mode': 'Child'});
      await tester.pumpWidget(_app(ShopScreen(api: _api(_dayWith(kind)), child: child, world: _world, guide: _guide)));
      await tester.pumpAndSettle();

      Future<void> give() async {
        await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
        await tester.tap(find.byKey(const ValueKey('shop-give')));
      }

      await give();
      await tester.pumpAndSettle();
      for (var part = 0; part < _surprises[kind]!.$2.length; part++) {
        await tester.ensureVisible(find.byKey(const ValueKey('shop-next')));
        // Not until settled: the figures of the turn before may still blink.
        await tester.pump(const Duration(seconds: 1));
        // The entrance, part of the way through, with motion on.
        Scene.animate = true;
        await tester.tap(find.byKey(const ValueKey('shop-next')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/surprise_${kind}_${part}_a_enters.png'));
        await tester.pump(const Duration(seconds: 3));
        Scene.animate = false;
        await tester.pump(const Duration(seconds: 1));
        await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/surprise_${kind}_${part}_b_asks.png'));
        await give();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/surprise_${kind}_${part}_c_served.png'));
        await tester.pump(const Duration(seconds: 4));
      }
      await tester.pumpWidget(const SizedBox());
    }, skip: !_look);
  }

  testWidgets('arranging the shop, as it looks', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 1050 * 1.5);
    addTearDown(tester.view.reset);
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2016, 'age': 10, 'mode': 'Child'});
    final day = {..._day, 'customers': [(_day['customers']! as List).first]};
    await tester.pumpWidget(_app(ShopScreen(api: _api(day), child: child, world: _world, guide: _guide)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
    await tester.tap(find.byKey(const ValueKey('shop-give')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('shop-next')));
    await tester.tap(find.byKey(const ValueKey('shop-next')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/arrange_1_new_thing.png'));
    await tester.ensureVisible(find.byKey(const ValueKey('shop-arrange')));
    await tester.tap(find.byKey(const ValueKey('shop-arrange')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('thing-11')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ArrangeShopScreen), matchesGoldenFile('goldens/arrange_2_mode.png'));
  }, skip: !_look);

  testWidgets('choosing a topic, and its first request, as they look', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 1100 * 1.5);
    addTearDown(tester.view.reset);
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Teen'});
    final day = {
      ..._day,
      'customers': [
        {
          ...(_day['customers']! as List).first as Map<String, dynamic>,
          'asker': 'helper',
          'says': 'ספרנו 26 כאלה 💄: 3 קופסאות מלאות ושוות, ועוד 5 מחוץ לקופסאות. כמה בכל קופסה?',
          'written': '3·x + 5 = 26',
        },
      ],
    };
    const topics = [
      {'id': 'a', 'symbol': '🏷️', 'title': 'ביטויים עם x', 'inShop': 'מחירים שמשתנים לפי הכמות'},
      {'id': 'b', 'symbol': '🧮', 'title': 'סדר פעולות, חזקות ושורשים', 'inShop': 'הקופה, הארגזים והמדבקות'},
      {'id': 'c', 'symbol': '📐', 'title': 'מלבן, משולש ותיבה', 'inShop': 'שלטים, דגלונים וקופסאות'},
      {'id': 'd', 'symbol': '⚖️', 'title': 'משוואות', 'inShop': 'למצוא מספר שלא כתוב על התג'},
      {'id': 'e', 'symbol': '🌡️', 'title': 'מספרים שליליים', 'inShop': 'קירור, חובות וירידות'},
      {'id': 'f', 'symbol': '📈', 'title': 'פונקציות', 'inShop': 'מחיר לפי כלל'},
      {'id': 'g', 'symbol': '🤝', 'title': 'משוואות עם x בשני הצדדים', 'inShop': 'מתי שתי הצעות שוות'},
    ];
    await tester.pumpWidget(_app(ShopScreen(api: _api(day, topics), child: child, world: _world, guide: _guide)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/topics_1_choose.png'));
    await tester.tap(find.byKey(const ValueKey('topic-d')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/topics_2_first.png'));
  }, skip: !_look);

  for (final (name, says, sizes, answer) in [
    ('lid', 'אפשר לעטוף 💄 במתנה? אורך המכסה 7 ס"מ ורוחב המכסה 3 ס"מ. כמה סמ"ר של נייר לגזור למכסה?', [7, 3], '21'),
    ('box', 'אפשר לעטוף 💄 במתנה? מידות הקופסה: 4 ס"מ, 3 ס"מ ו-2 ס"מ. כמה סמ"ר של נייר מכסים את כל הקופסה, בלי חפיפות?', [4, 3, 2], '52'),
  ]) {
    testWidgets('a gift to wrap, as it looks: $name', (tester) async {
      tester.view.devicePixelRatio = 1.5;
      tester.view.physicalSize = const Size(412 * 1.5, 1450 * 1.5);
      addTearDown(tester.view.reset);
      final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2016, 'age': 10, 'mode': 'Child'});
      final day = {
        ..._day,
        'customers': [
          {
            ...(_day['customers']! as List).first as Map<String, dynamic>,
            'kind': 'gift-$name',
            'says': says,
            'paid': 0,
            'carry': 1,
            'question': {'id': 'shop-gift:1', 'text': '', 'game': {'kind': 'wrap', 'numbers': sizes}},
          },
        ],
      };
      await tester.pumpWidget(_app(ShopScreen(api: _api(day), child: child, world: _world, guide: _guide)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('gift-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('gift-more')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/gift_${name}_1_wrapping.png'));
      await tester.enterText(find.byKey(const ValueKey('shop-answer')), answer);
      await tester.tap(find.byKey(const ValueKey('shop-give')));
      await tester.pumpAndSettle();
      await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/gift_${name}_2_done.png'));
    }, skip: !_look);
  }

  for (final (name, kind, numbers, item, holder, lines, math) in [
    ('groups', 'groups', [3, 4], '💄', '🛍️', ['יש 3 שקיות.', 'בכל שקית 4 💄.', 'כמה 💄 ביחד?'], '3·4'),
    ('six', 'groups', [6, 4], '🪙', '💅', ['קונים 6 💅.', 'על כל 💅 משלמים 4 🪙.', 'כמה 🪙 משלמים ביחד?'], '6·4'),
    ('left', 'left', [12, 5], '💄', '🧺', ['על המדף 12 💄.', 'קונים 5.', 'כמה 💄 נשארו על המדף?'], '12 − 5'),
  ]) {
    testWidgets('a story acted out, as it looks: $name', (tester) async {
      tester.view.devicePixelRatio = 1.5;
      tester.view.physicalSize = const Size(412 * 1.5, 915 * 1.5);
      addTearDown(tester.view.reset);
      final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2016, 'age': 10, 'mode': 'Child'});
      final first = (_day['customers']! as List).first as Map<String, dynamic>;
      final day = {
        ..._day,
        'customers': [
          {
            ...first,
            'says': lines.join(' '),
            'product': {'emoji': '💄', 'name': ''},
            'story': {'kind': kind, 'numbers': numbers, 'item': item, 'holder': holder, 'lines': lines, 'math': math},
          },
        ],
      };
      await tester.pumpWidget(_app(ShopScreen(api: _api(day), child: child, world: _world, guide: _guide)));
      await tester.pumpAndSettle();
      Future<void> tap(String key) async {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }

      await tap('story-show');
      await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/story_${name}_1.png'));
      await tap('story-next');
      final groups = kind == 'groups';
      Future<void> touch(int from, int to) async {
        for (var i = from; i < to; i++) {
          await tap(groups ? 'story-holder-${i ~/ numbers[1]}' : 'story-item-$i');
        }
      }

      final all = groups ? numbers[0] * numbers[1] : numbers[1];
      await touch(0, all ~/ 2);
      await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/story_${name}_2.png'));
      await touch(all ~/ 2, all);
      await tap('story-next');
      for (var i = 0; i < (groups ? numbers[0] : numbers[0] - numbers[1]); i++) {
        await tap(groups ? 'story-holder-$i' : 'story-item-${i + numbers[1]}');
      }
      await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/story_${name}_3.png'));
    }, skip: !_look);
  }

  testWidgets('a day with the team, as it looks', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 1300 * 1.5);
    addTearDown(tester.view.reset);
    final child = Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Teen'});
    const ball = {'emoji': '⚽', 'name': ''};
    final first = {...(_day['customers']! as List).first as Map<String, dynamic>, 'product': ball, 'carry': 0, 'paid': 0};
    final day = {
      ..._day,
      'id': 'team-day',
      'products': [ball],
      'customers': [
        {
          ...first,
          'says': 'שילמתי 26 שקלים: על 3 כרטיסים למשחק, ועוד 5 שקלים על חניה. כמה עלה כל כרטיס?',
          'question': {'id': 'shop-buy:1:e', 'text': '', 'math': '3·x + 5 = 26'},
          'written': '3·x + 5 = 26',
          'meaning': '\u2066x\u2069 הוא המחיר של כל כרטיס. הכרטיסים והחניה הם יחד 26 שקלים.',
        },
        {
          ...first,
          'asker': 'helper',
          'says': 'הבעיטה המסכמת! הכדור מונח על קו ישר. הזווית בין מסלול הבעיטה לצד הימני של הקו היא 55°. בת כמה מעלות הזווית בין המסלול לצד השמאלי?',
          'question': {'id': 'shop-shot:1', 'text': '', 'game': {'kind': 'aim', 'numbers': [55]}},
        },
        for (var i = 0; i < 3; i++) first,
      ],
    };
    const topics = [
      {'id': 'a', 'symbol': '📐', 'title': 'זוויות', 'inShop': 'בעיטות, מסירות ועמודים'},
      {'id': 'b', 'symbol': '⚖️', 'title': 'משוואות', 'inShop': 'לגלות מה היה במשחק'},
    ];
    final world = LessonWorld.fromJson({
      'world': 'כדורגל', 'scene': '', 'request': '', 'smallLabel': '', 'bigLabel': '', 'resultWord': '', 'whyNeeded': '',
      'ingredientA': {'name': 'כחול', 'color': '#1E63C6'},
      'ingredientB': {'name': 'צהוב', 'color': '#FFD23F'},
      'emoji': '⚽', 'decor': '⚽🏆',
    });
    await tester.pumpWidget(_app(ShopScreen(api: _api(day, topics), child: child, world: world, guide: _guide, team: true)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/team_1_choose.png'));
    await tester.tap(find.byKey(const ValueKey('topic-a')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/team_2_asks.png'));
    Future<void> give(String answer) async {
      await tester.enterText(find.byKey(const ValueKey('shop-answer')), answer);
      await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop-give')));
      await tester.pumpAndSettle();
    }

    await give('21');
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/team_3_goal.png'));
    await tester.ensureVisible(find.byKey(const ValueKey('shop-next')));
    await tester.tap(find.byKey(const ValueKey('shop-next')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 7; i++) {
      await tester.ensureVisible(find.byKey(const ValueKey('shot-right')));
      await tester.tap(find.byKey(const ValueKey('shot-right')));
      await tester.pumpAndSettle();
    }
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/team_4_aim.png'));
    await give('125');
    await expectLater(find.byType(ShopScreen), matchesGoldenFile('goldens/team_5_kicked.png'));

    await tester.pumpWidget(_app(Scaffold(body: Padding(
      padding: const EdgeInsets.all(12),
      child: Align(alignment: Alignment.topCenter, child: TeamDoorCard(world: world, onOpen: () {})),
    ))));
    await tester.pumpAndSettle();
    await expectLater(find.byType(TeamDoorCard), matchesGoldenFile('goldens/team_0_home.png'));
  }, skip: !_look);

  testWidgets('the way in, on home', (tester) async {
    tester.view.devicePixelRatio = 1.5;
    tester.view.physicalSize = const Size(412 * 1.5, 320 * 1.5);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(Scaffold(body: Padding(
      padding: const EdgeInsets.all(12),
      child: ShopDoorCard(world: _world, onOpen: () {}),
    ))));
    await tester.pumpAndSettle();
    await expectLater(find.byType(ShopDoorCard), matchesGoldenFile('goldens/home_card.png'));
  }, skip: !_look);
}
