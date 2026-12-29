import 'package:flutter/material.dart';

import '../strings.dart';
import 'crisis_button.dart';

/// A short pause the learner starts and ends: one slow circle to breathe with.
///
/// It has no timer, no count, and no score, and nothing is asked of the learner. It is offered, never
/// required, and the place in the lesson or practice is kept exactly as it was. When the device asks for
/// less motion, the circle stays still and the words alone say when to breathe in and out.
class CalmBreakScreen extends StatefulWidget {
  const CalmBreakScreen({super.key});

  /// Opens the pause over the whole app, tabs included, and returns when the learner chooses to go back.
  static Future<void> open(BuildContext context) => Navigator.of(context, rootNavigator: true)
      .push(MaterialPageRoute<void>(builder: (_) => const CalmBreakScreen()));

  @override
  State<CalmBreakScreen> createState() => _CalmBreakScreenState();
}

class _CalmBreakScreenState extends State<CalmBreakScreen> with SingleTickerProviderStateMixin {
  // Four seconds in, four seconds out.
  late final AnimationController _breath = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final still = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(Strings.breakLabel),
        // Help is reachable from every screen, the pause included (docs/SAFETY.md).
        actions: const [CrisisButton()],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Strings.breakIntro, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: 40),
                AnimatedBuilder(
                  animation: _breath,
                  builder: (context, _) {
                    // The circle grows while breathing in and shrinks while breathing out.
                    final size = 120 + 120 * Curves.easeInOut.transform(_breath.value);
                    final breathingIn = _breath.status != AnimationStatus.reverse;
                    return Semantics(
                      liveRegion: true,
                      label: breathingIn ? Strings.breakIn : Strings.breakOut,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 250,
                            child: Center(
                              child: Container(
                                key: const ValueKey('breath-circle'),
                                width: size,
                                height: size,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: scheme.primaryContainer,
                                  border: Border.all(color: scheme.primary, width: 3),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            still ? '${Strings.breakIn}  ${Strings.breakOut}' : (breathingIn ? Strings.breakIn : Strings.breakOut),
                            style: theme.textTheme.headlineSmall,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 40),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16)),
                  child: const Text(Strings.breakBack),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the learner chose when offered a pause after a few questions that did not come easily.
enum PauseChoice { breather, carryOn, stopForToday }

/// A gentle offer, never a stop: three plain choices, and none of them loses anything.
/// Asking again is up to the caller; it should offer at most once in a set.
Future<PauseChoice> offerPause(BuildContext context) async {
  final choice = await showDialog<PauseChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(Strings.breakNudgeTitle),
      content: const Text(Strings.breakNudgeBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(PauseChoice.stopForToday),
          child: const Text(Strings.breakNudgeStop),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(PauseChoice.carryOn),
          child: const Text(Strings.breakNudgeGo),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(PauseChoice.breather),
          child: const Text(Strings.breakLabel),
        ),
      ],
    ),
  );
  // Closing the offer any other way means carrying on.
  return choice ?? PauseChoice.carryOn;
}
