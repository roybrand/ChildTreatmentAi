import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../home/look.dart';

/// What was won in the city: the parts of the bike, one for every district that was set free. Kept on this device only,
/// never sent, and never taken back.
class NightBook {
  const NightBook._();

  static LookStore store = MemoryLookStore();
  static final parts = ValueNotifier<Set<String>>(const {});

  /// The first district, and its part.
  static const lines = 'lines';

  static Future<void> restore() async {
    try {
      if (await store.read() case final kept?) {
        parts.value = {...parts.value, ...(jsonDecode(kept) as List).cast<String>()};
      }
    } catch (_) {
      // A device that keeps nothing starts a new book.
    }
  }

  static Future<void> win(String part) async {
    parts.value = {...parts.value, part};
    try {
      await store.write(jsonEncode([...parts.value]));
    } catch (_) {
      // The part is still on the bike for this visit.
    }
  }
}
