import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/api_client.dart';
import 'api/token_store.dart';
import 'app_state.dart';
import 'home/look.dart';
import 'screens/add_child_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/consent_screen.dart';
import 'screens/crisis_screen.dart';
import 'screens/home_screen.dart';
import 'night/night_book.dart';
import 'quest/quest_book.dart';
import 'sky/rider.dart';
import 'strings.dart';
import 'widgets/crisis_button.dart';
import 'widgets/supports.dart';

void main() {
  // The easy-to-read font is under the SIL Open Font License, which travels with the font.
  if (readableFontBundled) {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(['Alef'], await rootBundle.loadString('assets/fonts/readable/OFL.txt'));
    });
  }
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Fredoka'], await rootBundle.loadString('assets/fonts/play/OFL.txt'));
  });
  Look.store = DeviceLookStore();
  Look.restore();
  SkyStyle.store = DeviceLookStore('sky-style');
  SkyStyle.restore();
  QuestBook.store = DeviceLookStore('quests');
  QuestBook.restore();
  NightBook.store = DeviceLookStore('night');
  NightBook.restore();
  final api = ApiClient(baseUrl: ApiClient.defaultBaseUrl, tokens: SecureTokenStore());
  runApp(ChildTreatmentApp(
    state: AppState(api),
    // A browser may be on a computer the whole family uses. A phone has its own lock.
    idleTimeout: kIsWeb ? const Duration(minutes: 15) : null,
  ));
}

class ChildTreatmentApp extends StatefulWidget {
  const ChildTreatmentApp({super.key, required this.state, this.idleTimeout});

  final AppState state;

  /// Signs the parent out after this long with no touch, click, scroll, or key press. Null turns it off.
  final Duration? idleTimeout;

  @override
  State<ChildTreatmentApp> createState() => _ChildTreatmentAppState();
}

class _ChildTreatmentAppState extends State<ChildTreatmentApp> {
  final _navigator = GlobalKey<NavigatorState>();
  Timer? _idleTimer;
  bool _startFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.idleTimeout != null) {
      widget.state.addListener(_restartIdleTimer);
      HardwareKeyboard.instance.addHandler(_onKey);
    }
    _start();
  }

  @override
  void dispose() {
    if (widget.idleTimeout != null) {
      widget.state.removeListener(_restartIdleTimer);
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    _idleTimer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _startFailed = false);
    try {
      await widget.state.refresh();
    } catch (_) {
      // The server could not be reached at start: offer a retry, with the crisis screen still in reach.
      if (mounted) {
        setState(() => _startFailed = true);
      }
    }
  }

  bool _onKey(KeyEvent event) {
    _restartIdleTimer();
    // Not handled here: the key still goes to whatever has the focus.
    return false;
  }

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    final signedIn = widget.state.stage != SessionStage.signedOut && widget.state.stage != SessionStage.loading;
    _idleTimer = signedIn ? Timer(widget.idleTimeout!, _signOutForIdle) : null;
  }

  Future<void> _signOutForIdle() async {
    // Close anything open on top, such as a half-written log entry, so nothing is left on screen.
    // The crisis screen stays: it holds no family data, and it must never close on someone who needs it.
    _navigator.currentState?.popUntil((route) => route.isFirst || route.settings.name == CrisisScreen.routeName);
    await widget.state.signOut(idle: true);
  }

  @override
  Widget build(BuildContext context) {
    final app = ListenableBuilder(listenable: Look.changes, builder: (context, _) => MaterialApp(
      navigatorKey: _navigator,
      title: Strings.appTitle,
      debugShowCheckedModeBanner: false,
      // Hebrew only for now. The Hebrew locale makes the whole app right-to-left.
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(Look.current),
      home: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          if (_startFailed) {
            return _StartFailedScreen(onRetry: _start);
          }
          return switch (widget.state.stage) {
            SessionStage.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
            SessionStage.signedOut => AuthScreen(state: widget.state),
            SessionStage.needsConsent => ConsentScreen(state: widget.state),
            SessionStage.needsChild => AddChildScreen(state: widget.state),
            // Keyed by child, so screens reload when the child changes.
            SessionStage.ready => HomeScreen(key: ValueKey(widget.state.child!.id), state: widget.state),
          };
        },
      ),
    ));

    if (widget.idleTimeout == null) {
      return app;
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restartIdleTimer(),
      onPointerSignal: (_) => _restartIdleTimer(),
      child: app,
    );
  }
}

/// The colours of the look the learner chose, on every page, with round friendly headings.
ThemeData appTheme(Look look) {
  final scheme = ColorScheme.fromSeed(seedColor: look.seed);
  final base = ThemeData(colorScheme: scheme, scrollbarTheme: scrollbars);
  TextStyle? round(TextStyle? style) => style?.copyWith(fontFamily: playFont, fontVariations: const [FontVariation.weight(600)]);
  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: round(text.headlineLarge),
      headlineMedium: round(text.headlineMedium),
      headlineSmall: round(text.headlineSmall),
      titleLarge: round(text.titleLarge),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      titleTextStyle: round(text.titleLarge)?.copyWith(color: scheme.onSurface),
    ),
  );
}

/// Scroll bars that are always in view on a computer, wide enough to see and to drag, so it is clear that a
/// page goes on below. On a phone the system shows its own while scrolling, and none of this applies.
final scrollbars = ScrollbarThemeData(
  thumbVisibility: const WidgetStatePropertyAll(true),
  // A dark bar on a white track: the pages have pictures behind them, and a pale bar is lost in the sky.
  trackVisibility: const WidgetStatePropertyAll(true),
  trackColor: const WidgetStatePropertyAll(Color(0xE6FFFFFF)),
  trackBorderColor: const WidgetStatePropertyAll(Color(0x553F7D7B)),
  thickness: const WidgetStatePropertyAll(14),
  minThumbLength: 64,
  radius: const Radius.circular(8),
  thumbColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.dragged) || states.contains(WidgetState.hovered)
        ? const Color(0xFF1B4B49)
        : const Color(0xFF2F6F6C),
  ),
);

class _StartFailedScreen extends StatelessWidget {
  const _StartFailedScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Strings.appTitle), actions: const [CrisisButton()]),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(Strings.errorNetwork, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text(Strings.continueLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
