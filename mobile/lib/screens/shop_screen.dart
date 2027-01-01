import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/explain_dialogue.dart';
import '../games/help_ladder.dart';
import '../games/gift_game.dart';
import '../games/motion.dart';
import '../games/shot_game.dart';
import '../games/story_game.dart';
import '../games/shop_stage.dart';
import '../games/team_stage.dart';
import '../games/tools_sheet.dart';
import '../strings.dart';
import '../widgets/calm_break.dart';
import '../widgets/cartoon.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/my_place.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/reading_text.dart';
import '../widgets/responsive.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/shop_spots.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';
import '../widgets/visuals.dart';
import '../widgets/trail.dart';
import 'arrange_shop_screen.dart';
import 'supports_screen.dart';

/// A day in the learner's own shop, in their world.
///
/// The shutter rolls up, and customers come in through the door one at a time. Each asks for something that
/// needs working out: what three of a thing cost, what is left on a gift card, a price after a discount. When
/// the learner works it out, the things fly into the bag, coins fly into the till, and the customer leaves
/// happy. Someone who works in the shop sometimes comes from the back with a question of the shop itself.
/// Some days bring a surprise: a special guest, a party told in three parts, or a delivery to unpack.
///
/// Every request is a question of the learner's grade, made and checked by the server. Nothing is marked
/// wrong: a customer waits, and help is a conversation between two people of the shop. Nothing is timed.
/// The last order of every day is a gift, wrapped by hand on a grid.
/// At the end of the day the till shows what came in, and the learner's place gains something, which they put
/// where they like in the shop. The till never buys anything.
///
/// With [team] the same day is a day with the learner's own team, on a pitch: other situations, no till, and
/// a kick to aim in place of the gift.
class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    this.guide,
    this.trail = const [],
    this.team = false,
  });

  final ApiClient api;
  final Child child;
  final LessonWorld? world;
  final WorldGuide? guide;
  final List<Crumb> trail;
  final bool team;

  static const listKey = ValueKey('shop-list');

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _answer = TextEditingController();
  final _scroll = ScrollController();

  ShopDay? _day;

  // What the day can be about, and whether that is being chosen now.
  ShopTopics _topics = const ShopTopics();
  bool _choosing = false;
  int _turn = 0;
  PracticeCheck? _check;
  bool _solved = false;
  bool _shown = false;
  bool _showHow = false;
  int _revealed = 1;

  // A story to act out: how much was faded so far in this day (0 the most help, 3 none), whether it was asked
  // for on this request, whether its question was reached, and how many answers did not fit.
  int _faded = 0;
  bool _storyAsked = false;
  bool _storyReady = false;
  int _misses = 0;
  bool _busy = false;
  int _till = 0;
  List<PlacedThing> _placed = const [];
  bool _moving = false;
  bool _ended = false;
  int? _builtAfter;
  final _happy = <int>[];

  @override
  void initState() {
    super.initState();
    Support.current.addListener(_onSupports);
    _enter();
  }

  @override
  void dispose() {
    Support.current.removeListener(_onSupports);
    Speaker.stop();
    _answer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSupports() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _team => widget.team;

  /// Opens the shop. A class with topics chooses what the day is about; the others go straight in.
  Future<void> _enter() async {
    setState(() => _day = null);
    final topics = await (_team ? widget.api.teamTopics(widget.child.id) : widget.api.shopTopics(widget.child.id))
        .catchError((_) => const ShopTopics());
    if (!mounted) {
      return;
    }
    // The class was changed to one that has no team.
    if (_team && topics.topics.isEmpty) {
      return Navigator.of(context).pop();
    }
    if (topics.topics.isEmpty) {
      setState(() => _choosing = false);
      return _load();
    }
    setState(() {
      _topics = topics;
      _choosing = true;
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    _read(_team ? Strings.teamTopicsTitle : Strings.shopTopicsTitle);
  }

  Future<void> _changeGrade() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SupportsScreen(api: widget.api, child: widget.child)),
    );
    if (mounted) {
      await _enter();
    }
  }

  Future<void> _load({String? topic}) async {
    setState(() {
      _choosing = false;
      _day = null;
      _turn = 0;
      _till = 0;
      _ended = false;
      _builtAfter = null;
      _happy.clear();
      _faded = 0;
      _reset();
    });
    try {
      final day = await (_team
          ? widget.api.team(widget.child.id, topic: topic)
          : widget.api.shop(widget.child.id, topic: topic));
      final placed = await _places();
      if (mounted) {
        setState(() {
          _day = day;
          _placed = placed;
        });
        _readSays();
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
        Navigator.of(context).pop();
      }
    }
  }

  /// Where the learner's things stand. They stand in the shop, so a day with the team shows none.
  Future<List<PlacedThing>> _places() async =>
      _team ? const [] : await widget.api.shopPlaces(widget.child.id).catchError((_) => _placed);

  /// How the story of this request is shown now, or null when it is not.
  StoryHelp? get _storyHelp => _customer.story == null
      ? null
      : _storyAsked
          ? StoryHelp.together
          : _customer.isStory && _faded < StoryHelp.values.length
              ? StoryHelp.values[_faded]
              : null;

  /// The story is told step by step, so it takes the place of the whole request and of the picture above.
  bool get _guided => !_solved && (_storyHelp == StoryHelp.watch || _storyHelp == StoryHelp.together);

  void _showStory() {
    setState(() {
      _storyAsked = true;
      _storyReady = false;
      _showHow = false;
      _check = null;
      _answer.clear();
      // Being shown the story is being shown.
      _shown = true;
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  /// Reads the request aloud, unless a story does so one sentence at a time.
  void _readSays([String? opening]) {
    if (!_guided) {
      _readAll([?opening, spokenSays(_customer.says)]);
    }
  }

  void _reset() {
    _storyAsked = false;
    _storyReady = false;
    _misses = 0;
    _answer.clear();
    _check = null;
    _solved = false;
    _shown = false;
    _showHow = false;
    _revealed = 1;
  }

  ShopCustomer get _customer => _day!.customers[_turn];

  void _read(String text) => _readAll([text]);

  void _readAll(List<String> texts) {
    if (Support.on(Support.readAloud)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          readLines([for (final text in texts) SpokenLine(text, 'he-IL')], context: context);
        }
      });
    }
  }

  // ---- The people ----

  /// Someone who works in the shop: the first person of the world, or the world's own figure.
  Voice get _staff {
    final world = widget.world?.world ?? '';
    final people = widget.guide?.people ?? const <GuidePerson>[];
    if (people.isEmpty) {
      return Voice(figure: figureFor(world));
    }
    return Voice(figure: figureOf(world, 0, people.first.emoji), name: people.first.name);
  }

  Figure _figureOf(int turn) {
    final customer = _day!.customers[turn];
    // Customers are other people of the cast than the one who works here.
    if (customer.byHelper) {
      return _staff.figure;
    }
    var figure = figureOf('${widget.world?.world}', turn + 3, customer.face);
    // The people of a party stand together, so no two of them are the same figure.
    final party = _day!.surpriseAt(turn);
    if (party?.kind == 'party') {
      final others = {for (final i in party!.customers) if (i < turn) _figureOf(i)};
      while (others.contains(figure)) {
        figure = cast[(cast.indexOf(figure) + 1) % cast.length];
      }
    }
    return customer.byCourier
        ? figure.asCourier
        : _day!.surpriseAt(turn)?.kind == 'vip'
            ? figure.asGuest
            : figure;
  }

  /// The surprise that begins with this customer, for its opening line.
  ShopSurprise? get _opening {
    final surprise = _day!.surpriseAt(_turn);
    return surprise != null && surprise.customers.first == _turn ? surprise : null;
  }

  /// Who is speaking, when it is not just the next customer.
  String? get _label {
    final surprise = _day!.surpriseAt(_turn);
    return switch (surprise?.kind) {
      'vip' => Strings.shopVip,
      'party' => Strings.shopParty(surprise!.customers.indexOf(_turn) + 1, surprise.customers.length),
      'delivery' => Strings.shopDelivery,
      _ when _isGift => Strings.shopGift,
      _ when _isShot => Strings.teamShot,
      _ => !_customer.byHelper
          ? null
          : _team
              ? Strings.teamFromStaff(_staff.name)
              : Strings.shopFromStaff(_staff.name),
    };
  }

  /// The last order of the day, played as a wrapping game.
  bool get _isGift => GiftGame.fits(_customer.question.game);

  /// The kick that closes a day with the team, played as a game.
  bool get _isShot => ShotGame.fits(_customer.question.game);

  /// What is said when it is worked out.
  String get _cheer {
    if (_team) {
      return Strings.teamHelped;
    }
    final surprise = _day!.surpriseAt(_turn);
    return surprise?.kind == 'delivery'
        ? Strings.shopUnpacked
        : surprise?.kind == 'party' && surprise!.customers.last == _turn
            ? Strings.shopPartyPacked
            : _isGift
                ? Strings.shopWrapped
            : _customer.paid > 0
                ? Strings.shopPaid(_customer.paid)
                : Strings.shopHelped;
  }

  // ---- Serving ----

  Future<void> _submit([String? chosen]) async {
    final text = (chosen ?? _answer.text).trim();
    if (text.isEmpty || _busy || _solved) {
      return;
    }
    if (chosen != null) {
      _answer.text = chosen;
    }
    setState(() => _busy = true);
    try {
      final check = await widget.api.checkAnswer(_customer.question.id, text);
      if (!mounted) {
        return;
      }
      setState(() {
        _check = check;
        _misses += check.same ? 0 : 1;
      });
      if (check.same) {
        _serve();
      } else if (check.hint != null && Support.on(Support.readAloud)) {
        readLines([SpokenLine(check.hint!, 'he-IL')], context: context);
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

  void _serve() {
    final customer = _customer;
    setState(() {
      _solved = true;
      _till += customer.paid;
      _happy.add(_turn);
    });
    Sfx.success();
    _read(customer.thanks);
    // Recorded like practice: got on their own unless they asked to be shown how.
    // The numbers of a story day are far below those of the class, so it says nothing about the class.
    if (!customer.isStory) {
      widget.api.recordPractice(widget.child.id, customer.subtopicId, gotIt: !_shown).catchError((_) {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) {
        return;
      }
      final end = _scroll.position.maxScrollExtent;
      MediaQuery.of(context).disableAnimations
          ? _scroll.jumpTo(end)
          : _scroll.animateTo(end, duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);
    });
  }

  Future<void> _how() async {
    _shown = true;
    try {
      final check = _check ?? await widget.api.checkAnswer(_customer.question.id, '');
      if (mounted) {
        setState(() {
          _check = check;
          _showHow = true;
          _revealed = 1;
        });
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    }
  }

  Future<void> _nextCustomer() async {
    final day = _day!;
    if (_turn + 1 < day.customers.length) {
      setState(() {
        // A little less help each time. After a hard one, the next is done together again.
        _faded = _storyAsked || _misses > 1 ? 1 : _faded + 1;
        _turn++;
        _reset();
      });
      final opening = _opening;
      opening == null ? Sfx.pick() : Sfx.fanfare();
      if (_scroll.hasClients) {
        _scroll.jumpTo(0);
      }
      _readSays(opening?.says);
      return;
    }
    setState(() => _ended = true);
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    Sfx.fanfare();
    _read(_team ? Strings.teamDayEnd : Strings.shopDayEnd);
    try {
      final built = await widget.api.episodeDone(widget.child.id, day.id);
      final placed = await _places();
      if (mounted) {
        setState(() {
          _builtAfter = built;
          _placed = placed;
        });
      }
    } catch (_) {
      // The end of the day is shown anyway.
    }
  }

  // ---- Arranging the shop ----

  /// What today brought, once it has a place among the others.
  int? get _newThing {
    final built = _builtAfter;
    return built != null && _placed.any((p) => p.thing == built - 1) ? built - 1 : null;
  }

  Future<void> _putNew(String spot) async {
    if (_moving) {
      return;
    }
    setState(() => _moving = true);
    try {
      final placed = await widget.api.arrangeShop(widget.child.id, PlacedThing.moved(_placed, _newThing!, spot));
      if (mounted) {
        Sfx.pick();
        setState(() => _placed = placed);
        // The picture is above the buttons: bring it back into view, so the move is seen.
        if (_scroll.hasClients) {
          MediaQuery.of(context).disableAnimations
              ? _scroll.jumpTo(0)
              : _scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
        }
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _moving = false);
      }
    }
  }

  Widget _arrangeButton(BuildContext context) => Center(
        child: TextButton.icon(
          key: const ValueKey('shop-arrange'),
          onPressed: () {
            final theme = Theme.of(context);
            Speaker.stop();
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => Theme(
                data: theme,
                child: ArrangeShopScreen(
                  api: widget.api,
                  child: widget.child,
                  world: widget.world,
                  products: _day!.products,
                  placed: _placed,
                  onPlaced: (placed) {
                    if (mounted) {
                      setState(() => _placed = placed);
                    }
                  },
                ),
              ),
            ));
          },
          icon: const Text('🪄', style: TextStyle(fontSize: 18)),
          label: const Text(Strings.shopArrange),
        ),
      );

  // ---- Building the page ----

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final themed = Theme.of(context).copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: world == null ? const Color(0xFF3F7D7B) : Color(world.ingredientA.color),
        brightness: Brightness.light,
      ),
    );
    return Theme(
      data: themed,
      child: Builder(builder: (context) {
        final day = _day;
        final children = _choosing
            ? _choose(context)
            : day == null
            ? [
                const SizedBox(height: 80),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 16),
                Text(_team ? Strings.teamLoading : Strings.shopLoading, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
              ]
            : _ended
                ? _end(context, day)
                : _counter(context, day);
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(_team ? Strings.teamTitle : world?.world ?? Strings.shopCardTitle),
            bottom: widget.trail.isEmpty ? null : TrailBar(widget.trail),
            actions: [
              IconButton(
                tooltip: Sfx.muted ? Strings.soundOn : Strings.soundOff,
                icon: Icon(Sfx.muted ? Icons.volume_off_outlined : Icons.volume_up_outlined),
                onPressed: () => setState(() => Sfx.muted = !Sfx.muted),
              ),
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
            child: SafeArea(
              child: CenteredListView(
                key: ShopScreen.listKey,
                controller: _scroll,
                maxWidth: 640,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: children,
              ),
            ),
          ),
        );
      }),
    );
  }

  /// What the day is about: a mix, or one topic of the learner's class.
  List<Widget> _choose(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget door(String key, String symbol, String title, String body, VoidCallback onTap, {bool first = false}) => Card(
          color: first ? scheme.primaryContainer : scheme.surface,
          elevation: first ? 3 : 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey(key),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  ExcludeSemantics(child: Text(symbol, style: const TextStyle(fontSize: 32))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(body, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    final title = _team ? Strings.teamTopicsTitle : Strings.shopTopicsTitle;
    // Stories to act out: first for whoever chose that help, in any class. In the two youngest classes, last.
    final storiesFirst = Support.on(Support.showStory);
    final stories = [
      if (_topics.stories.isNotEmpty && (storiesFirst || Support.gradeOf(widget.child) <= 4)) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
          child: Text(Strings.storyTitle, style: theme.textTheme.titleMedium),
        ),
        for (final t in _topics.stories) door('topic-${t.id}', t.symbol, t.title, t.inShop, () => _load(topic: t.id)),
      ],
    ];
    return [
      const SizedBox(height: 8),
      Text(title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
      Center(
        child: ReadAloudButton(lines: [
          SpokenLine(title, 'he-IL'),
          for (final t in _topics.topics) SpokenLine('${t.title}. ${t.inShop}.', 'he-IL'),
        ]),
      ),
      const SizedBox(height: 8),
      if (storiesFirst) ...[...stories, const SizedBox(height: 14)],
      door(
        'topic-mixed',
        _team ? '🏟️' : widget.world?.emoji ?? '🏪',
        Strings.shopMixed,
        _team ? Strings.teamMixedBody : Strings.shopMixedBody,
        _load,
        first: true,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
        child: Text(Strings.shopTopicsPick, style: theme.textTheme.titleMedium),
      ),
      for (final t in _topics.topics) door('topic-${t.id}', t.symbol, t.title, t.inShop, () => _load(topic: t.id)),
      if (!storiesFirst) ...stories,
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(Strings.shopTopicsGrade(_topics.gradeName), style: theme.textTheme.bodyMedium),
          TextButton(key: const ValueKey('change-grade'), onPressed: _changeGrade, child: const Text(Strings.gradeChange)),
        ],
      ),
    ];
  }

  /// The place, a little smaller on a day with drawings, so what is asked and its drawing are seen together.
  Widget _stage(ShopDay day, {required bool closed}) {
    final whole = _wholeStage(day, closed: closed);
    if (!day.customers.any((c) => c.question.picture != null)) {
      return whole;
    }
    const smaller = 0.68;
    final high = _team ? TeamStage.height : ShopStage.height;
    return LayoutBuilder(
      builder: (context, box) => SizedBox(
        height: high * smaller,
        child: FittedBox(fit: BoxFit.fill, child: SizedBox(width: box.maxWidth / smaller, height: high, child: whole)),
      ),
    );
  }

  Widget _wholeStage(ShopDay day, {required bool closed}) {
    final customer = closed ? null : _customer;
    final surprise = closed ? null : day.surpriseAt(_turn);
    final party = surprise?.kind == 'party' ? surprise!.customers : const <int>[];
    if (_team) {
      return TeamStage(
        key: const ValueKey('team-stage'),
        world: widget.world,
        ball: day.products.first.emoji,
        turn: closed ? day.customers.length : _turn,
        total: day.customers.length,
        helped: _happy.length,
        figure: customer == null ? null : _figureOf(_turn),
        fromBench: customer?.byHelper ?? false,
        waiting: [for (var i = _turn + 1; !closed && i < day.customers.length; i++) _figureOf(i)],
        served: _solved,
      );
    }
    return ShopStage(
      key: const ValueKey('shop-stage'),
      world: widget.world,
      products: day.products,
      turn: closed ? day.customers.length : _turn,
      figure: customer == null ? null : _figureOf(_turn),
      fromBack: customer?.byHelper ?? false,
      highlight: customer?.product.emoji,
      served: _solved,
      waiting: [
        for (var i = _turn + 1; i < day.customers.length; i++)
          // Those of a party already stand at the counter together.
          if (!day.customers[i].byHelper && !party.contains(i)) _figureOf(i),
      ],
      surprise: surprise?.kind,
      gift: !closed && _isGift,
      part: math.max(0, party.indexOf(_turn)),
      companions: [
        for (final i in party)
          if (i != _turn) _figureOf(i),
      ],
      till: _till,
      paid: customer?.paid ?? 0,
      carry: customer?.carry ?? 0,
      placed: _placed,
      chosen: closed && _newThing != null ? _newThing : null,
      closed: closed,
    );
  }

  List<Widget> _counter(BuildContext context, ShopDay day) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final customer = _customer;
    final check = _check;
    final choosing = Support.on(Support.chooseAnswers) && customer.question.options.isNotEmpty;
    final staff = _staff;
    final speaker = customer.byHelper ? staff : Voice(figure: _figureOf(_turn));
    final opening = _solved ? null : _opening;

    final story = customer.story;
    final storyHelp = _storyHelp;
    // What is asked, drawn. Once it is worked out, the answer stands where the question mark was. A story that is
    // acted out has things of its own to look at.
    final drawing = switch (customer.question.picture) {
      final picture? when storyHelp == null && !_isGift && !_isShot =>
        QuestionPicture(picture, key: const ValueKey('shop-picture'), height: 150, plate: true, answer: _solved ? check?.answer : null),
      _ => null,
    };
    return [
      // While a story is told there is one thing to look at. The shop comes back when it is worked out.
      Visibility(
        visible: !_guided,
        maintainState: true,
        child: Padding(padding: const EdgeInsets.only(bottom: 10), child: _stage(day, closed: false)),
      ),
      _Queue(day: day, turn: _turn, happy: _happy, team: _team),
      const SizedBox(height: 10),
      if (_solved) Burst(symbols: _team ? '🎉${day.products.first.emoji}💚👏' : '💖${widget.world?.decor ?? '✨'}🪙'),
      if (opening != null) ...[
        _Opening(key: const ValueKey('surprise'), surprise: opening),
        const SizedBox(height: 10),
      ],
      // What the person at the counter says. Who it is, when it is not just a customer.
      if (!_guided) ...[
        LayoutBuilder(
          builder: (context, box) {
            final bubble = _Bubble(
              key: ValueKey('says-$_turn-$_solved'),
              label: _label,
              text: _solved ? customer.thanks : customer.says,
              product: customer.product,
            );
            if (drawing == null) {
              return bubble;
            }
            return box.maxWidth > 560
                ? Row(children: [Expanded(child: bubble), const SizedBox(width: 12), drawing])
                : Column(children: [bubble, const SizedBox(height: 8), drawing]);
          },
        ),
        Center(
          child: ReadAloudButton(lines: [
            if (opening != null) SpokenLine(opening.says, 'he-IL'),
            SpokenLine(_solved ? customer.thanks : spokenSays(customer.says), 'he-IL'),
          ]),
        ),
      ],
      if (story != null && storyHelp != null) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(22),
          ),
          child: StoryGame(
            key: ValueKey('story-$_turn-$storyHelp'),
            story: story,
            help: storyHelp,
            figure: speaker.figure,
            solved: _solved ? check?.answer : null,
            onReady: () => setState(() => _storyReady = true),
          ),
        ),
        if (_guided && !_storyReady)
          Center(
            child: TextButton(
              key: const ValueKey('story-skip'),
              onPressed: () => setState(() => _storyReady = true),
              child: const Text(Strings.storySkip),
            ),
          ),
      ],
      // Early in a day on one topic: the same request, as it is written in class.
      if (customer.written case final written? when !_solved && !_guided) ...[
        // What the letters stand for comes first, so the equation is not a riddle.
        if (customer.meaning case final meaning?) _Meaning(meaning),
        const SizedBox(height: 4),
        Text(
          Strings.shopWritten,
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Center(
          child: Container(
            key: const ValueKey('written'),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Text(written, textDirection: TextDirection.ltr, style: theme.textTheme.titleLarge),
          ),
        ),
      ],
      if (_isGift) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: GiftGame(
            key: ValueKey('gift-$_turn'),
            sizes: customer.question.game!.numbers,
            squares: customer.kind == 'gift-squares',
            solved: _solved,
            world: widget.world,
            // Being shown in the game is being shown.
            onShown: () => _shown = true,
          ),
        ),
        const SizedBox(height: 8),
      ],
      if (_isShot) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(22),
          ),
          child: ShotGame(
            key: ValueKey('shot-$_turn'),
            angle: customer.question.game!.numbers.first,
            ball: customer.product.emoji,
            solved: _solved,
            world: widget.world,
            onShown: () => _shown = true,
          ),
        ),
        const SizedBox(height: 8),
      ],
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
      if (!_solved && (!_guided || _storyReady)) ...[
        if (choosing)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final option in customer.question.options)
                FilledButton.tonal(
                  key: ValueKey('shop-option-$option'),
                  onPressed: _busy ? null : () => _submit(option),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18)),
                  child: Text(option, textDirection: TextDirection.ltr, style: theme.textTheme.headlineSmall),
                ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('shop-answer'),
                  controller: _answer,
                  keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.headlineSmall,
                  decoration: InputDecoration(
                    hintText: Strings.shopAnswerHint,
                    filled: true,
                    fillColor: scheme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onChanged: (_) => setState(() => _check = _showHow ? _check : null),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                key: const ValueKey('shop-give'),
                onPressed: _busy ? null : _submit,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18)),
                icon: Icon(_team ? Icons.check : Icons.point_of_sale),
                label: const Text(Strings.shopGive),
              ),
            ],
          ),
        if (check != null && !check.same && _answer.text.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(Strings.shopNotYet, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          if (check.hint != null) ...[
            const SizedBox(height: 8),
            Card(
              key: const ValueKey('slip-hint'),
              color: scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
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
        // The story acted out, for a request small enough. On a day of stories it is the only help needed.
        if (story != null && !_guided)
          Center(
            child: TextButton.icon(
              key: const ValueKey('story-show'),
              onPressed: _showStory,
              icon: const Text('🎬', style: TextStyle(fontSize: 18)),
              label: const Text(Strings.storyShow),
            ),
          ),
        if (!_showHow && !customer.isStory)
          Center(
            child: TextButton.icon(
              key: const ValueKey('shop-how'),
              onPressed: _how,
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text(Strings.shopHow),
            ),
          ),
      ],
      // Help: whoever asked and someone of the shop talk it through, one step at a time.
      if (_showHow && check != null && !_solved) ...[
        // The steps speak of x, so what it is comes before them, with the equation when it was not shown above.
        if (customer.meaning case final meaning? when customer.written == null)
          _Meaning(meaning, math: customer.question.ask.math),
        Card(
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: ExplainDialogue(
              steps: check.steps,
              answer: check.answer,
              revealed: _revealed,
              onNext: () => setState(() => _revealed++),
              asker: speaker,
              // A question of the shop is talked through with someone else who works here.
              helper: customer.byHelper ? Voice(figure: figureOf('${widget.world?.world}', 1, '🧑')) : staff,
              onStuck: hasHelp(customer.question.id) ? () => showHelp(context, api: widget.api, questionId: customer.question.id) : null,
            ),
          ),
        ),
      ],
      if (_solved) ...[
        CheerBanner(
          key: const ValueKey('cheer'),
          text: _cheer,
          symbol: customer.paid > 0 ? '🪙' : '✨',
        ),
        const SizedBox(height: 14),
        Center(
          child: FilledButton.icon(
            key: const ValueKey('shop-next'),
            onPressed: _nextCustomer,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
            icon: Icon(_turn + 1 < day.customers.length ? Icons.waving_hand_outlined : Icons.nightlight_round),
            label: Text(_turn + 1 < day.customers.length
                ? (_team ? Strings.teamNext : Strings.shopNext)
                : (_team ? Strings.teamClose : Strings.shopClose)),
          ),
        ),
        // Between customers, so it does not pull away from someone who is waiting.
        if (_placed.isNotEmpty) ...[
          const SizedBox(height: 6),
          _arrangeButton(context),
        ],
      ],
    ];
  }

  List<Widget> _end(BuildContext context, ShopDay day) {
    final theme = Theme.of(context);
    return [
      _stage(day, closed: true),
      Burst(symbols: _team ? '🎉${day.products.first.emoji}💚' : '🪙💖${widget.world?.decor ?? '✨'}'),
      const SizedBox(height: 8),
      Text(_team ? Strings.teamDayEnd : Strings.shopDayEnd, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
      const SizedBox(height: 6),
      Text(
        _team ? Strings.teamDayFull : (_till > 0 ? Strings.shopDayTill(_till) : Strings.shopDayFull),
        key: const ValueKey('day-till'),
        style: theme.textTheme.titleLarge,
        textAlign: TextAlign.center,
      ),
      Text(
        _team ? Strings.teamDayHappy(_happy.length) : Strings.shopDayHappy(_happy.length),
        style: theme.textTheme.titleMedium,
        textAlign: TextAlign.center,
      ),
      if (_builtAfter != null) ...[
        const SizedBox(height: 16),
        Text(Strings.placeGrew, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        if (_newThing case final thing?) ...[
          Text(
            Strings.shopWhere(placeThings(widget.world)[thing % placeThings(widget.world).length]),
            key: const ValueKey('where-new'),
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          if (PlacedThing.room.keys.every((spot) => !PlacedThing.hasRoom(_placed, spot)) &&
              _placed.any((p) => p.thing == thing && p.spot == PlacedThing.cupboard))
            Text(Strings.shopAllFull, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center)
          else
            SpotButtons(placed: _placed, thing: thing, onPick: _moving ? null : _putNew),
          _arrangeButton(context),
          const SizedBox(height: 8),
        ],
        MyPlace(built: _builtAfter!, world: widget.world, fresh: true),
        const SizedBox(height: 6),
        Text(
          Strings.placeForever,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
      const SizedBox(height: 24),
      Center(
        child: FilledButton.icon(
          key: const ValueKey('shop-again'),
          onPressed: _enter,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
          icon: Icon(_team ? Icons.stadium_outlined : Icons.storefront),
          label: Text(_team ? Strings.teamAgain : Strings.shopAgain),
        ),
      ),
      const SizedBox(height: 6),
      Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(Strings.episodeEnough))),
    ];
  }
}

/// What the letters of the mathematics stand for, in a card of its own, with a voice.
class _Meaning extends StatelessWidget {
  const _Meaning(this.text, {this.math});

  final String text;

  /// The equation itself, when it is not shown elsewhere.
  final String? math;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('meaning'),
      color: scheme.secondaryContainer,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(Strings.shopLetters, style: theme.textTheme.labelLarge)),
                ReadAloudButton(lines: [
                  SpokenLine(spokenSays(text), 'he-IL'),
                  if (math != null) SpokenLine(spokenMath(math!), 'he-IL'),
                ]),
              ],
            ),
            ReadingText(text, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
            if (math != null) ...[
              const SizedBox(height: 6),
              Text(math!, textDirection: TextDirection.ltr, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}

/// The line that opens a surprise, in gold, over what the customer says.
class _Opening extends StatelessWidget {
  const _Opening({super.key, required this.surprise});

  final ShopSurprise surprise;

  @override
  Widget build(BuildContext context) => ArriveAfter(
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFFE08A), Color(0xFFFFC93C)]),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [BoxShadow(color: Color(0x55FFC93C), blurRadius: 16)],
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    switch (surprise.kind) { 'vip' => '👑', 'party' => '🎉', _ => '📦' },
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ReadingText(
                    surprise.says,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700, color: const Color(0xFF3B2A00)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// A speech bubble under the counter, pointing up at whoever speaks, with the thing it is about.
class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.text, required this.product, this.label});

  final String text;
  final ShopProduct product;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ArriveAfter(
      after: const Duration(milliseconds: 250),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: CustomPaint(size: const Size(28, 14), painter: _Tail(scheme.surface))),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 14, offset: Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (label != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(10)),
                      child: Text(label!, style: theme.textTheme.labelLarge),
                    ),
                  ),
                ReadingText(text, style: theme.textTheme.titleLarge?.copyWith(height: 1.5), textAlign: TextAlign.center),
                if (product.name.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Center(child: Chip(avatar: Text(product.emoji), label: Text(product.name))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tail extends CustomPainter {
  const _Tail(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_Tail old) => old.color != color;
}

/// The day's customers in a row: who was helped, who is at the counter, and who is still to come.
class _Queue extends StatelessWidget {
  const _Queue({required this.day, required this.turn, required this.happy, this.team = false});

  final ShopDay day;
  final int turn;
  final List<int> happy;
  final bool team;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: team ? Strings.teamQueue(turn + 1, day.customers.length) : Strings.shopQueue(turn + 1, day.customers.length),
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < day.customers.length; i++)
              AnimatedContainer(
                duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == turn ? scheme.primaryContainer : scheme.surface.withValues(alpha: 0.8),
                  border: Border.all(color: i == turn ? scheme.primary : scheme.outlineVariant, width: i == turn ? 2.5 : 1),
                ),
                // A surprise still to come shows only that something is coming.
                child: Text(
                    happy.contains(i)
                        ? '💖'
                        : i > turn && day.surpriseAt(i) != null && day.surpriseAt(turn) == null
                            ? '✨'
                            : day.customers[i].face,
                    style: TextStyle(fontSize: i == turn ? 24 : 18)),
              ),
          ],
        ),
      ),
    );
  }
}
