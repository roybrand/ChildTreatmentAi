import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../home/look.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/chat.dart';
import '../widgets/errors.dart';
import '../widgets/reading_text.dart';
import '../widgets/scene.dart';

/// The top of the home page: the learner's world and its figure greeting them by name.
/// When the profile holds nothing the learner loves, it asks for one thing, since the world is built from it.
class WelcomeHeader extends StatefulWidget {
  const WelcomeHeader({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    required this.onWorldChanged,
    this.guide,
  });

  /// What day it is. Tests set it, so the person and the word of the day are known.
  static DateTime Function() today = DateTime.now;

  static int get dayNumber {
    final now = today();
    return DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }

  /// The people and words of the world, or null while they are being read.
  final WorldGuide? guide;

  final ApiClient api;
  final Child child;

  /// The learner's world, or null while it is being prepared.
  final LessonWorld? world;

  /// Called when a new interest was saved, so the world can be built from it.
  final VoidCallback onWorldChanged;

  @override
  State<WelcomeHeader> createState() => _WelcomeHeaderState();
}

class _WelcomeHeaderState extends State<WelcomeHeader> {
  static const _interests = 'StrengthsAndInterests';

  final _interest = TextEditingController();

  // Null until the profile has been read.
  bool? _hasInterests;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _interest.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await widget.api.profileItems(widget.child.id);
      if (mounted) {
        setState(() => _hasInterests = items.any((i) => i.section == _interests && i.confirmed));
      }
    } catch (_) {
      // Everything still opens without this, in the built-in world.
      if (mounted) {
        setState(() => _hasInterests = true);
      }
    }
  }

  Future<void> _saveInterest() async {
    final text = _interest.text.trim();
    if (text.isEmpty || _saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.api.addProfileItem(widget.child.id, _interests, text);
      if (mounted) {
        setState(() => _hasInterests = true);
        widget.onWorldChanged();
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final world = widget.world;
    final guide = widget.guide;
    // The day picks who greets, and what they say.
    final day = WelcomeHeader.dayNumber;
    final person = guide == null || guide.people.isEmpty ? null : guide.people[day % guide.people.length];
    final line = day % (Strings.welcomeLines.length + 1);

    return Column(
      children: [
        if (world == null)
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(color: theme.colorScheme.surface.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(22)),
              child: const WaitingForReply(Strings.welcomePreparing),
            ),
          )
        else
          // Someone who lives in this world greets the learner by name: a different person, saying
          // something different, each day. Until the people are known, the world's own figure does.
          _Greeting(
            figure: person == null ? figureFor(world.world) : figureOf(world.world, day % guide!.people.length, person.emoji),
            place: '${world.emoji} ${world.world}',
            name: person == null ? null : Strings.personCaption(person.name, person.role),
            says: '${widget.child.nickname}, ${person == null || line == 0 ? world.greeting : Strings.welcomeLines[line - 1]}',
          ),
        if (_hasInterests == false) ...[
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Strings.lessonsAskInterest(widget.child.nickname), style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(Strings.lessonsAskInterestWhy, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _interest,
                      decoration: const InputDecoration(
                        hintText: Strings.lessonsInterestHint,
                        border: OutlineInputBorder(),
                        filled: true,
                      ),
                      maxLength: 300,
                      onSubmitted: (_) => _saveInterest(),
                    ),
                    FilledButton(
                      onPressed: _saving ? null : _saveInterest,
                      child: const Text(Strings.lessonsSaveInterest),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Who greets today, beside what they say.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.figure, required this.place, required this.name, required this.says});

  final Figure figure;
  final String place, says;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Bob(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 12, offset: Offset(0, 5))],
            ),
            child: ClipOval(child: Cartoon(figure: figure, mood: Mood.happy, size: 76)),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(place, style: play(15, color: scheme.primary)),
                // The word being read aloud lights up.
                ReadingText(says, style: play(20, color: scheme.onSurface, height: 1.35)),
                if (name != null) Text(name!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One word a day from the learner's world. Nothing is counted and no day can be missed.
class WordOfDay extends StatelessWidget {
  const WordOfDay({super.key, required this.guide});

  final WorldGuide? guide;

  @override
  Widget build(BuildContext context) {
    final words = guide?.words ?? const [];
    if (words.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final word = words[WelcomeHeader.dayNumber % words.length];
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Bob(child: Text(word.emoji, style: const TextStyle(fontSize: 50))),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Strings.wordOfDay, style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary)),
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(word.en, textDirection: TextDirection.ltr, style: play(26, color: scheme.onSurface)),
                      Text(word.he, style: theme.textTheme.titleMedium),
                    ],
                  ),
                  Text(word.sentence, textDirection: TextDirection.ltr, style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
