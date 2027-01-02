import 'package:flutter/material.dart';

import '../strings.dart';
import 'speaker.dart';

/// English to listen to, as many times as wanted, at the usual pace or slowly. The words are one touch away, and nothing
/// is said about looking at them. On a device with no English voice they are simply written.
class ListenPanel extends StatefulWidget {
  const ListenPanel(this.heard, {super.key});

  final String heard;

  /// Whether there is an English voice, in a test, which has none.
  @visibleForTesting
  static bool? voiceInTest;

  @override
  State<ListenPanel> createState() => _ListenPanelState();
}

class _ListenPanelState extends State<ListenPanel> {
  bool _voice = ListenPanel.voiceInTest ?? Speaker.available;
  bool _words = false;
  bool _played = false;

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void didUpdateWidget(ListenPanel old) {
    super.didUpdateWidget(old);
    if (old.heard != widget.heard) {
      Speaker.stop();
      _words = false;
      _played = false;
    }
  }

  @override
  void dispose() {
    Speaker.stop();
    super.dispose();
  }

  Future<void> _find() async {
    final voice = ListenPanel.voiceInTest ?? (Speaker.available && await Speaker.hasVoice(listeningLanguage));
    if (mounted && voice != _voice) {
      setState(() => _voice = voice);
    }
  }

  void _play({bool slowly = false}) {
    Speaker.stop();
    for (final part in heardParts(widget.heard)) {
      Speaker.speak(part.text, language: listeningLanguage, slowly: slowly, voice: part.voice);
    }
    setState(() => _played = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const ValueKey('listen'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_voice) ...[
            FilledButton.icon(
              key: const ValueKey('listen-play'),
              onPressed: _play,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 20), textStyle: theme.textTheme.titleLarge),
              icon: const Icon(Icons.volume_up_rounded, size: 34),
              label: Text(_played ? Strings.listenAgain : Strings.listenPlay),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('listen-slow'),
                  onPressed: () => _play(slowly: true),
                  icon: const ExcludeSemantics(child: Text('🐢', style: TextStyle(fontSize: 18))),
                  label: const Text(Strings.listenSlow),
                ),
                OutlinedButton.icon(key: const ValueKey('listen-stop'), onPressed: Speaker.stop, icon: const Icon(Icons.stop_rounded), label: const Text(Strings.readAloudStop)),
                TextButton.icon(
                  key: const ValueKey('listen-words'),
                  onPressed: () => setState(() => _words = !_words),
                  icon: Icon(_words ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  label: Text(_words ? Strings.listenHideWords : Strings.listenShowWords),
                ),
              ],
            ),
          ] else
            Text(Strings.listenNoVoice, key: const ValueKey('listen-no-voice'), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (_words || !_voice)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16)),
              child: Text(
                widget.heard,
                key: const ValueKey('listen-text'),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: theme.textTheme.bodyLarge?.copyWith(fontSize: 19, height: 1.6),
              ),
            ),
        ],
      ),
    );
  }
}
