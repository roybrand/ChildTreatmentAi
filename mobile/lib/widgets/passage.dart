import 'package:flutter/material.dart';

/// Whether a line is a text to read, with its question under it after an empty line.
bool isPassage(String line) => line.contains('\n\n');

/// A short English text, from the left and in a size for reading, and under it the question in bold.
class Passage extends StatelessWidget {
  const Passage(this.line, {super.key});

  final String line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cut = line.lastIndexOf('\n\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(line.substring(0, cut), textDirection: TextDirection.ltr, textAlign: TextAlign.left, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 19, height: 1.6)),
        const Divider(height: 26),
        Text(
          line.substring(cut + 2),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.left,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary),
        ),
      ],
    );
  }
}
