/// The steps of the mission that are built so far. Each one needs the one before it.
enum BridgeStep {
  /// Pip's note says in English which part of the bridge each plank is, and the planks are laid by it.
  clue,

  /// The bridge does not reach the other side.
  fell,

  /// A quarter and an eighth are cut from two planks of the same length, and laid one under the other.
  compare,

  /// The plank that was too short is taken away.
  take,

  /// Wood is cut, and the gap is filled.
  repair,

  /// Pip builds, and does exactly what he is told in English.
  tell,

  /// The child runs over, plank by plank, and sees how much of the bridge is behind.
  cross,

  /// The bridge reaches, in one of several ways.
  crossed,
}

/// What a touch did, so that the screen can say it and sound it.
enum BridgeMove { none, done, stays, tooShort, tooLong }

/// The rules of the bridge that collapsed. Every length is a whole number of sixteenths of the bridge, so nothing is
/// ever rounded. Nothing here is called a mistake: a short plank does not reach, and a long one does not go in.
class BridgeMission {
  static const whole = 16;

  /// Into how many equal parts a plank can be cut.
  static const cuts = [2, 4, 8, 16];

  /// A half, a quarter and an eighth: what Pip laid.
  static const red = 8, blue = 4, green = 2;

  BridgeStep step = BridgeStep.clue;

  /// The planks of the note that are in their place, the one that is held, and the one that was tried in another
  /// place: which plank, and where.
  final placed = <int>{};
  int? held;
  (int, int)? misplaced;

  /// The planks of the bridge from the near side on.
  final laid = <int>[red, blue, green];

  /// Whether Pip has walked to the end of the planks yet.
  bool tried = false;

  /// What the child thinks is longer, before it is checked. It is never called right or wrong: the planks show it.
  int? guess;

  /// What was already cut, and then what was already laid side by side: [blue], [green], or both.
  final cut = <int>{}, beside = <int>{};

  /// The plank Pip was given: the short one leaves part of the long one bare.
  int? given;
  bool get learned => given == blue;

  /// Into how many parts the wood on the table is cut now. 1 is a whole plank.
  int saw = 1;

  /// A plank that was laid in the gap and is longer than what is left of it.
  int? over;

  /// How many times something did not fit here. After two, a hint comes by itself.
  int misses = 0;

  /// What is said to Pip, word by word, and what he did with it: where he put the plank, and by which one.
  final words = <String>[];
  (String, int)? did;

  /// Whether Pip has built once. To repair in another way needs no second instruction.
  bool told = false;

  /// How many planks were run over.
  int reached = 0;
  int get behind => laid.take(reached).fold(0, (sum, n) => sum + n);

  int get length => laid.fold(0, (sum, n) => sum + n);
  int get gap => whole - length;

  /// How many planks are Pip's and right. The others were laid here.
  int get kept => step.index >= BridgeStep.repair.index ? 2 : laid.length;
  List<int> get added => laid.sublist(kept);

  void hold(int plank) {
    if (step == BridgeStep.clue && !placed.contains(plank)) {
      held = plank;
      misplaced = null;
    }
  }

  /// Lays the plank that is held in the place of [spot]. In another place it is seen to be too long or too short, and
  /// it is still held.
  BridgeMove place(int spot) {
    final plank = held;
    if (step != BridgeStep.clue || plank == null || placed.contains(spot)) {
      return BridgeMove.none;
    }
    if (plank != spot) {
      misplaced = (plank, spot);
      misses++;
      return plank > spot ? BridgeMove.tooLong : BridgeMove.tooShort;
    }
    placed.add(plank);
    held = misplaced = null;
    misses = 0;
    if (placed.length == 3) {
      step = BridgeStep.fell;
    }
    return BridgeMove.done;
  }

  static const vocabulary = ['put', 'new', 'next', 'on', 'under', 'blue', 'red'];

  /// Adds a word to the end of what is said, or takes it back.
  void say(String word) {
    did = null;
    if (!words.remove(word)) {
      words.add(word);
    }
  }

  /// Pip does what he is told, whatever it is. What he cannot do, he says: `fixed` or `unclear`.
  String tell() {
    did = null;
    final said = step != BridgeStep.tell ? 'unclear' : switch (words) {
      ['put', 'new', 'next', 'blue'] => 'done',
      ['put', 'new', final how && ('next' || 'on' || 'under'), final by && ('blue' || 'red')] => () {
          did = (how, by == 'blue' ? blue : red);
          return how;
        }(),
      ['put', 'blue' || 'red', 'next' || 'on' || 'under', 'new' || 'blue' || 'red'] => 'fixed',
      _ => 'unclear',
    };
    if (said == 'done') {
      told = true;
      step = BridgeStep.cross;
      misses = 0;
    } else {
      misses++;
    }
    return said;
  }

  /// On to the next plank. The last one leads to the other side.
  bool run() {
    if (step != BridgeStep.cross) {
      return false;
    }
    if (++reached == laid.length) {
      step = BridgeStep.crossed;
    }
    return true;
  }

  /// To repair it in another way, from the gap on.
  void again() {
    laid.removeRange(kept, laid.length);
    step = BridgeStep.repair;
    saw = 1;
    over = null;
    misses = reached = 0;
  }

  BridgeMove cross() {
    over = null;
    if (step == BridgeStep.fell) {
      tried = true;
      return BridgeMove.tooShort;
    }
    if (step != BridgeStep.repair) {
      return BridgeMove.none;
    }
    if (gap > 0) {
      misses++;
      return BridgeMove.tooShort;
    }
    step = told ? BridgeStep.cross : BridgeStep.tell;
    misses = 0;
    return BridgeMove.done;
  }

  bool think(int part) {
    guess = part;
    return next();
  }

  /// On to what comes next, when this step is through.
  bool next() {
    if (step == BridgeStep.fell && tried && guess != null) {
      step = BridgeStep.compare;
    } else if (step == BridgeStep.compare && learned) {
      step = BridgeStep.take;
    } else {
      return false;
    }
    misses = 0;
    return true;
  }

  /// A touch on one of the two planks of the table, or on a part of it: cut, lay beside the other, give to Pip.
  BridgeMove touch(int part) {
    if (step != BridgeStep.compare || learned) {
      return BridgeMove.none;
    }
    if (cut.length < 2) {
      return cut.add(part) ? BridgeMove.done : BridgeMove.none;
    }
    if (beside.length < 2) {
      return beside.add(part) ? BridgeMove.done : BridgeMove.none;
    }
    given = part;
    if (learned) {
      return BridgeMove.done;
    }
    misses++;
    return BridgeMove.tooShort;
  }

  /// A touch on a plank of the bridge. The red and the blue one are right, and stay.
  BridgeMove lift(int index) {
    over = null;
    if (step == BridgeStep.take) {
      if (laid[index] != green) {
        misses++;
        return BridgeMove.stays;
      }
      laid.removeAt(index);
      step = BridgeStep.repair;
      misses = 0;
      return BridgeMove.done;
    }
    if (step != BridgeStep.repair) {
      return BridgeMove.none;
    }
    if (index < kept) {
      return BridgeMove.stays;
    }
    laid.removeAt(index);
    return BridgeMove.done;
  }

  void sawInto(int parts) {
    over = null;
    saw = parts;
  }

  /// Lays one part of the plank on the table in the gap.
  BridgeMove lay() {
    if (step != BridgeStep.repair || saw == 1 || gap == 0) {
      return BridgeMove.none;
    }
    final part = whole ~/ saw;
    if (part > gap) {
      over = part;
      misses++;
      return BridgeMove.tooLong;
    }
    over = null;
    laid.add(part);
    return BridgeMove.done;
  }

  void dropOver() => over = null;

  /// Every way to fill [gap] with parts that the saw makes, the longest planks first.
  static List<List<int>> ways(int gap, [int longest = whole]) => gap == 0
      ? [[]]
      : [
          for (final n in cuts.map((c) => whole ~/ c))
            if (n <= gap && n <= longest)
              for (final rest in ways(gap - n, n)) [n, ...rest],
        ];

  static const missing = blue;

  /// The ways to repair the bridge that were not chosen here.
  List<List<int>> get otherWays {
    final mine = ([...added]..sort((a, b) => b - a)).join(',');
    return [for (final way in ways(missing)) if (way.join(',') != mine) way];
  }

  /// At the end every way can be seen on the bridge itself.
  void show(List<int> way) {
    if (step == BridgeStep.crossed) {
      laid
        ..removeRange(kept, laid.length)
        ..addAll(way);
    }
  }
}
