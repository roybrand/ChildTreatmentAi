/// The steps of the mission that are built so far. Each one needs the one before it.
enum BridgeStep {
  /// The bridge does not reach the other side.
  fell,

  /// A quarter and an eighth are cut from two planks of the same length, and laid one under the other.
  compare,

  /// The plank that was too short is taken away.
  take,

  /// Wood is cut, and the gap is filled.
  repair,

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

  BridgeStep step = BridgeStep.fell;

  /// The planks of the bridge from the near side on.
  final laid = <int>[red, blue, green];

  /// Whether Pip has walked to the end of the planks yet.
  bool tried = false;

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

  int get length => laid.fold(0, (sum, n) => sum + n);
  int get gap => whole - length;

  /// How many planks are Pip's and right. The others were laid here.
  int get kept => step.index >= BridgeStep.repair.index ? 2 : laid.length;
  List<int> get added => laid.sublist(kept);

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
    step = BridgeStep.crossed;
    return BridgeMove.done;
  }

  /// On to what comes next, when this step is through.
  bool next() {
    if (step == BridgeStep.fell && tried) {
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
