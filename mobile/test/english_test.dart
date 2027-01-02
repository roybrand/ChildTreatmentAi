// English in practice: a text to read, whole sentences to choose from, and the help. With LOOK and ENGLISH_SETS
// (a folder of sets made by the server's own code) it also saves pictures, to look at and not to compare.
import 'dart:convert';
import 'dart:io';

import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/games/help_ladder.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/screens/practice_screen.dart';
import 'package:child_treatment/strings.dart';
import 'package:child_treatment/widgets/listen_panel.dart';
import 'package:child_treatment/widgets/passage.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:child_treatment/widgets/speaker.dart';
import 'package:child_treatment/widgets/supports.dart';
import 'package:child_treatment/widgets/write_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _text = 'Tom has a new kite. It is red and yellow. He goes to the beach with his father. The wind is strong.';
final _sets = Platform.environment['LOOK'] == null ? null : Platform.environment['ENGLISH_SETS'];

final _own = {
  'questions': [
    {'id': 'en5-read-stories:0', 'text': 'קוראים את הטקסט ועונים על השאלה שבסופו.', 'math': '$_text\n\nWho goes with Tom?', 'choices': ['his father', 'his friend', 'his mother']},
    {'id': 'en7-going-to:3:k1', 'text': 'איך אומרים באנגלית: הם לא הולכים לשחק מחר.', 'choices': ["They aren't going to play tomorrow.", "They don't going to play tomorrow.", "They aren't going play tomorrow."]},
  ],
  'check': {
    'same': true,
    'answer': '0',
    'steps': [
      {'text': 'בטקסט כתוב:', 'math': 'He goes to the beach with his father.'},
      {'text': 'with הוא עם.'},
    ],
  },
  'help': {
    'ask': {'text': 'קוראים את הטקסט ועונים על השאלה שבסופו.', 'math': '$_text\n\nWho goes with Tom?'},
    'more': [
      {'text': 'קוראים את הטקסט ועונים על השאלה שבסופו.', 'math': '$_text\n\nWhat color is the kite?'},
      {'text': 'בטקסט כתוב:', 'math': 'It is red and yellow.'},
    ],
    'similar': {'id': 'en5-read-stories:3', 'text': 'קוראים את הטקסט ועונים על השאלה שבסופו.', 'math': '$_text\n\nWhere do they go?', 'choices': ['to the beach', 'to school', 'to the park']},
  },
};

Future<void> _open(WidgetTester tester, Map<String, dynamic> set, String id, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final api = ApiClient(
    baseUrl: 'http://test',
    tokens: MemoryTokenStore(),
    httpClient: MockClient((request) async {
      final path = request.url.path;
      final Object body = path.contains('/practice/help/')
          ? set['help'] as Object
          : path.endsWith('/practice/check')
              ? set['check'] as Object? ?? (set['checks'] as Map)[(jsonDecode(request.body) as Map)['questionId']] as Object
              : path.endsWith('/practice/$id')
                  ? set['questions'] as Object
                  : const <Object>[];
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }),
  );
  final theme = appTheme(Look.current);
  await tester.pumpWidget(MaterialApp(
    key: UniqueKey(),
    debugShowCheckedModeBanner: false,
    locale: const Locale('he'),
    supportedLocales: const [Locale('he')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _sets == null ? theme : theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Look', fontFamilyFallback: ['LookEmoji'])),
    home: QuestionsScreen(
      api: api,
      child: Child.fromJson({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2014, 'age': 12, 'mode': 'Teen', 'grade': 7}),
      world: null,
      subtopic: Subtopic.fromJson({'id': id, 'title': 'סיפורים קצרים', 'generator': 'more'}),
    ),
  ));
  await _wait(tester);
}

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    Scene.animate = false;
    Sfx.muted = true;
    if (_sets == null) {
      return;
    }
    for (final (family, files) in [
      ('Look', ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']),
      ('LookEmoji', ['C:/Windows/Fonts/seguiemj.ttf']),
      ('Fredoka', ['assets/fonts/play/Fredoka.ttf']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(File(file).readAsBytes().then((b) => ByteData.view(b.buffer)));
      }
      await loader.load();
    }
  });

  // The screen is narrow as a small phone, and long, so that everything on the page is built and can be found.
  testWidgets('a text is read from the left with its question under it, and its help holds the text too', (tester) async {
    await _open(tester, _own, 'en5-read-stories', const Size(320, 1800));
    expect(find.byType(Passage), findsOneWidget);
    expect(tester.widget<Text>(find.text(_text)).textAlign, TextAlign.left);
    expect(find.text('Who goes with Tom?'), findsOneWidget);
    await tester.tap(find.text(Strings.practiceShowHow));
    await _wait(tester);
    expect(hasHelp('en5-read-stories:0'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('whole sentences to choose from stand one under another, and none is cut on a small phone', (tester) async {
    await _open(tester, {..._own, 'questions': [(_own['questions']! as List)[1]]}, 'en7-going-to', const Size(320, 1800));
    for (var i = 0; i < 3; i++) {
      final text = find.descendant(of: find.byKey(ValueKey('sentence-$i')), matching: find.byType(Text));
      await tester.ensureVisible(text);
      expect(tester.renderObject<RenderBox>(text).size.width, lessThanOrEqualTo(300));
      expect(tester.widget<Text>(text).maxLines, isNull);
    }
    await tester.tap(find.byKey(const ValueKey('sentence-0')));
    await _wait(tester);
    expect(find.text(Strings.practiceSame), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('what is heard is written where there is no English voice, and the help holds it too', (tester) async {
    const heard = 'Anna: Is it big?\nTom: No. It is small.';
    await _open(tester, {
      ..._own,
      'questions': [
        {'id': 'en4-listen-talks:0', 'text': 'מקשיבים, ועונים על השאלה.', 'math': 'Is it big?', 'heard': heard, 'choices': ['No', 'Yes', 'It is red']},
      ],
      'help': {..._own['help']! as Map, 'heard': heard},
    }, 'en4-listen-talks', const Size(320, 1800));
    expect(find.byType(ListenPanel), findsOneWidget);
    // The tests have no voice.
    expect(find.text(Strings.listenNoVoice), findsOneWidget);
    expect(tester.widget<Text>(find.text(heard)).textAlign, TextAlign.left);
    await tester.tap(find.text(Strings.practiceShowHow));
    await _wait(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the words of what is heard wait until they are asked for', (tester) async {
    ListenPanel.voiceInTest = true;
    addTearDown(() => ListenPanel.voiceInTest = null);
    Widget panel(String heard) => MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 280, child: ListenPanel(heard)))));
    await tester.pumpWidget(panel('I have two books.'));
    expect(find.text('I have two books.'), findsNothing);
    await tester.tap(find.text(Strings.listenPlay));
    await tester.pump();
    expect(find.text(Strings.listenAgain), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('listen-slow')));
    await tester.tap(find.byKey(const ValueKey('listen-words')));
    await tester.pump();
    expect(find.text('I have two books.'), findsOneWidget);
    // The words of the next question wait again.
    await tester.pumpWidget(panel('It is red.'));
    expect(find.text('It is red.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sentence is put together from its words, and a word goes back with a touch', (tester) async {
    final sent = <String>[];
    Widget box({bool solved = false}) => MaterialApp(
          locale: const Locale('he'),
          supportedLocales: const [Locale('he')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: SizedBox(
              width: 300,
              child: WriteBox(task: const WriteTask(kind: 'words', pieces: ['dog.', 'has', 'I', 'have', 'a'], before: 'My pet'), solved: solved, onSubmit: sent.add),
            ),
          ),
        );
    await tester.pumpWidget(box());
    expect(find.text('My pet'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('write-check'))).onPressed, isNull);
    for (final i in [2, 1, 4, 0]) {
      await tester.tap(find.byKey(ValueKey('write-piece-$i')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('write-check')));
    await tester.tap(find.byKey(const ValueKey('write-placed-1')));
    await tester.pump();
    expect(find.byKey(const ValueKey('write-placed-3')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('write-check')));
    expect(sent, ['I has a dog.', 'I a dog.']);
    // English is laid from the left.
    expect(tester.getCenter(find.byKey(const ValueKey('write-placed-0'))).dx, lessThan(tester.getCenter(find.byKey(const ValueKey('write-placed-1'))).dx));
    await tester.pumpWidget(box(solved: true));
    expect(find.byKey(const ValueKey('write-check')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a word is typed, or put together from letters by a learner who chose not to type', (tester) async {
    final sent = <String>[];
    Widget box(Key key) => MaterialApp(home: Scaffold(body: WriteBox(key: key, task: const WriteTask(kind: 'letters', pieces: ['t', 'c', 'a'], typed: true), onSubmit: sent.add)));
    await tester.pumpWidget(box(const ValueKey(1)));
    await tester.enterText(find.byKey(const ValueKey('write-type')), ' cat ');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('write-check')));
    final before = Support.current.value;
    addTearDown(() => Support.current.value = before);
    Support.current.value = {Support.chooseAnswers};
    await tester.pumpWidget(box(const ValueKey(2)));
    expect(find.byKey(const ValueKey('write-type')), findsNothing);
    for (final i in [1, 2, 0]) {
      await tester.tap(find.byKey(ValueKey('write-piece-$i')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('write-check')));
    expect(sent, ['cat', 'cat']);
  });

  test('a conversation is said sentence by sentence, in two voices, without the names', () {
    expect(heardParts('Anna: Hi, Tom! Is it big?\nTom: No. It is small.\nAnna: OK.'), [
      (text: 'Hi, Tom!', voice: 1),
      (text: 'Is it big?', voice: 1),
      (text: 'No.', voice: 0),
      (text: 'It is small.', voice: 0),
      (text: 'OK.', voice: 1),
    ]);
    expect(heardParts('Good morning, class! Today is Monday.'), [(text: 'Good morning, class!', voice: 0), (text: 'Today is Monday.', voice: 0)]);
  });

  testWidgets('what is written is sent to be checked, and the answer box of numbers is gone', (tester) async {
    await _open(tester, {
      ..._own,
      'questions': [
        {'id': 'en4-write-sentences:0', 'text': 'איך כותבים באנגלית: יש לי כלב.', 'write': {'kind': 'words', 'pieces': ['dog.', 'I', 'a', 'have', 'has']}},
      ],
    }, 'en4-write-sentences', const Size(320, 1800));
    expect(find.byType(TextField), findsNothing);
    expect(find.text(Strings.practiceCheck), findsOneWidget);
    for (final i in [1, 3, 2, 0]) {
      await tester.tap(find.byKey(ValueKey('write-piece-$i')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('write-check')));
    await _wait(tester);
    expect(find.text(Strings.practiceSame), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a word with a missing letter is not said, and a sentence with a missing word is', () {
    expect(spokenLine('איזו אות חסרה?', 'do_', english: true), hasLength(1));
    expect(spokenLine('איזו אות חסרה?', 'A _ C', english: true), hasLength(1));
    expect(spokenLine('', 'I ___ a book.', english: true).single.text, 'I blank a book.');
  });

  testWidgets('how English looks on a phone', skip: _sets == null, (tester) async {
    ListenPanel.voiceInTest = true;
    addTearDown(() => ListenPanel.voiceInTest = null);
    for (final file in Directory(_sets!).listSync().whereType<File>().where((f) => f.path.endsWith('.json') && f.uri.pathSegments.last.startsWith('en'))) {
      final id = file.uri.pathSegments.last.replaceAll('.json', '');
      final set = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      for (var i = 0; i < 3; i++) {
        await _open(tester, {...set, 'questions': (set['questions'] as List).sublist(i)}, id, const Size(360, 900));
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('look/goldens/english_${id}_$i.png'));
      }
      tester.element(find.byType(QuestionsScreen));
      showHelp(tester.element(find.byType(Scaffold).first), api: tester.widget<QuestionsScreen>(find.byType(QuestionsScreen)).api, questionId: ((set['questions'] as List).first as Map)['id'] as String);
      await _wait(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('look/goldens/english_${id}_help.png'));
      Navigator.of(tester.element(find.byType(Dialog))).pop();
      await _wait(tester);
    }
  });
}
