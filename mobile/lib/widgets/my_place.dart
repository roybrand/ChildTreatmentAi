import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';

/// The things a learner's place gains, in order: first the world's own symbols, then things for any room.
List<String> placeThings(LessonWorld? world) {
  final own = (world?.decor ?? '').characters.where((c) => c.trim().isNotEmpty).toSet().toList();
  const anyRoom = ['🪴', '🖼️', '💡', '🪞', '🧸', '🕯️', '📚', '🎈', '🌟', '🎀', '🎨', '🧁', '🌈', '🎵', '🪁', '🌻'];
  return [...own, ...anyRoom.where((t) => !own.contains(t))];
}

/// The learner's own place in their world: shelves that fill with one thing for each episode finished.
///
/// It only ever grows. There is no count on it, no streak, and nothing that fades when the learner is away.
class MyPlace extends StatelessWidget {
  const MyPlace({super.key, required this.built, this.world, this.fresh = false, this.compact = false});

  /// How many things the place holds.
  final int built;
  final LessonWorld? world;

  /// True when the last thing just arrived, so it is shown arriving.
  final bool fresh;

  /// A smaller version, for the home page.
  final bool compact;

  static const _perShelf = 5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final things = placeThings(world);
    final a = world == null ? scheme.primary : Color(world!.ingredientA.color);
    final b = world == null ? scheme.tertiary : Color(world!.ingredientB.color);
    final slot = compact ? 34.0 : 46.0;

    // The place grows a shelf whenever the last one is full. A compact place shows the newest shelves.
    final shelves = ((built + 1) / _perShelf).ceil().clamp(2, 100);
    final shown = compact ? shelves.clamp(1, 2) : shelves;
    final first = shelves - shown;

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(a.withValues(alpha: 0.12), scheme.surface),
            Color.alphaBlend(b.withValues(alpha: 0.22), scheme.surface),
          ],
        ),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var s = first; s < shelves; s++) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var k = 0; k < _perShelf; k++)
                  SizedBox(
                    width: slot,
                    height: slot,
                    child: _thing(s * _perShelf + k, things, slot, scheme),
                  ),
              ],
            ),
            // The shelf itself.
            Container(
              height: compact ? 5 : 7,
              margin: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
              decoration: BoxDecoration(
                color: const Color(0xFFC79A6B),
                borderRadius: BorderRadius.circular(3),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 2))],
              ),
            ),
            SizedBox(height: compact ? 4 : 8),
          ],
          if (built == 0)
            Text(Strings.placeEmpty, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _thing(int index, List<String> things, double slot, ColorScheme scheme) {
    if (index >= built) {
      // A place still to be filled: a faint outline, not a lock.
      return Center(
        child: Container(
          width: slot * 0.5,
          height: slot * 0.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          ),
        ),
      );
    }
    final symbol = Text(things[index % things.length], style: TextStyle(fontSize: slot * 0.62));
    if (!fresh || index != built - 1) {
      return Center(child: symbol);
    }
    // The newest thing arrives with a bounce and a glow, and says it is new.
    return Builder(
      builder: (context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.elasticOut,
        builder: (context, t, child) => Transform.scale(scale: t.clamp(0, 2).toDouble(), child: child),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0xAAFFE27A), blurRadius: 18, spreadRadius: 4)],
              ),
              child: symbol,
            ),
            Positioned(
              top: -8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xFFFFD84D), borderRadius: BorderRadius.circular(8)),
                child: const Text(Strings.placeNew, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF5A4300))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
