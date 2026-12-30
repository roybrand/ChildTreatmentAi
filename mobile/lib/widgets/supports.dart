import 'package:flutter/material.dart';

import '../api/models.dart';

/// The ways the app fits how a learner learns. Each is named for the help it gives, never for a difficulty:
/// the app does not ask why a learner finds something hard, only what helps. See docs/LEARNING_NEEDS.md.
class Support {
  const Support._();

  /// The learner's class, when it was corrected in this visit. Null: as the server gave it with the learner.
  static final corrected = ValueNotifier<(String, int)?>(null);

  static int gradeOf(Child child) => switch (corrected.value) { (final id, final grade) when id == child.id => grade, _ => child.grade };

  static const readAloud = 'read-aloud';
  static const bigText = 'big-text';
  static const calm = 'calm';
  static const shortSets = 'short-sets';
  static const chooseAnswers = 'choose-answers';
  static const frequentBreaks = 'frequent-breaks';
  static const tools = 'tools';
  static const stepsChecklist = 'steps-checklist';
  static const readableFont = 'readable-font';
  static const showStory = 'show-story';

  static const all = [readAloud, bigText, calm, shortSets, chooseAnswers, frequentBreaks, tools, stepsChecklist, readableFont, showStory];

  /// The supports of the learner on screen now. Set when their home opens, and when they are changed.
  static final current = ValueNotifier<Set<String>>({});

  static bool on(String support) => current.value.contains(support);
}

/// The family name of the font drawn for easy reading, and whether this build carries it. The font is added
/// by scripts/add-readable-font.ps1, which also sets this to true; until then the support is not offered.
const readableFontFamily = 'ReadableHebrew';
const readableFontBundled = false;

/// Applies the supports that change how everything looks: larger text, and a screen where nothing moves.
/// Games and pictures read the same settings through [MediaQuery], so they follow without knowing why.
class SupportsScope extends StatelessWidget {
  const SupportsScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: Support.current,
        builder: (context, supports, _) {
          final media = MediaQuery.of(context);
          final big = supports.contains(Support.bigText);
          final calm = supports.contains(Support.calm);
          final font = readableFontBundled && supports.contains(Support.readableFont);
          if (!big && !calm && !font) {
            return child;
          }
          return MediaQuery(
            data: media.copyWith(
              textScaler: big ? const TextScaler.linear(1.25) : media.textScaler,
              disableAnimations: calm || media.disableAnimations,
            ),
            child: big || font
                ? Theme(data: readingTheme(Theme.of(context), spaced: big, font: font ? readableFontFamily : null), child: child)
                : child,
          );
        },
      );
}

/// The theme for reading: more room between lines and letters when [spaced], which helps a reader keep their
/// place, and every text style in the font [font] when one is given. Sizes stay as they are.
ThemeData readingTheme(ThemeData base, {required bool spaced, String? font}) {
  var text = base.textTheme;
  if (spaced) {
    text = text.copyWith(
      bodyLarge: text.bodyLarge?.copyWith(height: 1.7, letterSpacing: 0.3),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.7, letterSpacing: 0.3),
      titleMedium: text.titleMedium?.copyWith(height: 1.6, letterSpacing: 0.2),
      titleLarge: text.titleLarge?.copyWith(height: 1.6),
    );
  }
  return base.copyWith(
    textTheme: font == null ? text : text.apply(fontFamily: font),
    primaryTextTheme: font == null ? base.primaryTextTheme : base.primaryTextTheme.apply(fontFamily: font),
  );
}
