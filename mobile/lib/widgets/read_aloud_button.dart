import 'package:flutter/material.dart';

import '../strings.dart';
import 'speaker.dart';

/// Reads lines aloud, each by a voice of its own language, after stopping anything being read. When there is
/// no Hebrew voice, nothing Hebrew is read in another voice, and the learner is told how to get one.
Future<void> readLines(List<SpokenLine> lines, {BuildContext? context}) async {
  if (!Speaker.available || lines.isEmpty) {
    return;
  }
  Speaker.stop();
  final missing = <String>{};
  for (final line in lines) {
    if (await Speaker.hasVoice(line.language)) {
      Speaker.speak(line.text, language: line.language);
    } else {
      missing.add(line.language);
    }
  }
  if (missing.contains('he-IL') && context != null && context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text(Strings.readAloudNoHebrew), duration: Duration(seconds: 10)),
    );
  }
}

/// A button that reads lines aloud, or nothing at all where the platform cannot speak.
///
/// Each line is read by a voice of its own language. When the device has no Hebrew voice, the Hebrew is not
/// read in another language's voice; the learner is told, once per tap, how to get one.
class ReadAloudButton extends StatelessWidget {
  const ReadAloudButton({super.key, required this.lines});

  final List<SpokenLine> lines;

  Future<void> _read(BuildContext context) => readLines(lines, context: context);

  @override
  Widget build(BuildContext context) {
    if (!Speaker.available || lines.isEmpty) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      onPressed: () => _read(context),
      icon: const Icon(Icons.volume_up_outlined),
      label: const Text(Strings.readAloud),
    );
  }
}
