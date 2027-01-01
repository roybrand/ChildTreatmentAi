import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'token_store.dart';

/// The API answered with an error, or could not be reached (status 0).
class ApiException implements Exception {
  const ApiException(this.status, [this.title]);

  final int status;
  final String? title;

  bool get isConsentRequired => status == 409 && title == 'consent_required';
  bool get isUnauthorized => status == 401;
  bool get isNetwork => status == 0;

  @override
  String toString() => 'ApiException($status, $title)';
}

/// The only place the app talks to the server.
class ApiClient {
  ApiClient({required this.baseUrl, required this.tokens, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  /// Set at build time: flutter run --dart-define=API_BASE_URL=https://...
  static const defaultBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:5080');

  // A coach reply is two model calls on the server and can take half a minute.
  static const _timeout = Duration(seconds: 90);

  final String baseUrl;
  final TokenStore tokens;
  final http.Client _http;

  // ---- Account ----

  Future<void> register(String email, String password) async {
    await _send('POST', '/auth/register', body: {'email': email, 'password': password}, authorized: false);
  }

  Future<void> login(String email, String password) async {
    final json = await _send('POST', '/auth/login', body: {'email': email, 'password': password}, authorized: false);
    await _storeTokens(json as Map<String, dynamic>);
  }

  Future<void> logout() => tokens.clear();

  Future<bool> hasSession() async => await tokens.read() != null;

  Future<void> giveConsent(String consentVersion) async {
    await _send('POST', '/api/family/consent', body: {'accepted': true, 'consentVersion': consentVersion});
  }

  Future<void> deleteFamily() async {
    await _send('DELETE', '/api/family');
    await tokens.clear();
  }

  Future<Features> features() async {
    final json = await _send('GET', '/api/features', authorized: false);
    return Features.fromJson(json as Map<String, dynamic>);
  }

  // ---- Children ----

  Future<List<Child>> children() async => _list(await _send('GET', '/api/children'), Child.fromJson);

  /// Saves the ways the app fits how a learner learns.
  Future<Child> setSupports(String childId, Set<String> supports) async {
    final json = await _send('PUT', '/api/children/$childId/supports', body: {'supports': supports.toList()});
    return Child.fromJson(json as Map<String, dynamic>);
  }

  /// Corrects the class the learner is in, for one who is ahead of or behind their birth year.
  Future<Child> setGrade(String childId, int grade) async =>
      Child.fromJson(await _send('PUT', '/api/children/$childId/grade', body: {'grade': grade}) as Map<String, dynamic>);

  Future<Child> addChild(String nickname, int birthYear) async {
    final json = await _send('POST', '/api/children', body: {'nickname': nickname, 'birthYear': birthYear});
    return Child.fromJson(json as Map<String, dynamic>);
  }

  // ---- Accommodations ----

  Future<List<Accommodation>> accommodations(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/accommodations'), Accommodation.fromJson);

  Future<Accommodation> addAccommodation(String childId, String description) async {
    final json = await _send('POST', '/api/children/$childId/accommodations', body: {'description': description});
    return Accommodation.fromJson(json as Map<String, dynamic>);
  }

  Future<Accommodation> updateAccommodation(
      String childId, String id, AccommodationStatus status, String? plannedChange) async {
    final json = await _send('PATCH', '/api/children/$childId/accommodations/$id',
        body: {'status': Accommodation.statusToJson(status), 'plannedChange': plannedChange});
    return Accommodation.fromJson(json as Map<String, dynamic>);
  }

  // ---- Daily log ----

  Future<List<LogEntry>> log(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/log'), LogEntry.fromJson);

  Future<LogEntryResult> addLogEntry(
    String childId, {
    required DateTime date,
    required String whatHappened,
    String? childReaction,
    String? parentResponse,
    int? parentMood,
  }) async {
    final json = await _send('POST', '/api/children/$childId/log', body: {
      'date': _dateOnly(date),
      'whatHappened': whatHappened,
      'childReaction': _nullIfBlank(childReaction),
      'parentResponse': _nullIfBlank(parentResponse),
      'parentMood': parentMood,
    }) as Map<String, dynamic>;
    return LogEntryResult(
      entry: LogEntry.fromJson(json['entry'] as Map<String, dynamic>),
      crisis: json['crisis'] != null,
    );
  }

  // ---- Coach ----

  Future<List<CoachMessage>> coachHistory(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/coach/messages'), CoachMessage.fromJson);

  Future<CoachMessage> sendToCoach(String childId, String text) async {
    final json = await _send('POST', '/api/children/$childId/coach/messages', body: {'text': text});
    return CoachMessage.fromReply(json as Map<String, dynamic>);
  }

  // ---- Profile ----

  Future<List<ProfileItem>> profileItems(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/profile-items'), ProfileItem.fromJson);

  Future<ProfileItem> addProfileItem(String childId, String section, String text) async {
    final json = await _send('POST', '/api/children/$childId/profile-items', body: {'section': section, 'text': text});
    return ProfileItem.fromJson(json as Map<String, dynamic>);
  }

  /// Accepts or rejects an item the Profile Agent wrote down, or removes one the parent no longer wants.
  Future<void> setProfileItem(String childId, String id, {required bool confirmed}) async {
    await _send('PATCH', '/api/children/$childId/profile-items/$id',
        body: {'status': confirmed ? 'Confirmed' : 'Rejected'});
  }

  Future<Interview> interview(String childId) async {
    final json = await _send('GET', '/api/children/$childId/profile/interview');
    return Interview.fromJson(json as Map<String, dynamic>);
  }

  Future<InterviewTurn> sendToInterview(String childId, String text) async {
    final json = await _send('POST', '/api/children/$childId/profile/interview/messages', body: {'text': text});
    return InterviewTurn.fromJson(json as Map<String, dynamic>);
  }

  // ---- Weekly summary ----

  Future<List<WeeklySummary>> summaries(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/summaries'), WeeklySummary.fromJson);

  Future<SummaryResult> createSummary(String childId) async {
    final json = await _send('POST', '/api/children/$childId/summaries');
    return SummaryResult.fromJson(json as Map<String, dynamic>);
  }

  // ---- Lessons ----

  static const fractionsMixer = 'fractions-mixer-1';

  /// The first time a lesson is opened the Tutor sets it in the child's world, which can take a while.
  /// [newWorld] asks the Tutor to set the lesson in a world again, for example after the profile changed.
  Future<Lesson> lesson(String childId, String lessonId, {bool newWorld = false}) async {
    final json = await _send('GET', '/api/children/$childId/lessons/$lessonId${newWorld ? '?newWorld=true' : ''}');
    return Lesson.fromJson(json as Map<String, dynamic>);
  }

  Future<void> saveLessonProgress(String childId, String lessonId, {required int step, required bool completed}) async {
    await _send('PUT', '/api/children/$childId/lessons/$lessonId/progress',
        body: {'step': step, 'completed': completed});
  }

  // ---- Practice by grade and topic ----

  /// The curriculum of every subject, mathematics first.
  Future<List<CurriculumSubject>> curriculum() async =>
      _list(await _send('GET', '/api/curriculum'), CurriculumSubject.fromJson);

  /// Questions for a sub-topic, told as stories from this learner's world where a question has a story.
  /// [easy] asks for questions with smaller numbers, for after one the learner did not get.
  Future<List<PracticeQuestion>> practice(String childId, String subtopicId, {int count = 5, bool easy = false}) async =>
      _list(
        await _send('GET', '/api/children/$childId/practice/$subtopicId?count=$count${easy ? '&easy=true' : ''}'),
        PracticeQuestion.fromJson,
      );

  /// Records how one question went, so a sub-topic that did not go well can be brought back.
  Future<void> recordPractice(String childId, String subtopicId, {required bool gotIt}) async {
    await _send('POST', '/api/children/$childId/practice/$subtopicId/result', body: {'gotIt': gotIt});
  }

  // ---- Episodes and the learner's place ----

  /// A new episode in the learner's world. Made by code on the server, with no model call.
  Future<Episode> episode(String childId) async =>
      Episode.fromJson(await _send('GET', '/api/children/$childId/episode') as Map<String, dynamic>);

  /// A day in the learner's shop. Made by code on the server, with no model call.
  /// With a [topic], the whole day is about it.
  Future<ShopDay> shop(String childId, {String? topic}) async => ShopDay.fromJson(
      await _send('GET', '/api/children/$childId/shop${topic == null ? '' : '?topic=$topic'}') as Map<String, dynamic>);

  /// The topics of the learner's class that a day in the shop can be about.
  Future<ShopTopics> shopTopics(String childId) async =>
      ShopTopics.fromJson(await _send('GET', '/api/children/$childId/shop/topics') as Map<String, dynamic>);

  /// A day with the learner's own team, in the classes that have one: the shop's days, on a pitch.
  Future<ShopDay> team(String childId, {String? topic}) async => ShopDay.fromJson(
      await _send('GET', '/api/children/$childId/team${topic == null ? '' : '?topic=$topic'}') as Map<String, dynamic>);

  /// The topics that a day with the team can be about.
  Future<ShopTopics> teamTopics(String childId) async =>
      ShopTopics.fromJson(await _send('GET', '/api/children/$childId/team/topics') as Map<String, dynamic>);

  /// A day in the nail studio of a beauty world: a question of the learner's class for each treat.
  Future<ShopDay> studio(String childId) async =>
      ShopDay.fromJson(await _send('GET', '/api/children/$childId/studio') as Map<String, dynamic>);

  /// What the learner made in the studio, the newest first.
  Future<List<NailDesign>> studioAlbum(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/studio/album'), NailDesign.fromJson);

  Future<void> addToAlbum(String childId, NailDesign design) =>
      _send('POST', '/api/children/$childId/studio/album', body: design.toJson());

  /// What the learner mixed in the lab, the newest first.
  Future<List<LabMix>> labShelf(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/lab/shelf'), LabMix.fromJson);

  Future<void> addToShelf(String childId, LabMix mix) => _send('POST', '/api/children/$childId/lab/shelf', body: mix.toJson());

  /// Rounds on one sub-topic, to be answered by playing: [game] is arena, studio or lab, [subject] math or english.
  /// [not] is the sub-topic that was just played.
  /// [before] is a sub-topic that is still too hard: the set is on one it builds on.
  Future<PlaySet> playSet(String childId, String game, String subject, {String? not, String? before, String? topic}) async => PlaySet.fromJson(
      await _send('GET', '/api/children/$childId/play/$game?subject=$subject${not == null ? '' : '&not=$not'}${before == null ? '' : '&before=$before'}${topic == null ? '' : '&topic=${Uri.encodeQueryComponent(topic)}'}') as Map<String, dynamic>);

  /// The island the learner builds in the sky.
  Future<List<IslandPiece>> island(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/sky/island'), IslandPiece.fromJson);

  Future<void> saveIsland(String childId, List<IslandPiece> pieces) =>
      _send('PUT', '/api/children/$childId/sky/island', body: [for (final p in pieces) p.toJson()]);

  /// A day in the arena of a sports world: a question of the learner's class for each treat.
  Future<ShopDay> arena(String childId) async =>
      ShopDay.fromJson(await _send('GET', '/api/children/$childId/arena') as Map<String, dynamic>);

  /// The cards the learner made in the arena, the newest first.
  Future<List<SportDesign>> arenaAlbum(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/arena/album'), SportDesign.fromJson);

  Future<void> addCard(String childId, SportDesign design) =>
      _send('POST', '/api/children/$childId/arena/album', body: design.toJson());

  /// Where the things the learner earned stand in the shop.
  Future<List<PlacedThing>> shopPlaces(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/shop/places'), PlacedThing.fromJson);

  /// Arranges the shop, and returns what the server kept: only spots that exist, and only as much as they hold.
  Future<List<PlacedThing>> arrangeShop(String childId, List<PlacedThing> placed) async => _list(
        await _send('PUT', '/api/children/$childId/shop/places', body: [for (final p in placed) p.toJson()]),
        PlacedThing.fromJson,
      );

  /// Marks an episode finished, and returns how many things the learner's place now holds.
  Future<int> episodeDone(String childId, String episodeId) async {
    final json = await _send('POST', '/api/children/$childId/episode/$episodeId/done');
    return (json as Map<String, dynamic>)['built'] as int;
  }

  /// How many things the learner's place holds: one for each episode finished.
  Future<int> place(String childId) async =>
      ((await _send('GET', '/api/children/$childId/place')) as Map<String, dynamic>)['built'] as int;

  /// One step of finding where to start on a sub-topic. [answers] are the answers so far, as
  /// (sub-topic id, got it on their own). The server remembers nothing between calls.
  Future<GapProbeStep> gapProbe(String childId, String target, List<(String, bool)> answers) async {
    final json = await _send('POST', '/api/children/$childId/gap-probe', body: {
      'target': target,
      'answers': [
        for (final (id, gotIt) in answers) {'subtopicId': id, 'gotIt': gotIt},
      ],
    });
    return GapProbeStep.fromJson(json as Map<String, dynamic>);
  }

  Future<List<SubtopicProgress>> practiceProgress(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/practice-progress'), SubtopicProgress.fromJson);

  /// The sub-topics learned before that come back today, at most three, most overdue first.
  Future<List<String>> review(String childId) async =>
      _list(await _send('GET', '/api/children/$childId/review'), (json) => json['subtopicId'] as String);

  /// Other kinds of help for a question whose solution did not make it clear.
  Future<Help> help(String questionId) async =>
      Help.fromJson(await _send('GET', '/api/practice/help/${Uri.encodeComponent(questionId)}') as Map<String, dynamic>);

  Future<PracticeCheck> checkAnswer(String questionId, String answer) async {
    final json = await _send('POST', '/api/practice/check', body: {'questionId': questionId, 'answer': answer});
    return PracticeCheck.fromJson(json as Map<String, dynamic>);
  }

  /// The people and the English words of the learner's world. The first time, this asks the model.
  Future<WorldGuide> worldGuide(String childId) async =>
      WorldGuide.fromJson(await _send('GET', '/api/children/$childId/world-guide') as Map<String, dynamic>);

  /// Questions on the words of one circle of the learner's world.
  Future<List<PracticeQuestion>> words(String childId, int circle, {int count = 6}) async =>
      _list(await _send('GET', '/api/children/$childId/words/$circle?count=$count'), PracticeQuestion.fromJson);

  Future<PracticeCheck> checkWord(String childId, String questionId, String answer) async {
    final json = await _send('POST', '/api/children/$childId/words/check',
        body: {'questionId': questionId, 'answer': answer});
    return PracticeCheck.fromJson(json as Map<String, dynamic>);
  }

  // ---- Plumbing ----

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String? _nullIfBlank(String? value) => value == null || value.trim().isEmpty ? null : value.trim();

  static List<T> _list<T>(dynamic json, T Function(Map<String, dynamic>) fromJson) =>
      (json as List<dynamic>).map((item) => fromJson(item as Map<String, dynamic>)).toList();

  Future<void> _storeTokens(Map<String, dynamic> json) => tokens.write(
        Tokens(access: json['accessToken'] as String, refresh: json['refreshToken'] as String),
      );

  Future<dynamic> _send(String method, String path, {Object? body, bool authorized = true}) async {
    var response = await _request(method, path, body, authorized);

    // An expired access token is renewed once with the refresh token, then the call is repeated.
    if (response.statusCode == 401 && authorized && await _refresh()) {
      response = await _request(method, path, body, authorized);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    }

    if (response.statusCode == 401 && authorized) {
      await tokens.clear();
    }
    throw ApiException(response.statusCode, _problemTitle(response));
  }

  Future<http.Response> _request(String method, String path, Object? body, bool authorized) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    request.headers['Content-Type'] = 'application/json';
    if (authorized) {
      final current = await tokens.read();
      if (current != null) {
        request.headers['Authorization'] = 'Bearer ${current.access}';
      }
    }
    if (body != null) {
      request.body = jsonEncode(body);
    }

    try {
      return await http.Response.fromStream(await _http.send(request).timeout(_timeout));
    } on Exception {
      throw const ApiException(0);
    }
  }

  Future<bool> _refresh() async {
    final current = await tokens.read();
    if (current == null) {
      return false;
    }
    final response = await _request('POST', '/auth/refresh', {'refreshToken': current.refresh}, false);
    if (response.statusCode != 200) {
      return false;
    }
    await _storeTokens(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
    return true;
  }

  static String? _problemTitle(http.Response response) {
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      return json is Map<String, dynamic> ? json['title'] as String? : null;
    } on FormatException {
      return null;
    }
  }
}
