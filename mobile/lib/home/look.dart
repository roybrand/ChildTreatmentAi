import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/models.dart';
import '../strings.dart';

/// The font of headings and of the main page: round and friendly. Under the SIL Open Font License, which
/// travels with it. A sign it does not have, such as π, is drawn by the app's usual font.
const playFont = 'Fredoka';

TextStyle play(double size, {Color? color, double weight = 600, double? height}) => TextStyle(
      fontFamily: playFont,
      fontSize: size,
      fontWeight: weight >= 600 ? FontWeight.w600 : FontWeight.w500,
      fontVariations: [FontVariation.weight(weight)],
      color: color,
      height: height,
    );

enum LookKind { world, meadow, sea, space, candy, snow }

/// What the app looks like: its colours, the landscape of the main page, and the friend who lives there.
///
/// The learner chooses it, changes it whenever they like, and nothing has to be earned for it.
class Look {
  const Look({
    required this.kind,
    required this.seed,
    required this.sky,
    required this.hills,
    required this.leaves,
    required this.trunk,
    required this.fur,
    required this.glow,
    required this.decor,
    this.night = false,
  });

  final LookKind kind;

  /// The colour the buttons, bars and cards of the app are made from.
  final Color seed;

  /// The sky from top to bottom, the hills from far to near, and the leaves from dark to light.
  final List<Color> sky, hills, leaves;
  final Color trunk, fur, glow;

  /// What drifts behind the questions.
  final String decor;

  /// A dark sky, so words written on it are light.
  final bool night;

  String get name => Strings.looks[kind]!;
  Color get ink => night ? Colors.white : Color.lerp(HSLColor.fromColor(seed).withLightness(0.2).toColor(), Colors.black, 0.25)!;

  /// The look the learner chose, and the colours of their world, which the first look is made from.
  static final chosen = ValueNotifier(LookKind.world);
  static final world = ValueNotifier<LessonWorld?>(null);
  static final changes = Listenable.merge([chosen, world]);

  static Look get current => of(chosen.value);
  static Look of(LookKind kind) => kind == LookKind.world ? fromWorld(world.value) : _looks[kind]!;

  /// Where the choice is kept: on this device only. Tests keep it in memory.
  static LookStore store = MemoryLookStore();

  static Future<void> restore() async {
    try {
      final kept = await store.read();
      chosen.value = LookKind.values.firstWhere((k) => k.name == kept, orElse: () => LookKind.world);
    } catch (_) {
      // A device that keeps nothing opens in the learner's own world.
    }
  }

  static Future<void> choose(LookKind kind) async {
    chosen.value = kind;
    try {
      await store.write(kind.name);
    } catch (_) {
      // The look still changes for this visit.
    }
  }

  /// The learner's own world as a place. Its two colours can be anything, so the stronger one gives the
  /// hue, and the lightness is always that of a clear morning.
  static Look fromWorld(LessonWorld? world) {
    var base = HSLColor.fromColor(const Color(0xFF2F9C95));
    if (world != null) {
      final a = HSLColor.fromColor(Color(world.ingredientA.color));
      final b = HSLColor.fromColor(Color(world.ingredientB.color));
      double force(HSLColor c) => c.saturation * (1 - (2 * c.lightness - 1).abs());
      final strong = force(a) >= force(b) ? a : b;
      if (force(strong) > 0.12) {
        base = strong;
      }
    }
    final h = base.hue;
    Color c(double turn, double s, double l) => HSLColor.fromAHSL(1, (h + turn) % 360, s, l).toColor();
    return Look(
      kind: LookKind.world,
      seed: c(0, 0.62, 0.45),
      // A yellow, green or teal world has a blue sky: its own hue overhead would look like no weather at all.
      sky: h > 45 && h < 200
          ? const [Color(0xFF7CC8F6), Color(0xFFC6ECFB), Color(0xFFFFF4DC)]
          : [c(-48, 0.78, 0.78), c(-12, 0.86, 0.87), c(32, 0.95, 0.91)],
      hills: [c(-34, 0.46, 0.76), c(-16, 0.5, 0.7), c(-4, 0.52, 0.63)],
      leaves: [c(-10, 0.58, 0.58), c(0, 0.78, 0.72), c(10, 0.95, 0.85)],
      trunk: const Color(0xFF8A5A52),
      fur: c(-30, 0.62, 0.70),
      glow: const Color(0xFFFFF3C4),
      decor: world?.decor.isNotEmpty ?? false ? world!.decor : '✨🌸⭐',
    );
  }

  static const _looks = {
    LookKind.meadow: Look(
      kind: LookKind.meadow,
      seed: Color(0xFF2E8B57),
      sky: [Color(0xFF6CC6F5), Color(0xFFBFEBFB), Color(0xFFFFF6D6)],
      hills: [Color(0xFFA9DDB0), Color(0xFF7CC98A), Color(0xFF4FAE67)],
      leaves: [Color(0xFF3E9B52), Color(0xFF66C26A), Color(0xFFA4E07C)],
      trunk: Color(0xFF8C5E3C),
      fur: Color(0xFFF39A4A),
      glow: Color(0xFFFFE58A),
      decor: '🌼🦋🍃🌻',
    ),
    LookKind.sea: Look(
      kind: LookKind.sea,
      seed: Color(0xFF0F7FA8),
      sky: [Color(0xFF4FD3E0), Color(0xFF1E9CC8), Color(0xFF125F9C)],
      hills: [Color(0xFF2B86B5), Color(0xFF2F719F), Color(0xFFF0D9A3)],
      leaves: [Color(0xFFE2557B), Color(0xFFFF7F96), Color(0xFFFFB6A9)],
      trunk: Color(0xFFC94F7C),
      fur: Color(0xFFFFC24B),
      glow: Color(0xFFCFF9FF),
      decor: '🐠🫧🐚🐙',
      night: true,
    ),
    LookKind.space: Look(
      kind: LookKind.space,
      seed: Color(0xFF6A4FD0),
      sky: [Color(0xFF120B38), Color(0xFF35206F), Color(0xFF8A3F93)],
      hills: [Color(0xFF5A3B8E), Color(0xFF6E52A8), Color(0xFF9A7FCB)],
      leaves: [Color(0xFF3D5BD9), Color(0xFF6C7BFF), Color(0xFF8FE6FF)],
      trunk: Color(0xFFB9A4E8),
      fur: Color(0xFF6FE0B5),
      glow: Color(0xFFBFF6FF),
      decor: '🚀🪐⭐🌙',
      night: true,
    ),
    LookKind.candy: Look(
      kind: LookKind.candy,
      seed: Color(0xFFC2378A),
      sky: [Color(0xFFBCA7F7), Color(0xFFFFC4E4), Color(0xFFFFF0D2)],
      hills: [Color(0xFFFFD0E3), Color(0xFFBFEFE0), Color(0xFFFFA9CB)],
      leaves: [Color(0xFFF07CB5), Color(0xFFFFA9D2), Color(0xFFBFE9FF)],
      trunk: Color(0xFFA8643F),
      fur: Color(0xFF8BD5F0),
      glow: Color(0xFFFFF4B8),
      decor: '🍭🍬🧁🍩',
    ),
    LookKind.snow: Look(
      kind: LookKind.snow,
      seed: Color(0xFF3B6FC4),
      sky: [Color(0xFF16305F), Color(0xFF3C77A9), Color(0xFFBCE3EE)],
      hills: [Color(0xFFA9CDE4), Color(0xFFCFE5F2), Color(0xFFF6FBFF)],
      leaves: [Color(0xFF4E93AE), Color(0xFF93CADB), Color(0xFFF2FBFF)],
      trunk: Color(0xFF7A5F58),
      fur: Color(0xFFF2F5FB),
      glow: Color(0xFFFFE9A8),
      decor: '❄️⛄🧣⭐',
      night: true,
    ),
  };
}

abstract class LookStore {
  Future<String?> read();
  Future<void> write(String look);
}

class MemoryLookStore implements LookStore {
  String? _look;

  @override
  Future<String?> read() async => _look;

  @override
  Future<void> write(String look) async => _look = look;
}

/// Keeps the name of the look, or of another choice of colours, on the device. It says nothing about the learner.
class DeviceLookStore implements LookStore {
  DeviceLookStore([this._key = 'look']);

  final String _key;
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String look) => _storage.write(key: _key, value: look);
}
