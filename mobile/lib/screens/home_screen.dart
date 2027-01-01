import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../app_state.dart';
import '../home/look.dart';
import '../strings.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/responsive.dart';
import 'accommodations_screen.dart';
import 'coach_screen.dart';
import 'lesson_screen.dart';
import 'lessons_screen.dart';
import 'parent_screen.dart';
import 'practice_screen.dart';
import 'log_screen.dart';
import 'profile_screen.dart';
import 'summary_screen.dart';
import 'supports_screen.dart';
import '../widgets/supports.dart';

enum _MenuAction { signOut, delete }

/// The signed-in app for one child: coach, daily log, accommodation map, profile, and weekly summary.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Keeps the tabs, and anything half-typed in them, when a resized window switches layout.
  final _tabsKey = GlobalKey();
  int _tab = 0;

  // In the tutor, each tab has its own navigator, so a page opened from a tab keeps the tabs in view.
  final _navigators = List.generate(3, (_) => GlobalKey<NavigatorState>());

  // Rung when the home tab is chosen while it is open, so the home page returns to its tree.
  final _homeAgain = ValueNotifier(0);

  @override
  void dispose() {
    _homeAgain.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _tab) {
      // Choosing the tab already open goes back to its first page.
      _navigators[index].currentState?.popUntil((route) => route.isFirst);
      if (index == 0) {
        _homeAgain.value++;
      }
      return;
    }
    setState(() => _tab = index);
  }

  // The learner's world, shared by the welcome page and the topic map. Null while it is being prepared.
  LessonWorld? _world;

  // The people and the English words of that world. Null until read, and the pages work without it.
  WorldGuide? _guide;

  @override
  void initState() {
    super.initState();
    // What helps this learner applies from the first screen on.
    Support.current.value = widget.state.child!.supports;
    if (!widget.state.features.familyCoaching) {
      _loadWorld();
    }
  }

  /// Reads the world, which the first time asks the Tutor to build it from the profile.
  Future<void> _loadWorld() async {
    try {
      final lesson = await widget.state.api.lesson(widget.state.child!.id, ApiClient.fractionsMixer);
      if (mounted) {
        setState(() => _world = lesson.world);
        // The colours of the learner's world are the first look of the whole app.
        Look.world.value = lesson.world;
      }
    } catch (_) {
      // The pages still work without a world, on a plain background.
    }
    // After the world, since the people and the words are written for it.
    await _loadGuide();
  }

  Future<void> _loadGuide() async {
    try {
      final guide = await widget.state.api.worldGuide(widget.state.child!.id);
      if (mounted) {
        setState(() => _guide = guide);
      }
    } catch (_) {
      // Without the guide the world's own figure greets, and there is no words game.
    }
  }

  Future<void> _onMenu(_MenuAction action) async {
    switch (action) {
      case _MenuAction.signOut:
        await widget.state.signOut();
      case _MenuAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text(Strings.deleteConfirmTitle),
            content: const Text(Strings.deleteConfirmBody),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text(Strings.cancel)),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(Strings.deleteConfirm),
              ),
            ],
          ),
        );
        if (confirmed != true) {
          return;
        }
        try {
          await widget.state.deleteEverything();
        } catch (e) {
          if (mounted) {
            showError(context, e);
          }
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.state.api;
    final child = widget.state.child!;
    final features = widget.state.features;
    final profile = ProfileScreen(api: api, child: child, sections: features.profileSections);

    // The tutor is the product. The parent coaching side appears only when the server has it switched on.
    final tabs = <(IconData, String, Widget)>[
      if (features.familyCoaching) ...[
        (Icons.chat_bubble_outline, Strings.tabCoach, CoachScreen(api: api, child: child)),
        (Icons.edit_note, Strings.tabLog, LogScreen(api: api, child: child)),
        (Icons.map_outlined, Strings.tabMap, AccommodationsScreen(api: api, child: child)),
        (Icons.person_outline, Strings.tabProfile, profile),
        (Icons.insights_outlined, Strings.tabSummary, SummaryScreen(api: api, child: child)),
      ] else ...[
        (
          Icons.home_outlined,
          Strings.tabHome,
          // The home page is the tree of what there is to learn, under a welcome into the learner's world.
          PracticeScreen(
            api: api,
            child: child,
            world: _world,
            guide: _guide,
            homeAgain: _homeAgain,
            onLessonClosed: _loadWorld,
            onWordsPlayed: _loadGuide,
            header: WelcomeHeader(api: api, child: child, world: _world, guide: _guide, onWorldChanged: _loadWorld),
          ),
        ),
        (Icons.person_outline, Strings.tabProfile, ContentWidth(child: profile)),
        // Keyed by the tab, so the page is read again each time the parent comes to it.
        (Icons.insights_outlined, Strings.tabParent, ParentScreen(key: ValueKey(_tab == 2), api: api, child: child)),
      ],
    ];

    final wide = isWide(context);

    final appBar = AppBar(
      title: Text(child.nickname),
      actions: [
        // With the coaching tabs on, the lesson opens from here, on its own screen.
        if (features.familyCoaching)
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => LessonScreen(api: api, child: child)),
            ),
            tooltip: Strings.lessonOpen,
            icon: const Icon(Icons.school_outlined),
          ),
        // How I like to learn: opened inside the current tab, so the tabs stay in view.
        if (!features.familyCoaching)
          IconButton(
            key: const ValueKey('open-supports'),
            tooltip: Strings.supportsOpen,
            icon: const Icon(Icons.accessibility_new),
            onPressed: () => _navigators[_tab].currentState?.push(
              MaterialPageRoute<void>(builder: (_) => SupportsScreen(api: api, child: child)),
            ),
          ),
        const CrisisButton(),
        PopupMenuButton<_MenuAction>(
          onSelected: _onMenu,
          itemBuilder: (context) => const [
            PopupMenuItem(value: _MenuAction.signOut, child: Text(Strings.menuSignOut)),
            PopupMenuItem(value: _MenuAction.delete, child: Text(Strings.menuDelete)),
          ],
        ),
      ],
    );

    // Each tab keeps its state while the user moves between them. In the tutor every tab is a navigator of
    // its own: its first page carries the app's bar, and every page opened from it carries its own bar with
    // the way back, while the tabs stay in view.
    final stack = IndexedStack(
      key: _tabsKey,
      index: _tab,
      children: [
        for (var i = 0; i < tabs.length; i++)
          features.familyCoaching
              ? tabs[i].$3
              // What moves on a tab rests while another tab is in view.
              : TickerMode(
                  enabled: i == _tab,
                  child: _TabNavigator(
                    navigatorKey: _navigators[i],
                    active: i == _tab,
                    firstPage: Scaffold(appBar: appBar, body: tabs[i].$3),
                  ),
                ),
      ],
    );
    // The tutor's pages fill the window with the learner's world; the coaching pages stay in a column.
    // Larger text and a still screen, when chosen, apply to every page of every tab.
    final Widget body = features.familyCoaching ? ContentWidth(child: stack) : SupportsScope(child: stack);

    return Scaffold(
      // In the tutor the bar belongs to each tab's first page, so a page opened from a tab has one bar, its own.
      appBar: features.familyCoaching ? appBar : null,
      // A phone has the tabs along the bottom. A tablet or a computer has them down the side.
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: _selectTab,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final tab in tabs) NavigationRailDestination(icon: Icon(tab.$1), label: Text(tab.$2)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _selectTab,
              destinations: [
                for (final tab in tabs) NavigationDestination(icon: Icon(tab.$1), label: tab.$2),
              ],
            ),
    );
  }
}

/// One tab with its own pages. A page opened from the tab opens inside it, so the tabs stay in view, and the
/// back button of the phone closes that page before anything else.
class _TabNavigator extends StatelessWidget {
  const _TabNavigator({required this.navigatorKey, required this.active, required this.firstPage});

  final GlobalKey<NavigatorState> navigatorKey;

  /// Only the tab in view answers the back button.
  final bool active;

  /// The tab's own page. It is given again on every build, so it always shows the latest state.
  final Widget firstPage;

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<Object?>(
      enabled: active,
      onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: navigatorKey,
        pages: [MaterialPage<void>(key: const ValueKey('first'), child: firstPage)],
        // The first page is never removed; the pages opened over it are closed by the navigator itself.
        onDidRemovePage: (_) {},
      ),
    );
  }
}
