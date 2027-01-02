import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../home/look.dart';

/// What was won in one world: the best score, and which of the side quests were ever done. Nothing is taken back.
class QuestPage {
  const QuestPage(this.best, this.done);

  final int best;

  /// For each of the five: blobs, gems, the hidden star, the race, and helping all three on the way.
  final Set<int> done;
}

/// The learner's own records. They are kept on this device only, are never sent, and are compared with no one.
class QuestBook {
  const QuestBook._();

  static LookStore store = MemoryLookStore();
  static final pages = ValueNotifier<Map<String, QuestPage>>(const {});

  /// The lights that came back: one for every question that was ever solved on the way. They build the kingdom, and none
  /// of them is ever lost.
  static final lights = ValueNotifier(0);

  /// The bridge of the mission as it was repaired last, in sixteenths: it stands in the kingdom. Null until it was built.
  static final bridge = ValueNotifier<List<int>?>(null);

  static void build(List<int> planks) {
    bridge.value = [...planks];
    _keep();
  }

  /// No topic has these names.
  static const _light = '~light', _bridge = '~bridge';

  /// Kept at once, so a game that was left in the middle keeps its lights too.
  static void shine() {
    lights.value++;
    _keep();
  }

  static Future<void> restore() async {
    try {
      final kept = await store.read();
      if (kept != null) {
        final all = jsonDecode(kept) as Map<String, dynamic>;
        if (all.remove(_light) case [final int n]) {
          lights.value = n;
        }
        if (all.remove(_bridge) case final List planks when planks.isNotEmpty) {
          bridge.value = planks.cast<int>().toList();
        }
        pages.value = {
          for (final e in all.entries)
            if (e.value case [final int best, ...final done]) e.key: QuestPage(best, done.cast<int>().toSet()),
        };
      }
    } catch (_) {
      // A device that keeps nothing starts a new book.
    }
  }

  /// Returns whether this is a new record. The first time is no record, since there was nothing to beat.
  static bool write(String topic, int score, Set<int> done) {
    final before = pages.value[topic];
    pages.value = {...pages.value, topic: QuestPage(before == null || score > before.best ? score : before.best, {...?before?.done, ...done})};
    _keep();
    return before != null && score > before.best;
  }

  static Future<void> _keep() async {
    try {
      await store.write(jsonEncode({_light: [lights.value], _bridge: ?bridge.value, for (final e in pages.value.entries) e.key: [e.value.best, ...e.value.done]}));
    } catch (_) {
      // The book is still right for this visit.
    }
  }
}
