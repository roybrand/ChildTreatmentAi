/// Data the API returns. Field names and enum values match the server's JSON.
library;

class Child {
  const Child({
    required this.id,
    required this.nickname,
    required this.age,
    required this.isTeen,
    this.supports = const {},
    int? grade,
  }) : grade = grade ?? age - 6;

  final String id;
  final String nickname;
  final int age;
  final bool isTeen;

  /// The ways the app fits how this learner learns, by the server's names. See widgets/supports.dart.
  final Set<String> supports;

  /// The class the learner is in, by the server: from the birth year and the school year, or as corrected.
  final int grade;

  factory Child.fromJson(Map<String, dynamic> json) => Child(
        id: json['id'] as String,
        nickname: json['nickname'] as String,
        age: json['age'] as int,
        isTeen: json['mode'] == 'Teen',
        supports: ((json['supports'] as List<dynamic>?) ?? const []).cast<String>().toSet(),
        grade: json['grade'] as int?,
      );
}

enum AccommodationStatus { active, targeted, reduced }

class Accommodation {
  const Accommodation({required this.id, required this.description, required this.status, this.plannedChange});

  final String id;
  final String description;
  final AccommodationStatus status;
  final String? plannedChange;

  factory Accommodation.fromJson(Map<String, dynamic> json) => Accommodation(
        id: json['id'] as String,
        description: json['description'] as String,
        status: switch (json['status']) {
          'Targeted' => AccommodationStatus.targeted,
          'Reduced' => AccommodationStatus.reduced,
          _ => AccommodationStatus.active,
        },
        plannedChange: json['plannedChange'] as String?,
      );

  static String statusToJson(AccommodationStatus status) => switch (status) {
        AccommodationStatus.active => 'Active',
        AccommodationStatus.targeted => 'Targeted',
        AccommodationStatus.reduced => 'Reduced',
      };
}

class LogEntry {
  const LogEntry({
    required this.id,
    required this.date,
    required this.whatHappened,
    this.childReaction,
    this.parentResponse,
    this.parentMood,
  });

  final String id;
  final DateTime date;
  final String whatHappened;
  final String? childReaction;
  final String? parentResponse;
  final int? parentMood;

  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        whatHappened: json['whatHappened'] as String,
        childReaction: json['childReaction'] as String?,
        parentResponse: json['parentResponse'] as String?,
        parentMood: json['parentMood'] as int?,
      );
}

class CrisisContactInfo {
  const CrisisContactInfo({required this.name, required this.phone, required this.description});

  final String name;
  final String phone;
  final String description;

  factory CrisisContactInfo.fromJson(Map<String, dynamic> json) => CrisisContactInfo(
        name: json['name'] as String,
        phone: json['phone'] as String,
        description: json['description'] as String,
      );
}

/// Kinds of message in the coaching conversation.
enum MessageKind {
  normal,
  /// The Safety Guard stopped the exchange. Shown with the emergency contacts.
  crisis,
  /// The coach's reply was withheld and a fixed text is shown instead.
  fallback,
  /// The model could not be reached. Not stored on the server.
  unavailable,
}

class CoachMessage {
  const CoachMessage({required this.fromParent, required this.kind, required this.text});

  final bool fromParent;
  final MessageKind kind;
  final String text;

  /// A message from the stored history.
  factory CoachMessage.fromJson(Map<String, dynamic> json) => CoachMessage(
        fromParent: json['role'] == 'Parent',
        kind: switch (json['kind']) {
          'Crisis' => MessageKind.crisis,
          'Fallback' => MessageKind.fallback,
          _ => MessageKind.normal,
        },
        text: json['text'] as String,
      );

  /// The coach's answer to a message just sent.
  factory CoachMessage.fromReply(Map<String, dynamic> json) => CoachMessage(
        fromParent: false,
        kind: switch (json['kind']) {
          'Crisis' => MessageKind.crisis,
          'Fallback' => MessageKind.fallback,
          'Unavailable' => MessageKind.unavailable,
          _ => MessageKind.normal,
        },
        text: json['text'] as String,
      );
}

/// Sections of the child's profile, in the order they are shown. Names match the server's.
const profileSections = [
  'StrengthsAndInterests',
  'AnxietyPicture',
  'WhatCalms',
  'LearningPicture',
  'OtherConditions',
  'FamilyContext',
  'WhatHasWorked',
];

class ProfileItem {
  const ProfileItem({required this.id, required this.section, required this.text, required this.confirmed});

  final String id;
  final String section;
  final String text;

  /// False while the item waits for the parent: the Profile Agent wrote it down and nobody has accepted it yet.
  final bool confirmed;

  factory ProfileItem.fromJson(Map<String, dynamic> json) => ProfileItem(
        id: json['id'] as String,
        section: json['section'] as String,
        text: json['text'] as String,
        confirmed: json['status'] == 'Confirmed',
      );
}

/// The onboarding interview so far.
class Interview {
  const Interview({required this.opening, required this.complete, required this.messages});

  /// The first question, written by people and shown before any message.
  final String opening;
  final bool complete;
  final List<CoachMessage> messages;

  factory Interview.fromJson(Map<String, dynamic> json) => Interview(
        opening: json['opening'] as String,
        complete: json['complete'] as bool,
        messages: (json['messages'] as List<dynamic>)
            .map((m) => CoachMessage.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}

/// The Profile Agent's answer to one message: the next question and what it wrote down.
class InterviewTurn {
  const InterviewTurn({required this.message, required this.items, required this.complete});

  final CoachMessage message;
  final List<ProfileItem> items;
  final bool complete;

  factory InterviewTurn.fromJson(Map<String, dynamic> json) => InterviewTurn(
        message: CoachMessage.fromReply(json),
        items: (json['items'] as List<dynamic>).map((i) => ProfileItem.fromJson(i as Map<String, dynamic>)).toList(),
        complete: json['complete'] as bool,
      );
}

class SummaryPattern {
  const SummaryPattern({required this.text, required this.observed});

  final String text;

  /// True when the pattern is in the log. False when it is the Planner's guess.
  final bool observed;
}

class WeeklySummary {
  const WeeklySummary({
    required this.id,
    required this.weekStart,
    required this.weekEnd,
    required this.whatHappened,
    required this.patterns,
    required this.whatWorked,
    required this.proposal,
    required this.logEntries,
    this.moodAverage,
    this.previousMoodAverage,
  });

  final String id;
  final DateTime weekStart;
  final DateTime weekEnd;
  final String whatHappened;
  final List<SummaryPattern> patterns;
  final List<String> whatWorked;
  final String proposal;

  // Counted by the server from the log, not written by the model.
  final int logEntries;
  final double? moodAverage;
  final double? previousMoodAverage;

  factory WeeklySummary.fromJson(Map<String, dynamic> json) {
    final content = json['content'] as Map<String, dynamic>;
    return WeeklySummary(
      id: json['id'] as String,
      weekStart: DateTime.parse(json['weekStart'] as String),
      weekEnd: DateTime.parse(json['weekEnd'] as String),
      whatHappened: content['whatHappened'] as String,
      patterns: (content['patterns'] as List<dynamic>)
          .map((p) => p as Map<String, dynamic>)
          .map((p) => SummaryPattern(text: p['text'] as String, observed: p['basis'] == 'observed'))
          .toList(),
      whatWorked: (content['whatWorked'] as List<dynamic>).cast<String>(),
      proposal: content['proposal'] as String,
      logEntries: json['logEntries'] as int,
      moodAverage: (json['moodAverage'] as num?)?.toDouble(),
      previousMoodAverage: (json['previousMoodAverage'] as num?)?.toDouble(),
    );
  }
}

/// What came back from asking for this week's summary.
class SummaryResult {
  const SummaryResult({required this.created, this.summary, this.text});

  /// True only when a new summary was written now.
  final bool created;

  /// The summary, new or already written today. Null when none could be made.
  final WeeklySummary? summary;

  /// Why there is no summary, in words for the parent.
  final String? text;

  factory SummaryResult.fromJson(Map<String, dynamic> json) => SummaryResult(
        created: json['kind'] == 'Created',
        summary: json['summary'] == null ? null : WeeklySummary.fromJson(json['summary'] as Map<String, dynamic>),
        text: json['text'] as String?,
      );
}

/// Which parts of the product the server has switched on.
class Features {
  const Features({required this.familyCoaching, required this.profileSections});

  /// The tutor on its own: the parent coaching side is off, and the profile holds learning only.
  static const tutor = Features(
    familyCoaching: false,
    profileSections: ['StrengthsAndInterests', 'WhatCalms', 'LearningPicture', 'WhatHasWorked'],
  );

  /// The parent coaching side: coach, daily log, accommodation map, weekly summary.
  final bool familyCoaching;

  /// The profile sections in use, by the server's names.
  final List<String> profileSections;

  factory Features.fromJson(Map<String, dynamic> json) => Features(
        familyCoaching: json['familyCoaching'] as bool,
        profileSections: (json['profileSections'] as List<dynamic>).cast<String>(),
      );
}

class Subtopic {
  const Subtopic({
    required this.id,
    required this.title,
    required this.hasQuestions,
    this.lessonId,
    this.requires = const [],
  });

  /// The hand-built lesson that teaches this sub-topic, when there is one.
  final String? lessonId;

  final String id;
  final String title;

  /// False when no questions are built for this sub-topic yet.
  final bool hasQuestions;

  /// The sub-topics this one builds on, by id. When there are some, the learner can ask where to start.
  final List<String> requires;

  factory Subtopic.fromJson(Map<String, dynamic> json) => Subtopic(
        id: json['id'] as String,
        title: json['title'] as String,
        hasQuestions: json['generator'] != null,
        lessonId: json['lesson'] as String?,
        requires: ((json['requires'] as List<dynamic>?) ?? const []).cast<String>(),
      );
}

/// Where the search for a starting point stands: the next question to ask, or the way to go.
class GapProbeStep {
  const GapProbeStep({
    required this.done,
    required this.path,
    required this.held,
    required this.asked,
    this.subtopicId,
    this.question,
  });

  final bool done;

  /// The sub-topic the next question is on, and the question. Null when the search is done.
  final String? subtopicId;
  final PracticeQuestion? question;

  /// When done: the sub-topics to learn on the way, earliest first.
  final List<String> path;

  /// When done: the sub-topics the learner already has.
  final List<String> held;
  final int asked;

  factory GapProbeStep.fromJson(Map<String, dynamic> json) => GapProbeStep(
        done: json['done'] as bool,
        subtopicId: json['subtopic'] as String?,
        question: json['question'] == null ? null : PracticeQuestion.fromJson(json['question'] as Map<String, dynamic>),
        path: ((json['path'] as List<dynamic>?) ?? const []).cast<String>(),
        held: ((json['held'] as List<dynamic>?) ?? const []).cast<String>(),
        asked: json['asked'] as int? ?? 0,
      );
}

class CurriculumTopic {
  const CurriculumTopic({required this.title, required this.domain, required this.subtopics});

  final String title;

  /// algebra, number, or geometry.
  final String domain;
  final List<Subtopic> subtopics;

  factory CurriculumTopic.fromJson(Map<String, dynamic> json) => CurriculumTopic(
        title: json['title'] as String,
        domain: json['domain'] as String,
        subtopics:
            (json['subtopics'] as List<dynamic>).map((s) => Subtopic.fromJson(s as Map<String, dynamic>)).toList(),
      );
}

class CurriculumGrade {
  const CurriculumGrade({required this.grade, required this.name, required this.topics});

  final int grade;
  final String name;
  final List<CurriculumTopic> topics;

  factory CurriculumGrade.fromJson(Map<String, dynamic> json) => CurriculumGrade(
        grade: json['grade'] as int,
        name: json['name'] as String,
        topics:
            (json['topics'] as List<dynamic>).map((t) => CurriculumTopic.fromJson(t as Map<String, dynamic>)).toList(),
      );
}

/// One subject's curriculum: its grades, each with its topics.
class CurriculumSubject {
  const CurriculumSubject({required this.subject, required this.grades});

  /// The server's name for the subject: mathematics, english.
  final String subject;
  final List<CurriculumGrade> grades;

  factory CurriculumSubject.fromJson(Map<String, dynamic> json) => CurriculumSubject(
        subject: json['subject'] as String? ?? 'mathematics',
        grades:
            (json['grades'] as List<dynamic>).map((g) => CurriculumGrade.fromJson(g as Map<String, dynamic>)).toList(),
      );
}

/// A sentence, with an optional line of mathematics shown left to right under it.
class MathLine {
  const MathLine({required this.text, this.math, this.at});

  final String text;
  final String? math;

  /// In a solution: the place its moving picture has reached when this step is told. Then the step has its own picture.
  final int? at;

  factory MathLine.fromJson(Map<String, dynamic> json) =>
      MathLine(text: json['text'] as String, math: json['math'] as String?, at: json['at'] as int?);
}

class PracticeQuestion {
  const PracticeQuestion({
    required this.id,
    required this.ask,
    this.choices = const [],
    this.game,
    this.story = false,
    this.options = const [],
    this.method = const [],
    this.picture,
    this.heard,
    this.write,
  });

  /// What to write in English. The answer is what was written.
  final WriteTask? write;

  /// English to be said by the device, in a question of listening. It is not written unless asked for.
  final String? heard;

  /// What has to be seen to answer, such as a graph. Its caption says the same in words.
  final SolutionVisual? picture;

  /// The steps of the method, with no numbers of the question, to tick while working. Empty for one step.
  final List<String> method;

  /// Numbers to choose the answer from instead of typing it, the right one among them. Sent like a typed answer.
  final List<String> options;

  /// True when the question is told as a situation in the learner's world. Only then does the person who
  /// asks it say what they do there.
  final bool story;

  final String id;
  final MathLine ask;

  /// When not empty, the learner picks one of these, and its place in the list is the answer.
  final List<String> choices;

  /// The numbers of a hands-on game that asks the same question, when there is one.
  final SolutionVisual? game;

  factory PracticeQuestion.fromJson(Map<String, dynamic> json) => PracticeQuestion(
        id: json['id'] as String,
        ask: MathLine.fromJson(json),
        choices: ((json['choices'] as List<dynamic>?) ?? const []).cast<String>(),
        game: json['game'] == null ? null : SolutionVisual.fromJson(json['game'] as Map<String, dynamic>),
        story: json['story'] as bool? ?? false,
        options: ((json['options'] as List<dynamic>?) ?? const []).cast<String>(),
        method: ((json['method'] as List<dynamic>?) ?? const []).cast<String>(),
        picture: _visual(json['picture']),
        heard: json['heard'] as String?,
        write: json['write'] == null ? null : WriteTask.fromJson(json['write'] as Map<String, dynamic>),
      );
}

/// A sentence to put together from its words, or a word from its letters.
class WriteTask {
  const WriteTask({required this.kind, required this.pieces, this.before, this.typed = false});

  /// words, or letters.
  final String kind;
  final List<String> pieces;

  /// What is already written above, in a message.
  final String? before;

  /// Typed on a keyboard, unless the learner chose to choose and not to type.
  final bool typed;

  factory WriteTask.fromJson(Map<String, dynamic> json) => WriteTask(
        kind: json['kind'] as String,
        pieces: (json['pieces'] as List<dynamic>).cast<String>(),
        before: json['before'] as String?,
        typed: json['typed'] as bool? ?? false,
      );
}

/// One step of an episode: a game in the learner's world, and the question it answers.
class EpisodeStep {
  const EpisodeStep({
    required this.kind,
    required this.subtopicId,
    required this.say,
    required this.question,
    this.answers = const [],
  });

  /// balance, towers, or notebook.
  final String kind;

  /// Where the answer is recorded, like any practice question.
  final String subtopicId;

  /// What the person of the world says.
  final String say;
  final PracticeQuestion question;

  /// Numbers to choose the answer from, when the step ends with a choice.
  final List<String> answers;

  factory EpisodeStep.fromJson(Map<String, dynamic> json) => EpisodeStep(
        kind: json['kind'] as String,
        subtopicId: json['subtopicId'] as String,
        say: json['say'] as String,
        question: PracticeQuestion.fromJson(json['question'] as Map<String, dynamic>),
        answers: ((json['answers'] as List<dynamic>?) ?? const []).cast<String>(),
      );
}

/// A thing on the shelves of the learner's shop: its picture, and its name when the world gives one.
class ShopProduct {
  const ShopProduct({required this.emoji, this.name = ''});

  final String emoji;
  final String name;

  factory ShopProduct.fromJson(Map<String, dynamic> json) =>
      ShopProduct(emoji: json['emoji'] as String, name: json['name'] as String? ?? '');
}

/// Someone at the counter of the shop, and what they need worked out. Every number is the server's.
class ShopCustomer {
  const ShopCustomer({
    required this.kind,
    required this.asker,
    required this.face,
    required this.says,
    required this.subtopicId,
    required this.question,
    required this.product,
    this.carry = 0,
    this.paid = 0,
    this.thanks = '',
    this.written,
    this.meaning,
    this.story,
  });

  final String kind;

  /// customer, or helper: a question of the shop itself, asked by someone who works there.
  final String asker;
  final String face;
  final String says;
  final String subtopicId;
  final PracticeQuestion question;
  final ShopProduct product;

  /// How many of the thing go into the bag, for the picture.
  final int carry;

  /// Shekels that go into the till once it is worked out.
  final int paid;
  final String thanks;

  /// How the request is written in class, shown early in a day on one topic.
  final String? written;

  /// What the letters in its mathematics stand for, in the words of the request. Null when it has none.
  final String? meaning;

  /// The request as a scene to act out. Null when its numbers are too many to move by hand.
  final ShopStory? story;

  /// One of a day that tells the same story again and again, with a little less help each time.
  bool get isStory => kind.startsWith('story-');

  bool get byHelper => asker == 'helper';

  /// Whoever brings a delivery.
  bool get byCourier => asker == 'courier';

  factory ShopCustomer.fromJson(Map<String, dynamic> json) => ShopCustomer(
        kind: json['kind'] as String,
        asker: json['asker'] as String? ?? 'customer',
        face: json['face'] as String? ?? '🙂',
        says: json['says'] as String,
        subtopicId: json['subtopicId'] as String,
        question: PracticeQuestion.fromJson(json['question'] as Map<String, dynamic>),
        product: ShopProduct.fromJson(json['product'] as Map<String, dynamic>),
        carry: json['carry'] as int? ?? 0,
        paid: json['paid'] as int? ?? 0,
        thanks: json['thanks'] as String? ?? '',
        written: json['written'] as String?,
        meaning: json['meaning'] as String?,
        story: json['story'] == null ? null : ShopStory.fromJson(json['story'] as Map<String, dynamic>),
      );
}

/// A request to act out: things that the learner moves, told in three short sentences.
class ShopStory {
  const ShopStory({
    required this.kind,
    required this.numbers,
    required this.item,
    required this.holder,
    required this.lines,
    required this.math,
  });

  /// groups: numbers[0] holders with numbers[1] things in each. left: numbers[0] things on a shelf, of which
  /// numbers[1] are taken.
  final String kind;
  final List<int> numbers;
  final String item;
  final String holder;
  final List<String> lines;

  /// The story as it is written, without its answer.
  final String math;

  factory ShopStory.fromJson(Map<String, dynamic> json) => ShopStory(
        kind: json['kind'] as String,
        numbers: (json['numbers'] as List<dynamic>).cast<int>(),
        item: json['item'] as String,
        holder: json['holder'] as String,
        lines: (json['lines'] as List<dynamic>).cast<String>(),
        math: json['math'] as String,
      );
}

/// A topic of the learner's class that a day in the shop can be about.
class ShopTopic {
  const ShopTopic({required this.id, required this.symbol, required this.title, required this.inShop});

  final String id;
  final String symbol;
  final String title;

  /// What the topic does in the shop.
  final String inShop;

  factory ShopTopic.fromJson(Map<String, dynamic> json) => ShopTopic(
        id: json['id'] as String,
        symbol: json['symbol'] as String,
        title: json['title'] as String,
        inShop: json['inShop'] as String,
      );
}

/// The topics to choose from, and the class they belong to. Empty when the class has none yet.
class ShopTopics {
  const ShopTopics({this.gradeName = '', this.topics = const [], this.stories = const []});

  final String gradeName;
  final List<ShopTopic> topics;

  /// Days that act out one kind of story with small numbers. They belong to no class.
  final List<ShopTopic> stories;

  factory ShopTopics.fromJson(Map<String, dynamic> json) => ShopTopics(
        gradeName: json['gradeName'] as String? ?? '',
        topics: [for (final t in json['topics'] as List<dynamic>) ShopTopic.fromJson(t as Map<String, dynamic>)],
        stories: [
          for (final t in json['stories'] as List<dynamic>? ?? const []) ShopTopic.fromJson(t as Map<String, dynamic>),
        ],
      );
}

/// Where one of the things the learner earned stands in the shop. The server decides what is possible.
class PlacedThing {
  const PlacedThing({required this.thing, required this.spot});

  /// Which thing, from 0, in the order they were earned.
  final int thing;

  /// One of [room], or [cupboard].
  final String spot;

  /// The spots and how many things each holds, as in ShopPlaces on the server.
  static const room = {'window': 3, 'door': 3, 'shelf': 2, 'counter': 4};

  /// Where a thing waits when it is not on show.
  static const cupboard = 'cupboard';

  static bool hasRoom(List<PlacedThing> placed, String spot) =>
      spot == cupboard || placed.where((p) => p.spot == spot).length < (room[spot] ?? 0);

  /// The same arrangement with one thing somewhere else.
  static List<PlacedThing> moved(List<PlacedThing> placed, int thing, String spot) =>
      [for (final p in placed) p.thing == thing ? PlacedThing(thing: thing, spot: spot) : p];

  factory PlacedThing.fromJson(Map<String, dynamic> json) =>
      PlacedThing(thing: json['thing'] as int, spot: json['spot'] as String);

  Map<String, dynamic> toJson() => {'thing': thing, 'spot': spot};
}

/// Something that makes one day in the shop different: a special guest, a party, or a delivery.
class ShopSurprise {
  const ShopSurprise({required this.kind, required this.says, required this.customers});

  /// vip, party, or delivery.
  final String kind;

  /// The line that opens it.
  final String says;

  /// Which of the day's customers belong to it, by their place in the day, in a row.
  final List<int> customers;

  factory ShopSurprise.fromJson(Map<String, dynamic> json) => ShopSurprise(
        kind: json['kind'] as String,
        says: json['says'] as String,
        customers: [for (final i in json['customers'] as List<dynamic>) i as int],
      );
}

/// A day in the learner's shop: what is on the shelves, and the customers who come, one after another.
class ShopDay {
  const ShopDay({required this.id, required this.place, required this.products, required this.customers, this.surprise});

  final String id;
  final String place;
  final List<ShopProduct> products;
  final List<ShopCustomer> customers;
  final ShopSurprise? surprise;

  /// The surprise the customer at this place in the day belongs to, if any.
  ShopSurprise? surpriseAt(int turn) => (surprise?.customers.contains(turn) ?? false) ? surprise : null;

  factory ShopDay.fromJson(Map<String, dynamic> json) => ShopDay(
        id: json['id'] as String,
        place: json['place'] as String,
        products: [for (final p in json['products'] as List<dynamic>) ShopProduct.fromJson(p as Map<String, dynamic>)],
        customers: [
          for (final c in json['customers'] as List<dynamic>) ShopCustomer.fromJson(c as Map<String, dynamic>),
        ],
        surprise: json['surprise'] == null ? null : ShopSurprise.fromJson(json['surprise'] as Map<String, dynamic>),
      );
}

/// A short story in the learner's world, told as hands-on games, with a clear end.
class Episode {
  const Episode({
    required this.id,
    required this.title,
    required this.intro,
    required this.steps,
    required this.outro,
    this.itemEmoji = '⭐',
    this.itemName = 'מוצר',
  });

  final String id;
  final String title;
  final String intro;
  final List<EpisodeStep> steps;
  final String outro;

  /// The thing the episode is about: the games draw every single thing as this picture.
  final String itemEmoji;

  /// Its Hebrew name, singular.
  final String itemName;

  factory Episode.fromJson(Map<String, dynamic> json) {
    final item = json['item'] as Map<String, dynamic>?;
    return Episode(
      id: json['id'] as String,
      title: json['title'] as String,
      intro: json['intro'] as String,
      steps: (json['steps'] as List<dynamic>).map((s) => EpisodeStep.fromJson(s as Map<String, dynamic>)).toList(),
      outro: json['outro'] as String,
      itemEmoji: item?['emoji'] as String? ?? '⭐',
      itemName: item?['name'] as String? ?? 'מוצר',
    );
  }
}

/// What the server says about an answer. It is checked by code, with exact arithmetic.
class PracticeCheck {
  const PracticeCheck({
    required this.same,
    required this.answer,
    required this.steps,
    this.visual,
    this.more = const [],
    this.hint,
  });

  /// When the answer is one a known mistake leads to, a hint about that mistake. Never a mark.
  final String? hint;

  /// A second explanation, told another way, for when the first one did not land. Empty when there is none.
  final List<MathLine> more;

  /// A picture of the solution, when the question has one.
  final SolutionVisual? visual;

  final bool same;
  final String answer;
  final List<MathLine> steps;

  factory PracticeCheck.fromJson(Map<String, dynamic> json) => PracticeCheck(
        same: json['same'] as bool,
        answer: json['answer'] as String,
        steps: (json['steps'] as List<dynamic>).map((s) => MathLine.fromJson(s as Map<String, dynamic>)).toList(),
        visual: json['visual'] == null ? null : SolutionVisual.fromJson(json['visual'] as Map<String, dynamic>),
        more: ((json['more'] as List<dynamic>?) ?? const [])
            .map((s) => MathLine.fromJson(s as Map<String, dynamic>))
            .toList(),
        hint: json['hint'] as String?,
      );
}

/// What a picture of a solution shows, as numbers worked out by the server. The app only draws them.
class SolutionVisual {
  const SolutionVisual({required this.kind, required this.numbers, this.labels = const [], this.caption, this.at = 0, this.frames = 1});

  /// With a caption it is a picture of the help: it moves from its first place to [at], out of [frames] places.
  final String? caption;
  final int at;
  final int frames;

  /// Names for the parts of the picture, when it has named parts: the two sides of a share.
  final List<String> labels;

  /// shelves: two shelves with numbers[0] and numbers[1] groups of numbers[2] things each.
  /// percent: numbers[0] percent of numbers[1] is numbers[2].
  final String kind;
  final List<int> numbers;

  factory SolutionVisual.fromJson(Map<String, dynamic> json) => SolutionVisual(
        kind: json['kind'] as String,
        numbers: (json['numbers'] as List<dynamic>).cast<int>(),
        labels: ((json['labels'] as List<dynamic>?) ?? const []).cast<String>(),
        caption: json['caption'] as String?,
        at: json['at'] as int? ?? 0,
        frames: json['frames'] as int? ?? 1,
      );
}

/// One answer that hangs in the goal, or one number of nails to paint.
class PlayAnswer {
  const PlayAnswer({required this.text, required this.right, this.hint});

  final String text;
  final bool right;

  /// What this answer shows, when it is not the right one.
  final String? hint;

  factory PlayAnswer.fromJson(Map<String, dynamic> json) =>
      PlayAnswer(text: json['text'] as String, right: json['right'] as bool, hint: json['hint'] as String?);
}

/// A nail to paint, from 0 for the thumb, and the bottles that are its colour.
class PlayTarget {
  const PlayTarget({required this.nail, required this.colors, required this.hint});

  final int nail;
  final List<int> colors;
  final String hint;

  factory PlayTarget.fromJson(Map<String, dynamic> json) =>
      PlayTarget(nail: json['nail'] as int, colors: (json['colors'] as List<dynamic>).cast<int>(), hint: json['hint'] as String);
}

List<T> _each<T>(Object? list, T Function(Map<String, dynamic>) read) =>
    [for (final e in (list as List<dynamic>?) ?? const []) read(e as Map<String, dynamic>)];

/// What has to be in the glass of the lab: an ingredient by its place in the list, and how much.
class PlayPour {
  const PlayPour({required this.item, required this.amount, this.hint});

  final int item;
  final int amount;

  /// For a recipe in English: what its number words mean.
  final String? hint;

  factory PlayPour.fromJson(Map<String, dynamic> json) =>
      PlayPour(item: json['item'] as int, amount: json['amount'] as int, hint: json['hint'] as String?);
}

SolutionVisual? _visual(Object? json) => json == null ? null : SolutionVisual.fromJson(json as Map<String, dynamic>);

/// One thing to work out by playing. Everything in it was made and checked by the server.
class PlayRound {
  const PlayRound({required this.text, this.math, this.answers = const [], required this.steps, this.visual, this.targets = const [], this.pours = const [], this.most, this.hint, this.helpId, this.words, this.picture});

  /// What has to be seen to answer.
  final SolutionVisual? picture;

  final String text;
  final String? math;
  final List<PlayAnswer> answers;
  final List<MathLine> steps;
  final SolutionVisual? visual;

  /// For an order in English: which nails, and in which colour.
  final List<PlayTarget> targets;

  /// In the lab: what to measure, how much the glass holds, and what helps with an amount no mistake explains.
  final List<PlayPour> pours;
  final int? most;
  final String? hint;

  /// The question to ask help about, when there is help.
  final String? helpId;

  /// In the sky, for English: the whole sentence, in pieces to put in order.
  final List<String>? words;

  factory PlayRound.fromJson(Map<String, dynamic> json) => PlayRound(
        text: json['text'] as String,
        math: json['math'] as String?,
        answers: _each(json['answers'], PlayAnswer.fromJson),
        steps: _each(json['steps'], MathLine.fromJson),
        visual: _visual(json['visual']),
        targets: _each(json['targets'], PlayTarget.fromJson),
        pours: _each(json['pours'], PlayPour.fromJson),
        most: json['most'] as int?,
        hint: json['hint'] as String?,
        helpId: json['helpId'] as String?,
        words: (json['words'] as List<dynamic>?)?.cast<String>(),
        picture: _visual(json['picture']),
      );
}

/// Something that stands on the learner's island in the sky: what it is, and where, in thousandths of the island.
class IslandPiece {
  const IslandPiece(this.kind, this.x, this.y);

  /// As many as the server keeps.
  static const most = 60;

  final int kind, x, y;

  factory IslandPiece.fromJson(Map<String, dynamic> json) => IslandPiece(json['kind'] as int, json['x'] as int, json['y'] as int);

  Map<String, dynamic> toJson() => {'kind': kind, 'x': x, 'y': y};
}

/// What is shown before the playing starts: a worked example, or the words that will be used.
class PlayTeach {
  const PlayTeach({required this.text, this.math, required this.steps, this.visual, this.words = false, this.answer, this.helpId, this.picture});

  final SolutionVisual? picture;

  final String text;
  final String? math;
  final List<MathLine> steps;
  final SolutionVisual? visual;
  final bool words;

  /// The answer of the example.
  final String? answer;
  final String? helpId;

  factory PlayTeach.fromJson(Map<String, dynamic> json) => PlayTeach(
        text: json['text'] as String,
        math: json['math'] as String?,
        steps: _each(json['steps'], MathLine.fromJson),
        visual: _visual(json['visual']),
        words: json['words'] as bool? ?? false,
        answer: json['answer'] as String?,
        helpId: json['helpId'] as String?,
        picture: _visual(json['picture']),
      );
}

/// One place of a picture that is moved: what is written there, and what is said about it.
class HelpFrame {
  const HelpFrame({this.math, required this.say, this.left, this.right});

  final String? math;
  final String say;

  /// The two weights on scales, or what goes into a machine and what comes out.
  final int? left;
  final int? right;

  factory HelpFrame.fromJson(Map<String, dynamic> json) => HelpFrame(
        math: json['math'] as String?,
        say: json['say'] as String? ?? '',
        left: json['left'] as int?,
        right: json['right'] as int?,
      );
}

/// A picture to move until the idea shows itself. What it shows is decided by the server; the app draws it.
class HelpTry {
  const HelpTry({required this.kind, required this.numbers, required this.task, required this.found, required this.start, required this.goal, required this.frames, this.labels = const []});

  final String kind;
  final List<int> numbers;
  final List<String> labels;
  final String task;
  final String found;
  final int start;
  final int goal;
  final List<HelpFrame> frames;

  factory HelpTry.fromJson(Map<String, dynamic> json) => HelpTry(
        kind: json['kind'] as String,
        numbers: (json['numbers'] as List<dynamic>).cast<int>(),
        labels: (json['labels'] as List<dynamic>? ?? const []).cast<String>(),
        task: json['task'] as String,
        found: json['found'] as String,
        start: json['start'] as int,
        goal: json['goal'] as int,
        frames: _each(json['frames'], HelpFrame.fromJson),
      );
}

/// A smaller question on the idea under the one that was not understood.
class HelpSmall {
  const HelpSmall({required this.text, this.math, required this.answer, required this.options, required this.why});

  final String text;
  final String? math;
  final String answer;
  final List<String> options;
  final MathLine why;

  factory HelpSmall.fromJson(Map<String, dynamic> json) => HelpSmall(
        text: json['text'] as String,
        math: json['math'] as String?,
        answer: json['answer'] as String,
        options: (json['options'] as List<dynamic>).cast<String>(),
        why: MathLine.fromJson(json['why'] as Map<String, dynamic>),
      );
}

/// Other kinds of help for one question, for after its solution did not make it clear.
class Help {
  const Help({required this.ask, this.move, this.more = const [], this.small, required this.similar, this.heard});

  /// What was listened to in the question.
  final String? heard;

  final MathLine ask;
  final HelpTry? move;
  final List<MathLine> more;
  final HelpSmall? small;
  final PracticeQuestion similar;

  factory Help.fromJson(Map<String, dynamic> json) => Help(
        ask: MathLine.fromJson(json['ask'] as Map<String, dynamic>),
        move: json['try'] == null ? null : HelpTry.fromJson(json['try'] as Map<String, dynamic>),
        more: _each(json['more'], MathLine.fromJson),
        small: json['small'] == null ? null : HelpSmall.fromJson(json['small'] as Map<String, dynamic>),
        similar: PracticeQuestion.fromJson(json['similar'] as Map<String, dynamic>),
        heard: json['heard'] as String?,
      );
}

/// Rounds on one sub-topic.
class PlaySet {
  const PlaySet({this.subtopicId, required this.title, required this.teach, required this.rounds, this.easier = const [], this.nails = const [], this.shelf = const []});

  /// Where the rounds are recorded. Null when they belong to no sub-topic.
  final String? subtopicId;
  final String title;
  final PlayTeach teach;
  final List<PlayRound> rounds;

  /// Rounds with smaller numbers, for after one that took help.
  final List<PlayRound> easier;

  /// The five fingers, each with its meaning and its English name.
  final List<MathLine> nails;

  /// For recipes in English: the ingredients to choose from.
  final List<int> shelf;

  factory PlaySet.fromJson(Map<String, dynamic> json) => PlaySet(
        subtopicId: json['subtopicId'] as String?,
        title: json['title'] as String,
        teach: PlayTeach.fromJson(json['teach'] as Map<String, dynamic>),
        rounds: _each(json['rounds'], PlayRound.fromJson),
        easier: _each(json['easier'], PlayRound.fromJson),
        nails: _each(json['nails'], MathLine.fromJson),
        shelf: (json['shelf'] as List<dynamic>? ?? const []).cast<int>(),
      );
}

/// How the learner is doing on one sub-topic.
class SubtopicProgress {
  const SubtopicProgress({
    required this.subtopicId,
    required this.tried,
    required this.gotIt,
    required this.comeBack,
    required this.lastAt,
    this.triedThisWeek = 0,
    this.gotItThisWeek = 0,
  });

  /// When the sub-topic was last practised.
  final DateTime lastAt;
  final int triedThisWeek;
  final int gotItThisWeek;

  final String subtopicId;
  final int tried;
  final int gotIt;

  /// True when the latest questions did not go well, so the sub-topic is worth returning to.
  final bool comeBack;

  factory SubtopicProgress.fromJson(Map<String, dynamic> json) => SubtopicProgress(
        subtopicId: json['subtopicId'] as String,
        tried: json['tried'] as int,
        gotIt: json['gotIt'] as int,
        comeBack: json['comeBack'] as bool,
        lastAt: DateTime.tryParse(json['lastAt'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
        triedThisWeek: json['triedThisWeek'] as int? ?? 0,
        gotItThisWeek: json['gotItThisWeek'] as int? ?? 0,
      );
}

class Ingredient {
  const Ingredient({required this.name, required this.color});

  final String name;

  /// 0xAARRGGBB, from the server's "#RRGGBB".
  final int color;

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
        name: json['name'] as String,
        color: 0xFF000000 | int.parse((json['color'] as String).substring(1), radix: 16),
      );
}

/// The world a lesson is set in: words and colours only. The numbers belong to the game.
class LessonWorld {
  const LessonWorld({
    required this.world,
    required this.scene,
    required this.request,
    required this.ingredientA,
    required this.ingredientB,
    required this.smallLabel,
    required this.bigLabel,
    required this.resultWord,
    required this.whyNeeded,
    this.emoji = '🎨',
    this.customer = '🙂',
    this.container = 'jar',
    this.thanks = 'בדיוק אותו דבר. תודה!',
    this.greeting = 'טוב לראות אותך.',
    this.decor = '✨⭐🎈',
  });

  final String world;
  final String scene;
  final String request;
  final Ingredient ingredientA;
  final Ingredient ingredientB;
  final String smallLabel;
  final String bigLabel;
  final String resultWord;
  final String whyNeeded;

  /// A symbol for the place, shown beside its name.
  final String emoji;

  /// The face of whoever asks for more of the mix.
  final String customer;

  /// The kind of container the game draws: bottle, jar, jug, bowl, bucket, or flask.
  final String container;

  /// What the one who asked says when the mix matches.
  final String thanks;

  /// The sentence that welcomes the learner into their world.
  final String greeting;

  /// Emoji that belong to this world, one after another. They drift across the backdrop.
  final String decor;

  factory LessonWorld.fromJson(Map<String, dynamic> json) => LessonWorld(
        world: json['world'] as String,
        scene: json['scene'] as String,
        request: json['request'] as String,
        ingredientA: Ingredient.fromJson(json['ingredientA'] as Map<String, dynamic>),
        ingredientB: Ingredient.fromJson(json['ingredientB'] as Map<String, dynamic>),
        smallLabel: json['smallLabel'] as String,
        bigLabel: json['bigLabel'] as String,
        resultWord: json['resultWord'] as String,
        whyNeeded: json['whyNeeded'] as String,
        emoji: json['emoji'] as String? ?? '🎨',
        customer: json['customer'] as String? ?? '🙂',
        container: json['container'] as String? ?? 'jar',
        thanks: json['thanks'] as String? ?? 'בדיוק אותו דבר. תודה!',
        greeting: json['greeting'] as String? ?? 'טוב לראות אותך.',
        decor: json['decor'] as String? ?? '✨⭐🎈',
      );
}

/// Someone who lives in the learner's world, and greets and asks.
class GuidePerson {
  const GuidePerson({required this.name, required this.role, required this.emoji});

  final String name;
  final String role;
  final String emoji;

  factory GuidePerson.fromJson(Map<String, dynamic> json) => GuidePerson(
        name: json['name'] as String,
        role: json['role'] as String,
        emoji: json['emoji'] as String,
      );
}

/// An English word from the learner's world.
class GuideWord {
  const GuideWord({
    required this.en,
    required this.he,
    required this.emoji,
    required this.sentence,
    required this.circle,
  });

  final String en;
  final String he;
  final String emoji;
  final String sentence;

  /// 1 is the heart of the world, 3 the wide world.
  final int circle;

  factory GuideWord.fromJson(Map<String, dynamic> json) => GuideWord(
        en: json['en'] as String,
        he: json['he'] as String,
        emoji: json['emoji'] as String,
        sentence: json['sentence'] as String,
        circle: json['circle'] as int,
      );
}

/// The people of the learner's world, and the English words of the circles that are open to them.
class WorldGuide {
  const WorldGuide({required this.people, required this.words, required this.openCircle});

  static const circles = 3;

  final List<GuidePerson> people;
  final List<GuideWord> words;

  /// The widest circle open now. Words of wider circles are not sent.
  final int openCircle;

  factory WorldGuide.fromJson(Map<String, dynamic> json) => WorldGuide(
        people: (json['people'] as List<dynamic>).map((p) => GuidePerson.fromJson(p as Map<String, dynamic>)).toList(),
        words: (json['words'] as List<dynamic>).map((w) => GuideWord.fromJson(w as Map<String, dynamic>)).toList(),
        openCircle: json['openCircle'] as int,
      );
}

class Lesson {
  const Lesson({required this.world, required this.stepReached, required this.completed});

  final LessonWorld world;
  final int stepReached;
  final bool completed;

  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
        world: LessonWorld.fromJson(json['world'] as Map<String, dynamic>),
        stepReached: json['stepReached'] as int,
        completed: json['completed'] as bool,
      );
}

class LogEntryResult {
  const LogEntryResult({required this.entry, required this.crisis});

  final LogEntry entry;
  /// True when the entry's text matched the crisis rules and the crisis screen should be shown.
  final bool crisis;
}

/// A gem on a nail: which one, and where, in hundredths of the nail's width and length from its tip.
class NailGem {
  const NailGem(this.kind, this.x, this.y);

  final int kind;
  final int x;
  final int y;

  factory NailGem.fromJson(Map<String, dynamic> json) => NailGem(json['kind'] as int, json['x'] as int, json['y'] as int);

  Map<String, dynamic> toJson() => {'kind': kind, 'x': x, 'y': y};
}

/// One nail as the learner made it. Every value is a place in one of the studio's lists; a colour of -1 is bare.
class NailPaint {
  const NailPaint({this.color = -1, this.finish = 0, this.pattern = 0, this.gems = const []});

  final int color;
  final int finish;
  final int pattern;
  final List<NailGem> gems;

  bool get bare => color < 0;

  NailPaint copyWith({int? color, int? finish, int? pattern, List<NailGem>? gems}) => NailPaint(
        color: color ?? this.color,
        finish: finish ?? this.finish,
        pattern: pattern ?? this.pattern,
        gems: gems ?? this.gems,
      );

  factory NailPaint.fromJson(Map<String, dynamic> json) => NailPaint(
        color: json['color'] as int,
        finish: json['finish'] as int,
        pattern: json['pattern'] as int,
        gems: [for (final g in json['gems'] as List<dynamic>? ?? const []) NailGem.fromJson(g as Map<String, dynamic>)],
      );

  Map<String, dynamic> toJson() => {
        'color': color,
        'finish': finish,
        'pattern': pattern,
        'gems': [for (final g in gems) g.toJson()],
      };
}

/// Something mixed in the lab: what it is, its two colours, and what was sprinkled on top. Places in lists only.
class LabMix {
  const LabMix({required this.kind, required this.first, required this.second, required this.topping});

  /// 0 polish, 1 nail gel, 2 bubble bath, 3 perfume.
  final int kind;
  final int first;
  final int second;
  final int topping;

  factory LabMix.fromJson(Map<String, dynamic> json) =>
      LabMix(kind: json['kind'] as int, first: json['first'] as int, second: json['second'] as int, topping: json['topping'] as int);

  Map<String, dynamic> toJson() => {'kind': kind, 'first': first, 'second': second, 'topping': topping};
}

/// A set of nails made in the studio: choices only, never a picture and never words.
class NailDesign {
  const NailDesign({this.shape = 0, this.skin = 1, this.backdrop = 0, this.nails = const [NailPaint(), NailPaint(), NailPaint(), NailPaint(), NailPaint()]});

  final int shape;
  final int skin;
  final int backdrop;

  /// The thumb first.
  final List<NailPaint> nails;

  NailDesign copyWith({int? shape, int? skin, int? backdrop, List<NailPaint>? nails}) => NailDesign(
        shape: shape ?? this.shape,
        skin: skin ?? this.skin,
        backdrop: backdrop ?? this.backdrop,
        nails: nails ?? this.nails,
      );

  NailDesign withNail(int index, NailPaint nail) =>
      copyWith(nails: [for (final (i, n) in nails.indexed) i == index ? nail : n]);

  factory NailDesign.fromJson(Map<String, dynamic> json) => NailDesign(
        shape: json['shape'] as int,
        skin: json['skin'] as int,
        backdrop: json['backdrop'] as int,
        nails: [for (final n in json['nails'] as List<dynamic>) NailPaint.fromJson(n as Map<String, dynamic>)],
      );

  Map<String, dynamic> toJson() => {
        'shape': shape,
        'skin': skin,
        'backdrop': backdrop,
        'nails': [for (final n in nails) n.toJson()],
      };
}

/// A card made in the arena: a shirt with a number, a ball, a stadium, and a frame. Every value is a place in one
/// of the arena's lists, but [number], which is written on the shirt.
class SportDesign {
  const SportDesign({
    this.sport = 0,
    this.shirt = 9,
    this.trim = 13,
    this.pattern = 0,
    this.number = 7,
    this.ball = 13,
    this.panels = 12,
    this.magic = 0,
    this.stadium = 0,
    this.frame = 0,
  });

  /// 0 for a goal, 1 for a hoop.
  final int sport;
  final int shirt;
  final int trim;
  final int pattern;
  final int number;
  final int ball;
  final int panels;
  final int magic;
  final int stadium;
  final int frame;

  SportDesign copyWith({
    int? sport,
    int? shirt,
    int? trim,
    int? pattern,
    int? number,
    int? ball,
    int? panels,
    int? magic,
    int? stadium,
    int? frame,
  }) =>
      SportDesign(
        sport: sport ?? this.sport,
        shirt: shirt ?? this.shirt,
        trim: trim ?? this.trim,
        pattern: pattern ?? this.pattern,
        number: number ?? this.number,
        ball: ball ?? this.ball,
        panels: panels ?? this.panels,
        magic: magic ?? this.magic,
        stadium: stadium ?? this.stadium,
        frame: frame ?? this.frame,
      );

  factory SportDesign.fromJson(Map<String, dynamic> json) => SportDesign(
        sport: json['sport'] as int,
        shirt: json['shirt'] as int,
        trim: json['trim'] as int,
        pattern: json['pattern'] as int,
        number: json['number'] as int,
        ball: json['ball'] as int,
        panels: json['panels'] as int,
        magic: json['magic'] as int,
        stadium: json['stadium'] as int,
        frame: json['frame'] as int,
      );

  Map<String, dynamic> toJson() => {
        'sport': sport,
        'shirt': shirt,
        'trim': trim,
        'pattern': pattern,
        'number': number,
        'ball': ball,
        'panels': panels,
        'magic': magic,
        'stadium': stadium,
        'frame': frame,
      };
}
