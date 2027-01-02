import 'dart:convert';
import 'dart:math' as math;

import 'package:child_treatment/home/class_tree.dart';
import 'package:child_treatment/home/look.dart';
import 'package:child_treatment/games/explain_dialogue.dart';
import 'package:child_treatment/games/help_ladder.dart';
import 'package:child_treatment/games/lab_art.dart';
import 'package:child_treatment/games/nail_art.dart';
import 'package:child_treatment/games/sport_art.dart';
import 'package:child_treatment/quest/quest_screen.dart';
import 'package:child_treatment/screens/arena_screen.dart';
import 'package:child_treatment/screens/lab_screen.dart';
import 'package:child_treatment/screens/nail_studio_screen.dart';
import 'package:child_treatment/api/models.dart';
import 'package:child_treatment/games/shot_game.dart';
import 'package:child_treatment/games/story_game.dart';
import 'package:child_treatment/widgets/cartoon.dart';
import 'package:child_treatment/api/api_client.dart';
import 'package:child_treatment/api/token_store.dart';
import 'package:child_treatment/app_state.dart';
import 'package:child_treatment/games/towers_game.dart';
import 'package:child_treatment/learning/glossary.dart';
import 'package:child_treatment/main.dart';
import 'package:child_treatment/screens/crisis_screen.dart';
import 'package:child_treatment/screens/episode_screen.dart';
import 'package:child_treatment/screens/lessons_screen.dart';
import 'package:child_treatment/screens/parent_screen.dart';
import 'package:child_treatment/screens/shop_screen.dart';
import 'package:child_treatment/screens/practice_screen.dart';
import 'package:child_treatment/screens/supports_screen.dart';
import 'package:child_treatment/sky/sky_screen.dart';
import 'package:child_treatment/strings.dart';
import 'package:child_treatment/widgets/calm_break.dart';
import 'package:child_treatment/widgets/reading_text.dart';
import 'package:child_treatment/widgets/reading_now.dart';
import 'package:child_treatment/widgets/scene.dart';
import 'package:child_treatment/widgets/sfx.dart';
import 'package:child_treatment/widgets/speaker.dart';
import 'package:child_treatment/widgets/supports.dart';
import 'package:child_treatment/widgets/trail.dart';
import 'package:child_treatment/widgets/visuals.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A small stand-in for the server, enough to walk through the app.
/// What is learned in the two games, by subject. When null the server has none, and the games are played freely.
Map<String, dynamic>? plays;

/// A line with a "?" on what is looked for, for the questions of the studio when it is set.
Map<String, dynamic>? studioPicture;
const _line = {'kind': 'figure', 'numbers': [1, 0, 0, 0, 1000, 0, 2, 500, 100, 0, 1], 'labels': ['?'], 'caption': 'ציור: קו.', 'at': 0, 'frames': 1};
final askedPlays = <String>[];

Map<String, dynamic> _times(int a, int b, {bool count = false}) => {
      'text': 'חשבו.',
      'math': '$a·$b',
      'answers': [
        if (count)
          for (var n = 1; n <= 5; n++) {'text': '$n', 'right': n == a * b, if (n != a * b) 'hint': 'רמז על $n'}
        else ...[
          {'text': '${a + b}', 'right': false, 'hint': 'נראה שהמספרים חוברו.'},
          {'text': '${a * b}', 'right': true},
          {'text': '${a * b + b}', 'right': false, 'hint': 'זו קבוצה אחת יותר.'},
        ],
      ],
      'steps': [
        {'text': 'לוקחים $a קבוצות של $b.'},
        {'text': 'מחברים.', 'math': '$a·$b = ${a * b}'},
      ],
      'visual': {'kind': 'rows', 'numbers': [a, b]},
    };

Map<String, dynamic> timesSet({bool count = false}) => {
      'subject': 'math',
      'subtopicId': 'g3-times',
      'title': 'לוח הכפל',
      'teach': {'text': 'חשבו.', 'math': '2·6', 'steps': _times(2, 6)['steps'], 'visual': {'kind': 'rows', 'numbers': [2, 6]}, 'words': false},
      'rounds': count ? [_times(1, 3, count: true), _times(2, 2, count: true)] : [_times(3, 7), _times(6, 8), _times(4, 5)],
      'easier': count ? <dynamic>[] : [_times(2, 5)],
    };

const _fingers = [
  {'text': 'אגודל', 'math': 'thumb'}, {'text': 'אצבע מורה', 'math': 'index finger'}, {'text': 'אמה', 'math': 'middle finger'}, //
  {'text': 'קמיצה', 'math': 'ring finger'}, {'text': 'זרת', 'math': 'little finger'},
];

/// A set of the lab: three ingredients, of 6, 8 and 5, make one thing.
Map<String, dynamic> labSet({bool english = false}) {
  Map<String, dynamic> round(int groups, int each) => {
        'text': 'בכל בקבוקון יש $each טיפות דבש. כמה טיפות צריך ל-$groups בקבוקונים?',
        'math': null,
        'answers': [
          {'text': '${groups * each}', 'right': true},
          {'text': '${groups + each}', 'right': false, 'hint': 'נראה שהמספרים חוברו.'},
        ],
        'steps': [{'text': 'ביחד:', 'math': '$groups·$each = ${groups * each}'}],
        'pours': [{'item': 0, 'amount': groups * each}],
        'most': 20,
        'hint': 'אותו מספר חוזר שוב ושוב.',
      };
  const recipe = "Don't add rose. Add two drops of mint and one drop of honey.";
  return {
    'subject': english ? 'english' : 'math',
    'subtopicId': english ? null : 'g3-times',
    'title': 'לוח הכפל',
    'teach': {'text': 'דוגמה', 'steps': [{'text': 'נענע', 'math': 'mint'}], 'words': english, 'answer': english ? null : 'mint'},
    'rounds': english
        ? [
            {
              'text': 'קוראים את המתכון, ומטפטפים.',
              'math': recipe,
              'answers': <dynamic>[],
              'steps': [{'text': 'מוסיפים 2 טיפות נענע וטיפה אחת דבש.', 'math': recipe}],
              'pours': [{'item': 2, 'amount': 2, 'hint': 'two drops = 2 טיפות'}, {'item': 0, 'amount': 1, 'hint': 'one drop = טיפה אחת'}],
              'most': 12,
            },
          ]
        : [round(2, 3), round(2, 4), round(2, 6)],
    'easier': <dynamic>[],
    'shelf': english ? [0, 2, 3, 4] : null,
  };
}

Map<String, dynamic> orderSet() => {
      'subject': 'english',
      'subtopicId': null,
      'title': 'אצבעות וצבעים באנגלית',
      'teach': {'text': 'אלה המילים של ההזמנות.', 'steps': [..._fingers, {'text': 'אדום', 'math': 'red'}], 'words': true},
      'rounds': [
        {
          'text': 'קוראים את ההזמנה, וצובעים.',
          'math': 'Paint the ring finger and the thumb red.',
          'answers': <dynamic>[],
          'steps': [{'text': 'צובעים את הקמיצה ואת האגודל באדום.', 'math': 'Paint the ring finger and the thumb red.'}],
          'targets': [
            {'nail': 3, 'colors': [0], 'hint': 'red = אדום'},
            {'nail': 0, 'colors': [0], 'hint': 'red = אדום'},
          ],
        },
      ],
      'easier': <dynamic>[],
      'nails': _fingers,
    };

class FakeServer {
  bool consented = false;
  final children = <Map<String, dynamic>>[];
  final coachMessages = <String>[];
  final profileItems = <Map<String, dynamic>>[];
  int lessonStep = 0;
  final practiceResults = <bool>[];

  /// How each question on the words of the world went.
  final wordResults = <bool>[];

  /// The supports saved for the child, and how many questions each practice set asked for.
  List<String> supports = [];
  final setSizes = <int>[];

  /// When true, the first practice question also comes with its balance game.
  bool withGame = false;

  /// When true, the solution of a practice question has two steps.
  bool twoSteps = false;

  /// When true, the practice question comes with a drawing.
  bool drawn = false;

  /// How many things the learner's place holds, and how each episode step went: its sub-topic, and got it.
  int built = 0;
  final episodeResults = <(String, bool)>[];

  /// An episode as the server makes it: a balance of 2 boxes and 3 against 11, towers 2, 6, 4, and a notebook.
  final episode = {
    'id': 'big-order',
    'title': 'הזמנה גדולה בסטודיו ללק',
    'intro': 'יש לנו הזמנה גדולה! עוזרים לי?',
    'outro': 'ההזמנה יצאה בזמן! תודה על העזרה.',
    'item': {'emoji': '💅', 'name': 'לק'},
    'steps': [
      {
        'kind': 'balance',
        'subtopicId': 'g7-equations-solve',
        'say': 'על המאזניים: 2 קופסאות זהות ועוד 3 יחידות, מול 11 יחידות.',
        'question': {
          'id': 'ep-balance:1:e',
          'text': 'כמה בכל קופסה?',
          'math': '2·x + 3 = 11',
          'game': {
            'kind': 'balance',
            'numbers': [2, 3, 11],
          },
        },
        'answers': ['3', '4', '5'],
      },
      {
        'kind': 'towers',
        'subtopicId': 'g6-data-mean',
        'say': 'מזיזים קוביות עד שכל המגדלים באותו גובה.',
        'question': {
          'id': 'ep-towers:1:e',
          'text': 'מה הממוצע?',
          'math': null,
          'game': {
            'kind': 'towers',
            'numbers': [2, 6, 4],
          },
        },
        'answers': ['3', '4', '5'],
      },
      {
        'kind': 'notebook',
        'subtopicId': 'g7-equations-solve',
        'say': 'וכך זה נראה במחברת. מהו x?',
        'question': {
          'id': 'ep-notebook:1:e',
          'text': 'פתרו את המשוואה. מהו x?',
          'math': '3·x + 1 = 7',
          'game': {
            'kind': 'balance',
            'numbers': [3, 1, 7],
          },
        },
        'answers': ['1', '2', '3'],
      },
    ],
  };

  /// A day in the shop, as the server makes it: a customer who buys, and a question of the shop itself.
  final shopDay = <String, dynamic>{
    'id': 'shop-day',
    'place': 'סטודיו ללק',
    'products': [
      {'emoji': '💄', 'name': 'שפתון'},
      {'emoji': '💅', 'name': 'לק'},
    ],
    'customers': [
      {
        'kind': 'buy',
        'asker': 'customer',
        'face': '👩',
        'says': 'אפשר 3 כאלה 💄? כל יחידה עולה 7 שקלים. כמה לשלם?',
        'subtopicId': 'g3-times',
        'question': {'id': 'shop-buy:1:e', 'text': 'חשבו.', 'math': '3·7', 'options': ['20', '21', '22']},
        'product': {'emoji': '💄', 'name': 'שפתון'},
        'carry': 3,
        'paid': 21,
        'thanks': 'תודה רבה! 💖',
      },
      {
        'kind': 'shop-question',
        'asker': 'helper',
        'face': '🧑',
        'says': 'בסטודיו: בקופה 10 שקלים. נכנסו 2 הזמנות של 3 שקלים. כמה בקופה עכשיו?',
        'subtopicId': 'g5-natural-order',
        'question': {'id': 'shop-q:2', 'text': 'חשבו.', 'math': '10 + 2·3'},
        'product': {'emoji': '💅', 'name': 'לק'},
        'carry': 0,
        'paid': 0,
        'thanks': 'מושלם, תודה!',
      },
    ],
  };

  /// The learner's class in the shop, its topics, and what each day opened was about.
  int shopGrade = 9;
  final shopTopics = [
    {'id': 'g7-equations', 'symbol': '⚖️', 'title': 'משוואות', 'inShop': 'למצוא מספר שלא כתוב על התג'},
    {'id': 'g7-signed', 'symbol': '🌡️', 'title': 'מספרים שליליים', 'inShop': 'קירור, חובות וירידות'},
  ];
  final askedTopics = <String?>[];

  /// Where the learner put the things they earned.
  List<Map<String, dynamic>> places = [];

  /// Days of one story to act out, with four requests.
  List<Map<String, String>> shopStories = [];
  Map<String, dynamic> storyDay(String topic) {
    final groups = topic == 'story-groups';
    return {
      'id': 'shop-day',
      'place': 'סטודיו',
      'products': [{'emoji': '💄', 'name': ''}],
      'customers': [
        for (final (i, n) in (groups ? [[2, 3], [3, 2], [2, 4], [4, 2]] : [[6, 2], [5, 2], [7, 3], [8, 5]]).indexed)
          {
            'kind': topic,
            'asker': 'customer',
            'face': '👩',
            'says': groups ? 'יש ${n[0]} שקיות. בכל שקית ${n[1]} 💄. כמה 💄 ביחד?' : 'על המדף ${n[0]} 💄. קונים ${n[1]}. כמה 💄 נשארו על המדף?',
            'subtopicId': 'g3-times',
            'question': {'id': 'shop-story:$i:${groups ? n[0] * n[1] : n[0] - n[1]}', 'text': '', 'math': ''},
            'product': {'emoji': '💄', 'name': ''},
            'carry': 4,
            'paid': 0,
            'thanks': 'תודה!',
            'story': {
              'kind': groups ? 'groups' : 'left',
              'numbers': n,
              'item': '💄',
              'holder': groups ? '🛍️' : '🧺',
              'lines': groups
                  ? ['יש ${n[0]} שקיות.', 'בכל שקית ${n[1]} 💄.', 'כמה 💄 ביחד?']
                  : ['על המדף ${n[0]} 💄.', 'קונים ${n[1]}.', 'כמה 💄 נשארו על המדף?'],
              'math': groups ? '${n[0]}·${n[1]}' : '${n[0]} − ${n[1]}',
            },
          },
      ],
    };
  }

  /// A day with the team, in grade 7: someone asks with letters, and then the kick.
  final teamTopics = [
    {'id': 'g7-angles', 'symbol': '📐', 'title': 'זוויות', 'inShop': 'בעיטות, מסירות ועמודים'},
  ];
  final teamDay = <String, dynamic>{
    'id': 'team-day',
    'place': 'הקבוצה',
    'products': [
      {'emoji': '🏀', 'name': ''},
    ],
    'customers': [
      {
        'kind': 'tq-tickets',
        'asker': 'customer',
        'face': '👩',
        'says': 'שילמתי 26 שקלים: על 3 כרטיסים למשחק, ועוד 5 שקלים על חניה. כמה עלה כל כרטיס?',
        'subtopicId': 'g3-times',
        'question': {'id': 'shop-buy:1:e', 'text': 'פתרו.', 'math': '3·x + 5 = 26'},
        'product': {'emoji': '🏀', 'name': ''},
        'carry': 0,
        'paid': 0,
        'thanks': 'תודה!',
        'meaning': 'x הוא המחיר של כל כרטיס.',
      },
      {
        'kind': 'ta-shot',
        'asker': 'helper',
        'face': '🧑',
        'says': 'הבעיטה המסכמת! הזווית בצד הימני של הקו היא 55°. בת כמה מעלות הזווית בצד השמאלי?',
        'subtopicId': 'g7-angles-adjacent',
        'question': {
          'id': 'shop-shot:1',
          'text': 'זווית',
          'game': {'kind': 'aim', 'numbers': [55]},
        },
        'product': {'emoji': '🏀', 'name': ''},
        'carry': 0,
        'paid': 0,
        'thanks': 'כל הכבוד!',
      },
    ],
  };
  final daysDone = <String>[];
  final album = <Map<String, dynamic>>[];
  final cards = <Map<String, dynamic>>[];
  final labShelf = <Map<String, dynamic>>[];

  /// How each request in the shop went: its sub-topic, and got it.
  final shopResults = <(String, bool)>[];

  /// When true, practice on the first sub-topic hands out three questions instead of one.
  bool longSet = false;

  /// The sub-topics that come back today for review.
  List<String> review = [];

  /// How each question of the search for where to start went, and what the search was last sent.
  final probeResults = <bool>[];

  /// Whether the parent coaching side is switched on. The real server has it off.
  bool coaching = true;
  Map<String, dynamic> coachReply = {'kind': 'Reply', 'text': 'תשובת המאמן', 'contacts': <dynamic>[]};

  http.Client get client => MockClient(_handle);

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path;
    final sent = request.body.isEmpty ? null : jsonDecode(request.body);
    final body = sent is Map<String, dynamic> ? sent : null;

    if (path == '/auth/register') {
      return _json(200, null);
    }
    if (path == '/auth/login') {
      return _json(200, {'accessToken': 'a', 'refreshToken': 'r'});
    }
    if (path == '/api/features') {
      return _json(200, {
        'familyCoaching': coaching,
        'profileSections': coaching
            ? profileSections
            : ['StrengthsAndInterests', 'WhatCalms', 'LearningPicture', 'WhatHasWorked'],
      });
    }
    if (request.headers['Authorization'] != 'Bearer a') {
      return _json(401, null);
    }
    if (path == '/api/family/consent') {
      consented = true;
      return _json(200, {});
    }
    if (!consented) {
      return _json(409, {'title': 'consent_required'});
    }
    if (path.endsWith('/supports') && request.method == 'PUT') {
      supports = (body!['supports'] as List<dynamic>).cast<String>().toList();
      final child = {...children.first, 'supports': supports};
      children[0] = child;
      return _json(200, child);
    }
    if (path == '/api/children' && request.method == 'GET') {
      return _json(200, children);
    }
    if (path == '/api/children' && request.method == 'POST') {
      children.add({'id': 'c1', 'nickname': body!['nickname'], 'birthYear': body['birthYear'], 'age': 15, 'mode': 'Teen'});
      return _json(201, children.last);
    }
    if (path.endsWith('/coach/messages') && request.method == 'POST') {
      coachMessages.add(body!['text'] as String);
      return _json(200, coachReply);
    }
    if (path == '/api/curriculum') {
      return _json(200, [
        {
          'subject': 'english',
          'grades': [
            {
              'grade': 7,
              'name': 'כיתה ז',
              'topics': [
                {
                  'title': 'Present Simple',
                  'domain': 'grammar',
                  'subtopics': [
                    {'id': 'e1', 'title': 'am, is, are', 'generator': 'en-to-be'},
                  ],
                },
              ],
            },
          ],
        },
        {
          'subject': 'mathematics',
        'grades': [
          {
            'grade': 6,
            'name': 'כיתה ו',
            'topics': [
              {
                'title': 'כפל וחילוק',
                'domain': 'number',
                'subtopics': [
                  {'id': 's0', 'title': 'לוח הכפל', 'generator': 'times-table'},
                ],
              },
            ],
          },
          {
            'grade': 7,
            'name': 'כיתה ז',
            'topics': [
              {
                'title': 'פתרון משוואות ושאלות מילוליות',
                'domain': 'algebra',
                'subtopics': [
                  {'id': 's1', 'title': 'פתרון משוואות', 'generator': 'linear-equation', 'requires': ['s0']},
                  {'id': 's2', 'title': 'שאלות מילוליות', 'generator': null},
                  {'id': 's3', 'title': 'שברים שווים', 'generator': null, 'lesson': 'fractions-mixer-1'},
                ],
              },
            ],
          },
        ],
        },
      ].reversed.toList());
    }
    if (path.endsWith('/world-guide')) {
      // The second circle opens once a word was got.
      final open = wordResults.contains(true) ? 2 : 1;
      return _json(200, {
        'people': [
          {'name': 'מיכל', 'role': 'לקוחה קבועה', 'emoji': '👩'},
          {'name': 'עומר', 'role': 'השליח', 'emoji': '🧑'},
        ],
        'words': [
          {'en': 'lipstick', 'he': 'שפתון', 'emoji': '💄', 'sentence': 'The lipstick is on the table.', 'circle': 1},
          {'en': 'mirror', 'he': 'מראה', 'emoji': '🪞', 'sentence': 'The mirror is on the wall.', 'circle': 1},
          if (open == 2)
            {'en': 'shop', 'he': 'חנות', 'emoji': '🏪', 'sentence': 'The shop is open today.', 'circle': 2},
        ],
        'openCircle': open,
      });
    }
    if (path.endsWith('/words/check')) {
      return _json(200, {
        'same': body!['answer'] == '1',
        'answer': 'lipstick',
        'steps': [
          {'text': '💄  שפתון', 'math': 'lipstick'},
        ],
      });
    }
    if (path.endsWith('/words/1')) {
      return _json(200, [
        {'id': 'en-words-1:7', 'text': 'איך אומרים את זה באנגלית?', 'math': '💄', 'choices': ['mirror', 'lipstick', 'brush']},
      ]);
    }
    if (path.endsWith('/practice/en-words-1/result')) {
      wordResults.add(body!['gotIt'] as bool);
      return _json(204, null);
    }
    if (path.endsWith('/episode') && request.method == 'GET') {
      return _json(200, episode);
    }
    if (path.endsWith('/episode/big-order/done')) {
      built++;
      return _json(200, {'built': built});
    }
    if (path.endsWith('/place')) {
      return _json(200, {'built': built});
    }
    if (path.endsWith('/practice/g7-equations-solve/result') || path.endsWith('/practice/g6-data-mean/result')) {
      episodeResults.add((path.split('/')[5], body!['gotIt'] as bool));
      return _json(204, null);
    }
    if (path.endsWith('/shop/topics')) {
      return _json(200, {'grade': shopGrade, 'gradeName': 'כיתה ז', 'topics': shopGrade == 7 ? shopTopics : <dynamic>[], 'stories': shopStories});
    }
    if (path.endsWith('/grade') && request.method == 'PUT') {
      shopGrade = body!['grade'] as int;
      return _json(200, {...children.first, 'grade': shopGrade});
    }
    if (path.endsWith('/shop') && request.method == 'GET') {
      askedTopics.add(request.url.queryParameters['topic']);
      if (request.url.queryParameters['topic']?.startsWith('story-') ?? false) {
        return _json(200, storyDay(request.url.queryParameters['topic']!));
      }
      return _json(200, shopDay);
    }
    if (path.endsWith('/team/topics')) {
      return _json(200, {'grade': shopGrade, 'gradeName': 'כיתה ז', 'topics': shopGrade == 7 ? teamTopics : <dynamic>[]});
    }
    if (path.endsWith('/team') && request.method == 'GET') {
      askedTopics.add('team:${request.url.queryParameters['topic']}');
      return _json(200, teamDay);
    }
    if (path.contains('/play/') && plays != null) {
      askedPlays.add('${path.split('/').last}:${request.url.queryParameters['subject']}:${request.url.queryParameters['not']}');
      if (request.url.queryParameters['before'] case final before?) {
        askedPlays.add('before:$before');
      }
      return _json(200, plays![request.url.queryParameters['subject']]);
    }
    if (path.endsWith('/studio') || path.endsWith('/arena')) {
      return _json(200, {
        'id': path.endsWith('/arena') ? 'arena-day' : 'studio-day',
        'place': 'סטודיו',
        'products': [{'emoji': '💅', 'name': ''}],
        'customers': [
          for (final kind in ['st-drops', 'st-gems', 'st-lights'])
            {
              'kind': kind,
              'asker': 'helper',
              'face': '👩',
              'says': 'ממלאים 3 בקבוקים, ובכל בקבוק 7 כפיות נצנצים. כמה ביחד?',
              'subtopicId': 'g3-times',
              'question': {'id': 'shop-$kind:1', 'text': 'חשבו.', 'math': '3·7', 'options': ['20', '21', '22'], 'picture': studioPicture},
              'product': {'emoji': '💅', 'name': ''},
              'thanks': '',
            },
        ],
      });
    }
    if (path.endsWith('/studio/album')) {
      if (request.method == 'POST') {
        album.insert(0, body!);
        return _json(204, null);
      }
      return _json(200, album);
    }
    if (path.endsWith('/lab/shelf')) {
      if (request.method == 'POST') {
        labShelf.insert(0, body!);
        return _json(204, null);
      }
      return _json(200, labShelf);
    }
    if (path.endsWith('/arena/album')) {
      if (request.method == 'POST') {
        cards.insert(0, body!);
        return _json(204, null);
      }
      return _json(200, cards);
    }
    if (path.endsWith('/shop/places')) {
      if (request.method == 'PUT') {
        places = [for (final p in jsonDecode(request.body) as List) p as Map<String, dynamic>];
      }
      // As the server does: a thing with no place yet takes the first free one.
      return _json(200, [
        for (var i = 0; i < built; i++)
          places.where((p) => p['thing'] == i).firstOrNull ?? {'thing': i, 'spot': i < 4 ? 'counter' : 'cupboard'},
      ]);
    }
    if (path.endsWith('/episode/shop-day/done') || path.endsWith('/episode/team-day/done') ||
        path.endsWith('/episode/studio-day/done') || path.endsWith('/episode/arena-day/done')) {
      daysDone.add(path.split('/')[5]);
      built++;
      return _json(200, {'built': built});
    }
    if (path.endsWith('/practice/g3-times/result') ||
        path.endsWith('/practice/g5-natural-order/result') ||
        path.endsWith('/practice/g7-angles-adjacent/result')) {
      shopResults.add((path.split('/')[5], body!['gotIt'] as bool));
      return _json(204, null);
    }
    if (path == '/api/practice/check' && (body!['questionId'] as String).startsWith('shop-')) {
      const right = {'shop-buy:1:e': '21', 'shop-q:2': '16', 'shop-gift-lid:1': '15', 'shop-gift-box:1': '52', 'shop-shot:1': '125'};
      // A story's id says its answer: only this server is so careless.
      final id = body['questionId'] as String;
      final answer = id.startsWith('shop-story:') ? id.split(':')[2] : id.startsWith('shop-st-') ? '21' : right[id]!;
      return _json(200, {
        'same': body['answer'] == answer,
        'answer': answer,
        'steps': [
          {'text': 'כופלים את מספר היחידות במחיר של כל אחת.', 'math': '3·7 = 21'},
        ],
        'hint': body['answer'] == '10' ? 'נראה שהמספרים חוברו. בכפל לוקחים 3 קבוצות, ובכל אחת 7.' : null,
      });
    }
    if (path == '/api/practice/check' && (body!['questionId'] as String).startsWith('ep-')) {
      const right = {'ep-balance:1:e': '4', 'ep-towers:1:e': '4', 'ep-notebook:1:e': '2'};
      final answer = right[body['questionId']]!;
      return _json(200, {'same': body['answer'] == answer, 'answer': answer, 'steps': <dynamic>[]});
    }
    if (path.startsWith('/api/practice/help/')) {
      return _json(200, {
        'ask': {'text': 'חשבו.', 'math': '3·7'},
        'try': {
          'kind': 'grid',
          'numbers': [3],
          'task': 'הוסיפו שורות עד שיהיו 2.',
          'found': 'שתי שורות של 3 הן 6.',
          'start': 0,
          'goal': 2,
          'frames': [for (var i = 0; i < 4; i++) {'math': '3·$i = ${3 * i}', 'say': 'שורות: $i.'}],
        },
        'more': null,
        'small': {'text': 'כמה יש בשתי שורות?', 'math': null, 'answer': '6', 'options': ['5', '6', '7'], 'why': {'text': 'פעמיים אותה שורה.', 'math': '3 + 3 = 6'}},
        'similar': {'id': 'g3-times:9:e', 'text': 'חשבו.', 'math': '3·1', 'options': ['2', '3', '4']},
      });
    }
    if (path == '/api/practice/check') {
      return _json(200, {
        // The mathematics question is answered by 3. The English one by its second choice, 'is'.
        'same': body!['questionId'] == 'e1:1' ? body['answer'] == '1' : body['answer'] == '3',
        'answer': '3',
        'steps': [
          {'text': 'מחסרים 1 משני האגפים.', 'math': '2·x = 6'},
          if (twoSteps) {'text': 'מחלקים את שני האגפים ב-2.', 'math': 'x = 3'},
        ],
        'more': [
          {'text': 'אפשר גם לנסות מספרים.', 'math': '2·3 + 1 = 7'},
        ],
        // 6 is 2·x, the answer before dividing: a known mistake, with its hint.
        'hint': body['answer'] == '6' ? 'חצי מהדרך: זה 2·x. נשאר לחלק את שני האגפים ב-2.' : null,
      });
    }
    if (path.endsWith('/practice/e1')) {
      return _json(200, [
        {'id': 'e1:1', 'text': 'בחרו את המילה שמשלימה את המשפט.', 'math': 'She ___ happy.', 'choices': ['am', 'is', 'are']},
      ]);
    }
    if (path.endsWith('/practice/e1/result')) {
      return _json(204, null);
    }
    if (path.endsWith('/practice/s1/result')) {
      practiceResults.add(body!['gotIt'] as bool);
      // Practised today, so it waits for its next turn, as on the server.
      review.remove('s1');
      return _json(204, null);
    }
    if (path.endsWith('/review')) {
      return _json(200, [
        for (final id in review) {'subtopicId': id, 'stage': 1, 'dueOn': '2026-10-05'},
      ]);
    }
    if (path.endsWith('/practice/s0/result')) {
      probeResults.add(body!['gotIt'] as bool);
      return _json(204, null);
    }
    if (path.endsWith('/gap-probe')) {
      // Two questions on the one requirement. If either was missed, it is on the path.
      final answers = body!['answers'] as List<dynamic>;
      if (answers.length < 2) {
        return _json(200, {
          'done': false,
          'subtopic': 's0',
          'question': {'id': 's0:${answers.length + 1}', 'text': 'חשבו.', 'math': '6·7'},
          'path': <dynamic>[],
          'held': <dynamic>[],
          'asked': answers.length,
        });
      }
      final missed = answers.any((a) => (a as Map<String, dynamic>)['gotIt'] == false);
      return _json(200, {
        'done': true,
        'path': missed ? ['s0'] : <dynamic>[],
        'held': missed ? <dynamic>[] : ['s0'],
        'asked': answers.length,
      });
    }
    if (path.endsWith('/practice-progress')) {
      return _json(200, [
        if (practiceResults.isNotEmpty)
          {
            'subtopicId': 's1',
            'tried': practiceResults.length,
            'gotIt': practiceResults.where((g) => g).length,
            'comeBack': !practiceResults.last,
            'lastAt': '2026-10-04T09:00:00Z',
            'triedThisWeek': practiceResults.length,
            'gotItThisWeek': practiceResults.where((g) => g).length,
          },
      ]);
    }
    if (path.endsWith('/practice/s1')) {
      // An easy question is asked for after a miss. Its id carries the mark.
      final easy = request.url.queryParameters['easy'] == 'true';
      if (!easy) {
        setSizes.add(int.parse(request.url.queryParameters['count'] ?? '0'));
      }
      return _json(200, [
        easy
            ? {'id': 's1:2:e', 'text': 'פתרו את המשוואה. מהו x?', 'math': 'x + 1 = 4'}
            : {
                'id': 's1:1',
                'text': 'פתרו את המשוואה. מהו x?',
                'math': '2·x + 1 = 7',
                if (drawn) 'picture': {'kind': 'figure', 'numbers': [1, 0, 0, 0, 1000, 0, 2, 500, 100, 0, 1], 'labels': ['x = ?'], 'caption': 'ציור: קו.', 'at': 0, 'frames': 1},
                'options': ['2', '3', '4'],
                'method': ['מחסרים את המספר שבלי x משני האגפים.', 'מחלקים את שני האגפים במקדם של x.'],
                if (withGame)
                  'game': {
                    'kind': 'balance',
                    'numbers': [2, 1, 7],
                  },
              },
        if (!easy && longSet) ...[
          {'id': 's1:3', 'text': 'פתרו את המשוואה. מהו x?', 'math': '3·x + 1 = 10'},
          {'id': 's1:4', 'text': 'פתרו את המשוואה. מהו x?', 'math': '4·x + 1 = 13'},
          {'id': 's1:5', 'text': 'פתרו את המשוואה. מהו x?', 'math': '5·x + 1 = 16'},
        ],
      ]);
    }
    if (path.endsWith('/progress')) {
      lessonStep = body!['step'] as int;
      return _json(200, {});
    }
    if (path.contains('/lessons/')) {
      return _json(200, {
        'lessonId': 'fractions-mixer-1',
        'fromTutor': true,
        'stepReached': 0,
        'completed': false,
        'world': {
          'world': 'סטודיו ללק',
          'scene': 'יצרת גוון משלך.',
          'request': 'לקוחה רוצה בקבוק גדול.',
          'ingredientA': {'name': 'ורוד', 'color': '#E85D9A'},
          'ingredientB': {'name': 'לבן', 'color': '#FFFFFF'},
          'smallLabel': 'הבקבוק הקטן',
          'bigLabel': 'הבקבוק הגדול',
          'resultWord': 'הגוון',
          'whyNeeded': 'כדי להכין שוב את אותו דבר.',
        },
      });
    }
    if (path.endsWith('/profile/interview')) {
      return _json(200, {'opening': 'מה נועה אוהבת?', 'complete': false, 'messages': <dynamic>[]});
    }
    if (path.endsWith('/profile/interview/messages')) {
      profileItems.add({'id': 'p1', 'section': 'StrengthsAndInterests', 'text': 'נועה אוהבת לצייר', 'status': 'Suggested'});
      return _json(200, {
        'kind': 'Reply',
        'text': 'ומה מפחיד את נועה?',
        'contacts': <dynamic>[],
        'items': profileItems,
        'complete': false,
      });
    }
    if (path.contains('/profile-items/') && request.method == 'PATCH') {
      final item = profileItems.firstWhere((i) => path.endsWith('/${i['id']}'));
      item['status'] = body!['status'];
      return _json(200, item);
    }
    if (path.endsWith('/profile-items') && request.method == 'GET') {
      return _json(200, profileItems.where((i) => i['status'] != 'Rejected').toList());
    }
    if (path.endsWith('/summaries') && request.method == 'POST') {
      return _json(200, {
        'kind': 'Created',
        'text': null,
        'summary': {
          'id': 's1',
          'weekStart': '2026-09-27',
          'weekEnd': '2026-10-03',
          'content': {
            'whatHappened': 'נועה נרדמה לבד פעמיים',
            'patterns': [
              {'text': 'הבכי התקצר', 'basis': 'observed'},
              {'text': 'אולי העייפות משפיעה', 'basis': 'guess'},
            ],
            'whatWorked': ['המשפט התומך'],
            'proposal': 'להמשיך באותו צעד',
          },
          'logEntries': 4,
          'moodAverage': 2.8,
          'previousMoodAverage': 2.5,
          'createdAt': '2026-10-03T09:00:00Z',
        },
      });
    }
    if (request.method == 'GET') {
      return _json(200, <dynamic>[]);
    }
    return _json(404, null);
  }

  static http.Response _json(int status, Object? body) => http.Response.bytes(
        body == null ? const <int>[] : utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}

Future<FakeServer> pumpApp(
  WidgetTester tester, {
  bool signedIn = false,
  bool ready = false,
  Duration? idleTimeout,
  bool coaching = true,
  List<String> review = const [],
}) async {
  final server = FakeServer()
    ..coaching = coaching
    ..review = [...review];
  final tokens = MemoryTokenStore();
  if (signedIn || ready) {
    await tokens.write(const Tokens(access: 'a', refresh: 'r'));
  }
  if (ready) {
    server.consented = true;
    server.children.add({'id': 'c1', 'nickname': 'נועה', 'birthYear': 2011, 'age': 15, 'mode': 'Teen'});
  }

  final api = ApiClient(baseUrl: 'http://test', tokens: tokens, httpClient: server.client);
  await tester.pumpWidget(ChildTreatmentApp(state: AppState(api), idleTimeout: idleTimeout));
  await tester.pumpAndSettle();
  return server;
}

/// Goes through a door of the main page: 'mathematics', 'english' or 'games', from the tree or from inside another.
Future<void> enter(WidgetTester tester, String door) async {
  final found = find.byKey(ValueKey('door-$door'));
  final back = find.byKey(const ValueKey('back-to-tree'));
  if (found.evaluate().isEmpty && back.evaluate().isNotEmpty) {
    await tester.ensureVisible(back);
    await tester.pumpAndSettle();
    await tester.tap(back);
    await tester.pumpAndSettle();
  }
  if (found.evaluate().isNotEmpty) {
    await tester.ensureVisible(found);
    await tester.pumpAndSettle();
    await tester.tap(found);
    await tester.pumpAndSettle();
  }
}

void main() {
  // The drifting backdrop never ends, so a screen would never settle with it running.
  setUpAll(() {
    Scene.animate = false;
    // No sounds or buzzes in tests.
    Sfx.muted = true;
  });

  testWidgets('the app is laid out right to left', (tester) async {
    await pumpApp(tester);

    final context = tester.element(find.text(Strings.appTitle));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('the emergency contacts can be reached before signing in', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text(Strings.crisisButton));
    await tester.pumpAndSettle();

    expect(find.byType(CrisisScreen), findsOneWidget);
    for (final contact in crisisContacts) {
      expect(find.text(contact.name), findsOneWidget);
      expect(find.textContaining(contact.phone), findsOneWidget);
    }
  });

  testWidgets('a new parent registers, consents, adds a child and reaches the coach', (tester) async {
    final server = await pumpApp(tester);

    await tester.tap(find.text(Strings.switchToRegister));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).at(0), 'parent@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'a long password');
    await tester.tap(find.text(Strings.register));
    await tester.pumpAndSettle();

    // Consent comes before anything about a child, and cannot be skipped.
    expect(find.text(Strings.consentTitle), findsOneWidget);
    // The button sits below the consent points, so the list is scrolled to it first.
    await tester.scrollUntilVisible(find.widgetWithText(FilledButton, Strings.continueLabel), 200);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, Strings.continueLabel)).onPressed, isNull);
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.ensureVisible(find.text(Strings.continueLabel));
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();
    expect(server.consented, isTrue);

    expect(find.text(Strings.addChildTitle), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'נועה');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${DateTime.now().year - 15}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();

    expect(find.text('נועה'), findsOneWidget);
    expect(find.text(Strings.coachEmpty), findsOneWidget);
    expect(find.text(Strings.tabLog), findsOneWidget);
    expect(find.text(Strings.tabMap), findsOneWidget);
  });

  testWidgets('a message to the coach shows the reply', (tester) async {
    final server = await pumpApp(tester, ready: true);

    await tester.enterText(find.byType(TextField), 'מה עושים הערב?');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(server.coachMessages, ['מה עושים הערב?']);
    expect(find.text('מה עושים הערב?'), findsOneWidget);
    expect(find.text('תשובת המאמן'), findsOneWidget);
  });

  testWidgets('a crisis reply offers the emergency screen', (tester) async {
    final server = await pumpApp(tester, ready: true);
    server.coachReply = {'kind': 'Crisis', 'text': 'זה דורש איש מקצוע עכשיו', 'contacts': <dynamic>[]};

    await tester.enterText(find.byType(TextField), 'הודעה מדאיגה');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.crisisOpenScreen));
    await tester.pumpAndSettle();
    expect(find.byType(CrisisScreen), findsOneWidget);
  });

  testWidgets('a parent who has not consented is taken to the consent screen', (tester) async {
    await pumpApp(tester, signedIn: true);

    expect(find.text(Strings.consentTitle), findsOneWidget);
  });

  testWidgets('the interview shows what was written down, and accepting it puts it in the profile', (tester) async {
    final server = await pumpApp(tester, ready: true);

    await tester.tap(find.text(Strings.tabProfile));
    await tester.pumpAndSettle();
    expect(find.text(Strings.profileEmpty), findsOneWidget);

    await tester.tap(find.text(Strings.profileInterview));
    await tester.pumpAndSettle();
    expect(find.text('מה נועה אוהבת?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'היא אוהבת לצייר');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('ומה מפחיד את נועה?'), findsOneWidget);
    expect(find.text(Strings.profileWaiting), findsOneWidget);
    expect(find.text('נועה אוהבת לצייר'), findsOneWidget);

    await tester.tap(find.text(Strings.profileAccept));
    await tester.pumpAndSettle();
    expect(server.profileItems.single['status'], 'Confirmed');
    expect(find.text(Strings.profileWaiting), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('נועה אוהבת לצייר'), findsOneWidget);
    expect(find.text(Strings.profileSections['StrengthsAndInterests']!), findsOneWidget);
  });

  testWidgets('as a tutor the app opens on lessons, with no coaching tabs and no sections about conditions',
      (tester) async {
    await pumpApp(tester, ready: true, coaching: false);

    expect(find.text(Strings.tabHome), findsOneWidget);
    // The home page is in the learner's world: its name, on the welcome and on the shop, and a greeting by name.
    expect(find.textContaining('סטודיו ללק'), findsWidgets);
    expect(find.textContaining('נועה,'), findsOneWidget);
    expect(find.text(Strings.tabCoach), findsNothing);
    expect(find.text(Strings.tabLog), findsNothing);
    expect(find.text(Strings.tabMap), findsNothing);
    expect(find.text(Strings.tabSummary), findsNothing);

    await tester.tap(find.text(Strings.tabProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.profileAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text(Strings.profileSections['LearningPicture']!), findsWidgets);
    expect(find.text(Strings.profileSections['OtherConditions']!), findsNothing);
    expect(find.text(Strings.profileSections['AnxietyPicture']!), findsNothing);
    expect(find.text(Strings.profileSections['FamilyContext']!), findsNothing);
  });

  testWidgets('the tree opens on the learner\'s own class, and another class changes the doors', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    expect(_openClass(tester), 'כיתה ז');
    // The own class is marked, every class is open, and nothing on the page is a lock.
    expect(find.text(Strings.treeOwnClass), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNothing);

    // The friend says something when it is touched, and nothing else happens.
    await tester.tap(find.byKey(const ValueKey('friend')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.friendSays.first), findsOneWidget);
    expect(_openClass(tester), 'כיתה ז');

    await tester.ensureVisible(find.byKey(const ValueKey('class-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('class-0')));
    await tester.pumpAndSettle();
    expect(_openClass(tester), 'כיתה ו');
    // English begins later, and its door says so and still opens.
    expect(find.text(Strings.hubDoorFrom('כיתה ז')), findsOneWidget);
    await enter(tester, 'mathematics');
    expect(find.text('${Strings.subjectMath} · כיתה ו'), findsOneWidget);
    expect(find.text('לוח הכפל'), findsOneWidget);

    // Back with the button, with the phone's own back, and with the home tab: always to the tree.
    await tester.tap(find.byKey(const ValueKey('back-to-tree')));
    await tester.pumpAndSettle();
    expect(_openClass(tester), 'כיתה ו');
    await enter(tester, 'games');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ClassTree), findsOneWidget);
    await enter(tester, 'english');
    expect(find.text('am, is, are'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(Strings.tabHome)));
    await tester.pumpAndSettle();
    expect(find.byType(ClassTree), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('another look changes the whole app, is kept on the device, and the first is the learner\'s world', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    Look.store = MemoryLookStore();
    addTearDown(() => Look.chosen.value = LookKind.world);
    await pumpApp(tester, ready: true, coaching: false);
    Color seed() => Theme.of(tester.element(find.byType(NavigationBar))).colorScheme.primary;
    final own = seed();
    expect(own, ColorScheme.fromSeed(seedColor: Look.fromWorld(Look.world.value).seed).primary);

    await tester.tap(find.byKey(const ValueKey('open-looks')));
    await tester.pumpAndSettle();
    for (final kind in LookKind.values.reversed) {
      await tester.ensureVisible(find.byKey(ValueKey('look-${kind.name}')));
      await tester.tap(find.byKey(ValueKey('look-${kind.name}')));
      await tester.pumpAndSettle();
      expect(Look.chosen.value, kind);
      expect(tester.takeException(), isNull);
    }
    expect(seed(), own);
    await tester.tap(find.byKey(const ValueKey('look-sea')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(Strings.lookDone));
    await tester.tap(find.text(Strings.lookDone));
    await tester.pumpAndSettle();
    expect(seed(), isNot(own));

    // The next visit opens in it.
    Look.chosen.value = LookKind.world;
    await Look.restore();
    expect(Look.chosen.value, LookKind.sea);
  });

  testWidgets('the tree fits a small phone with large text, and on a calm screen nothing moves', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(340, 640);
    addTearDown(tester.view.reset);
    addTearDown(() {
      Support.current.value = {};
      Scene.animate = false;
    });
    await pumpApp(tester, ready: true, coaching: false);
    Support.current.value = {Support.bigText, Support.calm};
    Scene.animate = true;
    // With motion allowed in general, only the calm screen keeps it still: otherwise this would never settle.
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('class-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('class-0')));
    await tester.pump();
    // The friend is there at once, without a jump.
    final there = tester.getCenter(find.byKey(const ValueKey('friend')));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byKey(const ValueKey('friend'))), there);
    for (final door in ['mathematics', 'english', 'games']) {
      await enter(tester, door);
      expect(tester.takeException(), isNull, reason: door);
      await tester.ensureVisible(find.byKey(const ValueKey('back-to-tree')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('back-to-tree')));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(360, 740), Size(1280, 800)]) {
    testWidgets('every topic with questions has its games beside it, each by its name, ${size.width.toInt()} wide', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await pumpApp(tester, ready: true, coaching: false);
      await enter(tester, 'mathematics');
      for (final (id, name, screen) in [('sky', Strings.skyTitle, SkyScreen), ('quest', Strings.questTitle, QuestScreen)]) {
        final button = find.byKey(ValueKey('$id-s1'));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(find.descendant(of: button, matching: find.text(name)), findsOneWidget);
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(screen), findsOneWidget);
        Navigator.of(tester.element(find.byType(screen))).pop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      // Without questions there is nothing to play, and the bridge is only beside fractions.
      for (final none in ['sky-s2', 'quest-s2', 'bridge-s1']) {
        expect(find.byKey(ValueKey(none)), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a practice question has its drawing, and the answer comes into it once it is found', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    server.drawn = true;
    await enter(tester, 'mathematics');
    await tester.scrollUntilVisible(find.text(Strings.practiceGo), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    final drawing = find.byType(QuestionPicture);
    expect(tester.widget<QuestionPicture>(drawing).answer, isNull);
    for (final (typed, shown) in [('5', null), ('3', '3')]) {
      await tester.enterText(find.byType(TextField), typed);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(drawing, find.byType(ListView), const Offset(0, 200));
      expect(tester.widget<QuestionPicture>(drawing).answer, shown);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('practice goes by grade and topic, shows the way when asked, and marks nothing wrong', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);

    // The home page is the tree: the class, the subject, then the topic with its sub-topics under it.
    final tree = find.byType(Scrollable).first;
    await enter(tester, 'mathematics');
    await tester.scrollUntilVisible(find.text(Strings.practiceGo), 200, scrollable: tree);
    await tester.ensureVisible(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    expect(find.text('כיתה ז'), findsOneWidget);
    expect(find.text(Strings.subjectMath), findsOneWidget);
    expect(find.text('פתרון משוואות ושאלות מילוליות'), findsOneWidget);
    // A sub-topic with no questions yet says so and does not open.
    expect(find.text(Strings.practiceSoon), findsOneWidget);

    await tester.tap(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    expect(find.text('2·x + 1 = 7'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '5');
    await tester.tap(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceNotYet), findsOneWidget);

    await tester.tap(find.text(Strings.practiceShowHow));
    await tester.pumpAndSettle();
    expect(find.text('2·x = 6'), findsOneWidget);
    expect(find.text(Strings.practiceTheAnswer('3')), findsOneWidget);

    await tester.dragUntilVisible(find.text(Strings.practiceNextQuestion), find.byType(ListView), const Offset(0, -200));
    await tester.ensureVisible(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();

    // A question that was not got is followed by an easier one of the same kind, and the miss is recorded.
    expect(find.text(Strings.practiceEasier), findsOneWidget);
    expect(find.text('x + 1 = 4'), findsOneWidget);
    expect(server.practiceResults, [false]);

    // Getting the easier one right ends the set: an easy question is not followed by another.
    await tester.enterText(find.byType(TextField), '3');
    await tester.tap(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    // The question is still shown once it is answered.
    expect(find.text('x + 1 = 4'), findsOneWidget);
    expect(find.byKey(const ValueKey('cheer')), findsOneWidget);
    await tester.dragUntilVisible(find.text(Strings.practiceNextQuestion), find.byType(ListView), const Offset(0, -200));
    await tester.ensureVisible(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceDone), findsOneWidget);
    expect(server.practiceResults, [false, true]);

    // Back on the home page, the sub-topic is marked by how it went last.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceSteadyMark), findsOneWidget);

    // The parent's page says the same in numbers: two tried, one without seeing the solution.
    await tester.tap(find.text(Strings.tabParent));
    await tester.pumpAndSettle();
    expect(find.text(Strings.parentTitle('נועה')), findsOneWidget);
    expect(find.textContaining(Strings.parentLine(2, 1, '4.10.2026')), findsOneWidget);
    expect(find.text('פתרון משוואות'), findsOneWidget);
  });

  testWidgets('on a computer every page that scrolls shows its scroll bar all the time', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 620);
    addTearDown(tester.view.reset);
    // The override must be cleared before the test ends, even when an expectation fails.
    try {
      await pumpApp(tester, ready: true, coaching: false);

      await enter(tester, 'mathematics');
      // The page and the map beside it both scroll, and both show a bar that is always visible.
      expect(find.byType(Scrollbar), findsWidgets);
      final theme = Theme.of(tester.element(find.byKey(PracticeScreen.scrollKey)));
      expect(theme.scrollbarTheme.thumbVisibility?.resolve({}), isTrue);
      // It is not see-through: the founder could not find a pale one over the picture of the games page.
      expect((theme.scrollbarTheme.trackVisibility?.resolve({}), theme.scrollbarTheme.thumbColor?.resolve({})?.a), (true, 1.0));

      // So does a page of questions, which keeps the app's theme in the colours of the world.
      final tree = find.byKey(PracticeScreen.scrollKey);
      await enter(tester, 'mathematics');
      await tester.scrollUntilVisible(find.text(Strings.practiceGo), 200,
          scrollable: find.descendant(of: tree, matching: find.byType(Scrollable)).first);
      await tester.ensureVisible(find.text(Strings.practiceGo));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.practiceGo));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.text('2·x + 1 = 7'))).scrollbarTheme.thumbVisibility?.resolve({}), isTrue);
      expect(find.byType(Scrollbar), findsWidgets);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  /// Opens practice on the equations sub-topic from the home page.
  Future<void> openEquations(WidgetTester tester) async {
    final tree = find.byType(Scrollable).first;
    await enter(tester, 'mathematics');
    await tester.scrollUntilVisible(find.text(Strings.practiceGo), 200, scrollable: tree);
    await tester.ensureVisible(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
  }

  testWidgets('an episode: balance the pans, level the towers, write it as in class, and the place grows',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    final episodeList = find.descendant(of: find.byKey(EpisodeScreen.listKey), matching: find.byType(Scrollable)).first;

    // The way in is among the games, with the learner's place still empty.
    await enter(tester, 'games');
    expect(find.text(Strings.placeEmpty), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('episode-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('episode-start')));
    await tester.pumpAndSettle();
    expect(find.text('יש לנו הזמנה גדולה! עוזרים לי?'), findsOneWidget);
    // The tabs stay, and the way back home is at the top.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(TrailBar), findsOneWidget);
    await tester.tap(find.text(Strings.episodeStart));
    await tester.pumpAndSettle();

    // The balance. Its single things are the world's thing, and a label says so.
    expect(find.text('2·x + 3 = 11'), findsOneWidget);
    expect(find.text(Strings.itemLegend('', 'לק').trim()), findsOneWidget);
    // Three on the side with the boxes, eleven on the other, and one on the label of each of the two boxes.
    expect(find.text('💅'), findsNWidgets(3 + 11 + 2 + 1));
    // The answer can be given at any time, and a hand shows that the pans can be pressed.
    expect(find.text(Strings.balanceAnswerAnyTime), findsOneWidget);
    expect(find.text('👇'), findsOneWidget);
    // Taking from one side only tips the pans, and says so without blame.
    await tester.tap(find.byKey(const ValueKey('pan-left')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.balanceTipped), findsOneWidget);
    expect(find.text('2·x + 2 = 11'), findsOneWidget);
    // Taking from the same side again does nothing while the pans are tipped.
    await tester.tap(find.byKey(const ValueKey('pan-left')));
    await tester.pumpAndSettle();
    expect(find.text('2·x + 2 = 11'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pan-right')));
    await tester.pumpAndSettle();
    expect(find.text('2·x + 2 = 10'), findsOneWidget);
    expect(find.text(Strings.balanceRemove), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const ValueKey('pan-right')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('pan-left')));
      await tester.pumpAndSettle();
    }
    expect(find.text('2·x = 8'), findsOneWidget);

    // Dealing what is left into one group per box, a round at a time.
    for (var i = 0; i < 4; i++) {
      await tester.ensureVisible(find.byKey(const ValueKey('deal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deal')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('deal')), findsNothing);
    expect(find.text(Strings.balanceAsk), findsOneWidget);

    // A number that does not fit is "not yet", and the one that fits solves it.
    await tester.ensureVisible(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.episodeNotYet), findsOneWidget);
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    expect(find.text('x = 4'), findsOneWidget);
    // The question stays where it was once it is answered, and the cheer comes in a bubble of its own.
    expect(find.text('על המאזניים: 2 קופסאות זהות ועוד 3 יחידות, מול 11 יחידות.'), findsOneWidget);
    expect(find.byKey(const ValueKey('cheer')), findsOneWidget);
    expect(server.episodeResults, [('g7-equations-solve', true)]);
    await tester.ensureVisible(find.text(Strings.episodeNext));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.episodeNext));
    await tester.pumpAndSettle();

    // The towers: first what a mean is, in one sentence. Then lift one from the busy day, put it on the quiet one.
    expect(find.text(Strings.towersIdea), findsOneWidget);
    expect(find.text(Strings.towersNothingLost), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tower-1')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.towersDrop), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tower-0')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.towersPick), findsOneWidget);
    expect(find.text(Strings.towersNothingLost), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tower-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tower-0')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.towersLevel(4)), findsOneWidget);
    expect(server.episodeResults.last, ('g6-data-mean', true));
    await tester.ensureVisible(find.text(Strings.episodeNext));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.episodeNext));
    await tester.pumpAndSettle();

    // The notebook. Asking to see it on the balance counts as being shown, which is recorded as such.
    expect(find.text('3·x + 1 = 7'), findsOneWidget);
    await tester.tap(find.text(Strings.notebookBalance));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pan-left')), findsOneWidget);
    await tester.scrollUntilVisible(find.text(Strings.practiceShowHow), 200, scrollable: episodeList);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceShowHow));
    await tester.pump();
    // "Show me" plays the moves one at a time, naming each step. While it plays, the learner can stop it.
    expect(find.text(Strings.balanceShowRemove(1)), findsOneWidget);
    expect(find.text(Strings.demoStop), findsOneWidget);
    expect(find.text('3·x + 1 = 7'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 400));
    // One move: one taken off the side with the boxes, so the pans tip, and the equation follows.
    expect(find.text('3·x = 7'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 700));
    }
    await tester.pumpAndSettle();
    expect(find.text('3·x = 6   →   x = 6 : 3'), findsOneWidget);
    expect(find.text(Strings.balanceShowCount), findsOneWidget);
    expect(find.text(Strings.demoStop), findsNothing);
    // The answer is still the learner's to choose.
    await tester.ensureVisible(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(server.episodeResults.last, ('g7-equations-solve', false));
    await tester.ensureVisible(find.text(Strings.episodeNext));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.episodeNext));
    await tester.pumpAndSettle();

    // The end: thanks, something new in the place, and what was done, in words.
    expect(find.text('ההזמנה יצאה בזמן! תודה על העזרה.'), findsOneWidget);
    expect(server.built, 1);
    expect(find.text(Strings.placeNew), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text(Strings.episodeDid['towers']!), 200, scrollable: episodeList);
    expect(find.text(Strings.episodeDid['balance']!), findsOneWidget);
    expect(find.text(Strings.episodeDid['notebook']!), findsOneWidget);

    // Back home, the place holds what was built.
    await tester.scrollUntilVisible(find.text(Strings.episodeEnough), 200, scrollable: episodeList);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.episodeEnough));
    await tester.pumpAndSettle();
    expect(find.text(Strings.placeEmpty), findsNothing);
  });

  testWidgets('a tower never grows past the tallest one at the start, and putting a block back is fine',
      (tester) async {
    final checked = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TowersGame(
            heights: const [1, 3, 2],
            onLevel: (answer) async {
              checked.add(answer);
              return answer == '2';
            },
          ),
        ),
      ),
    ));

    // Lifting from the tallest and putting it back changes nothing.
    await tester.tap(find.byKey(const ValueKey('tower-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tower-1')));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    // A tower at the tallest height takes no more.
    await tester.tap(find.byKey(const ValueKey('tower-2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tower-1')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.towersDrop), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tower-0')));
    await tester.pumpAndSettle();
    // Now 2, 3, 1: not level, so nothing was checked.
    expect(checked, isEmpty);
    await tester.tap(find.byKey(const ValueKey('tower-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tower-2')));
    await tester.pumpAndSettle();
    expect(checked, ['2']);
    expect(find.text(Strings.towersLevel(2)), findsOneWidget);
  });

  testWidgets('"show me" on the towers moves one block at a time from the tallest to the shortest', (tester) async {
    final checked = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TowersGame(
            heights: const [1, 5, 3],
            onLevel: (answer) async {
              checked.add(answer);
              return answer == '3';
            },
          ),
        ),
      ),
    ));

    List<String?> heights() =>
        [for (var i = 0; i < 3; i++) tester.widget<Text>(find.byKey(ValueKey('height-$i'))).data];

    await tester.tap(find.text(Strings.practiceShowHow));
    await tester.pump();
    expect(find.text(Strings.towersDemoMove), findsOneWidget);
    // A block is lifted from the tallest tower and nothing else has moved yet.
    await tester.pump(const Duration(milliseconds: 650));
    expect(heights(), ['1', '4', '3']);
    // Then put on the shortest.
    await tester.pump(const Duration(milliseconds: 650));
    expect(heights(), ['2', '4', '3']);
    // Taps from the learner wait while it plays.
    await tester.tap(find.byKey(const ValueKey('tower-2')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 650));
    }
    await tester.pumpAndSettle();
    expect(checked, ['3']);
    expect(find.text(Strings.towersLevel(3)), findsOneWidget);
  });

  testWidgets('(x + 5)² is drawn as a square cut into x², two rectangles of 5x, and 25', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(child: SolutionPicture(visual: SolutionVisual(kind: 'square', numbers: [5]), world: null)),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('x²'), findsOneWidget);
    expect(find.text('5x'), findsNWidgets(2));
    expect(find.text('25'), findsOneWidget);
    expect(find.text(Strings.squareCaption(5)), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(child: SolutionPicture(visual: SolutionVisual(kind: 'rectangle', numbers: [3, 4]), world: null)),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('3x'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a practice equation is also a balance, and a typed answer opens the boxes', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    server.withGame = true;
    await openEquations(tester);

    // The balance sits above the answer box, with the same equation, and its pans can be pressed.
    expect(find.byKey(const ValueKey('pan-left')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pan-left')));
    await tester.pumpAndSettle();
    expect(find.text('2·x = 7'), findsOneWidget);

    // Typing the answer below works as before, and the balance shows it: the boxes open with the number.
    await tester.dragUntilVisible(find.byType(TextField), find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '3');
    await tester.ensureVisible(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(find.text('x = 3'), find.byType(ListView), const Offset(0, 200));
    expect(find.text('x = 3'), findsOneWidget);
    await tester.dragUntilVisible(find.text(Strings.practiceNextQuestion), find.byType(ListView), const Offset(0, -200));
    await tester.ensureVisible(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    expect(server.practiceResults, [true]);
  });

  testWidgets('every picture of the foundations draws on a phone and ends with its caption', (tester) async {
    tester.view.devicePixelRatio = 1;
    // Narrower than a phone's card in practice, so nothing may overflow there.
    tester.view.physicalSize = const Size(300, 900);
    addTearDown(tester.view.reset);

    final pictures = <(SolutionVisual, String)>[
      (const SolutionVisual(kind: 'rows', numbers: [4, 3]), Strings.rowsCaption(4, 3)),
      (const SolutionVisual(kind: 'share', numbers: [12, 3]), Strings.shareCaption(12, 3)),
      (const SolutionVisual(kind: 'groups', numbers: [15, 5, 2]), Strings.groupsCaption(2, 5, 3)),
      (const SolutionVisual(kind: 'fraction-split', numbers: [3, 4, 2]), Strings.splitCaption(3, 4, 2)),
      (const SolutionVisual(kind: 'fraction-compare', numbers: [2, 5, 2, 10]), Strings.compareCaption('2/5')),
      (const SolutionVisual(kind: 'fraction-add', numbers: [4, 3, 5, 1]), Strings.addCaption(7, 5, true)),
      (const SolutionVisual(kind: 'fraction-add', numbers: [8, 1, 10, 0]), Strings.addCaption(7, 10, false)),
      (const SolutionVisual(kind: 'thermometer', numbers: [-7, 10]), Strings.thermometerCaption(-7, 10)),
      (const SolutionVisual(kind: 'thermometer', numbers: [12, 15]), Strings.thermometerCaption(12, 15)),
      (const SolutionVisual(kind: 'grid', numbers: [15, 12]), Strings.gridCaption(15, 12)),
      (const SolutionVisual(kind: 'triangle', numbers: [16, 3]), Strings.triangleCaption(16, 3)),
      (const SolutionVisual(kind: 'roots', numbers: [6, 12, 72, 55, 40, 27, 16, 7, 0, -5, -8, -9, -8, -5, 0, 7, 16]), Strings.rootsCaption(6, 12)),
      (const SolutionVisual(kind: 'factors', numbers: [9, 7, 7]), Strings.factorsCaption(9, 7, 7)),
      (const SolutionVisual(kind: 'pairs', numbers: [4, 8]), Strings.pairsCaption(4, 8)),
      (const SolutionVisual(kind: 'parallelogram', numbers: [145]), Strings.besideCaption(145)),
      (const SolutionVisual(kind: 'midsegment', numbers: [30]), Strings.midsegmentCaption(30)),
      (const SolutionVisual(kind: 'diagonals', numbers: [30]), Strings.diagonalsCaption(30)),
      (const SolutionVisual(kind: 'graph', numbers: [-2, 12, 7, 4, 3, 4, 7, 12]), Strings.graphCaption(1, 3)),
      (const SolutionVisual(kind: 'graph', numbers: [-1, 0, -5, -8, -9, -8, -5, 0]), Strings.graphCaption(2, -9)),
    ];
    for (final (visual, caption) in pictures) {
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: SingleChildScrollView(child: Center(child: SolutionPicture(visual: visual, world: null)))),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text(caption), findsOneWidget, reason: visual.kind);
      expect(tester.takeException(), isNull, reason: visual.kind);
    }
  });

  testWidgets('how I like to learn: the helps are chosen from the top bar, saved, and change practice at once',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);

    await tester.tap(find.byKey(const ValueKey('open-supports')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.supportsTitle), findsWidgets);
    final supportsList = find.descendant(of: find.byType(SupportsScreen), matching: find.byType(Scrollable)).first;
    // The tabs stay while the helps are chosen.
    expect(find.byType(NavigationBar), findsOneWidget);

    // In the order they are listed. Each help says what it does; none names a difficulty.
    for (final support in ['calm', 'short-sets', 'choose-answers']) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('support-$support')), 100, scrollable: supportsList);
      await tester.pumpAndSettle();
      expect(find.text(Strings.supports[support]!.$2), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('support-$support')));
      await tester.pumpAndSettle();
    }
    expect(server.supports.toSet(), {'short-sets', 'choose-answers', 'calm'});
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await openEquations(tester);
    // A short set asks for three questions.
    expect(server.setSizes.last, 3);
    // On a calm screen nothing moves.
    expect(MediaQuery.of(tester.element(find.text('2·x + 1 = 7'))).disableAnimations, isTrue);
    // Choosing instead of typing: the answers are buttons, and there is no box to type in.
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const ValueKey('answer-4')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceNotYet), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('answer-3')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceSame), findsOneWidget);
  });

  testWidgets('with large text, home, a practice question with its balance, and an episode still fit a phone',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);
    server.withGame = true;
    Support.current.value = {'big-text'};
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await openEquations(tester);
    expect(find.byKey(const ValueKey('pan-left')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await enter(tester, 'games');
    await tester.ensureVisible(find.byKey(const ValueKey('episode-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('episode-start')));
    await tester.pumpAndSettle();
    final list = find.descendant(of: find.byKey(EpisodeScreen.listKey), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text(Strings.episodeStart), 200, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.episodeStart));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('pan-right')), 200, scrollable: list);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marking what is true about the learning switches on the helps that fit, and says which',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);

    // The way in from the profile.
    await tester.tap(find.text(Strings.tabProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-supports')));
    await tester.pumpAndSettle();

    // "Typing takes a long time" switches on choosing instead of typing.
    await tester.tap(find.byKey(const ValueKey('suggest-4')));
    await tester.pumpAndSettle();
    expect(server.supports, ['choose-answers']);
    expect(find.text(Strings.suggestTurnedOn(Strings.supports['choose-answers']!.$2)), findsOneWidget);
    // "Concentrating for long is hard" adds two more.
    await tester.tap(find.byKey(const ValueKey('suggest-2')));
    await tester.pumpAndSettle();
    expect(server.supports.toSet(), {'choose-answers', 'short-sets', 'frequent-breaks'});
    // The font is not offered until the app carries it.
    expect(find.byKey(const ValueKey('support-readable-font')), findsNothing);
  });

  testWidgets('with small breaks chosen, a pause is offered after every three questions', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);
    server.longSet = true;
    Support.current.value = {'frequent-breaks'};
    await openEquations(tester);

    for (var i = 0; i < 3; i++) {
      expect(find.text(Strings.breakNudgeTitle), findsNothing);
      await tester.dragUntilVisible(find.byType(TextField), find.byType(ListView), const Offset(0, -200));
      await tester.enterText(find.byType(TextField), '3');
      await tester.ensureVisible(find.text(Strings.practiceCheck));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.practiceCheck));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(find.text(Strings.practiceNextQuestion), find.byType(ListView), const Offset(0, -200));
      await tester.ensureVisible(find.text(Strings.practiceNextQuestion));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.practiceNextQuestion));
      await tester.pumpAndSettle();
    }
    expect(find.text(Strings.breakNudgeTitle), findsOneWidget);
    expect(server.practiceResults, [true, true, true]);
  });

  testWidgets('something learned before comes back on home as two questions, and waits again once practised',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false, review: ['s1', 'unknown']);

    // Only what is in the curriculum is offered, by its name.
    final card = find.byKey(const ValueKey('review'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    expect(find.text('🧠 ${Strings.reviewTitle}'), findsOneWidget);
    expect(find.descendant(of: card, matching: find.byType(FilledButton)), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('review-s1')));
    await tester.pumpAndSettle();
    expect(server.setSizes, [reviewQuestions]);
    await tester.dragUntilVisible(find.byType(TextField), find.byType(ListView), const Offset(0, -200));
    await tester.enterText(find.byType(TextField), '3');
    await tester.ensureVisible(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(find.text(Strings.practiceNextQuestion), find.byType(ListView), const Offset(0, -200));
    await tester.ensureVisible(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    expect(server.practiceResults, [true]);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('review')), findsNothing);
  });

  testWidgets('an answer that a known mistake leads to gets a word about that step, and any other does not',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);

    Future<void> answer(String text) async {
      await tester.dragUntilVisible(find.byType(TextField), find.byType(ListView), const Offset(0, -200));
      await tester.enterText(find.byType(TextField), text);
      await tester.ensureVisible(find.text(Strings.practiceCheck));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.practiceCheck));
      await tester.pumpAndSettle();
    }

    await answer('6');
    expect(find.text(Strings.practiceNotYet), findsOneWidget);
    expect(find.byKey(const ValueKey('slip-hint')), findsOneWidget);
    expect(find.text('חצי מהדרך: זה 2·x. נשאר לחלק את שני האגפים ב-2.'), findsOneWidget);
    // Still no solution: the learner can try again.
    expect(find.text(Strings.practiceTheAnswer('3')), findsNothing);

    await answer('5');
    expect(find.text(Strings.practiceNotYet), findsOneWidget);
    expect(find.byKey(const ValueKey('slip-hint')), findsNothing);

    await answer('3');
    expect(find.byKey(const ValueKey('slip-hint')), findsNothing);
    expect(find.byKey(const ValueKey('cheer')), findsOneWidget);
  });

  testWidgets('with the steps chosen, the method is a list to tick, and it leaves once the answer fits', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);
    expect(find.byKey(const ValueKey('steps-checklist')), findsNothing);

    Support.current.value = {'steps-checklist'};
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('steps-checklist')), findsOneWidget);
    expect(find.text('1. מחסרים את המספר שבלי x משני האגפים.'), findsOneWidget);
    // The first step is the one to do; ticking it moves the mark to the second.
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('checklist-0'))).selected, isTrue);
    await tester.ensureVisible(find.byKey(const ValueKey('checklist-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('checklist-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('checklist-0'))).value, isTrue);
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('checklist-1'))).selected, isTrue);
    await tester.ensureVisible(find.byKey(const ValueKey('checklist-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('checklist-1')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.checklistAllDone), findsOneWidget);

    await tester.dragUntilVisible(find.byType(TextField), find.byType(ListView), const Offset(0, -200));
    await tester.enterText(find.byType(TextField), '3');
    await tester.ensureVisible(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceCheck));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('steps-checklist')), findsNothing);
    // Ticks are the learner's own; nothing about them reached the server.
    expect(server.practiceResults, isEmpty);
  });

  testWidgets('the parent sees what helps, chooses the lines, and copies a summary for the school', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    final server = await pumpApp(tester, ready: true, coaching: false);
    server.profileItems.addAll([
      {'id': 'p1', 'section': 'WhatHasWorked', 'text': 'הסבר עם ציור לפני המספרים', 'status': 'Confirmed'},
      {'id': 'p2', 'section': 'WhatHasWorked', 'text': 'עוד לא אושר', 'status': 'Suggested'},
      {'id': 'p3', 'section': 'LearningPicture', 'text': 'קשה לקרוא', 'status': 'Confirmed'},
    ]);
    Support.current.value = {'read-aloud', 'tools'};
    await tester.tap(find.text(Strings.tabParent));
    await tester.pumpAndSettle();

    // The supports that are on start chosen; what worked, from the profile, starts not chosen.
    // Only confirmed items of "what worked" are offered, never the learning picture.
    expect(find.byKey(const ValueKey('helps')), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('help-s:read-aloud'))).value, isTrue);
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('help-s:tools'))).value, isTrue);
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('help-p:p1'))).value, isFalse);
    expect(find.text('עוד לא אושר'), findsNothing);
    expect(find.text('קשה לקרוא'), findsNothing);

    // The family takes one support out and puts the profile line in.
    await tester.tap(find.byKey(const ValueKey('help-s:tools')));
    await tester.ensureVisible(find.byKey(const ValueKey('help-p:p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('help-p:p1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('helps-copy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('helps-copy')));
    await tester.pumpAndSettle();

    expect(
      copied,
      HelpsCard.summary('נועה', [Strings.supportsForSchool['read-aloud']!, 'הסבר עם ציור לפני המספרים']),
    );
    expect(copied, startsWith(Strings.helpsSummaryTitle('נועה')));
    expect(find.text(Strings.helpsCopied), findsOneWidget);
  });

  testWidgets('a day in the shop: customers ask, the till fills, help is a conversation, and the place grows',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);

    // The shop is the first way in on home, under the welcome.
    await enter(tester, 'games');
    await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
    expect(find.byKey(const ValueKey('shop-stage')), findsOneWidget);
    expect(find.text('אפשר 3 כאלה 💄? כל יחידה עולה 7 שקלים. כמה לשלם?'), findsOneWidget);
    expect(find.text('₪ 0'), findsOneWidget);
    // The tabs stay, and the way home is at the top.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(TrailBar), findsOneWidget);

    Future<void> give(String answer) async {
      await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
      await tester.enterText(find.byKey(const ValueKey('shop-answer')), answer);
      await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop-give')));
      await tester.pumpAndSettle();
    }

    // A known mistake: the customer waits, and a word about that step is given. Nothing goes in the till.
    await give('10');
    expect(find.text(Strings.shopNotYet), findsOneWidget);
    expect(find.byKey(const ValueKey('slip-hint')), findsOneWidget);
    expect(find.text('₪ 0'), findsOneWidget);
    expect(server.shopResults, isEmpty);

    // Worked out: the customer thanks, the coins go in the till, and it is recorded as got alone.
    await give('21');
    expect(find.text('תודה רבה! 💖'), findsOneWidget);
    expect(find.textContaining(Strings.shopPaid(21)), findsOneWidget);
    expect(find.text('₪ 21'), findsOneWidget);
    expect(server.shopResults, [('g3-times', true)]);

    // Next: someone of the shop asks a question of the shop. Help is asked for, and talked through.
    await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-next')), 100, scrollable: list);
    await tester.tap(find.byKey(const ValueKey('shop-next')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.shopFromStaff('מיכל')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-how')), 100, scrollable: list);
    await tester.tap(find.byKey(const ValueKey('shop-how')));
    await tester.pumpAndSettle();
    expect(find.text('3·7 = 21'), findsOneWidget);
    await give('16');
    // Shown how, so it counts as not yet got alone. The till takes nothing for a question of the shop.
    expect(server.shopResults, [('g3-times', true), ('g5-natural-order', false)]);
    expect(find.textContaining(Strings.shopHelped), findsOneWidget);

    // The last one closes the day: what came in, who left happy, and the place grows.
    await tester.scrollUntilVisible(find.text(Strings.shopClose), 100, scrollable: list);
    await tester.tap(find.text(Strings.shopClose));
    await tester.pumpAndSettle();
    expect(find.text(Strings.shopDayEnd), findsOneWidget);
    expect(find.text(Strings.shopDayTill(21)), findsOneWidget);
    expect(find.text(Strings.shopDayHappy(2)), findsOneWidget);
    expect(server.built, 1);
    expect(find.text(Strings.placeGrew), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final large in [false, true]) {
    testWidgets('the learner puts what the day brought where they like, and moves it later${large ? ', with large text' : ''}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);
      addTearDown(() => Support.current.value = {});
      final server = await pumpApp(tester, ready: true, coaching: false);
      server.built = 4;
      server.shopDay['customers'] = [(server.shopDay['customers'] as List).first];
      if (large) {
        Support.current.value = {Support.bigText, Support.calm};
      }
      await tester.pumpAndSettle();
      await enter(tester, 'games');
      await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
      Future<void> tap(String key) async {
        final target = find.byKey(ValueKey(key));
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(target, 100, scrollable: list);
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      // While someone waits at the counter, nothing invites the learner away.
      expect(find.byKey(const ValueKey('shop-arrange')), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
      await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
      await tap('shop-give');
      await tap('shop-next');

      // The day brought a fifth thing. The counter holds four, so it says it is full.
      await tester.scrollUntilVisible(find.byKey(const ValueKey('where-new')), 100, scrollable: list);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('spot-counter')), 100, scrollable: list);
      expect(find.text(Strings.shopSpotFull(Strings.shopSpots['counter']!)), findsOneWidget);
      await tap('spot-counter');
      expect(server.places, isEmpty);
      await tap('spot-window');
      expect(server.places[4], {'thing': 4, 'spot': 'window'});
      expect(find.byKey(const ValueKey('own-4-window')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Later it is moved, by touching the place in the picture, and another is put away with a button.
      await tap('shop-arrange');
      expect(find.byKey(const ValueKey('touch-door')), findsNothing);
      expect(find.byKey(const ValueKey('till')), findsNothing);
      await tester.ensureVisible(find.byKey(const ValueKey('thing-4')));
      await tap('thing-4');
      await tap('touch-door');
      expect(server.places[4], {'thing': 4, 'spot': 'door'});
      expect(find.byKey(const ValueKey('own-4-door')), findsOneWidget);
      await tap('thing-0');
      await tester.scrollUntilVisible(find.byKey(const ValueKey('spot-cupboard')), 100, scrollable: find.byType(Scrollable).first);
      await tap('spot-cupboard');
      expect(server.places[0], {'thing': 0, 'spot': 'cupboard'});
      expect(tester.takeException(), isNull);

      // The shop behind is arranged too, and the till was never touched.
      await tester.scrollUntilVisible(find.byKey(const ValueKey('arrange-done')), 100, scrollable: find.byType(Scrollable).first);
      await tap('arrange-done');
      await tester.drag(list, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('own-4-door')), findsOneWidget);
      expect(find.byKey(const ValueKey('own-0-counter')), findsNothing);
      expect(find.text('₪ 21'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final large in [false, true]) {
    testWidgets('a class with topics chooses what the day is about${large ? ', with large text' : ''}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);
      addTearDown(() => Support.current.value = {});
      final server = await pumpApp(tester, ready: true, coaching: false);
      server.shopGrade = 7;
      final customers = server.shopDay['customers'] as List;
      server.shopDay['customers'] = [
        {...customers.first as Map<String, dynamic>, 'written': '3·x + 5 = 26', 'meaning': 'x הוא המחיר של כל אחד.'},
        customers.first,
      ];
      if (large) {
        Support.current.value = {Support.bigText, Support.calm};
      }
      await tester.pumpAndSettle();
      await enter(tester, 'games');
      await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();

      // Nothing is opened before the choice.
      expect(find.text(Strings.shopTopicsTitle), findsOneWidget);
      expect(find.byKey(const ValueKey('topic-mixed')), findsOneWidget);
      expect(server.askedTopics, isEmpty);
      expect(tester.takeException(), isNull);
      final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
      Future<void> tap(String key) async {
        await tester.scrollUntilVisible(find.byKey(ValueKey(key)), 100, scrollable: list);
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }

      await tap('topic-g7-equations');
      expect(server.askedTopics, ['g7-equations']);
      // The first request shows how it is written in class; the next does not.
      await tester.scrollUntilVisible(find.byKey(const ValueKey('written')), 100, scrollable: list);
      expect(find.text('3·x + 5 = 26'), findsOneWidget);
      // With what x stands for, so the equation is not a riddle.
      expect(find.text('x הוא המחיר של כל אחד.'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        if (i == 1) {
          expect(find.byKey(const ValueKey('written')), findsNothing);
        }
        await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
        await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
        await tap('shop-give');
        await tap('shop-next');
      }
      // Another day asks again what it is about.
      await tap('shop-again');
      expect(find.text(Strings.shopTopicsTitle), findsOneWidget);
      await tap('topic-mixed');
      expect(server.askedTopics, ['g7-equations', null]);
      expect(tester.takeException(), isNull);
    });
  }

  for (final large in [false, true]) {
    testWidgets('a day of one story: shown, then together, then to look at, then alone${large ? ', with large text' : ''}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);
      addTearDown(() => Support.current.value = {});
      final server = await pumpApp(tester, ready: true, coaching: false);
      server.shopGrade = 7;
      server.shopStories = [
        {'id': 'story-groups', 'symbol': '🛍️', 'title': 'כמה ביחד?', 'inShop': 'ממלאים שקיות שוות'},
        {'id': 'story-left', 'symbol': '🧺', 'title': 'כמה נשארו?', 'inShop': 'קונים מהמדף'},
      ];
      Support.current.value = {Support.showStory, if (large) ...[Support.bigText, Support.calm]};
      await tester.pumpAndSettle();
      await enter(tester, 'games');
      await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      // First on the page, in a class far above it.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('topic-story-groups'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('topic-mixed'))).dy),
      );
      final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
      Future<void> tap(String key) async {
        await tester.scrollUntilVisible(find.byKey(ValueKey(key)), 100, scrollable: list);
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> wait(int seconds) async {
        for (var i = 0; i < seconds * 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> answer(String text) async {
        await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
        await tester.enterText(find.byKey(const ValueKey('shop-answer')), text);
        await tap('shop-give');
        await tester.pumpAndSettle();
      }

      await tap('topic-story-groups');
      await tester.pumpAndSettle();
      // Shown: one sentence, no place for an answer yet, and the picture of the shop waits.
      expect(find.text('יש 2 שקיות.'), findsOneWidget);
      expect(find.text('כמה 💄 ביחד?'), findsNothing);
      expect(find.byKey(const ValueKey('shop-answer')), findsNothing);
      expect(find.byKey(const ValueKey('shop-stage')), findsNothing);
      await tap('story-next');
      expect(find.byKey(const ValueKey('story-next')), findsNothing);
      await wait(6);
      await tap('story-next');
      expect(find.text('2·3'), findsOneWidget);
      await wait(5);
      expect(find.text(Strings.storyCounted), findsOneWidget);
      expect(tester.takeException(), isNull);
      await answer('6');
      // The answer comes from the server, and the story is written whole.
      expect(find.text('2·3 = 6'), findsOneWidget);
      expect(find.byKey(const ValueKey('shop-stage'), skipOffstage: false), findsOneWidget);
      await tap('shop-next');
      await tester.pumpAndSettle();

      // Together: three bags of two, filled by touch. A full bag takes no more.
      await tap('story-next');
      for (var i = 0; i < 3; i++) {
        await tap('story-holder-$i');
        await tap('story-holder-$i');
        await tap('story-holder-$i');
      }
      expect(find.text(Strings.storyMoved), findsOneWidget);
      await tap('story-next');
      await tap('story-holder-2');
      await tap('story-holder-0');
      expect(find.text('4'), findsOneWidget);
      expect(find.text('6'), findsNothing);
      await tap('story-holder-1');
      expect(find.text(Strings.storyCounted), findsOneWidget);
      expect(tester.takeException(), isNull);
      await answer('6');
      await tap('shop-next');
      await tester.pumpAndSettle();

      // To look at: the whole request, the things in place, nothing counted.
      expect(find.text('יש 2 שקיות. בכל שקית 4 💄. כמה 💄 ביחד?'), findsOneWidget);
      expect(find.byKey(const ValueKey('story-math'), skipOffstage: false), findsOneWidget);
      await answer('8');
      await tap('shop-next');
      await tester.pumpAndSettle();

      // Alone, and the story is there for whoever wants it.
      expect(find.byType(StoryGame, skipOffstage: false), findsNothing);
      await tap('story-show');
      expect(find.text('יש 4 שקיות.'), findsOneWidget);
      await tap('story-skip');
      await answer('8');
      await tap('shop-next');
      await tester.pumpAndSettle();
      expect(find.text(Strings.shopDayFull), findsOneWidget);
      // Small numbers say nothing about the class, so nothing is recorded.
      expect(server.shopResults, isEmpty);
      expect(server.daysDone, ['shop-day']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('taking away: things go to the basket by touch or by hand, no more than were bought, and the rest are counted',
      (tester) async {
    var ready = 0;
    const story = ShopStory(
      kind: 'left',
      numbers: [6, 2],
      item: '💄',
      holder: '🧺',
      lines: ['על המדף 6 💄.', 'קונים 2.', 'כמה 💄 נשארו על המדף?'],
      math: '6 − 2',
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: StoryGame(story: story, help: StoryHelp.together, figure: figureFor('x'), onReady: () => ready++),
        ),
      ),
    ));
    Finder item(int i) => find.byKey(ValueKey('story-item-$i'));
    await tester.tap(find.byKey(const ValueKey('story-next')));
    await tester.pump();
    await tester.drag(item(0), tester.getCenter(find.byKey(const ValueKey('story-basket'))) - tester.getCenter(item(0)));
    await tester.pumpAndSettle();
    await tester.tap(item(5));
    await tester.pump();
    await tester.tap(item(3));
    await tester.pump();
    expect(find.bySemanticsLabel(Strings.storyShelf(4)), findsOneWidget);
    expect(ready, 0);
    await tester.tap(find.byKey(const ValueKey('story-next')));
    await tester.pump();
    expect(ready, 1);
    for (var i = 1; i < 5; i++) {
      await tester.tap(item(i));
      await tester.pump();
    }
    expect(find.text('4'), findsOneWidget);
    expect(find.text(Strings.storyCounted), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final supports in [<String>{}, {Support.bigText, Support.calm}]) {
    testWidgets('a day with the team: letters are explained in help, and the kick is turned with buttons, $supports',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);
      addTearDown(() {
        Support.current.value = {};
        Support.corrected.value = null;
      });
      final server = await pumpApp(tester, ready: true, coaching: false);
      server.shopGrade = 7;
      // Only the class that tries it has a team.
      Support.corrected.value = (server.children.first['id'] as String, 6);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('team-open')), findsNothing);
      Support.corrected.value = (server.children.first['id'] as String, 7);
      Support.current.value = supports;
      await tester.pumpAndSettle();
      await enter(tester, 'games');
      await tester.ensureVisible(find.byKey(const ValueKey('team-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('team-open')));
      await tester.pumpAndSettle();
      expect(find.text(Strings.teamTopicsTitle), findsOneWidget);
      final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
      Future<void> tap(String key) async {
        await tester.scrollUntilVisible(find.byKey(ValueKey(key)), 100, scrollable: list);
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }

      await tap('topic-g7-angles');
      expect(server.askedTopics, ['team:g7-angles']);
      expect(find.byKey(const ValueKey('team-stage')), findsOneWidget);
      expect(find.byKey(const ValueKey('meaning')), findsNothing);
      await tap('shop-how');
      await tester.scrollUntilVisible(find.byKey(const ValueKey('meaning')), -100, scrollable: list);
      expect(find.text('x הוא המחיר של כל כרטיס.'), findsOneWidget);
      expect(find.text('3·x + 5 = 26'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
      await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
      await tap('shop-give');
      expect(find.textContaining(Strings.teamHelped), findsOneWidget);
      await tap('shop-next');

      // The kick: with buttons it stops at the angle, and the other angle is only asked for.
      expect(find.text(Strings.teamShot), findsOneWidget);
      for (var i = 0; i < 7; i++) {
        await tap('shot-right');
      }
      expect(find.text(Strings.shotAsk), findsOneWidget);
      expect(find.textContaining('125'), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
      await tester.enterText(find.byKey(const ValueKey('shop-answer')), '125');
      await tap('shop-give');
      expect(find.text(Strings.shotDone), findsOneWidget);
      expect(server.shopResults, [('g3-times', false), ('g7-angles-adjacent', true)]);
      await tap('shop-next');
      expect(find.text(Strings.teamDayEnd), findsOneWidget);
      expect(find.text(Strings.teamDayHappy(2)), findsOneWidget);
      // No money, and nothing of the shop to arrange.
      expect(find.textContaining('₪'), findsNothing);
      expect(find.byKey(const ValueKey('shop-arrange')), findsNothing);
      expect(server.daysDone, ['team-day']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the kick is turned by hand, settles near the angle, and showing how leaves the sum to the learner',
      (tester) async {
    var shown = 0;
    Widget game({bool solved = false}) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ShotGame(angle: 55, ball: '⚽', solved: solved, onShown: () => shown++),
            ),
          ),
        );
    await tester.pumpWidget(game());
    final pitch = tester.getRect(find.byKey(const ValueKey('shot-pitch')));
    final spot = pitch.bottomCenter - const Offset(0, 34);
    Offset at(double degrees) => spot + Offset(math.cos(degrees * math.pi / 180), -math.sin(degrees * math.pi / 180)) * 100;
    final hand = await tester.startGesture(at(90));
    await hand.moveTo(at(120));
    await tester.pump();
    expect(find.text(Strings.shotTurn(55)), findsOneWidget);
    await hand.moveTo(at(56.4));
    await hand.up();
    await tester.pump();
    expect(find.text(Strings.shotAsk), findsOneWidget);
    expect(shown, 0);

    await tester.tap(find.byKey(const ValueKey('shot-show')));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(shown, 1);
    expect(find.textContaining(Strings.shotShowLeft), findsOneWidget);
    expect(find.textContaining('125'), findsNothing);
    await tester.pumpWidget(game(solved: true));
    await tester.pumpAndSettle();
    expect(find.text(Strings.shotDone), findsOneWidget);
    expect(find.byKey(const ValueKey('shot-show')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('a blank in what a customer says is named by the voice', () {
    expect(spokenSays('ההכנסה בשקלים היא \u2066__·x\u2069. איזה מספר חסר?'), 'ההכנסה בשקלים היא מספר חסר כפול איקס. איזה מספר חסר?');
    expect(spokenSays('בשורה \u2066n\u2069 יש \u20663·n + 2\u2069 מושבים'), 'בשורה n יש 3 n ועוד 2 מושבים');
    expect(spokenSays('אפשר 3 כאלה?'), 'אפשר 3 כאלה?');
  });

  testWidgets('the class can be corrected, and the shop and the class tree follow', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.corrected.value = null);
    final server = await pumpApp(tester, ready: true, coaching: false);
    await tester.tap(find.byKey(const ValueKey('open-supports')));
    await tester.pumpAndSettle();
    final page = find.descendant(of: find.byType(SupportsScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('grade-7')), 200, scrollable: page);
    await tester.ensureVisible(find.byKey(const ValueKey('grade-7')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grade-6')));
    await tester.pumpAndSettle();
    expect(_openClass(tester), 'כיתה ו');
    await tester.tap(find.byKey(const ValueKey('grade-7')));
    await tester.pumpAndSettle();
    expect(server.shopGrade, 7);
    expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('grade-7'))).selected, isTrue);
    expect(_openClass(tester), 'כיתה ז');
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    await enter(tester, 'games');
    await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('topic-g7-signed')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(412, 915), Size(1280, 760)]) {
    testWidgets('what a customer asks is drawn, and the answer goes on the drawing once it is found, on ${size.width.round()}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final server = await pumpApp(tester, ready: true, coaching: false);
      final first = (server.shopDay['customers'] as List).first as Map<String, dynamic>;
      server.shopDay['customers'] = [
        {...first, 'question': {...first['question'] as Map<String, dynamic>, 'picture': _line}},
      ];
      await enter(tester, 'games');
      await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop-open')));
      await tester.pumpAndSettle();
      final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
      final drawing = find.byKey(const ValueKey('shop-picture'), skipOffstage: false);
      expect(tester.widget<QuestionPicture>(drawing).answer, isNull);
      for (final (given, seen) in const [('10', null), ('21', '21')]) {
        await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
        await tester.enterText(find.byKey(const ValueKey('shop-answer')), given);
        await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('shop-give')));
        await tester.pumpAndSettle();
        expect(tester.widget<QuestionPicture>(drawing).answer, seen);
      }
      expect(tester.takeException(), isNull);
    });
  }

  /// Opens a day whose only order is a gift of these sizes, and returns the page's list.
  Future<(FakeServer, Finder)> openGift(WidgetTester tester, List<int> sizes, {Set<String> supports = const {}}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);
    final first = (server.shopDay['customers'] as List).first as Map<String, dynamic>;
    final box = sizes.length == 3;
    server.shopDay['customers'] = [
      {
        ...first,
        'kind': box ? 'gift-box' : 'gift-lid',
        'says': 'אפשר לעטוף 💄 במתנה?',
        'paid': 0,
        'question': {
          'id': box ? 'shop-gift-box:1' : 'shop-gift-lid:1',
          'text': 'מתנה',
          'options': box ? ['26', '24', '52'] : ['8', '15', '16'],
          'picture': _line,
          'game': {'kind': 'wrap', 'numbers': sizes},
        },
      },
    ];
    Support.current.value = supports;
    await tester.pumpAndSettle();
    await enter(tester, 'games');
    await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
    expect(find.text(Strings.shopGift), findsOneWidget);
    // The gift itself is what there is to look at.
    expect(find.byKey(const ValueKey('shop-picture')), findsNothing);
    return (server, list);
  }

  testWidgets('a gift: the paper is pulled over the lid by hand, and the ribbon goes on when the answer fits',
      (tester) async {
    final (server, list) = await openGift(tester, [5, 3]);
    final roll = find.byKey(const ValueKey('gift-roll'));
    await tester.scrollUntilVisible(roll, 100, scrollable: list);
    await tester.ensureVisible(find.byKey(const ValueKey('gift-show')));
    await tester.pumpAndSettle();

    // Pulling down moves the paper and not the page. Squares are 28 wide here.
    final before = tester.getTopLeft(find.byKey(const ValueKey('face-0')));
    await tester.drag(roll, const Offset(2 * 28, 3 * 28));
    await tester.pumpAndSettle();
    expect(find.text(Strings.giftCovered(3, 2)), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const ValueKey('face-0'))), before);
    await tester.drag(roll, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text(Strings.giftAskArea), findsOneWidget);
    // Covering it does not answer it.
    expect(server.shopResults, isEmpty);
    expect(find.text('15'), findsNothing);

    await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
    await tester.enterText(find.byKey(const ValueKey('shop-answer')), '15');
    await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-give')));
    await tester.pumpAndSettle();
    expect(find.textContaining(Strings.shopWrapped), findsOneWidget);
    expect(server.shopResults, [('g3-times', true)]);
    expect(tester.takeException(), isNull);
  });

  for (final sizes in [
    [15, 12],
    [8, 6, 5],
    [4, 3, 2],
  ]) {
    testWidgets('a gift of $sizes fits a phone with large text, and works with buttons only', (tester) async {
      final (server, list) =
          await openGift(tester, sizes, supports: {Support.bigText, Support.calm, Support.chooseAnswers});
      final more = find.byKey(const ValueKey('gift-more'));
      await tester.scrollUntilVisible(more, 100, scrollable: list);
      for (var i = 0; i < (sizes.length == 3 ? 6 : sizes[1]); i++) {
        await tester.ensureVisible(more);
        await tester.pumpAndSettle();
        await tester.tap(more);
        await tester.pumpAndSettle();
      }
      expect(more, findsNothing);
      expect(find.text(Strings.giftAskArea), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (sizes[0] == 4) {
        final option = find.byKey(const ValueKey('shop-option-52'));
        await tester.scrollUntilVisible(option, 100, scrollable: list);
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(server.shopResults, [('g3-times', true)]);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('being shown how to wrap covers the box step by step, and counts as being shown', (tester) async {
    final (server, list) = await openGift(tester, [4, 3, 2]);
    final show = find.byKey(const ValueKey('gift-show'));
    await tester.scrollUntilVisible(show, 100, scrollable: list);
    await tester.ensureVisible(show);
    await tester.pumpAndSettle();
    await tester.tap(show);
    await tester.pump();
    expect(find.text(Strings.giftShowPair), findsOneWidget);
    expect(find.text(Strings.demoStop), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 760));
    }
    await tester.pumpAndSettle();
    expect(find.text(Strings.giftAskArea), findsOneWidget);
    expect(find.text(Strings.demoAgain), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
    await tester.enterText(find.byKey(const ValueKey('shop-answer')), '52');
    await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-give')));
    await tester.pumpAndSettle();
    expect(server.shopResults, [('g3-times', false)]);
    expect(tester.takeException(), isNull);
  });

  // A day with each surprise after an ordinary first customer, played to the end.
  for (final (kind, says, asker, count, mark) in [
    ('vip', 'ביקור מיוחד בחנות!', 'customer', 1, 'red-carpet'),
    ('party', 'מתכננים מסיבה גדולה!', 'customer', 3, 'bag'),
    ('delivery', 'הגיע משלוח!', 'courier', 1, 'delivery-cart'),
  ]) {
    for (final large in [false, true]) {
      testWidgets('a day with a surprise: $kind${large ? ', with large text on a still screen' : ''}', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);
        addTearDown(() => Support.current.value = {});
        final server = await pumpApp(tester, ready: true, coaching: false);
        final first = (server.shopDay['customers'] as List).first as Map<String, dynamic>;
        server.shopDay['customers'] = [
          first,
          for (var i = 0; i < count; i++) {...first, 'kind': '$kind-$i', 'asker': asker, 'paid': kind == 'vip' ? 21 : 0},
        ];
        server.shopDay['surprise'] = {
          'kind': kind,
          'says': says,
          'customers': [for (var i = 1; i <= count; i++) i],
        };
        if (large) {
          Support.current.value = {Support.bigText, Support.calm};
        }
        await tester.pumpAndSettle();
        await enter(tester, 'games');
        await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('shop-open')));
        await tester.pumpAndSettle();
        final list = find.descendant(of: find.byKey(ShopScreen.listKey), matching: find.byType(Scrollable)).first;
        // Until it begins, only a sparkle in the row of customers says something is coming.
        expect(find.byKey(const ValueKey('surprise')), findsNothing);
        expect(find.text('✨'), findsWidgets);

        Future<void> serve() async {
          await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-answer')), 100, scrollable: list);
          await tester.enterText(find.byKey(const ValueKey('shop-answer')), '21');
          await tester.ensureVisible(find.byKey(const ValueKey('shop-give')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('shop-give')));
          await tester.pumpAndSettle();
        }

        Future<void> next() async {
          await tester.scrollUntilVisible(find.byKey(const ValueKey('shop-next')), 100, scrollable: list);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('shop-next')));
          await tester.pumpAndSettle();
        }

        await serve();
        for (var part = 0; part < count; part++) {
          await next();
          // The opening line is said once, and what the surprise brings is on the stage.
          expect(find.text(says), part == 0 ? findsOneWidget : findsNothing);
          expect(find.byKey(ValueKey(mark)), findsOneWidget);
          if (kind == 'party') {
            expect(find.text(Strings.shopParty(part + 1, 3)), findsOneWidget);
            expect(find.text(['🛍️', '📦', '🎁'][part]), findsOneWidget);
          }
          if (kind == 'delivery') {
            expect(find.byKey(const ValueKey('gap-0')), findsOneWidget);
          }
          await serve();
          if (kind == 'delivery') {
            expect(find.byKey(const ValueKey('gap-0')), findsNothing);
            expect(find.byKey(const ValueKey('filled-0')), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
        await next();
        expect(find.text(Strings.shopDayEnd), findsOneWidget);
        expect(find.text(Strings.shopDayTill(kind == 'vip' ? 42 : 21)), findsOneWidget);
        expect(server.shopResults, List.filled(count + 1, ('g3-times', true)));
        expect(server.built, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('choosing instead of typing works at the counter too', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);
    Support.current.value = {'choose-answers'};
    await enter(tester, 'games');
    await tester.ensureVisible(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('shop-answer')), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('shop-option-21')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shop-option-21')));
    await tester.pumpAndSettle();
    expect(find.text('₪ 21'), findsOneWidget);
    expect(server.shopResults, [('g3-times', true)]);
  });

  testWidgets('tools to count with open beside a question, when chosen, and record nothing', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    addTearDown(() => Support.current.value = {});
    final server = await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);
    expect(find.byKey(const ValueKey('open-tools')), findsNothing);

    Support.current.value = {'tools'};
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('open-tools')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-tools')));
    await tester.pumpAndSettle();

    // Counters: a tap puts one down, "+1" adds one more; the count reads as tens and ones.
    await tester.tap(find.byKey(const ValueKey('counter-0')));
    await tester.tap(find.byKey(const ValueKey('counters-plus')));
    await tester.pump();
    expect(find.text(Strings.toolCount(2, 0, 2)), findsOneWidget);

    // The number line: two hops to the right from 0.
    await tester.tap(find.byKey(const ValueKey('tool-line')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('line-right')));
    await tester.tap(find.byKey(const ValueKey('line-right')));
    await tester.pump();
    expect(find.text(Strings.toolLineAt(2)), findsOneWidget);

    // The fraction bar: four parts, one coloured.
    await tester.tap(find.byKey(const ValueKey('tool-bar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bar-part-1')));
    await tester.pump();
    expect(find.text('1/4'), findsOneWidget);

    expect(server.practiceResults, isEmpty);
  });

  test('words of school mathematics are found with the letters joined to their front, and not their punctuation', () {
    String words(String text) => glossaryIn(text).map((w) => '${text.substring(w.$1, w.$2)}=${w.$3.term}').join(' | ');
    expect(words('פתרו את המשוואה. מהו x?'), 'המשוואה=משוואה');
    expect(words('מחסרים 1 משני האגפים.'), 'האגפים=אגף');
    expect(words('כדי שיהיה מכנה משותף, מרחיבים את 1/2'), 'מכנה משותף=מכנה משותף | מרחיבים=מרחיבים');
    expect(words('ובשבר הזה'), 'ובשבר=שבר');
    expect(words('שלום לכולם'), '');
  });

  testWidgets('a marked word opens its meaning, and the word being read aloud lights up', (tester) async {
    const line = 'פותחים סוגריים. מהו המקדם של x?';
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: Center(child: ReadingText(line)))),
    ));
    expect(find.text(line), findsOneWidget);

    await tester.tapOnText(find.textRange.ofSubstring('המקדם'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('meaning-term')), findsOneWidget);
    expect(find.text('מקדם'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // The voice reports the word it says; that word, and only that word, lights up.
    readingNow.value = wordAt(line, line.indexOf('מהו'));
    await tester.pump();
    final spans = (tester.widget<Text>(find.text(line)).textSpan! as TextSpan).children!.cast<TextSpan>();
    final lit = spans.where((s) => s.style?.backgroundColor != null).map((s) => s.text).join();
    expect(lit, 'מהו');
    readingNow.value = null;
  });

  test('the readable font, once the app carries it, is used by every text style, at the same sizes', () {
    final base = ThemeData();
    final themed = readingTheme(base, spaced: false, font: readableFontFamily);
    expect(themed.textTheme.bodyLarge!.fontFamily, readableFontFamily);
    expect(themed.textTheme.titleLarge!.fontFamily, readableFontFamily);
    expect(themed.primaryTextTheme.bodyMedium!.fontFamily, readableFontFamily);
    expect(themed.textTheme.bodyLarge!.fontSize, base.textTheme.bodyLarge!.fontSize);
    // Spacing alone keeps the font, and both together give both.
    expect(readingTheme(base, spaced: true).textTheme.bodyLarge!.fontFamily, base.textTheme.bodyLarge!.fontFamily);
    final both = readingTheme(base, spaced: true, font: readableFontFamily).textTheme.bodyLarge!;
    expect((both.fontFamily, both.height), (readableFontFamily, 1.7));
  });

  test('"3·x" is read the way a teacher says it', () {
    expect(spokenMath('3·x + 2 = 11'), '3 איקס ועוד 2 שווה 11');
    expect(spokenMath('x = 6 : 3'), 'איקס שווה 6 חלקי 3');
  });

  testWidgets('a solution is shown one step at a time, and the answer comes after the last step', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    server.twoSteps = true;
    await openEquations(tester);

    await tester.tap(find.text(Strings.practiceShowHow));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceStepNumber(1, 2)), findsOneWidget);
    expect(find.text('2·x = 6'), findsOneWidget);
    expect(find.text('x = 3'), findsNothing);
    expect(find.text(Strings.practiceTheAnswer('3')), findsNothing);

    await tester.dragUntilVisible(find.text(Strings.practiceNextStep), find.byType(ListView), const Offset(0, -200));
    await tester.ensureVisible(find.text(Strings.practiceNextStep));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceNextStep));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceStepNumber(2, 2)), findsOneWidget);
    expect(find.text('x = 3'), findsOneWidget);
    expect(find.text(Strings.practiceNextStep), findsNothing);
    expect(find.text(Strings.practiceTheAnswer('3')), findsOneWidget);
    // It is told as a conversation: someone asks how to start and what comes next. It does not end by saying that all is clear.
    expect(find.text(Strings.explainAskFirst), findsOneWidget);
    expect(find.text(Strings.explainAskMore[0]), findsOneWidget);
    expect(find.textContaining('עכשיו זה ברור'), findsNothing);
  });

  testWidgets('the mean can be answered at once, and the right number levels the days to show why', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TowersGame(
            heights: const [1, 5, 3],
            answers: const ['2', '3', '4'],
            onLevel: (answer) async => answer == '3',
          ),
        ),
      ),
    ));
    List<String?> heights() =>
        [for (var i = 0; i < 3; i++) tester.widget<Text>(find.byKey(ValueKey('height-$i'))).data];

    expect(find.text(Strings.towersAnswerAnyTime), findsOneWidget);
    // A number that is not the mean is "not yet", with a pointer to the days, and nothing moves.
    await tester.tap(find.byKey(const ValueKey('answer-4')));
    await tester.pumpAndSettle();
    expect(find.text('${Strings.episodeNotYet} ${Strings.towersUseDays}'), findsOneWidget);
    expect(heights(), ['1', '5', '3']);

    await tester.tap(find.byKey(const ValueKey('answer-3')));
    await tester.pumpAndSettle();
    expect(heights(), ['3', '3', '3']);
    expect(find.text(Strings.towersLevel(3)), findsOneWidget);
    expect(find.byKey(const ValueKey('answer-3')), findsNothing);
  });

  testWidgets('on a wide window the mouse wheel scrolls the home page from anywhere on it, not only over the column',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 618);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);

    final list = find.byKey(PracticeScreen.treeKey);
    double offset() => tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable)).first)
        .position.pixels;
    expect(offset(), 0);

    // The wheel, over the empty side of the page, well outside the column of content.
    final side = Offset(60, tester.view.physicalSize.height / 2);
    final wheel = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(wheel.hover(side));
    await tester.sendEventToBinding(wheel.scroll(const Offset(0, 300)));
    await tester.pump();
    expect(offset(), greaterThan(0), reason: 'the wheel over the side of the page did nothing');

    // And over the column.
    final before = offset();
    final middle = Offset(tester.view.physicalSize.width / 2, tester.view.physicalSize.height / 2);
    await tester.sendEventToBinding(wheel.hover(middle));
    await tester.sendEventToBinding(wheel.scroll(const Offset(0, 200)));
    await tester.pump();
    expect(offset(), greaterThan(before));
  });

  testWidgets('the tabs stay on a page opened from home, and its trail leads back to the place in the tree',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);

    // On the questions: the tabs are still there, and the trail says where this is.
    expect(find.text('2·x + 1 = 7'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    final way = find.byType(TrailBar);
    expect(find.descendant(of: way, matching: find.text(Strings.tabHome)), findsOneWidget);
    expect(find.descendant(of: way, matching: find.text('${Strings.subjectMath} · כיתה ז')), findsOneWidget);
    expect(find.descendant(of: way, matching: find.text('פתרון משוואות ושאלות מילוליות')), findsOneWidget);

    // A place in the trail goes back to it on the home page, and the bar there says where that is.
    // On a phone the trail opens at its end, so the place is slid into view first.
    final trail = find.byType(TrailBar);
    final grade = find.descendant(of: trail, matching: find.text('${Strings.subjectMath} · כיתה ז'));
    await tester.ensureVisible(grade);
    await tester.pumpAndSettle();
    await tester.tap(grade);
    await tester.pumpAndSettle();
    expect(find.text('2·x + 1 = 7'), findsNothing);
    expect(find.byType(TrailBar), findsNothing);
    expect(find.textContaining('${Strings.subjectMath} · כיתה ז'), findsOneWidget);

    // Choosing the home tab while on a page opened from it goes back home too.
    await openEquations(tester);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(Strings.tabHome)));
    await tester.pumpAndSettle();
    expect(find.text('2·x + 1 = 7'), findsNothing);

    // So does the phone's back button, which closes the page and stays in the app.
    await openEquations(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('2·x + 1 = 7'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('help and the pause open over the whole app, tabs included', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);

    await tester.tap(find.text(Strings.crisisButton));
    await tester.pumpAndSettle();
    expect(find.byType(CrisisScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('calm-break')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(Strings.breakIntro), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    // Help is reachable from the pause as well.
    expect(find.text(Strings.crisisButton), findsOneWidget);
  });

  testWidgets('on a phone the map opens from the top of home, changes the class, and goes to a topic',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);

    await enter(tester, 'mathematics');
    // The bar says where the learner is, and opens the map.
    expect(find.text('${Strings.subjectMath} · כיתה ז'), findsOneWidget);
    await tester.tap(find.text(Strings.mapOpen));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(find.descendant(of: sheet, matching: find.text(Strings.mapTitle)), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('פתרון משוואות ושאלות מילוליות')), findsOneWidget);

    // Another class on the map shows its topics there.
    await tester.tap(find.descendant(of: sheet, matching: find.text('כיתה ו')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet, matching: find.text('פתרון משוואות ושאלות מילוליות')), findsNothing);

    // Choosing a topic closes the map and goes to it.
    await tester.tap(find.descendant(of: sheet, matching: find.text('כפל וחילוק')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('${Strings.subjectMath} · כיתה ו · כפל וחילוק'), findsOneWidget);
    expect(find.text('לוח הכפל'), findsOneWidget);
  });

  testWidgets('on a computer the map sits beside home and marks the topic in view', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);

    // The tree has the whole page. Inside a subject the map is beside its topics.
    expect(find.text(Strings.mapTitle), findsNothing);
    await enter(tester, 'mathematics');
    expect(find.text(Strings.mapTitle), findsOneWidget);

    await tester.tap(find.text('כיתה ו'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('map-0/0/0')));
    await tester.pumpAndSettle();
    expect(find.text('לוח הכפל'), findsOneWidget);
    expect(tester.widget<ListTile>(find.byKey(const ValueKey('map-0/0/0'))).selected, isTrue);
  });

  testWidgets('"not clear to me yet" sets a question aside without a guess or a solution, and an easier one follows',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);
    expect(find.text('2·x + 1 = 7'), findsOneWidget);

    await tester.tap(find.text(Strings.practiceNotSure));
    await tester.pumpAndSettle();

    // Recorded as not got on its own; the solution was never shown; the next question is easier and says why.
    expect(server.practiceResults, [false]);
    expect(find.text('x + 1 = 4'), findsOneWidget);
    expect(find.textContaining(Strings.practiceNotSureReply), findsOneWidget);
    expect(find.text(Strings.practiceTheAnswer('3')), findsNothing);
  });

  testWidgets('after two questions that did not come easily a pause is offered once, and nothing is lost',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    server.longSet = true;
    await openEquations(tester);

    await tester.tap(find.text(Strings.practiceNotSure));
    await tester.pumpAndSettle();
    expect(find.text(Strings.breakNudgeTitle), findsNothing);

    // The second one in a row, with more questions still to come.
    await tester.tap(find.text(Strings.practiceNotSure));
    await tester.pumpAndSettle();
    expect(find.text(Strings.breakNudgeTitle), findsOneWidget);

    // Carrying on keeps the place and the records.
    await tester.tap(find.text(Strings.breakNudgeGo));
    await tester.pumpAndSettle();
    expect(find.text(Strings.breakNudgeTitle), findsNothing);
    expect(find.text('3·x + 1 = 10'), findsOneWidget);
    expect(server.practiceResults, [false, false]);

    // It is not offered a second time in the same set.
    await tester.tap(find.text(Strings.practiceNotSure));
    await tester.pumpAndSettle();
    expect(find.text(Strings.breakNudgeTitle), findsNothing);
  });

  testWidgets('the learner can take a short pause at any time and come back to the same question', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    await openEquations(tester);

    await tester.tap(find.byKey(const ValueKey('calm-break')));
    // The circle keeps moving, so the screen never settles: step through time instead.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(Strings.breakIntro), findsOneWidget);
    expect(find.byKey(const ValueKey('breath-circle')), findsOneWidget);
    expect(find.text(Strings.breakIn), findsOneWidget);

    await tester.tap(find.text(Strings.breakBack));
    await tester.pumpAndSettle();
    expect(find.text('2·x + 1 = 7'), findsOneWidget);
  });

  testWidgets('with reduced motion the breathing circle stays still and the words still say when to breathe',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: CalmBreakScreen()),
      ),
    );
    // Nothing is animating, so the screen settles at once.
    await tester.pumpAndSettle();
    expect(find.textContaining(Strings.breakIn), findsOneWidget);
    expect(find.textContaining(Strings.breakOut), findsOneWidget);
  });

  testWidgets('where to start: a few questions with no verdict, then a path from the earliest skill and what is held',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);

    await enter(tester, 'mathematics');
    final tree = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text(Strings.startLink), 200, scrollable: tree);
    await tester.ensureVisible(find.text(Strings.startLink));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.startLink));
    await tester.pumpAndSettle();

    // It starts by saying it is not a test.
    expect(find.text(Strings.startIntro), findsOneWidget);
    await tester.tap(find.text(Strings.startBegin));
    await tester.pumpAndSettle();
    expect(find.text('6·7'), findsOneWidget);

    // An honest "not clear yet" on both questions. Nothing tells the learner how a question went.
    await tester.tap(find.text(Strings.practiceNotSure));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceNotYet), findsNothing);
    await tester.tap(find.text(Strings.practiceNotSure));
    await tester.pumpAndSettle();

    // Two in a row: a pause is offered, and carrying on goes to the result.
    expect(find.text(Strings.breakNudgeTitle), findsOneWidget);
    await tester.tap(find.text(Strings.breakNudgeGo));
    await tester.pumpAndSettle();

    expect(server.probeResults, [false, false]);
    expect(find.text(Strings.startPathTitle), findsOneWidget);
    expect(find.text('לוח הכפל'), findsOneWidget);
    expect(find.text(Strings.startFirst), findsOneWidget);
    expect(find.text(Strings.startPractise), findsOneWidget);
  });

  test('a line of mathematics is spoken in words, and a picture alone has nothing to say', () {
    expect(spokenMath('3·4 = 12'), '3 כפול 4 שווה 12');
    expect(spokenMath('7 − 2 + 1'), '7 פחות 2 ועוד 1');
    // Lines written under each other are heard apart.
    expect(spokenMath('7 = 7\n8 = 8'), '7 שווה 7, 8 שווה 8');
    expect(spokenMath('3/8'), '3 חלקי 8');

    // A Hebrew sentence is said in Hebrew; an English sentence in English, with its gap named.
    expect(spokenLine('חשבו.', '6·7', english: false), [const SpokenLine('חשבו.', 'he-IL'), const SpokenLine('6 כפול 7', 'he-IL')]);
    expect(spokenLine('בחרו.', 'She ___ happy.', english: true).last, const SpokenLine('She blank happy.', 'en-US'));
    expect(spokenLine('איך אומרים?', '💄', english: true), [const SpokenLine('איך אומרים?', 'he-IL')]);
    expect(
      spokenQuestion('בחרו.', 'She ___ happy.', ['am', 'is'], english: true).map((l) => l.language),
      ['he-IL', 'en-US', 'en-US', 'en-US'],
    );
  });

  testWidgets('english is a subject of its own, and its questions are answered by choosing a word', (tester) async {
    tester.view.devicePixelRatio = 1;
    // Tall enough for the welcome, the words of the world, and the grammar topics under them.
    tester.view.physicalSize = const Size(412, 3100);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);

    await enter(tester, 'english');
    expect(find.text('פתרון משוואות ושאלות מילוליות'), findsNothing);
    expect(find.text('am, is, are'), findsOneWidget);

    await tester.ensureVisible(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceGo));
    await tester.pumpAndSettle();
    expect(find.text('She ___ happy.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // A word that does not fit is not marked wrong, and another can be chosen.
    await tester.tap(find.text('are'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceNotYet), findsOneWidget);
    await tester.tap(find.text('is'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceSame), findsOneWidget);
  });

  testWidgets('someone from the world greets with a word of the day, and its words open in widening circles',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 2600);
    addTearDown(tester.view.reset);
    // The first day of the count: the first person greets, and the first word is shown.
    WelcomeHeader.today = () => DateTime.utc(1970, 1, 1);
    addTearDown(() => WelcomeHeader.today = DateTime.now);
    final server = await pumpApp(tester, ready: true, coaching: false);

    expect(find.text(Strings.personCaption('מיכל', 'לקוחה קבועה')), findsOneWidget);
    expect(find.text(Strings.wordOfDay), findsOneWidget);
    expect(find.text('lipstick'), findsOneWidget);
    expect(find.text('The lipstick is on the table.'), findsOneWidget);

    // Under English, before any grammar, are the words of the learner's own world. Only the heart is open.
    await enter(tester, 'english');
    expect(find.textContaining(Strings.wordsTitle), findsOneWidget);
    expect(find.text(Strings.wordsLater), findsNWidgets(2));

    await tester.ensureVisible(find.byKey(const ValueKey('words-1')));
    await tester.tap(find.byKey(const ValueKey('words-1')));
    await tester.pumpAndSettle();
    // A person of the world asks, by name. A word question is not a situation in the shop, so no role is said.
    expect(find.text('מיכל'), findsOneWidget);
    expect(find.text(Strings.personCaption('מיכל', 'לקוחה קבועה')), findsNothing);
    expect(find.text('איך אומרים את זה באנגלית?'), findsOneWidget);

    await tester.tap(find.text('lipstick'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.practiceSame), findsOneWidget);
    await tester.ensureVisible(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.practiceNextQuestion));
    await tester.pumpAndSettle();

    // The game is recorded, and the wider circle that opened is told as news, not as a score.
    expect(server.wordResults, [true]);
    expect(find.text(Strings.wordsNewCircle(Strings.wordsCircles[1])), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(Strings.wordsLater), findsOneWidget);
    expect(find.byKey(const ValueKey('words-2')), findsOneWidget);
  });

  testWidgets('the tutor opens a lesson from the lessons list', (tester) async {
    tester.view.devicePixelRatio = 1;
    // Tall enough for the welcome and the whole tree, so the lesson button is in view.
    tester.view.physicalSize = const Size(412, 1700);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);

    // The lesson sits in the tree, on the sub-topic it teaches.
    await enter(tester, 'mathematics');
    await tester.scrollUntilVisible(find.text(Strings.lessonOpen), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text(Strings.lessonOpen));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.lessonOpen));
    await tester.pumpAndSettle();

    expect(find.textContaining('סטודיו ללק'), findsOneWidget);
    expect(find.text('יצרת גוון משלך.'), findsOneWidget);
  });

  testWidgets('a stuck learner is shown the solution step by step, and can try again or move on', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true);

    await tester.tap(find.byTooltip(Strings.lessonOpen));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(Strings.lessonNext));
      await tester.pumpAndSettle();
    }
    FilledButton next() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, Strings.lessonNext));

    // The explanation works the numbers out from the step: 3 of 4, twice, is 6 of 8.
    await tester.tap(find.text(Strings.explainOpen));
    await tester.pumpAndSettle();
    expect(find.text(Strings.explainSmall(4, 3, 'ורוד', 1, 'לבן')), findsOneWidget);
    await tester.tap(find.text(Strings.explainMore));
    await tester.pumpAndSettle();
    expect(find.text(Strings.explainTimes(8, 2, 4)), findsOneWidget);
    await tester.tap(find.text(Strings.explainMore));
    await tester.pumpAndSettle();
    expect(find.text(Strings.explainIngredient('ורוד', 2, 3, 6)), findsOneWidget);

    // "I get it" closes the explanation and leaves the work to the learner.
    await tester.tap(find.text(Strings.explainGotIt));
    await tester.pumpAndSettle();
    expect(next().onPressed, isNull);

    // "Move on" fills the step in, so nobody is left stuck.
    await tester.tap(find.text(Strings.explainOpen));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.explainMoveOn));
    await tester.pumpAndSettle();
    expect(find.text(Strings.lessonMatch('הגוון')), findsOneWidget);
    expect(next().onPressed, isNotNull);
  });

  testWidgets('in the lesson the child pours until the mix matches, and nothing is marked wrong', (tester) async {
    // A phone held upright, where the whole game fits without scrolling.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true);

    await tester.tap(find.byTooltip(Strings.lessonOpen));
    await tester.pumpAndSettle();
    expect(find.textContaining('סטודיו ללק'), findsOneWidget);
    expect(find.text('יצרת גוון משלך.'), findsOneWidget);

    // Three sentences set the problem, then the game.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(Strings.lessonNext));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('8 חלקים'), findsWidgets);
    FilledButton next() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, Strings.lessonNext));
    expect(next().onPressed, isNull);

    Future<void> pour(String name, int times) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.text(name));
        await tester.pump();
      }
    }

    // A full container with the wrong mix is described, not marked wrong, and can be changed.
    await pour('ורוד', 8);
    expect(find.text(Strings.lessonNotYet('הגוון')), findsOneWidget);
    expect(next().onPressed, isNull);
    await tester.tap(find.text(Strings.lessonRemove));
    await tester.pump();
    await tester.tap(find.text(Strings.lessonRemove));
    await tester.pump();

    await pour('לבן', 2);
    expect(find.text(Strings.lessonMatch('הגוון')), findsOneWidget);
    expect(next().onPressed, isNotNull);

    await tester.tap(find.text(Strings.lessonNext));
    await tester.pumpAndSettle();
    expect(find.textContaining('6 מתוך 8'), findsOneWidget);
    expect(server.lessonStep, 4);
  });

  testWidgets('the weekly summary shows the numbers and marks a guess as a guess', (tester) async {
    await pumpApp(tester, ready: true);

    await tester.tap(find.text(Strings.tabSummary));
    await tester.pumpAndSettle();
    expect(find.text(Strings.summaryEmpty), findsOneWidget);

    await tester.tap(find.text(Strings.summaryCreate));
    await tester.pumpAndSettle();

    expect(find.text('נועה נרדמה לבד פעמיים'), findsOneWidget);
    expect(find.textContaining('2.8'), findsOneWidget);
    expect(find.text(Strings.summaryObserved), findsOneWidget);
    expect(find.text(Strings.summaryGuess), findsOneWidget);
    expect(find.text('להמשיך באותו צעד'), findsOneWidget);
  });

  /// Sets the window size for one test, in logical pixels.
  void setWindow(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  testWidgets('a phone has the tabs along the bottom', (tester) async {
    setWindow(tester, const Size(390, 800));
    await pumpApp(tester, ready: true);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('a computer has the tabs down the side and a readable column', (tester) async {
    setWindow(tester, const Size(1400, 900));
    await pumpApp(tester, ready: true);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.getSize(find.byType(TextField)).width, lessThan(760));

    await tester.tap(find.text(Strings.tabLog));
    await tester.pumpAndSettle();
    expect(find.text(Strings.logEmpty), findsOneWidget);
  });

  testWidgets('on a computer Enter sends the message and Shift+Enter does not', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final server = await pumpApp(tester, ready: true);

    await tester.enterText(find.byType(TextField), 'שורה ראשונה');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(server.coachMessages, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(server.coachMessages, ['שורה ראשונה']);

    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('resizing the window keeps a half-typed message', (tester) async {
    setWindow(tester, const Size(390, 800));
    await pumpApp(tester, ready: true);
    await tester.enterText(find.byType(TextField), 'טיוטה');

    tester.view.physicalSize = const Size(1400, 900);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('טיוטה'), findsOneWidget);
  });

  testWidgets('after a stretch without activity the parent is signed out', (tester) async {
    await pumpApp(tester, ready: true, idleTimeout: const Duration(minutes: 15));

    await tester.pump(const Duration(minutes: 10));
    await tester.tap(find.text(Strings.tabLog));
    await tester.pump(const Duration(minutes: 10));
    await tester.pumpAndSettle();
    // The tap restarted the clock, so the parent is still in.
    expect(find.text(Strings.logEmpty), findsOneWidget);

    await tester.pump(const Duration(minutes: 16));
    await tester.pumpAndSettle();
    expect(find.text(Strings.idleSignedOut), findsOneWidget);
    expect(find.text(Strings.tabLog), findsNothing);
  });

  testWidgets('the automatic sign-out leaves the crisis screen open', (tester) async {
    await pumpApp(tester, ready: true, idleTimeout: const Duration(minutes: 15));

    await tester.tap(find.text(Strings.crisisButton));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 16));
    await tester.pumpAndSettle();

    expect(find.byType(CrisisScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(Strings.idleSignedOut), findsOneWidget);
  });

  /// Opens the studio from the home page of a beauty world.
  Future<FakeServer> openStudio(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    await enter(tester, 'games');
    await tester.ensureVisible(find.byKey(const ValueKey('studio-open')));
    await tester.tap(find.byKey(const ValueKey('studio-open')));
    await tester.pumpAndSettle();
    return server;
  }

  Finder key(String name) => find.byKey(ValueKey(name));
  NailDesign shown(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.descendant(of: key('studio-hand'), matching: find.byType(CustomPaint)))
      .map((p) => p.painter)
      .whereType<NailsPainter>()
      .single
      .design;

  testWidgets('a nail is painted by the brush, and by one tap', (tester) async {
    await openStudio(tester);
    expect(shown(tester).nails.every((n) => n.bare), isTrue);

    // A tap paints the whole nail.
    await tester.tapAt(tester.getCenter(key('nail-1')));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[1].color, 1);

    // A short touch of the brush is not a whole nail yet; going over it is.
    await tester.tap(key('color-9'));
    await tester.pumpAndSettle();
    final nail = tester.getRect(key('nail-2'));
    final brush = await tester.startGesture(nail.topCenter + const Offset(-10, 8));
    await brush.moveBy(const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[2].bare, isTrue);
    for (final x in [-10.0, 2.0, 12.0]) {
      for (var y = 8.0; y < nail.height; y += 12) {
        await brush.moveTo(nail.topCenter + Offset(x, y));
      }
    }
    await brush.up();
    await tester.pumpAndSettle();
    expect(shown(tester).nails[2].color, 9);
    expect(shown(tester).nails[1].color, 1);

    // The remover takes it off.
    await tester.ensureVisible(key('color--1'));
    await tester.tap(key('color--1'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(key('nail-2')));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[2].bare, isTrue);
  });

  testWidgets('a question of the studio is drawn, and the answer goes on the drawing once it is found', (tester) async {
    addTearDown(() => studioPicture = null);
    studioPicture = _line;
    await openStudio(tester);
    await tester.tap(key('studio-tab-magic'));
    await tester.pumpAndSettle();
    String? seen() => tester.widget<QuestionPicture>(key('studio-picture')).answer;
    for (final (given, answer) in const [('10', null), ('21', '21')]) {
      expect(seen(), isNull);
      await tester.ensureVisible(key('studio-answer'));
      await tester.enterText(key('studio-answer'), given);
      await tester.ensureVisible(key('studio-try'));
      await tester.tap(key('studio-try'));
      await tester.pumpAndSettle();
      expect(seen(), answer);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('questions open the treats, and a picture is kept in the album', (tester) async {
    final server = await openStudio(tester);

    // A wrong answer is met with a hint; the treat waits.
    await tester.tap(key('studio-tab-magic'));
    await tester.pumpAndSettle();
    expect(key('studio-question'), findsOneWidget);
    await tester.enterText(key('studio-answer'), '10');
    await tester.tap(key('studio-try'));
    await tester.pumpAndSettle();
    expect(find.textContaining('נראה שהמספרים חוברו'), findsOneWidget);
    expect(key('studio-go'), findsNothing);
    expect(find.text('21'), findsNothing);
    await tester.enterText(key('studio-answer'), '21');
    await tester.tap(key('studio-try'));
    await tester.pumpAndSettle();
    await tester.tap(key('studio-go'));
    await tester.pumpAndSettle();
    expect(server.shopResults, [('g3-times', true)]);

    // The magic polish tells how it works, and paints.
    await tester.tap(key('finish-3'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.studioFacts[3]), findsOneWidget);
    await tester.tapAt(tester.getCenter(key('nail-3')));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[3].finish, 3);

    // Talking the solution through opens a treat too, and is written down as shown.
    await tester.tap(key('studio-tab-gems'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('studio-how'));
    await tester.tap(key('studio-how'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('studio-got-it'));
    await tester.tap(key('studio-got-it'));
    await tester.pumpAndSettle();
    await tester.tap(key('studio-go'));
    await tester.pumpAndSettle();
    expect(server.shopResults, [('g3-times', true), ('g3-times', false)]);

    // A gem is set where the nail was touched, and a second touch takes it off.
    await tester.tap(key('gem-6'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(key('nail-3')));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[3].gems.single.kind, 6);
    await tester.tapAt(tester.getCenter(key('nail-3')));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[3].gems, isEmpty);
    await tester.ensureVisible(key('pattern-1'));
    await tester.tap(key('pattern-1'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(key('nail-3')));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[3].pattern, 1);

    // A question can wait.
    await tester.tap(key('studio-tab-photo'));
    await tester.pumpAndSettle();
    await tester.tap(key('studio-later'));
    await tester.pumpAndSettle();
    expect(key('studio-shoot'), findsNothing);
    await tester.tap(key('studio-tab-photo'));
    await tester.pumpAndSettle();
    await tester.enterText(key('studio-answer'), '21');
    await tester.tap(key('studio-try'));
    await tester.pumpAndSettle();
    await tester.tap(key('studio-go'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('backdrop-4'));
    await tester.tap(key('backdrop-4'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('studio-shoot'));
    await tester.tap(key('studio-shoot'));
    await tester.pumpAndSettle();
    expect(find.textContaining(Strings.studioSaved), findsOneWidget);
    expect(server.album.single['backdrop'], 4);
    expect((server.album.single['nails'] as List)[3], {'color': 1, 'finish': 3, 'pattern': 1, 'gems': <dynamic>[]});
    expect(server.daysDone, ['studio-day']);

    // Another look: the treats stay open, and the day is not done twice.
    await tester.ensureVisible(key('studio-again'));
    await tester.tap(key('studio-again'));
    await tester.pumpAndSettle();
    expect(shown(tester).nails.every((n) => n.bare), isTrue);
    await tester.tap(key('studio-dice'));
    await tester.pumpAndSettle();
    expect(shown(tester).nails.any((n) => n.bare), isFalse);
    await tester.tap(key('studio-tab-photo'));
    await tester.pumpAndSettle();
    await tester.tap(key('studio-shoot'));
    await tester.pumpAndSettle();
    expect(server.daysDone, ['studio-day']);
    await tester.ensureVisible(key('studio-to-album'));
    await tester.tap(key('studio-to-album'));
    await tester.pumpAndSettle();
    expect(find.byType(Polaroid), findsNWidgets(2));
  });

  testWidgets('the studio fits larger text, a still screen, and answers to choose from', (tester) async {
    addTearDown(() => Support.current.value = {});
    await openStudio(tester);
    Support.current.value = {'big-text', 'calm', 'choose-answers'};
    await tester.pumpAndSettle();
    await tester.tap(key('studio-tab-magic'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('studio-option-21'));
    await tester.tap(key('studio-option-21'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('studio-go'));
    await tester.tap(key('studio-go'));
    await tester.pumpAndSettle();
    expect(key('finish-1'), findsOneWidget);
    // Whoever does not touch the picture can still paint every nail.
    final handle = tester.ensureSemantics();
    tester.semantics.tap(find.semantics.byLabel(Strings.studioNail(5)));
    await tester.pumpAndSettle();
    expect(shown(tester).nails[4].finish, 1);
    handle.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('while things move, the polish spreads and dries', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    await enter(tester, 'games');
    await tester.ensureVisible(key('studio-open'));
    Scene.animate = true;
    addTearDown(() => Scene.animate = false);
    await tester.tap(key('studio-open'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.tapAt(tester.getCenter(key('nail-0')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(shown(tester).nails[0].bare, isTrue);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(shown(tester).nails[0].color, 1);
    Scene.animate = false;
    await tester.pumpWidget(const SizedBox());
  });

  /// Opens the arena from the home page, where it waits in every world.
  Future<FakeServer> openArena(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    await enter(tester, 'games');
    await tester.ensureVisible(key('arena-open'));
    await tester.tap(key('arena-open'));
    await tester.pumpAndSettle();
    return server;
  }

  Future<void> press(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name));
    await tester.tap(key(name));
    await tester.pumpAndSettle();
  }

  Future<void> swipe(WidgetTester tester, Offset way) async {
    final field = tester.getRect(key('arena-field'));
    final finger = await tester.startGesture(field.bottomCenter - const Offset(0, 70));
    for (var i = 0; i < 6; i++) {
      await finger.moveBy(way / 6);
    }
    await finger.up();
    await tester.pumpAndSettle();
  }

  String said(WidgetTester tester) => tester.widget<Text>(key('arena-say')).data!;
  SportDesign shirt(WidgetTester tester) => (tester.widget<CustomPaint>(key('arena-shirt')).painter! as ShirtPainter).design;

  testWidgets('a swipe sends the ball where the finger points', (tester) async {
    await openArena(tester);
    expect(key('arena-say'), findsNothing);

    // A touch, or a finger that goes down, is not a shot.
    await swipe(tester, const Offset(0, 40));
    await swipe(tester, const Offset(0, -12));
    expect(key('arena-say'), findsNothing);

    await swipe(tester, const Offset(0, -130));
    expect([...Strings.arenaGoals, Strings.arenaStar], contains(said(tester)));

    // Far to the side it misses, and another ball comes. Nothing is counted.
    await swipe(tester, const Offset(150, -60));
    expect(Strings.arenaMissed, contains(said(tester)));

    // The three stars, each by a touch.
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(tester.getCenter(key('aim-$i')));
      await tester.pumpAndSettle();
    }
    expect([Strings.arenaStar, Strings.arenaTriple], contains(said(tester)));

    // The other game: a ball thrown at the middle goes in, one thrown a little aside touches the rim.
    await press(tester, 'sport-1');
    await tester.tapAt(tester.getCenter(key('aim-0')));
    await tester.pumpAndSettle();
    expect(Strings.arenaBaskets, contains(said(tester)));
    await tester.tapAt(tester.getCenter(key('aim-0')) + const Offset(70, 0));
    await tester.pumpAndSettle();
    expect(said(tester), Strings.arenaRim);
  });

  testWidgets('the words under a picture hold the answer, so they wait for the last step of the explanation', (tester) async {
    Widget told(int revealed) => MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: ExplainDialogue(
                  steps: const [MathLine(text: 'מצמידים שני משולשים.'), MathLine(text: 'חצי מהשטח:', math: '12 : 2 = 6')],
                  answer: '6',
                  revealed: revealed,
                  onNext: () {},
                  asker: const Voice(figure: Figure(skin: Color(0xFFF2C9A8), hair: Color(0xFF5A3825), shirt: Color(0xFFE85D9A), style: Hair.long)),
                  helper: const Voice(figure: Figure(skin: Color(0xFFF2C9A8), hair: Color(0xFF5A3825), shirt: Color(0xFFE85D9A), style: Hair.long)),
                  picture: const SolutionPicture(visual: SolutionVisual(kind: 'factors', numbers: [2, 6, 3]), world: null),
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(told(1));
    await tester.pumpAndSettle();
    expect(find.byType(SolutionPicture), findsOneWidget);
    expect(find.text(Strings.factorsCaption(2, 6, 3)), findsNothing);
    await tester.pumpWidget(told(2));
    await tester.pumpAndSettle();
    expect(find.byType(SolutionPicture), findsOneWidget);
    expect(find.text(Strings.factorsCaption(2, 6, 3)), findsOneWidget);
  });

  testWidgets('a learner who still does not see it gets another kind of help each time, and then something easier', (tester) async {
    addTearDown(() => plays = null);
    askedPlays.clear();
    final set = jsonDecode(jsonEncode(timesSet())) as Map<String, dynamic>;
    (set['teach'] as Map<String, dynamic>)['helpId'] = 'g3-times:1:e';
    plays = {'math': set, 'english': timesSet()};
    final server = await openArena(tester);
    expect(find.textContaining('עכשיו זה ברור'), findsNothing);

    // First the words, each in a plain sentence.
    await press(tester, 'explain-stuck');
    expect(key('help'), findsOneWidget);
    expect(key('help-word-0'), findsOneWidget);

    // Then something to move. What was found is said when the learner stops there.
    await press(tester, 'help-still');
    expect(tester.widget<Text>(key('help-say')).data, 'שורות: 0.');
    await press(tester, 'help-forward');
    expect(key('help-found'), findsNothing);
    await press(tester, 'help-forward');
    expect(find.text('3·2 = 6'), findsOneWidget);
    expect(key('help-found'), findsOneWidget);
    // Dragging on the picture moves it as well.
    await tester.drag(key('help-picture'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(key('help-say')).data, isNot('שורות: 2.'));

    // A smaller question. Any choice brings the reason.
    await press(tester, 'help-still');
    await press(tester, 'help-option-0');
    expect(key('help-why'), findsOneWidget);
    expect(find.text('3 + 3 = 6'), findsOneWidget);

    // A similar one, checked by the server. After an answer that is not it, another can be tried.
    await press(tester, 'help-still');
    await press(tester, 'help-option-0');
    expect(key('help-solved'), findsNothing);
    await press(tester, 'help-option-1');
    expect(key('help-solved'), findsOneWidget);
    expect(key('help-still'), findsNothing);
    // It is clear, so the game goes on, and nothing was recorded for asking.
    await press(tester, 'help-got-it');
    expect(key('play-explain'), findsNothing);
    expect(server.shopResults, isEmpty);

    // The next time it does not help at all: that is fine, and an easier topic comes.
    await tester.pumpWidget(const SizedBox());
    plays = {'math': set, 'english': timesSet()};
    final again = await openArena(tester);
    await press(tester, 'explain-stuck');
    await press(tester, 'help-way-similar');
    await press(tester, 'help-still');
    expect(key('help-rest'), findsOneWidget);
    await press(tester, 'help-easier');
    expect(askedPlays.last, 'before:g3-times');
    expect(again.shopResults, [('g3-times', false)]);
    expect(key('play-explain'), findsOneWidget);
  });

  testWidgets('in an English game, and where there is no help to give, there is no button for it', (tester) async {
    addTearDown(() => plays = null);
    plays = {'math': timesSet(), 'english': timesSet()};
    await openArena(tester);
    expect(key('play-explain'), findsOneWidget);
    expect(key('explain-stuck'), findsNothing);
    expect(hasHelp('g9-quadratic-equations:12:e'), isTrue);
    // In practice an English question has an example and a similar question. The words of the learner's world have none.
    expect(hasHelp('en5-be-forms:3'), isTrue);
    expect(hasHelp('en-words-1:3'), isFalse);
  });

  testWidgets('the help fits a small phone with large letters, and stands still on a calm screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final api = ApiClient(baseUrl: 'http://test', tokens: MemoryTokenStore()..write(const Tokens(access: 'a', refresh: 'r')), httpClient: (FakeServer()..consented = true).client);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6), disableAnimations: true), child: child!),
      home: Builder(builder: (context) => TextButton(onPressed: () => showHelp(context, api: api, questionId: 'g3-times:1'), child: const Text('open'))),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      expect(tester.takeException(), isNull);
      await press(tester, 'help-still');
    }
    // Opened where there is no other topic to go to, it does not offer one.
    expect(key('help-rest'), findsOneWidget);
    expect(key('help-easier'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a topic that came by chance can be changed for another', (tester) async {
    addTearDown(() => plays = null);
    askedPlays.clear();
    plays = {'math': timesSet(), 'english': timesSet()};
    await openArena(tester);
    await press(tester, 'play-other');
    expect(askedPlays.last, startsWith('arena:math:'));
    expect(askedPlays.last, isNot('arena:math:null'));
    expect(key('play-explain'), findsOneWidget);
  });

  testWidgets('in the arena a question is answered by sending the ball to its answer', (tester) async {
    addTearDown(() => plays = null);
    askedPlays.clear();
    plays = {'math': timesSet(), 'english': timesSet()};
    final server = await openArena(tester);

    // First an example, told step by step.
    expect(key('play-explain'), findsOneWidget);
    expect(find.text('לוח הכפל'), findsOneWidget);
    expect(find.text('2·6'), findsOneWidget);
    await press(tester, 'play-start');

    // Another answer brings what it really is, and stays out of the way after that. Nothing is recorded yet.
    expect(find.text('3·7'), findsOneWidget);
    await tester.tapAt(tester.getCenter(key('answer-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(key('play-hint')).data, contains('נראה שהמספרים חוברו'));
    expect(key('answer-0'), findsNothing);
    expect(key('play-solved'), findsNothing);
    expect(server.shopResults, isEmpty);

    // A swipe straight ahead reaches the right one. What was learned is written whole.
    await swipe(tester, const Offset(0, -130));
    expect(find.descendant(of: key('play-solved'), matching: find.text('3·7 = 21')), findsOneWidget);
    expect(server.shopResults, [('g3-times', false)]);

    // After one that took help comes one with smaller numbers.
    await press(tester, 'play-next');
    expect(find.text('2·5'), findsOneWidget);
    await tester.tapAt(tester.getCenter(key('answer-1')));
    await tester.pumpAndSettle();
    expect(server.shopResults, [('g3-times', false), ('g3-times', true)]);
    // Two rounds open the magic balls, with no other question.
    expect(said(tester), Strings.playOpened(Strings.arenaTreats[0]));
    await press(tester, 'play-next');

    // The solution can be opened in the middle, and then the learner sends the ball.
    await press(tester, 'play-how');
    expect(key('play-explain'), findsOneWidget);
    await press(tester, 'play-start');
    await tester.tapAt(tester.getCenter(key('answer-1')));
    await tester.pumpAndSettle();
    expect(server.shopResults.last, ('g3-times', false));
    await press(tester, 'play-next');
    expect(key('play-set-done'), findsOneWidget);

    // Another set is about something else.
    await press(tester, 'play-more-math');
    expect(askedPlays.take(2), ['arena:math:null', 'arena:math:g3-times']);
    expect(key('play-explain'), findsOneWidget);
    await press(tester, 'play-subject-english');
    expect(askedPlays.last, 'arena:english:null');

    // With the hoop, the ball that is sent to the right answer goes in.
    await press(tester, 'play-start');
    await press(tester, 'arena-tab-ball');
    await press(tester, 'sport-1');
    await tester.tapAt(tester.getCenter(key('answer-1')));
    await tester.pumpAndSettle();
    expect(key('play-solved'), findsOneWidget);
  });

  testWidgets('in the studio the nails are painted as the answer', (tester) async {
    addTearDown(() => plays = null);
    plays = {'math': timesSet(count: true), 'english': orderSet()};
    final server = await openStudio(tester);
    await press(tester, 'play-start');
    Future<void> paint(int nail) async {
      await tester.tapAt(tester.getCenter(key('nail-$nail')));
      await tester.pumpAndSettle();
    }

    // As many nails as the answer. Two are not three, and the reason comes.
    expect(key('studio-check'), findsNothing);
    await paint(1);
    await paint(2);
    expect(key('counted-2'), findsOneWidget);
    await press(tester, 'studio-check');
    expect(tester.widget<Text>(key('play-hint')).data, contains(Strings.studioCounted(2, 'רמז על 2')));
    await paint(3);
    // The same nail again is not another nail.
    await paint(3);
    await press(tester, 'studio-check');
    expect(find.text('1·3 = 3'), findsOneWidget);
    expect(server.shopResults, [('g3-times', false)]);
    await press(tester, 'play-next');

    // Nails that are painted already can be painted for the next answer too.
    for (final nail in [0, 1, 2, 3]) {
      await paint(nail);
    }
    await press(tester, 'studio-check');
    expect(server.shopResults.last, ('g3-times', true));
    expect(find.text(Strings.playOpened(Strings.studioTreats[0])), findsOneWidget);
    await press(tester, 'play-next');

    // An order in English: first its words, and then each finger that is painted says its name.
    await press(tester, 'play-more-english');
    expect(find.text('ring finger'), findsOneWidget);
    await press(tester, 'play-start');
    await paint(1);
    expect(tester.widget<Text>(key('play-hint')).data, contains('אצבע מורה'));
    await paint(3);
    expect(tester.widget<Text>(key('play-hint')).data, contains('red = אדום'));
    await press(tester, 'color-0');
    await paint(3);
    expect(tester.widget<Text>(key('play-hint')).data, contains('ring finger'));
    await paint(0);
    expect(find.text('✨ צובעים את הקמיצה ואת האגודל באדום.'), findsOneWidget);
    expect(server.shopResults, hasLength(2));
  });

  /// Opens the lab from the home page of a beauty world.
  Future<FakeServer> openLab(WidgetTester tester, {Size size = const Size(412, 915)}) async {
    addTearDown(() => plays = null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    await enter(tester, 'games');
    await press(tester, 'lab-open');
    return server;
  }

  String text(WidgetTester tester, String name) => tester.widget<Text>(key(name)).data!;

  testWidgets('in the lab an amount is worked out, and what is made is kept and used', (tester) async {
    plays = {'math': labSet(), 'english': labSet(english: true)};
    final server = await openLab(tester);
    expect(key('play-later'), findsNothing);
    await press(tester, 'play-start');
    expect(key('play-banner'), findsNothing);
    await press(tester, 'lab-kind-0');

    // Five is what comes from adding: it says so, and nothing is recorded.
    await press(tester, 'lab-add-5');
    await press(tester, 'lab-check');
    expect(text(tester, 'play-hint'), contains('נראה שהמספרים חוברו'));
    expect(server.shopResults, isEmpty);
    await press(tester, 'lab-add-1');
    await press(tester, 'lab-add-1');
    // An amount that no mistake explains gets the first step.
    await press(tester, 'lab-check');
    expect(text(tester, 'play-hint'), contains('אותו מספר חוזר'));
    await press(tester, 'lab-add--1');
    expect(text(tester, 'lab-amount'), Strings.labInGlass(6));
    await press(tester, 'lab-check');
    expect(find.text('2·3 = 6'), findsOneWidget);
    expect(server.shopResults, [('g3-times', false)]);
    // The way on is a choice of the learner, and not a button.
    expect(key('play-next'), findsNothing);
    expect(text(tester, 'play-instead'), Strings.labFirst);
    await press(tester, 'lab-color-1');

    // The glass is empty again. It can be filled by a finger, to the line of 8 out of 20.
    expect(text(tester, 'lab-amount'), Strings.labInGlass(0));
    final glass = tester.getRect(key('lab-glass')).deflate(0);
    final scale = glass.height / (glassRect.height + 20);
    await tester.tapAt(Offset(glass.center.dx, glass.bottom - (10 + glassRect.height * 8 / 20) * scale));
    await tester.pumpAndSettle();
    expect(text(tester, 'lab-amount'), Strings.labInGlass(8));
    await press(tester, 'lab-check');
    await press(tester, 'lab-color-2');
    // Yellow and blue make green.
    expect(find.text('צהוב + כחול = ירוק!'), findsOneWidget);

    await press(tester, 'lab-add-10');
    await press(tester, 'lab-add-1');
    await press(tester, 'lab-add-1');
    await press(tester, 'lab-check');
    await press(tester, 'lab-top-1');
    for (var i = 0; i < 5; i++) {
      await press(tester, 'lab-stir-button');
    }
    expect(text(tester, 'lab-name'), 'לק ירוק עם לבבות');
    expect(find.textContaining(Strings.labNewColor), findsOneWidget);
    expect(server.labShelf, [{'kind': 0, 'first': 1, 'second': 2, 'topping': 1}]);
    expect(server.shopResults, hasLength(3));

    // The polish is in the hand at once, with its hearts, and no question waits there.
    await press(tester, 'lab-try');
    expect(key('play-explain'), findsNothing);
    expect(key('studio-to-lab'), findsNothing);
    await tester.tapAt(tester.getCenter(key('nail-2')));
    await tester.pumpAndSettle();
    expect((shown(tester).nails[2].color, shown(tester).nails[2].pattern), (22, 5));
    expect(key('mixed-22-0-5'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await press(tester, 'lab-more');
    expect(key('play-set-done'), findsOneWidget);

    // It stands on the shelf, and its colour is in the book.
    await press(tester, 'lab-shelf');
    expect(key('lab-found-22'), findsOneWidget);
    expect(key('lab-hidden-16'), findsOneWidget);
    expect(key('lab-made-0'), findsOneWidget);
  });

  testWidgets('a recipe in English is read, and dripped into the glass', (tester) async {
    plays = {'math': labSet(), 'english': labSet(english: true)};
    final server = await openLab(tester);
    await press(tester, 'play-subject-english');
    await press(tester, 'play-start');
    await press(tester, 'lab-kind-2');
    // What the recipe refuses is named.
    await press(tester, 'lab-item-3');
    await press(tester, 'lab-check');
    expect(text(tester, 'play-hint'), contains('rose'));
    await press(tester, 'lab-empty');
    await press(tester, 'lab-item-2');
    await press(tester, 'lab-check');
    expect(text(tester, 'play-hint'), contains('honey'));
    await press(tester, 'lab-item-0');
    await press(tester, 'lab-check');
    expect(text(tester, 'play-hint'), contains('two drops'));
    await press(tester, 'lab-item-2');
    expect(find.descendant(of: key('lab-count-2'), matching: find.text('2')), findsOneWidget);
    await press(tester, 'lab-check');
    expect(key('play-solved'), findsOneWidget);
    expect(server.shopResults, isEmpty);
  });

  testWidgets('the lab opens from the studio, and its polishes wait on the shelf there', (tester) async {
    plays = {'math': labSet(), 'english': orderSet()};
    addTearDown(() => plays = null);
    final server = await openStudio(tester);
    await press(tester, 'play-start');
    server.labShelf.add({'kind': 0, 'first': 0, 'second': 3, 'topping': 0});
    await press(tester, 'studio-lab');
    expect(find.text(Strings.labTitle), findsWidgets);
    await press(tester, 'play-start');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await press(tester, 'mixed-19-1-0');
    await tester.tapAt(tester.getCenter(key('nail-1')));
    await tester.pumpAndSettle();
    expect((shown(tester).nails[1].color, shown(tester).nails[1].finish), (19, 1));
  });

  testWidgets('everything that is made can be tried, also when nothing moves', (tester) async {
    plays = {'math': labSet()};
    final server = await openLab(tester);
    server.labShelf.clear();
    for (final kind in [1, 2, 3]) {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: LabTryScreen(key: ValueKey(kind), mix: LabMix(kind: kind, first: 0, second: 3, topping: kind)),
      ));
      await tester.pumpAndSettle();
      expect(find.text(Strings.labTryHints[kind]), findsOneWidget);
      final painter = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((p) => p.painter).whereType<LabTryPainter>().single;
      final area = tester.getRect(key('lab-try-area'));
      final middle = kind == 1 ? area.topLeft + fingers[2].toBoard(fingers[2].rect.center) * (area.width / handBoard.width) : area.center;
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(kind == 1 ? painter.scene.wet : painter.scene.puffs, isNotEmpty);
      if (kind == 2) {
        // The same bubble is popped by a second touch.
        await tester.tapAt(middle);
        await tester.pumpAndSettle();
        expect(painter.scene.puffs, isEmpty);
      }
      expect(key('lab-back'), findsOneWidget);
    }
  });

  testWidgets('gel is spread on the nails, by a mouse that only moves or by a touch, and it stays there', (tester) async {
    const mix = LabMix(kind: 1, first: 0, second: 2, topping: 2);
    await tester.pumpWidget(const MaterialApp(home: LabTryScreen(mix: mix)));
    await tester.pumpAndSettle();
    final scene = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((p) => p.painter).whereType<LabTryPainter>().single.scene;
    final area = tester.getRect(key('lab-try-area'));
    Offset on(int nail, double u, double v) {
      final r = fingers[nail].rect;
      return area.topLeft + fingers[nail].toBoard(r.topLeft + Offset(r.width * u, r.height * v)) * (area.width / handBoard.width);
    }

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    // The skin takes no gel, and the hint stays.
    await mouse.addPointer(location: area.topLeft + const Offset(2, 2));
    await mouse.moveTo(area.center);
    await tester.pumpAndSettle();
    await tester.tapAt(area.center);
    await tester.pumpAndSettle();
    expect(scene.wet, isEmpty);
    expect(find.text(Strings.labTryHints[1]), findsOneWidget);

    // One pass begins a nail, and more of them finish it.
    await mouse.moveTo(on(2, 0.5, 0.1));
    await mouse.moveTo(on(2, 0.5, 0.2));
    await tester.pumpAndSettle();
    expect(scene.wet.keys, [2]);
    expect(scene.done(2), isFalse);
    for (final v in [0.35, 0.5, 0.65, 0.8]) {
      await mouse.moveTo(on(2, 0.1, v));
      await mouse.moveTo(on(2, 0.9, v));
    }
    await tester.pumpAndSettle();
    expect(scene.done(2), isTrue);
    expect(scene.wet[2]!.after.color, mixedColor(mix.first, mix.second));
    expect(scene.covered, isFalse);

    for (final i in [0, 1, 3, 4]) {
      expect(key('lab-gel-done'), findsNothing);
      await tester.tapAt(on(i, 0.5, 0.5));
      await tester.pumpAndSettle();
    }
    expect(key('lab-gel-done'), findsOneWidget);
    // Long after, the gel is still there.
    scene.step(10);
    expect(scene.covered, isTrue);
  });

  testWidgets('the lab fits larger text and a small screen, and moves without a finger', (tester) async {
    addTearDown(() => Support.current.value = {});
    plays = {'math': labSet(), 'english': labSet(english: true)};
    await openLab(tester);
    Support.current.value = {'big-text', 'calm'};
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    await press(tester, 'play-start');
    await press(tester, 'lab-kind-3');
    final handle = tester.ensureSemantics();
    tester.semantics.increase(find.semantics.byLabel(Strings.labGlass));
    await tester.pumpAndSettle();
    expect(text(tester, 'lab-amount'), Strings.labInGlass(1));
    handle.dispose();
    await press(tester, 'lab-add-5');
    await press(tester, 'lab-check');
    await press(tester, 'lab-color-0');
    await press(tester, 'lab-shelf');
    expect(tester.takeException(), isNull);
  });

  testWidgets('while things move, the glass is poured into the pot and the pot is stirred by a finger', (tester) async {
    plays = {'math': labSet()};
    addTearDown(() => plays = null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final server = await pumpApp(tester, ready: true, coaching: false);
    await enter(tester, 'games');
    await tester.ensureVisible(key('lab-open'));
    Scene.animate = true;
    addTearDown(() => Scene.animate = false);
    Future<void> run([int frames = 20]) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    Future<void> tap(String name) async {
      await tester.ensureVisible(key(name));
      await tester.tap(key(name));
      await run();
    }

    await tester.tap(key('lab-open'));
    await run(30);
    await tap('play-start');
    await tap('lab-kind-1');
    LabScene scene() => tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((p) => p.painter).whereType<LabTablePainter>().last.scene;
    for (final (amounts, choice) in [([5, 1], 'lab-color-0'), ([5, 1, 1, 1], 'lab-color-3'), ([10, 1, 1], 'lab-top-0')]) {
      for (final by in amounts) {
        await tap('lab-add-$by');
      }
      await tester.tap(key('lab-check'));
      await run(6);
      expect(scene().pour, isNotNull);
      await run(40);
      expect(scene().pour, isNull);
      await tap(choice);
    }
    expect(scene().fill, greaterThan(0.9));
    final table = tester.getCenter(key('lab-table'));
    final finger = await tester.startGesture(table);
    for (var i = 0; i < 60 && server.labShelf.isEmpty; i++) {
      await finger.moveTo(table + Offset.fromDirection(i * 0.6, 45));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await finger.up();
    await run();
    expect(server.labShelf, [{'kind': 1, 'first': 0, 'second': 3, 'topping': 0}]);
    expect(key('lab-result'), findsOneWidget);
    Scene.animate = false;
    await tester.pumpWidget(const SizedBox());
  });

  test('two colours make one, whichever comes first, and every colour has a name', () {
    final all = {for (var a = 0; a < pigments.length; a++) for (var b = 0; b < pigments.length; b++) mixedColor(a, b)};
    expect(all, {for (var i = firstMixed; i < firstMixed + mixedColors; i++) i});
    expect(nailColors.length, firstMixed + mixedColors);
    expect(Strings.colorNames.length, nailColors.length);
    expect(mixedColor(2, 1), mixedColor(1, 2));
    expect([mixedColor(0, 1), mixedColor(0, 2), mixedColor(0, 3), mixedColor(1, 2)].map((c) => Strings.colorNames[c]), ['כתום', 'סגול', 'ורוד', 'ירוק']);
    expect([Strings.labKinds.length, Strings.labTry.length, Strings.labTryHints.length], [labKinds, labKinds, labKinds]);
    expect(Strings.labToppings.length, labToppings);
    expect([Strings.labItems.length, Strings.labItemsEnglish.length], [labItems.length, labItems.length]);
  });

  testWidgets('what is learned in the games fits larger text and a small screen', (tester) async {
    addTearDown(() {
      plays = null;
      Support.current.value = {};
    });
    plays = {'math': timesSet(count: true), 'english': orderSet()};
    await openStudio(tester);
    Support.current.value = {'big-text', 'calm'};
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    await press(tester, 'play-subject-english');
    await press(tester, 'play-start');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    plays = {'math': timesSet()};
    await enter(tester, 'games');
    await press(tester, 'arena-open');
    await press(tester, 'play-start');
    await tester.tapAt(tester.getCenter(key('answer-0')));
    await tester.pumpAndSettle();
    expect(key('play-hint'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a shirt with a number becomes a card in the collection', (tester) async {
    final server = await openArena(tester);
    await press(tester, 'arena-tab-shirt');
    await press(tester, 'color-0');
    await press(tester, 'part-1');
    await press(tester, 'color-4');
    await press(tester, 'part-2');
    await press(tester, 'pattern-3');
    await press(tester, 'part-3');
    await press(tester, 'digit-2');
    await press(tester, 'digit-3');
    expect((shirt(tester).shirt, shirt(tester).trim, shirt(tester).pattern, shirt(tester).number), (0, 4, 3, 23));

    // The magic waits behind a question: a wrong answer brings a hint, and help opens it as well.
    await press(tester, 'arena-tab-magic');
    await tester.enterText(key('studio-answer'), '10');
    await press(tester, 'studio-try');
    expect(key('studio-go'), findsNothing);
    await press(tester, 'studio-later');
    expect(key('magic-1'), findsNothing);
    await press(tester, 'arena-tab-magic');
    await press(tester, 'studio-how');
    while (key('studio-got-it').evaluate().isEmpty) {
      await press(tester, 'explain-next');
    }
    await press(tester, 'studio-got-it');
    await press(tester, 'studio-go');
    expect(find.text(Strings.arenaMagicFacts[1]), findsOneWidget);
    await press(tester, 'magic-2');

    for (final tab in ['stadium', 'card']) {
      await press(tester, 'arena-tab-$tab');
      await tester.enterText(key('studio-answer'), '21');
      await press(tester, 'studio-try');
      await press(tester, 'studio-go');
    }
    await press(tester, 'frame-3');
    expect(server.daysDone, isEmpty);
    await press(tester, 'arena-print');
    expect(find.textContaining(Strings.arenaSaved), findsOneWidget);
    expect(server.cards.single, {'sport': 0, 'shirt': 0, 'trim': 4, 'pattern': 3, 'number': 23, 'ball': 13, 'panels': 12, 'magic': 2, 'stadium': 1, 'frame': 3});
    expect(server.daysDone, ['arena-day']);

    // Another card, by surprise. The day is still done once.
    await press(tester, 'arena-again');
    await press(tester, 'arena-dice');
    await press(tester, 'arena-tab-card');
    await press(tester, 'arena-print');
    expect(server.daysDone, ['arena-day']);
    await press(tester, 'arena-to-album');
    expect(find.byType(SportCardPicture), findsNWidgets(2));
  });

  testWidgets('the arena fits larger text, a still screen, and answers to choose from', (tester) async {
    addTearDown(() => Support.current.value = {});
    await openArena(tester);
    Support.current.value = {'big-text', 'calm', 'choose-answers'};
    await tester.pumpAndSettle();
    await press(tester, 'arena-tab-stadium');
    await press(tester, 'studio-option-21');
    await press(tester, 'studio-go');
    await press(tester, 'arena-tab-ball');
    // Whoever does not touch the picture can still play.
    final handle = tester.ensureSemantics();
    tester.semantics.tap(find.semantics.byLabel(Strings.arenaAim(2)));
    await tester.pumpAndSettle();
    expect(said(tester), Strings.arenaStar);
    handle.dispose();
    await press(tester, 'arena-tab-shirt');
    await press(tester, 'part-3');
    expect(tester.takeException(), isNull);
  });

  testWidgets('while things move, the ball flies before it lands', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    await pumpApp(tester, ready: true, coaching: false);
    await enter(tester, 'games');
    await tester.ensureVisible(key('arena-open'));
    Scene.animate = true;
    addTearDown(() => Scene.animate = false);
    Future<void> run(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    await tester.tap(key('arena-open'));
    await run(20);
    for (final sport in [0, 1]) {
      await tester.tap(key('sport-$sport'));
      await run(3);
      await tester.tapAt(tester.getCenter(key('aim-0')));
      await run(8);
      expect(key('arena-say'), findsNothing);
      await run(22);
      expect(key('arena-say'), findsOneWidget);
      await run(60);
      expect(key('arena-say'), findsNothing);
    }
    Scene.animate = false;
    await tester.pumpWidget(const SizedBox());
  });

  test('no word of the arena speaks to a boy or to a girl', () {
    final words = [
      Strings.arenaCardBody, ...Strings.arenaHints, ...Strings.arenaMagicFacts, ...Strings.arenaStadiumFacts, ...Strings.arenaIdeas, ...Strings.arenaGoals, //
      ...Strings.arenaBaskets, ...Strings.arenaMissed, ...Strings.arenaWow, Strings.arenaSpin, Strings.arenaRim, Strings.arenaNotSaved,
    ].join(' ').split(RegExp(r'[\s,.!?:]+'));
    for (final word in ['צריכה', 'צריך', 'אתה', 'מוכן', 'מוכנה', 'אלוף', 'אלופה', 'בחר', 'בחרי', 'לוקח', 'לוקחת']) {
      expect(words, isNot(contains(word)));
    }
    expect(Strings.arenaMagics.length, ballMagics.length);
    expect(Strings.arenaMagicFacts.length, ballMagics.length);
    expect(Strings.arenaStadiums.length, stadiums.length);
    expect(Strings.arenaStadiumFacts.length, stadiums.length);
  });
}

/// The name of the class open in the class tree, even when another page is over it.
String? _openClass(WidgetTester tester) {
  final tree = tester.widget<ClassTree>(find.byType(ClassTree, skipOffstage: false).first);
  return tree.classes[tree.chosen];
}
