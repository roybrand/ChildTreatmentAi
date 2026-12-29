import 'package:flutter/material.dart';

import '../strings.dart';

/// One place on the way to the current page.
class Crumb {
  const Crumb(this.label, {this.onTap});

  final String label;

  /// Goes back to that place. Null for the page the learner is on.
  final VoidCallback? onTap;
}

/// The way back, as a slim row under a page's bar: home › class › topic. The bar above it names the page.
///
/// It has a row of its own because the bar of a phone is already full with the back button, the pause,
/// and help, and a trail squeezed beside them would show almost nothing.
class TrailBar extends StatelessWidget implements PreferredSizeWidget {
  const TrailBar(this.crumbs, {super.key});

  final List<Crumb> crumbs;

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Align(alignment: AlignmentDirectional.centerStart, child: Trail(crumbs)),
      );
}

/// Where the learner is, as the way there: home › class › topic › this page.
///
/// A place with somewhere to go is a button. On a narrow screen the trail scrolls sideways and opens at its
/// end, so the nearest place is the one in view.
class Trail extends StatelessWidget {
  const Trail(this.crumbs, {super.key});

  final List<Crumb> crumbs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: Strings.trailLabel,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Opens at the end of the trail: the page the learner is on.
          reverse: true,
          child: ConstrainedBox(
            // At least as wide as the bar, so a short trail starts where a title would.
            constraints: BoxConstraints(minWidth: box.maxWidth.isFinite ? box.maxWidth : 0),
            child: Row(
              children: [
                for (var i = 0; i < crumbs.length; i++) ...[
                  if (i > 0)
                    // Points the way the trail reads, in Hebrew from right to left.
                    ExcludeSemantics(child: Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant)),
                  if (crumbs[i].onTap == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        crumbs[i].label,
                        maxLines: 1,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    )
                  else
                    TextButton(
                      onPressed: crumbs[i].onTap,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 40),
                        textStyle: theme.textTheme.bodyMedium,
                      ),
                      child: Text(crumbs[i].label, maxLines: 1),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
