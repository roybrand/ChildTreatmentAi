import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../home/home_hub.dart';
import '../home/landscape.dart';
import '../home/look.dart';
import '../quest/quest_book.dart';
import '../quest/quest_screen.dart';
import '../screens/topic_map.dart' show curriculumDomains, practiceOnlyDomains;
import '../strings.dart';
import '../widgets/crisis_button.dart';
import '../widgets/responsive.dart';
import '../widgets/sfx.dart';
import 'garage.dart';
import 'island_screen.dart';
import 'ride.dart';
import 'rider.dart';
import 'sky_screen.dart';

/// Somewhere to fly to: one topic, with the sign that stands on its island.
class Mission {
  const Mission({required this.topic, required this.title, required this.sign, required this.subject, this.been = false, this.stars = 0});

  final String topic, title, sign, subject;

  /// The learner was here before. It says nothing of how it went.
  final bool been;

  /// How many of the side quests of the adventure were ever done here.
  final int stars;
}

const _signs = [
  ('decimals', '0.5'), ('fractions-operations', '½·⅓'), ('signed-line', '−3 < 2'), ('signed-axes', '(x, y)'), ('areas-quadrilaterals', '🔷'), ('areas-circle', '⭕'), ('angles-compare', '📐'), ('angles-parallel', '🛤'),
  ('functions-graphs', '📈'), ('functions-change', '📈'), ('equations-word', '💬'), ('systems-word', '🐑🐔'), ('triangle-prism', '⛺'), ('prism', '⛺'), ('linear-phenomena', '🔋'), ('inequalit', '<'), ('congruent', '👯'), ('stats-data', '📊'),
  ('irrational', '√5'), ('cylinder', '🥫'), ('powers-roots', '√√'), ('probability-conditional', '🎲'), ('technique-factor', '(x+2)'), ('technique-fractions', 'x/2'), ('uses-proof', '🎩'), ('kite', '🪁'), ('constructions', '🧭'),
  ('trapezoid', '🔻'), ('contradiction', '🤔'), ('rhombus', '🔶'), ('reported', 'said'), ('noun-modifiers', 'who'), ('passive-perfect', 'been'),
  ('percent', '%'), ('fraction', '½'), ('power', 'x²'), ('root', '√'), ('quadratic', 'x²'), ('equation', '='), ('system', '{ }'), ('angle', '📐'), ('triangle', '🔺'), ('pythagoras', '🔺'),
  ('isosceles', '🔺'), ('similar', '🔺'), ('midsegment', '🔺'), ('rectangle', '🟦'), ('parallelogram', '🔷'), ('box', '📦'), ('signed', '±'), ('probability', '🎲'), ('mean', '⚖️'), ('stats', '📊'),
  ('ratio', '2:3'), ('proportion', '2:3'), ('scale', '🗺'), ('linear', '↗'), ('functions', 'f(x)'), ('absolute', '|x|'), ('expressions-variables', '3x'), ('expressions-substitute', 'x=2'), ('like-terms', 'x+x'), ('technique', '( )'), ('add-subtract', '+'), ('division', '÷'),
  ('order', '( )'), ('times', '×'), ('multiply', '×'), ('laws', '( )'),
  ('be-forms', 'am'), ('there-is', 'there'), ('articles', 'a/an'), ('present-simple', '-s'), ('can', 'can'), ('progressive', '-ing'), ('was-were', 'was'), ('past', '-ed'), ('possessive', 'my'), ('going-to', 'going'),
  ('will', 'will'), ('comparative', '-er'), ('superlative', '-est'), ('adverbs', '-ly'), ('much-many', 'many'), ('should', 'should'), ('perfect', 'have'), ('passive', 'by'), ('gerund', '-ing'), ('conditional', 'if'), ('used-to', 'used to'),
];

String signOf(String topic, bool english) => _signs.where((s) => topic.contains(s.$1)).firstOrNull?.$2 ?? (english ? 'Aa' : '123');

/// The map of the sky: every topic of a class that can be played is an island to fly to, in mathematics and in
/// English. All of them are open, in every class.
class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key, required this.api, required this.child, required this.world, required this.subjects, required this.grade, this.guide, this.been = const {}, this.quest = false});

  /// The same map leads into the adventure, and not to a flight.
  final bool quest;

  final ApiClient api;
  final Child child;
  final LessonWorld? world;
  final WorldGuide? guide;
  final List<CurriculumSubject> subjects;

  /// The class the map opens on.
  final int grade;

  /// The sub-topics that were practised before.
  final Set<String> been;

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  bool _english = false;
  late int _grade = widget.grade;
  late final _been = {...widget.been};

  /// The adventure has its own flags: where the big one was beaten.
  bool _wasAt(String topic) => widget.quest ? QuestBook.pages.value.containsKey(topic) : _been.contains(topic);
  int _stars(String topic) => widget.quest ? QuestBook.pages.value[topic]?.done.length ?? 0 : 0;
  int _surprise = 0;

  List<(int, String)> get _classes {
    final names = {for (final s in widget.subjects) for (final g in s.grades) g.grade: g.name};
    return [for (final n in names.keys.toList()..sort()) (n, names[n]!)];
  }

  List<CurriculumTopic> get _topics => [
        for (final s in widget.subjects)
          if ((s.subject == 'english') == _english)
            for (final g in s.grades)
              if (g.grade == _grade) ...g.topics,
      ];

  List<Mission> get _missions {
    final topics = _topics;
    return [
      // The words of the learner's own world come first, and are for every class.
      if (_english)
        for (var circle = 1; circle <= (widget.guide?.openCircle ?? 1); circle++)
          Mission(topic: 'en-words-$circle', title: Strings.skyWordsMission[circle - 1], sign: widget.guide?.words.where((w) => w.circle == circle).firstOrNull?.emoji ?? 'Aa', subject: 'english', been: _wasAt('en-words-$circle'), stars: _stars('en-words-$circle')),
      for (final domain in curriculumDomains)
        for (final topic in topics)
          // A text is read in practice, and not in the middle of a game.
          if (topic.domain == domain && !practiceOnlyDomains.contains(domain))
            for (final sub in topic.subtopics)
              if (sub.hasQuestions) Mission(topic: sub.id, title: sub.title, sign: signOf(sub.id, _english), subject: _english ? 'english' : 'math', been: _wasAt(sub.id), stars: _stars(sub.id)),
    ];
  }

  Future<void> _fly(Mission mission) async {
    Sfx.whoosh();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => widget.quest
          ? QuestScreen(api: widget.api, child: widget.child, world: widget.world, subject: mission.subject, topic: mission.topic)
          : SkyScreen(api: widget.api, child: widget.child, world: widget.world, subject: mission.subject, topic: mission.topic),
    ));
    if (mounted) {
      setState(() => _been.add(mission.topic));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Look.changes,
        builder: (context, _) {
          final look = Look.current;
          final missions = _missions;
          return Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: look.ink,
              scrolledUnderElevation: 0,
              title: Text(widget.quest ? Strings.questTitle : Strings.skyTitle, style: play(24, color: look.ink)),
              actions: const [CrisisButton()],
            ),
            body: Landscape(
              look: look,
              builder: (context, clock, pointer) => SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = math.min(box.maxWidth, 1080.0) - 32;
                    final cols = math.max(2, (wide / 210).floor());
                    final tile = (wide - (cols - 1) * 10) / cols;
                    return CenteredScrollView(
                      key: const ValueKey('sky-missions'),
                      maxWidth: 1080,
                      children: [
                        Text(widget.quest ? Strings.questMapTitle : Strings.skyMissions, textAlign: TextAlign.center, style: play(30, color: look.ink)),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            for (final english in const [false, true])
                              _choice(Strings.playSubjects[english ? 1 : 0], 'sky-subject-${english ? 'english' : 'math'}', _english == english, () => setState(() => _english = english), 20),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final (n, name) in _classes) _choice(name, 'sky-class-$n', _grade == n, () => setState(() => _grade = n), 15),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            if (!widget.quest) PillButton(key: const ValueKey('sky-garage'), icon: Icons.skateboarding, label: Strings.skyGarage, onTap: () => openGarage(context, clock)),
                            if (!widget.quest) PillButton(
                              key: const ValueKey('sky-my-island'),
                              icon: Icons.landscape_outlined,
                              label: Strings.skyIsland,
                              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => IslandScreen(api: widget.api, child: widget.child))),
                            ),
                            if (missions.length > 1)
                              PillButton(
                                key: const ValueKey('sky-surprise'),
                                icon: Icons.auto_awesome,
                                label: Strings.skySurprise,
                                onTap: () => _fly(missions[(DateTime.now().millisecond + _surprise++) % missions.length]),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 14,
                          children: [
                            for (final (i, mission) in missions.indexed)
                              SizedBox(width: tile, child: MissionIsland(key: ValueKey('mission-${mission.topic}'), mission: mission, look: look, clock: clock, index: i, onTap: () => _fly(mission))),
                          ],
                        ),
                        if (_topics.any((t) => t.subtopics.any((s) => !s.hasQuestions)))
                          Padding(
                            padding: const EdgeInsets.only(top: 22),
                            child: Text(Strings.skyMore, textAlign: TextAlign.center, style: play(16, color: look.ink, weight: 500)),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      );

  Widget _choice(String label, String key, bool chosen, VoidCallback onTap, double size) => ChoiceChip(
        key: ValueKey(key),
        label: Text(label, style: play(size, color: chosen ? Theme.of(context).colorScheme.onPrimary : null)),
        selected: chosen,
        showCheckmark: false,
        selectedColor: Theme.of(context).colorScheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        onSelected: (_) {
          Sfx.tick();
          onTap();
        },
      );
}

/// An island in the sky with the sign of its topic, and the name on a plate under it.
class MissionIsland extends StatefulWidget {
  const MissionIsland({super.key, required this.mission, required this.look, required this.clock, required this.index, required this.onTap});

  final Mission mission;
  final Look look;
  final ValueNotifier<double> clock;
  final int index;
  final VoidCallback onTap;

  @override
  State<MissionIsland> createState() => _MissionIslandState();
}

class _MissionIslandState extends State<MissionIsland> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final still = MediaQuery.of(context).disableAnimations;
    return Semantics(
      button: true,
      child: AnimatedScale(
        scale: _over ? 1.06 : 1,
        duration: still ? Duration.zero : const Duration(milliseconds: 160),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: widget.onTap,
            onHover: (over) => setState(() => _over = over),
            onFocusChange: (on) => setState(() => _over = on),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: SizedBox(
                    height: 118,
                    width: double.infinity,
                    child: RepaintBoundary(child: CustomPaint(painter: _MissionPainter(widget.mission, widget.look, widget.clock, widget.index))),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _over ? scheme.primary : Colors.transparent, width: 2.5),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
                  ),
                  child: Text(widget.mission.title, textAlign: TextAlign.center, style: play(16, color: scheme.onSurface, height: 1.2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissionPainter extends CustomPainter {
  _MissionPainter(this.mission, this.look, this.clock, this.index) : super(repaint: clock);

  final Mission mission;
  final Look look;
  final ValueNotifier<double> clock;
  final int index;

  @override
  bool shouldRepaint(_MissionPainter old) => old.mission != mission || old.look != look;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final at = Offset(size.width / 2, size.height * 0.63 + math.sin(t * 1.1 + index * 1.4) * 4);
    final r = math.min(size.width * 0.42, 84.0);
    floatingIsland(canvas, at, r, look, index);
    final land = LandscapePainter(look, clock);
    for (final (x, s) in const [(-0.72, 0.2), (0.74, 0.16)]) {
      canvas.save();
      canvas.translate(at.dx + r * x, at.dy + r * 0.04);
      land.plant(canvas, r * s, index * 2 + (x > 0 ? 1 : 0), 2, t, scatter(index, x > 0 ? 7 : 8));
      canvas.restore();
    }
    // The sign: a block of light that stands on the grass.
    final color = rainbow(index * 0.137 + (mission.subject == 'english' ? 0.02 : 0.55), s: 0.78, l: 0.56);
    final words = TextPainter(
      text: TextSpan(text: mission.sign, style: play(r * 0.42, color: Colors.white, height: 1.1)),
      textDirection: TextDirection.ltr,
    )..layout();
    final wide = math.max(r * 0.74, words.width + r * 0.26);
    final block = RRect.fromRectAndRadius(Rect.fromCenter(center: at - Offset(0, r * 0.42), width: wide, height: r * 0.74), Radius.circular(r * 0.2));
    canvas.drawOval(Rect.fromCenter(center: at, width: wide * 1.15, height: r * 0.2), Paint()..color = const Color(0x40000000));
    canvas.drawRRect(block.shift(Offset(0, r * 0.07)), Paint()..color = Color.lerp(color, Colors.black, 0.4)!);
    canvas.drawRRect(block, Paint()..color = color);
    canvas.drawRRect(block.deflate(1.5), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white.withValues(alpha: 0.6));
    words.paint(canvas, block.center - Offset(words.width / 2, words.height / 2));
    words.dispose();
    for (var i = 0; i < mission.stars; i++) {
      star(canvas, at + Offset((i - (mission.stars - 1) / 2) * r * 0.32, r * 0.14), r * 0.15, Paint()..color = const Color(0xFFFFC53D));
    }
    if (mission.been) {
      // A flag: somebody flew here.
      final pole = at + Offset(r * 0.5, -r * 0.05);
      canvas.drawLine(pole, pole - Offset(0, r * 0.75), Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white);
      final top = pole - Offset(0, r * 0.75);
      canvas.drawPath(Path()..addPolygon([top, top + Offset(r * 0.32, r * 0.12 + math.sin(t * 4 + index) * 2), top + Offset(0, r * 0.25)], true), Paint()..color = const Color(0xFFFFC53D));
    }
  }
}

/// The door to the sky, first among the games: the flight itself, seen from behind the board.
class SkyDoorCard extends StatefulWidget {
  const SkyDoorCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<SkyDoorCard> createState() => _SkyDoorCardState();
}

class _SkyDoorCardState extends State<SkyDoorCard> with SingleTickerProviderStateMixin, Clocked {
  late final _ride = Ride(Look.current)
    ..free = true
    ..fun = 1
    ..d = 21;
  double _before = 8;

  @override
  void initState() {
    super.initState();
    clock.addListener(() {
      _ride
        ..look = Look.current
        // It follows the stars by itself.
        ..aim = math.sin(clock.value * 0.8) * 0.22 - 0.12
        ..step(clock.value - _before);
      _before = clock.value;
    });
  }

  @override
  void dispose() {
    _ride.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: InkWell(
          onTap: widget.onOpen,
          child: Stack(
            children: [
              Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _DoorRide(_ride)))),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.centerStart,
                      end: AlignmentDirectional.centerEnd,
                      colors: [Color(0xE61C1147), Color(0xB31C1147), Color(0x001C1147)],
                      stops: [0, 0.4, 0.62],
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 290),
                child: FractionallySizedBox(
                  widthFactor: 0.52,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 0, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(Strings.skyTitle, style: play(32, color: Colors.white, height: 1.1)),
                        const SizedBox(height: 8),
                        Text(Strings.skyCardBody, style: play(16, color: const Color(0xFFE6E2FF), weight: 500, height: 1.35)),
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const ValueKey('sky-open'),
                          onPressed: widget.onOpen,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC53D),
                            foregroundColor: const Color(0xFF2A1700),
                            elevation: 8,
                            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                          ),
                          child: Text(Strings.skyOpen, style: play(20, color: const Color(0xFF2A1700))),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// The flight in the half of the card that has no words on it.
class _DoorRide extends CustomPainter {
  _DoorRide(this.ride) : super(repaint: ride);

  final Ride ride;

  @override
  bool shouldRepaint(_DoorRide old) => old.ride != ride;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    // The rider is in the middle of the part without words.
    canvas.translate(-size.width * 0.48, 0);
    RidePainter(ride, SkyStyle.chosen).paint(canvas, Size(size.width * 1.48, size.height));
  }
}
