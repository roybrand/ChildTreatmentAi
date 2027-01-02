import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../home/home_hub.dart';
import '../home/look.dart';
import '../mission/bridge_screen.dart';
import '../night/night_door.dart';
import '../night/night_screen.dart';
import '../quest/quest_door.dart';
import '../quest/quest_screen.dart';
import '../sky/missions_screen.dart';
import '../sky/sky_screen.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/crisis_button.dart';
import '../widgets/cartoon.dart';
import '../widgets/errors.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/listen_panel.dart';
import '../widgets/reading_text.dart';
import '../widgets/responsive.dart';
import '../widgets/scene.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';
import '../games/answer_choices.dart';
import '../games/balance_game.dart';
import '../games/explain_dialogue.dart';
import '../games/help_ladder.dart';
import '../games/towers_game.dart';
import '../games/motion.dart';
import '../games/shop_stage.dart';
import '../games/team_stage.dart';
import '../games/steps_checklist.dart';
import '../games/tools_sheet.dart';
import '../widgets/trail.dart';
import '../widgets/visuals.dart';
import '../widgets/write_box.dart';
import '../widgets/my_place.dart';
import '../widgets/passage.dart';
import 'arena_screen.dart';
import 'episode_screen.dart';
import 'gap_probe_screen.dart';
import 'lesson_screen.dart';
import 'lab_screen.dart';
import 'lessons_screen.dart' show WordOfDay;
import 'nail_studio_screen.dart';
import 'shop_screen.dart';
import 'topic_map.dart';

/// Questions in one review of something learned before, as on the server (`Review.Questions`).
const reviewQuestions = 2;

/// The parts of the home page.
enum _View { tree, subject, games }

/// The learner's home. It opens on the tree of classes, with the learner's own class chosen. From there one
/// door leads to each subject of that class and one to the games, each a page of its own with a way back.
///
/// A subject's page shows its topics with their sub-topics, and nothing in it is folded away. A map of the
/// topics goes with it: beside the page on a wide screen, and one tap away at its top on a phone. Every page
/// opened from there carries a trail back to the place it came from.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    this.guide,
    this.header,
    this.onLessonClosed,
    this.onWordsPlayed,
    this.homeAgain,
  });

  /// Tells the page that the learner asked for home while on it, so it returns to the tree.
  final Listenable? homeAgain;

  /// The people and the English words of the learner's world, or null while they are being read.
  final WorldGuide? guide;

  /// Called after a game of words, since a wider circle may have opened.
  final VoidCallback? onWordsPlayed;

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  /// Shown above the tree: the welcome into the learner's world.
  final Widget? header;

  /// Called when a lesson was closed, since a lesson can change the learner's world.
  final VoidCallback? onLessonClosed;

  /// From this width up the map of the topics sits beside the page.
  static const mapBesideWidth = 900.0;

  /// The scroll views of a subject's page and of the tree, for tests.
  static const scrollKey = ValueKey('home-scroll');
  static const treeKey = ValueKey('tree-scroll');

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  // Every subject's curriculum, and which subject and class are open.
  List<CurriculumSubject>? _subjects;
  int _subject = 0;
  int _grade = 0;

  _View _view = _View.tree;

  // The class chosen on the tree, as a number. A subject may not have it.
  int _class = 0;

  List<CurriculumGrade>? get _grades => _subjects?[_subject].grades;

  // Where each sub-topic sits in the tree: its subject, class, and topic, by their place in the lists.
  Map<String, (int, int, int)> _places = {};

  // How each sub-topic has gone so far, by its id. A sub-topic never tried is not in it.
  Map<String, SubtopicProgress> _progress = {};

  // The page scrolls, and the map can take it to any part of it.
  final _scroll = ScrollController();
  final _treeScroll = ScrollController();
  final _viewportKey = GlobalKey();
  final _wordsKey = GlobalKey();
  final _topicKeys = <String, GlobalKey>{};

  // The topic on screen now, marked on the map.
  String? _inView;

  // Tells an open map sheet that the open subject or class changed.
  final _changed = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_spy);
    widget.homeAgain?.addListener(_home);
    Support.corrected.addListener(_gradeCorrected);
    _load();
    _loadProgress();
    _loadPlace();
  }

  @override
  void dispose() {
    Support.corrected.removeListener(_gradeCorrected);
    widget.homeAgain?.removeListener(_home);
    _scroll.dispose();
    _treeScroll.dispose();
    _changed.dispose();
    super.dispose();
  }

  // The learner corrected their class: the tree moves to it.
  void _gradeCorrected() {
    final subjects = _subjects;
    if (mounted && subjects != null && Support.corrected.value?.$1 == widget.child.id) {
      setState(() {
        _grade = _ownGrade(subjects[_subject].grades);
        _class = _ownClass;
      });
      _changed.value++;
    }
  }

  // How many things the learner's place holds. Null until read.
  int? _built;

  Future<void> _loadPlace() async {
    try {
      final built = await widget.api.place(widget.child.id);
      if (mounted) {
        setState(() => _built = built);
      }
    } catch (_) {
      // The card works without the place.
    }
  }

  Future<void> _openEpisode() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EpisodeScreen(
          api: widget.api,
          child: widget.child,
          world: widget.world,
          guide: widget.guide,
          trail: [Crumb(Strings.tabHome, onTap: _home)],
        ),
      ),
    );
    await Future.wait([_loadPlace(), _loadProgress()]);
  }

  Future<void> _openStudio() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NailStudioScreen(api: widget.api, child: widget.child, world: widget.world)),
    );
    await Future.wait([_loadPlace(), _loadProgress()]);
  }

  Future<void> _openLab() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LabScreen(api: widget.api, child: widget.child, world: widget.world)),
    );
    await Future.wait([_loadPlace(), _loadProgress()]);
  }

  Future<void> _openArena() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ArenaScreen(api: widget.api, child: widget.child, world: widget.world)),
    );
    await Future.wait([_loadPlace(), _loadProgress()]);
  }

  /// Straight into the adventure, on what is next for this learner.
  Future<void> _openQuest() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => QuestScreen(
          api: widget.api,
          child: widget.child,
          world: widget.world,
          onMap: () {
            Navigator.of(context).pop();
            _openSky(quest: true);
          },
        ),
      ),
    );
    await _loadProgress();
  }

  /// The map of the sky, on the class that is open now. The adventure is chosen on the same map.
  Future<void> _openSky({bool quest = false}) async {
    final subjects = _subjects;
    if (subjects == null) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MissionsScreen(
          api: widget.api,
          child: widget.child,
          world: widget.world,
          guide: widget.guide,
          subjects: subjects,
          grade: _class,
          been: _progress.keys.toSet(),
          quest: quest,
        ),
      ),
    );
    widget.onWordsPlayed?.call();
    await _loadProgress();
  }

  /// A flight straight over one sub-topic, from its row.
  /// The games that can be opened right on this sub-topic. The others choose their topic themselves.
  List<_TopicGame> _gamesOn(Subtopic subtopic) {
    // A text is read in practice only.
    final (s, g, t) = _places[subtopic.id]!;
    if (!subtopic.hasQuestions || practiceOnlyDomains.contains(_subjects![s].grades[g].topics[t].domain)) {
      return const [];
    }
    final subject = _subjects![_places[subtopic.id]!.$1].subject == 'english' ? 'english' : 'math';
    Future<void> open(Widget game) async {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => game));
      await _loadProgress();
    }

    return [
      _TopicGame('sky', Strings.skyTitle, Icons.rocket_launch_outlined, const Color(0xFF2B5FC4), () => open(SkyScreen(api: widget.api, child: widget.child, world: widget.world, subject: subject, topic: subtopic.id))),
      _TopicGame('quest', Strings.questTitle, Icons.bolt_rounded, const Color(0xFF7A1FD1), () => open(QuestScreen(api: widget.api, child: widget.child, world: widget.world, subject: subject, topic: subtopic.id))),
      if (BridgeScreen.topics.contains(subtopic.id)) _TopicGame('bridge', Strings.bridgeTitle, Icons.handyman_rounded, const Color(0xFF1B6E8C), () => open(const BridgeScreen())),
      if (NightScreen.topics.contains(subtopic.id)) _TopicGame('night', Strings.nightTitle, Icons.two_wheeler_rounded, const Color(0xFFB0206E), () => open(NightScreen(api: widget.api, childId: widget.child.id))),
    ];
  }

  /// The city at night, for the older classes.
  Future<void> _openNight() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NightScreen(api: widget.api, childId: widget.child.id)));
    await _loadProgress();
  }

  Future<void> _openTeam() => _openShop(team: true);

  Future<void> _openShop({bool team = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShopScreen(
          team: team,
          api: widget.api,
          child: widget.child,
          world: widget.world,
          guide: widget.guide,
          trail: [Crumb(Strings.tabHome, onTap: _home)],
        ),
      ),
    );
    await Future.wait([_loadPlace(), _loadProgress()]);
  }

  Future<void> _loadProgress() async {
    try {
      final progress = await widget.api.practiceProgress(widget.child.id);
      if (mounted) {
        setState(() => _progress = {for (final p in progress) p.subtopicId: p});
      }
    } catch (_) {
      // The tree works without the marks.
    }
    try {
      final review = await widget.api.review(widget.child.id);
      if (mounted) {
        setState(() => _review = review);
      }
    } catch (_) {
      // Home works without review.
    }
  }

  // Sub-topics learned before that come back today, a question or two each.
  List<String> _review = const [];

  /// What comes back today and is not already in "worth coming back to", each with its sub-topic.
  List<Subtopic> _reviewShown() {
    final byId = {
      for (final subject in _subjects ?? <CurriculumSubject>[])
        for (final grade in subject.grades)
          for (final topic in grade.topics)
            for (final subtopic in topic.subtopics) subtopic.id: subtopic,
    };
    return [
      for (final id in _review)
        if (byId[id] case final subtopic? when subtopic.hasQuestions && !(_progress[id]?.comeBack ?? false)) subtopic,
    ];
  }

  /// Two questions on something learned before. Practising it moves it on to its next wait.
  Future<void> _reviewOne(Subtopic subtopic) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionsScreen(
          api: widget.api,
          child: widget.child,
          world: widget.world,
          guide: widget.guide,
          subtopic: subtopic,
          count: reviewQuestions,
          trail: [Crumb(Strings.tabHome, onTap: _home)],
        ),
      ),
    );
    await _loadProgress();
  }

  Future<void> _load() async {
    try {
      final subjects = await widget.api.curriculum();
      if (mounted) {
        setState(() {
          _subjects = subjects;
          _subject = 0;
          _grade = _ownGrade(subjects[0].grades);
          _class = _ownClass;
          _places = {
            for (var s = 0; s < subjects.length; s++)
              for (var g = 0; g < subjects[s].grades.length; g++)
                for (var t = 0; t < subjects[s].grades[g].topics.length; t++)
                  for (final subtopic in subjects[s].grades[g].topics[t].subtopics) subtopic.id: (s, g, t),
          };
        });
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    }
  }

  /// The learner's own class, as the server gives it or as it was corrected.
  /// When that grade has no content yet, the nearest one that has is opened.
  int _ownGrade(List<CurriculumGrade> grades) {
    final own = Support.gradeOf(widget.child);
    var nearest = 0;
    for (var i = 1; i < grades.length; i++) {
      if ((grades[i].grade - own).abs() < (grades[nearest].grade - own).abs()) {
        nearest = i;
      }
    }
    return nearest;
  }

  /// Every class that any subject has, from the lowest up, with its name.
  List<(int, String)> get _classes {
    final names = {for (final s in _subjects!) for (final g in s.grades) g.grade: g.name};
    return [for (final n in names.keys.toList()..sort()) (n, names[n]!)];
  }

  /// The learner's own class, or the nearest one there is.
  int get _ownClass {
    final own = Support.gradeOf(widget.child);
    return _classes.map((c) => c.$1).reduce((a, b) => (b - own).abs() < (a - own).abs() ? b : a);
  }

  /// Where the class chosen on the tree is in a subject, or the nearest class the subject has.
  int _nearest(int subject) {
    final grades = _subjects![subject].grades;
    var best = 0;
    for (var i = 1; i < grades.length; i++) {
      if ((grades[i].grade - _class).abs() < (grades[best].grade - _class).abs()) {
        best = i;
      }
    }
    return best;
  }

  String _subjectName(int subject) =>
      Strings.subjects[_subjects![subject].subject]?.$2 ?? _subjects![subject].subject;

  /// The class that tries the team, as on the server.
  bool get _hasTeam => Support.gradeOf(widget.child) == 7;

  GlobalKey _keyFor(String topic) => _topicKeys.putIfAbsent(topic, GlobalKey.new);

  /// The topics of the open class, in the order they are shown: by area, then as listed.
  List<String> _topicsInOrder() {
    final topics = _grades![_grade].topics;
    return [
      for (final domain in curriculumDomains)
        for (var t = 0; t < topics.length; t++)
          if (topics[t].domain == domain) topicId(_subject, _grade, t),
    ];
  }

  /// Works out which topic is on screen, for the map. The last topic whose top has passed the upper part
  /// of the page is the one being read.
  void _spy() {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (_grades == null || viewport is! RenderBox || !viewport.attached) {
      return;
    }
    String? current;
    for (final id in _topicsInOrder()) {
      final box = _topicKeys[id]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) {
        continue;
      }
      if (box.localToGlobal(Offset.zero, ancestor: viewport).dy > viewport.size.height * 0.3) {
        break;
      }
      current = id;
    }
    if (current != _inView) {
      setState(() => _inView = current);
    }
  }

  /// Brings a part of the page to the top, gently, or at once when the device asks for less motion.
  void _bringToTop(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) {
      return;
    }
    final still = MediaQuery.of(context).disableAnimations;
    Scrollable.ensureVisible(
      target,
      duration: still ? Duration.zero : const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  /// Opens a subject and class, and takes the page to a topic in it, to the words of the world, or to its
  /// top.
  void _show({required int subject, required int grade, String? topic, bool words = false}) {
    setState(() {
      _subject = subject;
      _grade = grade;
      _class = _subjects![subject].grades[grade].grade;
      _inView = topic;
      _view = _View.subject;
    });
    _changed.value++;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (topic != null || words) {
          _bringToTop(topic != null ? _keyFor(topic) : _wordsKey);
        } else if (_scroll.hasClients) {
          _scroll.jumpTo(0);
        }
      }
    });
  }

  void _showTopic(String topic) {
    final parts = topic.split('/').map(int.parse).toList();
    _show(subject: parts[0], grade: parts[1], topic: topic);
  }

  /// Closes every page opened from the home page, then goes to a place on it.
  void _back(VoidCallback then) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    then();
  }

  void _home() => _back(() {
        setState(() => _view = _View.tree);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _treeScroll.hasClients) {
            _treeScroll.jumpTo(0);
          }
        });
      });

  /// The way from the home page to a sub-topic: home, then its subject and class, then its topic.
  List<Crumb> _trailTo(String subtopicId) {
    final home = Crumb(Strings.tabHome, onTap: _home);
    final place = _places[subtopicId];
    if (place == null) {
      return [home];
    }
    final (s, g, t) = place;
    final grade = _subjects![s].grades[g];
    return [
      home,
      Crumb('${_subjectName(s)} · ${grade.name}', onTap: () => _back(() => _show(subject: s, grade: g))),
      Crumb(grade.topics[t].title, onTap: () => _back(() => _show(subject: s, grade: g, topic: topicId(s, g, t)))),
    ];
  }

  Future<void> _practise(Subtopic subtopic) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionsScreen(
          api: widget.api,
          child: widget.child,
          world: widget.world,
          guide: widget.guide,
          subtopic: subtopic,
          trail: _trailTo(subtopic.id),
        ),
      ),
    );
    // What was just practised may have changed what is worth coming back to.
    await _loadProgress();
  }

  /// Finds where to start on a sub-topic that is hard, and practises the first stop on the way.
  Future<void> _findStart(Subtopic target) async {
    final titles = {
      for (final subject in _subjects ?? <CurriculumSubject>[])
        for (final grade in subject.grades)
          for (final topic in grade.topics)
            for (final subtopic in topic.subtopics) subtopic.id: subtopic,
    };
    final trail = _trailTo(target.id);
    final chosen = await Navigator.of(context).push<Subtopic>(
      MaterialPageRoute<Subtopic>(
        builder: (_) => GapProbeScreen(
          api: widget.api,
          child: widget.child,
          target: target,
          subtopics: titles,
          trail: [...trail, Crumb(target.title, onTap: trail.last.onTap)],
        ),
      ),
    );
    await _loadProgress();
    if (chosen != null && mounted) {
      await _practise(chosen);
    }
  }

  Future<void> _playWords(int circle) async {
    final english = _subjects!.indexWhere((s) => s.subject == 'english');
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionsScreen(
          api: widget.api,
          child: widget.child,
          world: widget.world,
          guide: widget.guide,
          circle: circle,
          trail: [
            Crumb(Strings.tabHome, onTap: _home),
            if (english >= 0)
              Crumb(
                _subjectName(english),
                onTap: () => _back(
                  () => _show(subject: english, grade: _ownGrade(_subjects![english].grades), words: true),
                ),
              ),
          ],
        ),
      ),
    );
    widget.onWordsPlayed?.call();
  }

  Future<void> _openLesson(Subtopic subtopic) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(
          api: widget.api,
          child: widget.child,
          trail: [..._trailTo(subtopic.id), Crumb(subtopic.title, onTap: _trailTo(subtopic.id).last.onTap)],
        ),
      ),
    );
    widget.onLessonClosed?.call();
  }

  /// The topics of the open class with a sub-topic worth coming back to.
  Set<String> _comeBackTopics() {
    final topics = _grades![_grade].topics;
    return {
      for (var t = 0; t < topics.length; t++)
        if (topics[t].subtopics.any((s) => _progress[s.id]?.comeBack ?? false)) topicId(_subject, _grade, t),
    };
  }

  Widget _map({ScrollController? controller, VoidCallback? onChosen}) => TopicMap(
        subjects: _subjects!,
        subject: _subject,
        grade: _grade,
        inView: _inView,
        comeBack: _comeBackTopics(),
        ownGrade: (s) => _ownGrade(_subjects![s].grades),
        controller: controller,
        onClass: (s, g) => _show(subject: s, grade: g),
        onTopic: (topic) {
          onChosen?.call();
          _showTopic(topic);
        },
      );

  /// On a phone the map opens as a sheet over the page, and closes when a topic is chosen.
  Future<void> _openMap() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder: (_, controller) => ValueListenableBuilder(
            valueListenable: _changed,
            builder: (_, _, _) => _map(controller: controller, onChosen: () => Navigator.of(sheet).pop()),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Look.changes,
        builder: (context, _) {
          final look = Look.current;
          final still = MediaQuery.of(context).disableAnimations;
          final view = _grades == null ? _View.tree : _view;
          return PopScope(
            // The phone's back button goes back to the tree before it leaves the app.
            canPop: view == _View.tree,
            onPopInvokedWithResult: (gone, _) {
              if (!gone) {
                _home();
              }
            },
            child: Landscape(
              look: look,
              // The land is in full colour behind the tree, and steps back behind what is read.
              veil: view == _View.subject ? 0.45 : 0,
              builder: (context, clock, pointer) => TweenAnimationBuilder<double>(
                // A page comes closer as its door opens.
                key: ValueKey(view),
                tween: Tween(begin: still ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(opacity: t, child: Transform.scale(scale: 0.92 + 0.08 * t, child: child)),
                child: switch (view) {
                  _View.tree => _tree(look, clock, pointer),
                  _View.games => _games(),
                  _View.subject => _subjectPage(look, clock, pointer),
                },
              ),
            ),
          );
        },
      );

  void _open(_View view) => setState(() => _view = view);

  /// The main page: who greets today, the tree of classes, the doors, and what is worth a look today.
  Widget _tree(Look look, ValueNotifier<double> clock, ValueNotifier<Offset> pointer) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final classes = _subjects == null ? const <(int, String)>[] : _classes;
        int place(int number) => math.max(0, classes.indexWhere((c) => c.$1 == number));
        final change = PillButton(key: const ValueKey('open-looks'), icon: Icons.palette_outlined, label: Strings.lookOpen, onTap: () => chooseLook(context));
        return CenteredScrollView(
          key: PracticeScreen.treeKey,
          controller: _treeScroll,
          maxWidth: 1080,
          children: [
            if (box.maxWidth >= 720)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: widget.header ?? const SizedBox.shrink()), const SizedBox(width: 16), change],
              )
            else ...[
              ?widget.header,
              Center(child: change),
              const SizedBox(height: 4),
            ],
            if (_subjects == null)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
            else ...[
              TreeAndDoors(
                look: look,
                clock: clock,
                pointer: pointer,
                room: box.maxHeight,
                classes: [for (final c in classes) c.$2],
                chosen: place(_class),
                own: place(_ownClass),
                onChoose: (i) => setState(() => _class = classes[i].$1),
                doors: [
                  for (var s = 0; s < _subjects!.length; s++) _subjectDoor(s, classes[place(_class)].$2),
                  HubDoor(
                    id: 'games',
                    title: Strings.hubGames,
                    note: Strings.hubGamesNote,
                    signs: const ['⚽', '💅', '🧪'],
                    colors: const (Color(0xFFDB2777), Color(0xFF9D174D)),
                    onOpen: () => _open(_View.games),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            // What was learned before and comes back today, so it stays. Offered, never required.
            if (_reviewShown() case final due when due.isNotEmpty)
              Card(
                key: const ValueKey('review'),
                color: scheme.secondaryContainer,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('🧠 ${Strings.reviewTitle}', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(Strings.reviewWhy, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final subtopic in due)
                            FilledButton.tonalIcon(
                              key: ValueKey('review-${subtopic.id}'),
                              onPressed: () => _reviewOne(subtopic),
                              icon: const Icon(Icons.history),
                              label: Text(subtopic.title),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            // What did not go well lately, from every class, so it is not lost in the tree.
            if (_progress.values.any((p) => p.comeBack))
              Card(
                color: scheme.tertiaryContainer,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(Strings.practiceComeBackTitle, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(Strings.practiceComeBackWhy, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final subject in _subjects!)
                            for (final grade in subject.grades)
                              for (final topic in grade.topics)
                                for (final subtopic in topic.subtopics)
                                  if (subtopic.hasQuestions && (_progress[subtopic.id]?.comeBack ?? false))
                                    FilledButton.tonalIcon(
                                      onPressed: () => _practise(subtopic),
                                      icon: const Icon(Icons.replay),
                                      label: Text(subtopic.title),
                                    ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              WordOfDay(guide: widget.guide),
              const SizedBox(height: 12),
              Text(Strings.lessonsIntro, style: play(16, color: look.ink, weight: 500), textAlign: TextAlign.center),
            ],
          ],
        );
      },
    );
  }

  HubDoor _subjectDoor(int subject, String className) {
    final english = _subjects![subject].subject == 'english';
    final at = _nearest(subject);
    final grade = _subjects![subject].grades[at];
    return HubDoor(
      id: _subjects![subject].subject,
      title: _subjectName(subject),
      // A subject that begins later says so, and its door still opens on the nearest class it has.
      note: grade.grade == _class ? className : Strings.hubDoorFrom(grade.name),
      signs: english ? const ['A', 'B', 'C'] : const ['+', '×', '÷'],
      colors: english ? const (Color(0xFFD9480F), Color(0xFFA8330A)) : const (Color(0xFF5B50E6), Color(0xFF4326B0)),
      onOpen: () => _show(subject: subject, grade: at),
    );
  }

  Widget _backToTree() => Align(
        alignment: AlignmentDirectional.centerStart,
        child: PillButton(key: const ValueKey('back-to-tree'), icon: Icons.park_outlined, label: Strings.hubBack, onTap: _home),
      );

  /// The games, each behind its own picture.
  Widget _games() => LayoutBuilder(
        builder: (context, box) => CenteredScrollView(
          maxWidth: 860,
          children: [
            _backToTree(),
            const SizedBox(height: 14),
            // For the older classes the city at night comes first. The younger ones do not have its mathematics yet.
            if (_class >= 7) ...[
              NightDoorCard(onOpen: _openNight),
              const SizedBox(height: 8),
            ],
            // The adventure is the fastest way in, and it too holds every topic.
            QuestDoorCard(onOpen: _openQuest, onMap: () => _openSky(quest: true)),
            const SizedBox(height: 8),
            // One story of fractions and English, without enemies and without running. It calls no server.
            const BridgeDoorCard(),
            const SizedBox(height: 8),
            // The sky holds every topic of every class, so it comes before the games of one world.
            SkyDoorCard(onOpen: _openSky),
            const SizedBox(height: 8),
            // In a world of beauty the studio comes next: a game of making something by hand.
            if (NailStudioScreen.fits(widget.world)) ...[
              StudioDoorCard(onOpen: _openStudio),
              const SizedBox(height: 8),
              LabDoorCard(onOpen: _openLab),
              const SizedBox(height: 8),
            ],
            // In a world of ball games the arena comes first. It waits lower down in every other world.
            if (TeamDoorCard.sporty(widget.world)) ...[
              ArenaDoorCard(onOpen: _openArena),
              const SizedBox(height: 8),
            ],
            // The way in: the learner's own shop in their world, today's episode, and the place they build.
            // The team is a second place to run, tried in one class. It comes first in a world of ball games.
            if (_hasTeam && TeamDoorCard.sporty(widget.world)) ...[
              TeamDoorCard(world: widget.world, onOpen: _openTeam),
              const SizedBox(height: 8),
            ],
            ShopDoorCard(world: widget.world, onOpen: _openShop),
            const SizedBox(height: 8),
            if (_hasTeam && !TeamDoorCard.sporty(widget.world)) ...[
              TeamDoorCard(world: widget.world, onOpen: _openTeam),
              const SizedBox(height: 8),
            ],
            if (!TeamDoorCard.sporty(widget.world)) ...[
              ArenaDoorCard(onOpen: _openArena),
              const SizedBox(height: 8),
            ],
            _EpisodeCard(built: _built, world: widget.world, onStart: _openEpisode),
          ],
        ),
      );

  /// One subject in one class: its topics, with the map of them.
  Widget _subjectPage(Look look, ValueNotifier<double> clock, ValueNotifier<Offset> pointer) {
    final grades = _grades!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, box) {
        final beside = box.maxWidth >= PracticeScreen.mapBesideWidth;

        final page = KeyedSubtree(
          key: _viewportKey,
          child: CenteredScrollView(
            key: PracticeScreen.scrollKey,
            controller: _scroll,
            children: [
              _backToTree(),
              const SizedBox(height: 6),
              SubjectBanner(_subjectDoor(_subject, grades[_grade].name), look: look, clock: clock, pointer: pointer),
            // English starts from the learner's own world, before any grammar.
            if (_subjects![_subject].subject == 'english' && widget.guide != null)
              KeyedSubtree(
                key: _wordsKey,
                child: _WordsCard(guide: widget.guide!, world: widget.world, onPlay: _playWords),
              ),
            for (final domain in curriculumDomains)
              if (grades[_grade].topics.any((t) => t.domain == domain)) ...[
                // On a plate of its own, so it is read over any land.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.only(top: 22, bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(domainSymbols[domain]!, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 10),
                        Flexible(child: Text(Strings.practiceDomains[domain]!, style: theme.textTheme.titleLarge)),
                      ],
                    ),
                  ),
                ),
                for (var t = 0; t < grades[_grade].topics.length; t++)
                  if (grades[_grade].topics[t].domain == domain)
                    _topicCard(theme, grades[_grade].topics[t], topicId(_subject, _grade, t)),
              ],
            ],
          ),
        );

        // A computer or a tablet: the map beside the page, always in view.
        return beside
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 280,
                    child: Material(color: scheme.surface.withValues(alpha: 0.88), child: _map()),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: page),
                ],
              )
            // A phone: where the learner is, at the top, and the map one tap away.
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _WhereBar(
                    where: [
                      '${_subjectName(_subject)} · ${grades[_grade].name}',
                      if (_inView != null) grades[_grade].topics[int.parse(_inView!.split('/')[2])].title,
                    ].join(' · '),
                    onOpen: _openMap,
                  ),
                  Expanded(child: page),
                ],
              );
      },
    );
  }

  Widget _topicCard(ThemeData theme, CurriculumTopic topic, String id) => KeyedSubtree(
        key: _keyFor(id),
        child: Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(topic.title, style: play(20, color: theme.colorScheme.primary)),
                const SizedBox(height: 8),
                for (final subtopic in topic.subtopics)
                  _SubtopicRow(
                    subtopic: subtopic,
                    progress: _progress[subtopic.id],
                    onLesson: subtopic.lessonId == null ? null : () => _openLesson(subtopic),
                    onPractise: subtopic.hasQuestions ? () => _practise(subtopic) : null,
                    games: _gamesOn(subtopic),
                    onFindStart: subtopic.requires.isEmpty ? null : () => _findStart(subtopic),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// The first thing on the home page under the welcome: today's episode, and the learner's own place.
class _EpisodeCard extends StatelessWidget {
  const _EpisodeCard({required this.built, required this.world, required this.onStart});

  final int? built;
  final LessonWorld? world;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final start = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${world?.emoji ?? '✨'} ${Strings.episodeCardTitle}',
          style: theme.textTheme.titleLarge?.copyWith(color: scheme.onPrimaryContainer),
        ),
        const SizedBox(height: 4),
        Text(Strings.episodeCardBody, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onPrimaryContainer)),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            key: const ValueKey('episode-start'),
            onPressed: onStart,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text(Strings.episodeStart),
          ),
        ),
      ],
    );

    final place = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(Strings.placeTitle, style: theme.textTheme.labelLarge?.copyWith(color: scheme.onPrimaryContainer)),
        const SizedBox(height: 6),
        MyPlace(built: built ?? 0, world: world, compact: true),
      ],
    );

    return Card(
      color: scheme.primaryContainer,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 560
              // Side by side when there is room: the way in, and what it builds.
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: start),
                    const SizedBox(width: 16),
                    SizedBox(width: 230, child: place),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [start, const SizedBox(height: 14), place],
                ),
        ),
      ),
    );
  }
}

/// At the top of the home page on a phone: where the learner is in the tree, and the way to the map.
class _WhereBar extends StatelessWidget {
  const _WhereBar({required this.where, required this.onOpen});

  final String where;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surface.withValues(alpha: 0.92),
      child: InkWell(
        onTap: onOpen,
        child: Semantics(
          button: true,
          label: Strings.mapTitle,
          child: Container(
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.account_tree_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(where, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                ),
                Text(Strings.mapOpen, style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary)),
                Icon(Icons.expand_more, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The English words of the learner's world: three circles, from the heart of the world outward.
/// A circle that is not open yet is shown, so the way ahead is seen, with no lock and no count.
class _WordsCard extends StatelessWidget {
  const _WordsCard({required this.guide, required this.world, required this.onPlay});

  final WorldGuide guide;
  final LessonWorld? world;
  final ValueChanged<int> onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Card(
        elevation: 2,
        color: scheme.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${world?.emoji ?? '🌍'} ${Strings.wordsTitle}', style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(Strings.wordsWhy, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              for (var circle = 1; circle <= WorldGuide.circles; circle++)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: circle <= guide.openCircle ? scheme.surface : scheme.surface.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: circle <= guide.openCircle
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(Strings.wordsCircles[circle - 1], style: theme.textTheme.titleMedium),
                                // The pictures of the circle's words, as a taste of what is inside.
                                Text(
                                  guide.words.where((w) => w.circle == circle).map((w) => w.emoji).join(' '),
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ],
                            ),
                            FilledButton.icon(
                              key: ValueKey('words-$circle'),
                              onPressed: () => onPlay(circle),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text(Strings.wordsPlay),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Strings.wordsCircles[circle - 1],
                              style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            Text(
                              Strings.wordsLater,
                              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One sub-topic: its name, and what can be done with it. A lesson teaches it; practice drills it.
class _SubtopicRow extends StatelessWidget {
  const _SubtopicRow({
    required this.subtopic,
    required this.progress,
    required this.onLesson,
    required this.onPractise,
    this.onFindStart,
    this.games = const [],
  });

  final Subtopic subtopic;

  /// Opens the search for where to start, when this sub-topic builds on others.
  final VoidCallback? onFindStart;

  /// The same sub-topic as a game, in every game that can hold it.
  final List<_TopicGame> games;

  /// How this sub-topic has gone, or null when it was never tried.
  final SubtopicProgress? progress;
  final VoidCallback? onLesson;
  final VoidCallback? onPractise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nothingYet = onLesson == null && onPractise == null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: nothingYet ? scheme.surfaceContainerLow : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            subtopic.title,
            style: theme.textTheme.bodyLarge?.copyWith(color: nothingYet ? scheme.onSurfaceVariant : null),
          ),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // A quiet word on how it has gone. Never a score.
              if (progress != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: progress!.comeBack ? scheme.tertiaryContainer : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    progress!.comeBack ? Strings.practiceComeBackMark : Strings.practiceSteadyMark,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              if (onLesson != null)
                FilledButton.icon(
                  onPressed: onLesson,
                  icon: const Icon(Icons.movie_outlined),
                  label: const Text(Strings.lessonOpen),
                ),
              if (onFindStart != null && !nothingYet)
                TextButton.icon(
                  onPressed: onFindStart,
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text(Strings.startLink),
                ),
              if (onPractise != null)
                FilledButton.tonalIcon(
                  onPressed: onPractise,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text(Strings.practiceGo),
                ),
              // No lesson and no questions yet: shown, so the tree is whole, and plainly not a button.
              if (nothingYet)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  child: Text(Strings.practiceSoon, style: theme.textTheme.labelMedium),
                ),
            ],
          ),
          if (games.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(Strings.topicGames, style: theme.textTheme.labelLarge),
                  for (final game in games)
                    FilledButton.icon(
                      key: ValueKey('${game.id}-${subtopic.id}'),
                      onPressed: game.onOpen,
                      style: FilledButton.styleFrom(backgroundColor: game.color, foregroundColor: Colors.white),
                      icon: Icon(game.icon),
                      label: Text(game.name),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One game on one sub-topic: its name, its sign and its colour, the same beside every topic.
class _TopicGame {
  const _TopicGame(this.id, this.name, this.icon, this.color, this.onOpen);

  final String id, name;
  final IconData icon;
  final Color color;
  final VoidCallback onOpen;
}

/// A short set of questions on one sub-topic, or on one circle of the words of the learner's world,
/// staged like a scene: the people of that world take turns asking, and react when the answer fits.
/// Nothing is marked wrong: an answer that does not fit can be tried again, or the solution can be
/// shown, step by step.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    this.guide,
    this.subtopic,
    this.circle,
    this.count,
    this.trail = const [],
  }) : assert((subtopic == null) != (circle == null));

  /// The way back to the place in the tree these questions came from. The set's own name is added at its end.
  final List<Crumb> trail;

  /// Questions in a set, when not the usual number: two for a review of something learned before.
  final int? count;

  final ApiClient api;
  final Child child;
  final LessonWorld? world;

  /// The people who ask. Without them the world's own figure asks every question.
  final WorldGuide? guide;

  /// The sub-topic to practise, or null when the questions are on a circle of words.
  final Subtopic? subtopic;

  /// The circle of words to play in, or null when the questions are on a sub-topic.
  final int? circle;

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  final _answer = TextEditingController();
  List<PracticeQuestion>? _questions;
  int _index = 0;
  PracticeCheck? _check;
  bool _showSteps = false;
  bool _busy = false;

  // Questions in a row that were not got on their own. After two, a pause is offered once.
  int _missesInRow = 0;
  bool _offered = false;

  // True for the question that follows "not clear to me yet", which says that this is fine.
  bool _reassure = false;

  // The name of a circle that opened while this set was played, to be told at its end.
  String? _opened;

  /// What the records of these questions are kept under.
  String get _recordId => widget.subtopic?.id ?? 'en-words-${widget.circle}';

  Future<List<PracticeQuestion>> _fetch({int? count, bool easy = false}) => widget.circle == null
      ? widget.api.practice(widget.child.id, widget.subtopic!.id, count: count ?? widget.count ?? _setSize(5), easy: easy)
      : widget.api.words(widget.child.id, widget.circle!, count: count ?? _setSize(6));

  /// True when the learner chose to answer by choosing, and the question offers numbers to choose from.
  static bool _choosing(PracticeQuestion question) =>
      Support.on(Support.chooseAnswers) && question.choices.isEmpty && question.options.isNotEmpty;

  /// A short set, when chosen, is three questions.
  static int _setSize(int usual) => Support.on(Support.shortSets) ? 3 : usual;

  /// Reads the question on screen aloud, when the learner chose to have everything read.
  void _readQuestion() {
    final questions = _questions;
    if (!Support.on(Support.readAloud) || questions == null || _index >= questions.length) {
      return;
    }
    final q = questions[_index];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        readLines(spokenQuestion(q.ask.text, q.ask.math, q.choices, english: _english), context: context);
      }
    });
  }

  /// Reads a step of the solution aloud as it is told, when chosen.
  void _readStep(int i) {
    final steps = _check?.steps ?? const <MathLine>[];
    if (Support.on(Support.readAloud) && i < steps.length) {
      readLines(spokenLine(steps[i].text, steps[i].math, english: _english), context: context);
    }
  }

  void _onSupports() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<PracticeCheck> _checked(String questionId, String answer) => widget.circle == null
      ? widget.api.checkAnswer(questionId, answer)
      : widget.api.checkWord(widget.child.id, questionId, answer);

  @override
  void initState() {
    super.initState();
    Support.current.addListener(_onSupports);
    _load();
  }

  @override
  void dispose() {
    Support.current.removeListener(_onSupports);
    Speaker.stop();
    _answer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _questions = null);
    try {
      final questions = await _fetch();
      if (mounted) {
        setState(() {
          _questions = questions;
          _index = 0;
          _opened = null;
          _reset();
        });
        _readQuestion();
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
        Navigator.of(context).pop();
      }
    }
  }

  void _reset() {
    _answer.clear();
    _check = null;
    _showSteps = false;
    _revealed = 1;
    _gameShown = false;
  }

  // True when the question's game played its moves for the learner.
  bool _gameShown = false;

  // How many steps of the solution are shown. They come one at a time.
  int _revealed = 1;

  Future<void> _submit() async {
    final text = _answer.text.trim();
    if (text.isEmpty || _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final check = await _checked(_questions![_index].id, text);
      if (mounted) {
        setState(() => _check = check);
        // The hint about a known mistake is read too, when everything is read aloud.
        if (!check.same && check.hint != null && Support.on(Support.readAloud)) {
          readLines([SpokenLine(check.hint!, 'he-IL')], context: context);
        }
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// Moves on. How the question went is recorded, and a question the learner did not get on their own
  /// is followed by one of the same kind with smaller numbers, so the next thing they meet is within reach.
  ///
  /// [skipped] is "not clear to me yet": the question is set aside with no answer and no solution,
  /// and counts like any question that was not got on its own.
  Future<void> _next({bool skipped = false}) async {
    var questions = _questions!;
    final question = questions[_index];
    final gotIt = !skipped && (_check?.same ?? false) && !_showSteps && !_gameShown;
    _missesInRow = gotIt ? 0 : _missesInRow + 1;
    // Recorded quietly: a failed save must not interrupt the learner.
    final recorded = widget.api.recordPractice(widget.child.id, _recordId, gotIt: gotIt).catchError((_) {});

    if (widget.circle != null) {
      // At the end of a game of words, a wider circle may have opened. That is worth telling.
      if (_index + 1 >= questions.length) {
        try {
          await recorded;
          final now = await widget.api.worldGuide(widget.child.id);
          if (now.openCircle > (widget.guide?.openCircle ?? WorldGuide.circles)) {
            _opened = Strings.wordsCircles[now.openCircle - 1];
          }
        } catch (_) {
          // The set ends the usual way.
        }
      }
      // Questions about one text stay together, without one about another text between them.
    } else if (!gotIt && !_isEasy(question) && !_onOneText(question)) {
      try {
        final easier = await _fetch(count: 1, easy: true);
        questions = [...questions.sublist(0, _index + 1), ...easier, ...questions.sublist(_index + 1)];
      } catch (_) {
        // Without the easier question the set simply goes on.
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _questions = questions;
      _index++;
      _reset();
      _reassure = skipped;
    });
    _readQuestion();

    // Pauses every three questions, when chosen. Offered, never required.
    if (Support.on(Support.frequentBreaks) && _index % 3 == 0 && _index < questions.length) {
      await _offerBreak();
      return;
    }

    // Two questions in a row that did not come easily: a pause is offered, once, and nothing is lost.
    if (_missesInRow >= 2 && !_offered && _index < questions.length) {
      _offered = true;
      await _offerBreak();
    }
  }

  Future<void> _offerBreak() async {
    final choice = await offerPause(context);
    if (!mounted) {
      return;
    }
    switch (choice) {
      case PauseChoice.breather:
        await CalmBreakScreen.open(context);
      case PauseChoice.stopForToday:
        Navigator.of(context).pop();
      case PauseChoice.carryOn:
        break;
    }
  }

  /// True when the questions are in English, so they are read aloud in English.
  bool get _english => widget.circle != null || (widget.subtopic?.id.startsWith('en') ?? false);

  /// The answer in words the learner can read. For a question with choices the server's answer is the
  /// place of the right choice, so it is shown as that choice.
  static String _shownAnswer(PracticeQuestion question, PracticeCheck check) {
    final place = int.tryParse(check.answer);
    if (question.choices.isNotEmpty && place != null && place >= 0 && place < question.choices.length) {
      return question.choices[place];
    }
    // English inside a Hebrew line keeps its full stop on its own side.
    return question.write == null ? check.answer : '\u2066${check.answer}\u2069';
  }

  /// The hands-on game of a question, when it has one whose numbers fit a screen. The game checks a number
  /// the same way the answer box does, and using its "show me" counts as being shown the way.
  Widget? _game(PracticeQuestion question, bool solved) {
    final game = question.game;
    if (game == null) {
      return null;
    }
    final n = game.numbers;
    Future<bool> check(String answer) async {
      try {
        final result = await _checked(question.id, answer);
        if (mounted && result.same) {
          setState(() {
            _answer.text = answer;
            _check = result;
          });
        }
        return result.same;
      } catch (e) {
        if (mounted) {
          showError(context, e);
        }
        return false;
      }
    }

    // Not _showSteps: the game's own demonstration is enough, and a conversation at once would crowd it.
    void shown() => _gameShown = true;

    // Few enough things to fit on the pans and to count by eye.
    if (game.kind == 'balance' && n.length == 3 && n[1] >= 1 && n[2] <= 24) {
      return BalanceGame(
        key: ValueKey('practice-balance-${question.id}'),
        boxes: n[0],
        loose: n[1],
        across: n[2],
        answers: const [],
        onAnswer: check,
        onShown: shown,
        world: widget.world,
        solved: solved,
      );
    }
    // Days short enough to stack, and not level from the start.
    if (game.kind == 'towers' && n.length >= 3 && n.length <= 5 && n.every((h) => h >= 1 && h <= 9) && n.toSet().length > 1) {
      return TowersGame(
        key: ValueKey('practice-towers-${question.id}'),
        heights: n,
        onLevel: check,
        onShown: shown,
        world: widget.world,
        solved: solved,
      );
    }
    return null;
  }

  /// An easy question carries a mark at the end of its id.
  static bool _isEasy(PracticeQuestion question) => question.id.endsWith(':e');

  static bool _onOneText(PracticeQuestion question) => question.id.contains('-read-') || question.id.contains('-listen-talks') || question.id.contains('-write-messages');

  Future<void> _showHow() async {
    try {
      final shown = _check ?? await _checked(_questions![_index].id, '');
      if (mounted) {
        setState(() {
          _check = shown;
          _showSteps = true;
        });
        _readStep(0);
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final questions = _questions;
    // The people of this world take turns asking. Until they are known, the world's own figure asks.
    final people = widget.guide?.people ?? const <GuidePerson>[];
    final person = people.isEmpty ? null : people[_index % people.length];
    final face = person?.emoji ?? world?.customer ?? '🙂';
    final figure = person == null
        ? figureFor(world?.world ?? '')
        : figureOf(world?.world ?? '', _index % people.length, person.emoji);
    // The role is said only when the question is a situation in the world, where it belongs. A shop role
    // asking a bare equation would have nothing to do with it.
    final current = questions != null && _index < questions.length ? questions[_index] : null;
    final name = person == null
        ? null
        : (current?.story ?? false)
            ? Strings.personCaption(person.name, person.role)
            : person.name;

    // Two people talk a solution through: the one who asked is curious, the next one explains.
    final asker = Voice(figure: figure, name: person?.name);
    final next = people.length > 1 ? people[(_index + 1) % people.length] : null;
    final helper = Voice(
      figure: next == null
          ? figureOf(world?.world ?? '', 1, '')
          : figureOf(world?.world ?? '', (_index + 1) % people.length, next.emoji),
      name: next?.name,
    );

    // A bright page in the colours of the learner's world. A dark stage was tiring to look at.
    // It keeps the app's theme, scroll bars included.
    final stage = Theme.of(context).copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Look.current.seed,
        brightness: Brightness.light,
      ),
    );

    return Theme(
      data: stage,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;

          Widget body;
          if (questions == null) {
            body = const Center(child: CircularProgressIndicator());
          } else if (_index >= questions.length) {
            body = Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Burst(symbols: world?.decor ?? '✨'),
                  Character(
                    face: face,
                    figure: figure,
                    name: name,
                    says: _opened == null ? Strings.practiceDone : Strings.wordsNewCircle(_opened!),
                    lively: true,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: _load, child: const Text(Strings.practiceMore)),
                ],
              ),
            );
          } else {
            final question = questions[_index];
            final check = _check;
            final solved = check?.same ?? false;

            body = CenteredListView(
              maxWidth: 560,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                // Where in the set the learner is: one dot per question.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < questions.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _index ? 26 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: i <= _index ? scheme.primary : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  Strings.practiceCount(_index + 1, questions.length),
                  style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                if (_isEasy(question))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      [if (_reassure) Strings.practiceNotSureReply, _english ? Strings.practiceSimilar : Strings.practiceEasier].join(' '),
                      style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (solved) Burst(symbols: world?.decor ?? '✨'),
                // The character asks the question. The question stays, also once it is answered.
                Character(
                  face: face,
                  figure: figure,
                  name: name,
                  says: question.ask.text,
                  lively: solved,
                ),
                if (question.picture case final picture?) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: QuestionPicture(
                      picture,
                      // Once it is solved, the answer stands where the question mark was.
                      answer: !solved ? null : question.choices.isEmpty ? _answer.text : question.choices.elementAtOrNull(int.tryParse(_answer.text) ?? -1),
                    ),
                  ),
                ],
                if (question.heard case final heard?) ...[
                  const SizedBox(height: 16),
                  ListenPanel(heard, key: ValueKey('listen-${question.id}')),
                ],
                if (question.ask.math != null) ...[
                  const SizedBox(height: 16),
                  _Board(question.ask.math!, large: true),
                ],
                // A different short cheer each time, in a bubble of its own under the question.
                if (solved)
                  CheerBanner(
                    key: const ValueKey('cheer'),
                    text: Strings.practiceCheers[question.id.hashCode.abs() % Strings.practiceCheers.length],
                    symbol: world?.emoji ?? '✨',
                  ),
                // Reading aloud, for a learner who finds reading the hard part. Shown only where it works.
                Center(
                  child: ReadAloudButton(
                    lines: spokenQuestion(question.ask.text, question.ask.math, question.choices, english: _english),
                  ),
                ),
                // Counters, a number line and a fraction bar, for a learner who chose to have tools at hand.
                if (Support.on(Support.tools))
                  Center(
                    child: OutlinedButton.icon(
                      key: const ValueKey('open-tools'),
                      onPressed: () => openTools(context),
                      icon: const Text('🧮', style: TextStyle(fontSize: 18)),
                      label: const Text(Strings.toolsOpen),
                    ),
                  ),
                const SizedBox(height: 12),
                // A question that has a game is also played with the hands, above the answer box: the
                // equation on a balance, the mean on the days. The answer can still be typed at any time.
                if (_game(question, solved) case final game?) ...[game, const SizedBox(height: 14)],
                // The steps of the method to tick, for a learner who chose them. New boxes for each question.
                if (Support.on(Support.stepsChecklist) && question.method.isNotEmpty && !solved) ...[
                  StepsChecklist(key: ValueKey('steps-${question.id}'), steps: question.method),
                  const SizedBox(height: 14),
                ],
                if (question.write case final write?)
                  WriteBox(
                    key: ValueKey('write-${question.id}'),
                    task: write,
                    solved: solved,
                    busy: _busy,
                    onSubmit: (text) {
                      _answer.text = text;
                      _submit();
                    },
                  )
                else if (question.choices.any((c) => c.length > 20))
                  // Whole sentences to choose from: one under another, each on as many lines as it needs.
                  for (final (i, choice) in question.choices.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton(
                        key: ValueKey('sentence-$i'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          backgroundColor: _answer.text == '$i' ? scheme.secondaryContainer : scheme.surface,
                          disabledForegroundColor: scheme.onSurface,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: solved || _busy
                            ? null
                            : () {
                                _answer.text = '$i';
                                _submit();
                              },
                        child: Text(
                          choice,
                          textDirection: RegExp('[א-ת]').hasMatch(choice) ? TextDirection.rtl : TextDirection.ltr,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(height: 1.35),
                        ),
                      ),
                    )
                else if (question.choices.isNotEmpty)
                  // A question with words to choose from: tapping one is the answer.
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < question.choices.length; i++)
                        ChoiceChip(
                          label: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Text(
                              question.choices[i],
                              // An English word reads left to right, a Hebrew meaning right to left.
                              textDirection: RegExp('[א-ת]').hasMatch(question.choices[i])
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          selected: _answer.text == '$i',
                          showCheckmark: false,
                          onSelected: solved || _busy
                              ? null
                              : (_) {
                                  _answer.text = '$i';
                                  _submit();
                                },
                        ),
                    ],
                  )
                // Choosing instead of typing, when chosen: the numbers as large buttons, the answer box gone.
                else if (_choosing(question))
                  solved
                      ? Center(
                          child: Text(_answer.text, textDirection: TextDirection.ltr, style: theme.textTheme.headlineMedium),
                        )
                      : AnswerChoices(
                          answers: question.options,
                          notYet: check != null && !check.same ? _answer.text : null,
                          onChoose: _busy
                              ? null
                              : (answer) {
                                  _answer.text = answer;
                                  _submit();
                                },
                        )
                else
                TextField(
                  controller: _answer,
                  // Numbers and expressions read left to right, also inside a Hebrew screen.
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                  decoration: InputDecoration(
                    hintText: Strings.practiceAnswerHint,
                    filled: true,
                    fillColor: scheme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  enabled: !solved,
                  onChanged: (_) => setState(() => _check = null),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 12),
                if (!solved && question.write == null && question.choices.isEmpty && !_choosing(question))
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: Text(Strings.practiceCheck, style: theme.textTheme.titleMedium),
                  ),
                if (check != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    solved ? Strings.practiceSame : Strings.practiceNotYet,
                    style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface),
                    textAlign: TextAlign.center,
                  ),
                  // An answer that one known mistake leads to: a word about that step, and still no mark.
                  if (!solved && check.hint != null) ...[
                    const SizedBox(height: 10),
                    Card(
                      key: const ValueKey('slip-hint'),
                      color: scheme.secondaryContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('💡', style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 10),
                            Expanded(child: ReadingText(check.hint!, style: theme.textTheme.bodyLarge)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
                // The way to the solution is always open, before an answer and after one. So is an honest
                // "not clear to me yet", which sets the question aside without a guess and without a solution.
                if (!_showSteps && !solved)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: _showHow,
                        icon: const Icon(Icons.lightbulb_outline),
                        label: const Text(Strings.practiceShowHow),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : () => _next(skipped: true),
                        icon: const Icon(Icons.help_outline),
                        label: const Text(Strings.practiceNotSure),
                      ),
                    ],
                  ),
                // Answered alone: the picture of the solution, when there is one, to see why it fits.
                if (check?.visual != null && solved && !_showSteps)
                  Card(
                    color: scheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SolutionPicture(visual: check!.visual!, world: world),
                    ),
                  ),
                // Shown how: two people of the world talk it through, one step at a time, with the picture.
                if (_showSteps && check != null)
                  Card(
                    color: scheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: ExplainDialogue(
                        steps: check.steps,
                        answer: _shownAnswer(question, check),
                        revealed: _revealed,
                        onNext: () {
                          setState(() => _revealed++);
                          _readStep(_revealed - 1);
                        },
                        asker: asker,
                        helper: helper,
                        english: _english,
                        picture: check.visual == null ? null : SolutionPicture(visual: check.visual!, world: world),
                        onStuck: hasHelp(question.id) ? () => showHelp(context, api: widget.api, questionId: question.id) : null,
                      ),
                    ),
                  ),
                if (solved || _showSteps) ...[
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: _next,
                    child: const Text(Strings.practiceNextQuestion),
                  ),
                ],
              ],
            );
          }

          return Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: Text(widget.subtopic?.title ?? Strings.wordsCircles[widget.circle! - 1]),
              bottom: widget.trail.isEmpty ? null : TrailBar(widget.trail),
              actions: [
                // A pause the learner can take at any moment. The place in the set is kept.
                IconButton(
                  key: const ValueKey('calm-break'),
                  tooltip: Strings.breakLabel,
                  icon: const Icon(Icons.self_improvement),
                  onPressed: () => CalmBreakScreen.open(context),
                ),
                const CrisisButton(),
              ],
            ),
            body: Scene(
              world: world,
              child: SafeArea(child: body),
            ),
          );
        },
      ),
    );
  }
}

/// Mathematics on a board: written left to right, large, on its own lit panel.
class _Board extends StatelessWidget {
  const _Board(this.math, {this.large = false});

  final String math;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (large ? theme.textTheme.headlineMedium : theme.textTheme.titleLarge)
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: large ? 18 : 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: isPassage(math) ? Passage(math) : Text(math, textDirection: TextDirection.ltr, textAlign: TextAlign.center, style: style),
    );
  }
}
