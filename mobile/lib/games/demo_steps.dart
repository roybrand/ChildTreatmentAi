import 'package:flutter/material.dart';

/// The steps of a demonstration, as a short numbered list. The step being played is lit, the ones before it
/// are ticked, and the ones after it wait, so the learner can follow along while the moves happen.
class DemoSteps extends StatelessWidget {
  const DemoSteps({super.key, required this.steps, required this.current});

  final List<String> steps;

  /// The step being played, from 1. Zero before the first; past the last when all are done.
  final int current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final still = MediaQuery.of(context).disableAnimations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          AnimatedContainer(
            duration: still ? Duration.zero : const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: i + 1 == current ? scheme.primaryContainer : scheme.surface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: i + 1 == current ? scheme.primary : scheme.outlineVariant),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: i + 1 <= current ? scheme.primary : scheme.surfaceContainerHigh,
                  foregroundColor: i + 1 <= current ? scheme.onPrimary : scheme.onSurfaceVariant,
                  child: Text(i + 1 < current ? '✓' : '${i + 1}', style: const TextStyle(fontSize: 13)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    steps[i],
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: i + 1 == current ? FontWeight.w600 : FontWeight.normal,
                      color: i + 1 > current ? scheme.onSurfaceVariant : scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
