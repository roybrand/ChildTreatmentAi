import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';
import '../widgets/cartoon.dart';
import '../widgets/my_place.dart';
import '../widgets/scene.dart';
import 'motion.dart';

/// The front of the learner's shop, drawn in code in the colours of their world: a striped awning with
/// string lights, a sign with the shop's name, shelves of the world's things, a door with the queue behind
/// its glass, and a counter with the till. The customer at the counter walks in through the door; when what
/// they asked for is worked out, their things fly into the bag, coins fly into the till, and they leave happy.
///
/// The shop also shows what the learner has earned: one thing for each day and episode finished, standing
/// where the learner put it: in the window, over the door, at the end of a shelf, or on the counter. With less motion asked for, everything is in place at once.
class ShopStage extends StatefulWidget {
  const ShopStage({
    super.key,
    required this.world,
    required this.products,
    required this.turn,
    required this.figure,
    required this.fromBack,
    required this.highlight,
    required this.served,
    required this.waiting,
    required this.till,
    required this.paid,
    required this.carry,
    this.placed = const [],
    this.arranging = false,
    this.chosen,
    this.onSpot,
    this.closed = false,
    this.surprise,
    this.part = 0,
    this.companions = const [],
    this.gift = false,
  });

  final LessonWorld? world;
  final List<ShopProduct> products;

  /// Which customer of the day this is, from 0. A new turn walks a new customer in.
  final int turn;

  /// The person at the counter. Null when nobody is: before the shop opens and after it closes.
  final Figure? figure;

  /// True when the person at the counter works in the shop and comes in from the back, not the door.
  final bool fromBack;

  /// The thing the request is about, lit on the shelf.
  final String? highlight;

  /// True once what was asked is worked out: the things go in the bag, the coins in the till.
  final bool served;

  /// The faces still in the queue, seen through the door.
  final List<Figure> waiting;

  /// Shekels in the till today, and what this customer pays into it, and how many things they carry.
  final int till;
  final int paid;
  final int carry;

  /// The things the learner earned, and where each stands.
  final List<PlacedThing> placed;

  /// The shop while it is being arranged: open and quiet, with no till and no bag.
  final bool arranging;

  /// The thing being given a place, lit where it stands now.
  final int? chosen;

  /// Called with the spot touched in the picture. While it is given, spots with room are outlined.
  final ValueChanged<String>? onSpot;

  /// The end of the day: the lights are on and the sky in the door is dark.
  final bool closed;

  /// The surprise the person at the counter belongs to: vip, party, or delivery. Null on an ordinary turn.
  final String? surprise;

  /// Which part of the party's order this is, from 0. The bag grows into a box, and the box into a gift.
  final int part;

  /// The others who came with the person at the counter, standing beside them.
  final List<Figure> companions;

  /// True for the last order of the day, a gift: a carton stands on the counter, and is wrapped once served.
  final bool gift;

  /// The height of the stage.
  static const height = 400.0;

  @override
  State<ShopStage> createState() => _ShopStageState();
}

class _ShopStageState extends State<ShopStage> with TickerProviderStateMixin {
  // The shutter rolls up once, when the shop opens.
  late final _shutter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  // A customer walks in; the one before walks out at the same time.
  late final _walk = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  // The lights twinkle and the thing asked for glows. Runs only where motion is welcome.
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  // What a surprise brings: the red carpet rolls out, or the courier's cart rolls in.
  late final _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  // Someone of a party who steps up from beside the counter, and not in through the door.
  bool _stepsUp = false;

  Figure? _leaving;
  List<Figure> _leavingWith = const [];
  bool _leavingFromBack = false;
  final _flights = <Flight>[];
  Size _size = Size.zero;

  bool get _still => !Scene.animate || MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.arranging) {
      _shutter.value = 1;
    }
    if (_still) {
      _shutter.value = 1;
      _walk.value = 1;
      _entrance.value = 1;
      _glow.stop();
    } else {
      if (_shutter.status == AnimationStatus.dismissed) {
        _shutter.forward().whenComplete(() {
          if (mounted) {
            _walk.forward(from: 0);
          }
        });
      }
      if (!_glow.isAnimating) {
        _glow.repeat();
      }
    }
  }

  @override
  void didUpdateWidget(ShopStage old) {
    super.didUpdateWidget(old);
    if (old.turn != widget.turn || old.figure != widget.figure) {
      // The people of a party stay together until its last part is done.
      _stepsUp = old.surprise == 'party' && widget.surprise == 'party';
      _leaving = _stepsUp ? null : old.figure;
      _leavingWith = _stepsUp ? const [] : old.companions;
      _leavingFromBack = old.fromBack;
      if (widget.surprise != null && !_stepsUp) {
        _still ? _entrance.value = 1 : _entrance.forward(from: 0);
      }
      if (_still) {
        _walk.value = 1;
        _leaving = null;
      } else {
        _walk.forward(from: 0).whenComplete(() {
          if (mounted) {
            setState(() => _leaving = null);
          }
        });
      }
    }
    if (!old.served && widget.served) {
      _serve();
    }
  }

  @override
  void dispose() {
    _shutter.dispose();
    _walk.dispose();
    _entrance.dispose();
    _glow.dispose();
    super.dispose();
  }

  // ---- Where things are, in the stage's own coordinates ----
  double get _w => _size.width;
  double get _counterTop => ShopStage.height - 92;
  Offset get _door => Offset(_w * 0.81, _counterTop - 50);
  Offset get _back => Offset(-_w * 0.12, _counterTop - 50);
  Offset get _atCounter => Offset(_w * 0.50, _counterTop - 50);
  Offset get _exit => Offset(_w * 1.12, _counterTop - 50);
  Offset get _bag => Offset(_w * 0.34, _counterTop - 14);
  Offset get _register => Offset(_w * 0.13, _counterTop - 6);

  static const _slot = 46.0;

  /// The end of each shelf, kept for one of the learner's own things.
  static const _shelfEnd = 28.0;
  static const _shelfY = [130.0, 190.0];
  double get _shelfLeft => _w * 0.04;
  double get _shelfRight => _w * 0.60;
  int get _perShelf => math.max(2, ((_shelfRight - _shelfLeft - _shelfEnd) / _slot).floor());

  /// The part of the stage each spot takes, and where the things in it stand.
  Rect _spotRect(String spot) => switch (spot) {
        'window' => _ShopPainter.window(_w),
        'door' => Rect.fromLTRB(_w * 0.67, 74, _w * 0.95, 104),
        'shelf' => Rect.fromLTRB(_shelfRight - _shelfEnd, _shelfY[0] - 34, _shelfRight + 4, _shelfY[1] + 2),
        _ => Rect.fromLTRB(_w * 0.97 - 28 * PlacedThing.room['counter']!, _counterTop - 26, _w * 0.97, _counterTop + 6),
      };

  Offset _placeIn(String spot, int i) {
    final rect = _spotRect(spot);
    return switch (spot) {
      'shelf' => Offset(rect.center.dx, _shelfY[i] - 14),
      'counter' => Offset(rect.right - 28 * (i + 0.5), rect.center.dy),
      _ => Offset(rect.left + rect.width * (i + 0.5) / PlacedThing.room[spot]!, rect.center.dy),
    };
  }

  /// The learner's own things that stand in these spots, and, while arranging, the outlines to touch.
  List<Widget> _own(Set<String> spots, double glow) {
    final things = placeThings(widget.world);
    return [
      for (final spot in spots) ...[
        for (final (i, p) in widget.placed.where((p) => p.spot == spot).take(PlacedThing.room[spot]!).indexed)
          Positioned(
            // Keyed by its place, so a thing that moves arrives there.
            key: ValueKey('own-${p.thing}-$spot'),
            left: _placeIn(spot, i).dx - 20,
            top: _placeIn(spot, i).dy - 20,
            width: 40,
            height: 40,
            child: IgnorePointer(
              child: ArriveAfter(
                child: Center(
                  child: Container(
                    decoration: p.thing == widget.chosen
                        ? const BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Color(0xEEFFD54F), blurRadius: 14, spreadRadius: 4)],
                          )
                        : null,
                    child: Text(
                      things[p.thing % things.length],
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (widget.onSpot != null && PlacedThing.hasRoom(widget.placed, spot))
          Positioned.fromRect(
            key: ValueKey('touch-$spot'),
            // A little more than the spot itself, to be easy to touch.
            rect: _spotRect(spot).inflate(5),
            child: Semantics(
              button: true,
              label: Strings.shopSpots[spot],
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onSpot!(spot),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.18 + 0.14 * math.sin(glow * 2 * math.pi).abs()),
                    border: Border.all(color: const Color(0xFFE0A100), width: 2.5),
                  ),
                ),
              ),
            ),
          ),
      ],
    ];
  }

  List<String> get _slots {
    final things = widget.products.isEmpty ? const ['⭐'] : widget.products.map((p) => p.emoji).toList();
    return [for (var i = 0; i < _perShelf * _shelfY.length; i++) things[i % things.length]];
  }

  Offset _slotCentre(int i) {
    final shelf = i ~/ _perShelf;
    final place = i % _perShelf;
    return Offset(_shelfLeft + _slot * (place + 0.5), _shelfY[shelf] - 22);
  }

  /// Where the courier's cart stands, on the floor in front of the counter.
  Offset get _cart => Offset(_w * 0.34, ShopStage.height - 40);
  bool get _delivery => widget.surprise == 'delivery';

  /// The places on the shelves a delivery fills: empty until its question is worked out.
  List<int> get _gaps {
    if (!_delivery) {
      return const [];
    }
    final slots = _slots;
    final wanted = [for (var i = 0; i < slots.length; i++) if (slots[i] == widget.highlight) i];
    return wanted.take(8).toList();
  }

  void _unpack() {
    setState(() {
      for (final (i, gap) in _gaps.indexed) {
        _flights.add(Flight(
          from: _cart + const Offset(0, -10),
          to: _slotCentre(gap),
          lift: 50,
          delay: _unpackStep * i,
          duration: _unpackFlight,
          size: 34,
          child: Text(widget.highlight ?? '⭐', style: const TextStyle(fontSize: 28)),
        ));
      }
    });
  }

  static const _unpackStep = Duration(milliseconds: 160);
  static const _unpackFlight = Duration(milliseconds: 700);

  void _serve() {
    if (_size == Size.zero) {
      return;
    }
    if (_delivery) {
      _unpack();
      return;
    }
    final slots = _slots;
    final from = slots.indexOf(widget.highlight ?? '');
    final shelfAt = from < 0 ? _slotCentre(0) : _slotCentre(from);
    final coins = widget.paid <= 0 ? 0 : (widget.paid / 15).ceil().clamp(3, 8);
    setState(() {
      for (var i = 0; i < widget.carry; i++) {
        _flights.add(Flight(
          from: shelfAt,
          to: _bag,
          lift: 60,
          delay: Duration(milliseconds: 140 * i),
          duration: const Duration(milliseconds: 620),
          size: 30,
          child: Text(widget.highlight ?? '⭐', style: const TextStyle(fontSize: 26)),
        ));
      }
      for (var i = 0; i < coins; i++) {
        _flights.add(Flight(
          from: _atCounter + const Offset(0, -10),
          to: _register + const Offset(0, -18),
          lift: 70,
          delay: Duration(milliseconds: 260 + 110 * i),
          duration: const Duration(milliseconds: 560),
          size: 26,
          child: const Text('🪙', style: TextStyle(fontSize: 22)),
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final world = widget.world;
    final a = world == null ? const Color(0xFF3F7D7B) : Color(world.ingredientA.color);
    final b = world == null ? const Color(0xFFFFFFFF) : Color(world.ingredientB.color);

    return SizedBox(
      height: ShopStage.height,
      child: Directionality(
        // The stage is a picture: it is laid out left to right, and its words set their own direction.
        textDirection: TextDirection.ltr,
        child: LayoutBuilder(
          builder: (context, box) {
            _size = Size(box.maxWidth, ShopStage.height);
            final slots = _slots;
            final gaps = _gaps;
            return ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AnimatedBuilder(
                animation: Listenable.merge([_walk, _glow, _shutter, _entrance]),
                builder: (context, _) {
                  final glow = _glow.isAnimating ? _glow.value : 0.0;
                  final walk = Curves.easeInOut.transform(_walk.value);
                  final entrance = Curves.easeOutCubic.transform(_entrance.value);
                  final vip = widget.surprise == 'vip';
                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _ShopPainter(a: a, b: b, closed: widget.closed, twinkle: glow)),
                      ),
                      // The sign.
                      Positioned(
                        top: 6,
                        left: _w * 0.2,
                        right: _w * 0.2,
                        child: _Sign(text: '${world?.emoji ?? '🏪'} ${world?.world ?? ''}', color: a),
                      ),
                      // The things on the shelves. The one asked for glows.
                      for (var i = 0; i < slots.length; i++)
                        _onShelf(
                          slots[i],
                          i,
                          lit: !widget.served && slots[i] == widget.highlight,
                          glow: glow,
                          color: a,
                          gap: gaps.indexOf(i),
                        ),
                      // What the learner put behind the counter, under any dimmed light.
                      ..._own(const {'window', 'door', 'shelf'}, glow),
                      // The queue, seen through the glass of the door.
                      for (var i = 0; i < math.min(3, widget.waiting.length); i++)
                        Positioned(
                          left: _w * 0.70 + i * (_w * 0.07),
                          top: 128 + (i.isOdd ? 6 : 0) + math.sin((glow + i / 3) * 2 * math.pi) * 2,
                          child: Opacity(
                            opacity: 0.85,
                            child: ClipOval(child: Cartoon(figure: widget.waiting[i], size: 38)),
                          ),
                        ),
                      if (widget.closed)
                        Positioned(
                          left: _w * 0.76,
                          top: 120,
                          child: const Text('🌙', style: TextStyle(fontSize: 30)),
                        ),
                      // A special guest stands in a spotlight, with the rest of the shop a little darker.
                      if (vip)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              key: const ValueKey('spotlight'),
                              painter: _SpotlightPainter(at: _atCounter, shown: entrance),
                            ),
                          ),
                        ),
                      // Whoever leaves, and whoever comes in, with those who came along standing a step behind.
                      if (_leaving != null)
                        for (final (i, friend) in _leavingWith.indexed)
                          _person(friend, walk, leaving: true, fromBack: false, beside: i + 1),
                      for (final (i, friend) in widget.companions.indexed)
                        _person(friend, _stepsUp ? 1 : walk, leaving: false, fromBack: false, beside: i + 1),
                      if (_leaving != null) _person(_leaving!, walk, leaving: true, fromBack: _leavingFromBack),
                      if (widget.figure != null) _person(widget.figure!, walk, leaving: false, fromBack: widget.fromBack),
                      // The counter stands in front of the people, so they are seen from the waist up.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: _counterTop,
                        bottom: 0,
                        child: CustomPaint(painter: _CounterPainter(a: a)),
                      ),
                      // On the counter: the till, the bag, and what the learner put there.
                      if (!widget.arranging) Positioned(left: _w * 0.03, top: _counterTop - 46, child: _Till(till: widget.till, color: a)),
                      // For a party the bag grows with each part, into a box and then a wrapped gift.
                      if (!_delivery && !widget.arranging)
                        Positioned(
                          key: const ValueKey('bag'),
                          left: _bag.dx - 50,
                          bottom: ShopStage.height - _bag.dy - 18,
                          width: 100,
                          child: Center(
                            child: Flash(
                              value: (widget.served, widget.surprise, widget.part),
                              color: a,
                              radius: 22,
                              child: Text(_wrap.$1, style: TextStyle(fontSize: _wrap.$2)),
                            ),
                          ),
                        ),
                      ..._own(const {'counter'}, glow),
                      // On the floor in front of the counter: the red carpet, or the courier's cart.
                      if (vip)
                        Positioned(
                          key: const ValueKey('red-carpet'),
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 30,
                          child: CustomPaint(painter: _CarpetPainter(rolled: entrance)),
                        ),
                      if (_delivery)
                        Positioned(
                          key: const ValueKey('delivery-cart'),
                          left: Offset.lerp(Offset(_w * 1.15, 0), _cart, entrance)!.dx - 38,
                          bottom: 2,
                          width: 76,
                          height: 78,
                          child: CustomPaint(
                            painter: _CartPainter(turned: entrance * 12, open: widget.served),
                          ),
                        ),
                      Positioned.fill(
                        child: FlightLayer(flights: _flights, onLanded: (f) => setState(() => _flights.remove(f))),
                      ),
                      // The shutter, rolled up when the shop opens.
                      if (_shutter.value < 1)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: ShopStage.height * (1 - Curves.easeInCubic.transform(_shutter.value)),
                          child: const CustomPaint(painter: _ShutterPainter()),
                        ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  /// What stands on the counter for the order, and how big it is drawn.
  (String, double) get _wrap => widget.gift
      ? (widget.served ? '🎁' : '📦', 52)
      : widget.surprise != 'party'
      ? ('🛍️', 36)
      : switch (widget.part) { 0 => ('🛍️', 44), 1 => ('📦', 52), _ => ('🎁', 62) };

  /// [gap] is this place's turn in a delivery, or -1 when nothing is missing from it.
  Widget _onShelf(
    String thing,
    int i, {
    required bool lit,
    required double glow,
    required Color color,
    required int gap,
  }) {
    final at = _slotCentre(i);
    final pulse = lit ? 1 + 0.16 * math.sin(glow * 2 * math.pi).abs() : 1.0;
    return Positioned(
      left: at.dx - _slot / 2,
      top: at.dy - 22,
      width: _slot,
      height: 44,
      child: Center(
        child: Container(
          decoration: lit
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: const Color(0xFFFFD54F).withValues(alpha: 0.9), blurRadius: 16, spreadRadius: 3)],
                )
              : null,
          child: Transform.scale(
            scale: pulse,
            child: gap < 0
                ? Text(thing, style: const TextStyle(fontSize: 30))
                : widget.served
                    // It lands with its flight from the carton.
                    ? ArriveAfter(
                        key: ValueKey('filled-$i'),
                        after: _unpackStep * gap + _unpackFlight,
                        child: Text(thing, style: const TextStyle(fontSize: 30)),
                      )
                    : Opacity(
                        key: ValueKey('gap-$i'),
                        opacity: 0.18,
                        child: Text(thing, style: const TextStyle(fontSize: 30)),
                      ),
          ),
        ),
      ),
    );
  }

  /// A person walking: in from the door or the back, or out through the door, bobbing with each step.
  /// [beside] is 1 or 2 for someone who came along. They stand smaller, on the side away from the bag, so
  /// no face is hidden as it grows.
  Widget _person(Figure figure, double t, {required bool leaving, required bool fromBack, int beside = 0}) {
    final size = beside == 0 ? 128.0 : 96.0;
    final place = beside == 0 ? _atCounter : _atCounter + Offset(_w * (0.05 + 0.15 * beside), 12);
    final start = leaving ? place : (fromBack ? _back : (_stepsUp && beside == 0 ? _atCounter + Offset(_w * 0.20, 0) : _door));
    final end = leaving ? _exit : place;
    final at = Offset.lerp(start, end, t)!;
    // Steps: a bob while walking, still once there.
    final walking = t > 0 && t < 1;
    final step = walking ? math.sin(t * math.pi * 6).abs() * 8 : 0.0;
    final happy = leaving || widget.served;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2 - step,
      child: Opacity(
        opacity: leaving ? (1 - t).clamp(0.0, 1.0) : 1,
        child: Transform.rotate(
          angle: walking ? math.sin(t * math.pi * 6) * 0.04 : 0,
          child: SizedBox(
            width: size,
            height: size,
            child: Cartoon(figure: figure, mood: happy ? Mood.happy : Mood.asking, size: size),
          ),
        ),
      ),
    );
  }
}

/// The light on a special guest: a cone from above, and the shop around it a little darker.
class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({required this.at, required this.shown});

  final Offset at;

  /// From 0, not yet lit, to 1.
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    final cone = Path()
      ..moveTo(at.dx - 16, 52)
      ..lineTo(at.dx + 16, 52)
      ..lineTo(at.dx + 92, size.height)
      ..lineTo(at.dx - 92, size.height)
      ..close();
    final around = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), cone);
    canvas.drawPath(around, Paint()..color = const Color(0xFF1A1230).withValues(alpha: 0.30 * shown));
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFF3B0).withValues(alpha: 0.85 * shown),
            const Color(0xFFFFF3B0).withValues(alpha: 0.25 * shown),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) => old.shown != shown || old.at != at;
}

/// The red carpet, rolling out from the door's side across the floor.
class _CarpetPainter extends CustomPainter {
  const _CarpetPainter({required this.rolled});

  /// From 0, still rolled up, to 1, all the way across.
  final double rolled;

  @override
  void paint(Canvas canvas, Size size) {
    if (rolled <= 0) {
      return;
    }
    final edge = size.width * (1 - rolled);
    canvas.drawRect(Rect.fromLTRB(edge, 6, size.width, size.height), Paint()..color = const Color(0xFFC2182B));
    final gold = Paint()..color = const Color(0xFFFFC93C);
    canvas.drawRect(Rect.fromLTRB(edge, 9, size.width, 11.5), gold);
    canvas.drawRect(Rect.fromLTRB(edge, size.height - 5, size.width, size.height - 2.5), gold);
    // The part still rolled up gets smaller as it goes.
    final roll = 14 * (1 - rolled);
    if (roll > 0.5) {
      canvas.drawCircle(Offset(edge, size.height - roll), roll, Paint()..color = const Color(0xFF8E1020));
      canvas.drawCircle(Offset(edge, size.height - roll), roll * 0.5, gold);
    }
  }

  @override
  bool shouldRepaint(_CarpetPainter old) => old.rolled != rolled;
}

/// The courier's hand cart with a carton on it. Once unpacked, the carton stands open.
class _CartPainter extends CustomPainter {
  const _CartPainter({required this.turned, required this.open});

  /// How far the wheels have turned, in radians.
  final double turned;
  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final box = Rect.fromLTRB(8, 18, w - 12, h - 18);
    final card = Paint()..color = const Color(0xFFD9A66B);
    final dark = Paint()..color = const Color(0xFFA87340);
    if (open) {
      // The flaps, folded out to both sides.
      for (final (x, out) in [(box.left, -8.0), (box.right, 8.0)]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, box.top)
            ..lineTo(x + out, box.top - 9)
            ..lineTo(x + out - out.sign * 20, box.top - 9)
            ..lineTo(x - out.sign * 16, box.top)
            ..close(),
          dark,
        );
      }
    }
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)), card);
    canvas.drawRect(Rect.fromLTRB(box.left, box.top, box.right, box.top + 5), dark);
    if (!open) {
      canvas.drawRect(Rect.fromCenter(center: Offset(box.center.dx, box.top + 9), width: 12, height: 18), Paint()..color = const Color(0xFFF3E2C4));
    }
    final metal = Paint()
      ..color = const Color(0xFF55606E)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(4, h - 16), Offset(w - 5, h - 16), metal);
    canvas.drawLine(Offset(w - 5, h - 16), Offset(w - 3, 14), metal);
    for (final x in [18.0, w - 20]) {
      final centre = Offset(x, h - 8);
      canvas.drawCircle(centre, 8, Paint()..color = const Color(0xFF2B2F38));
      final spoke = Offset(math.cos(turned), math.sin(turned)) * 5;
      canvas.drawLine(centre - spoke, centre + spoke, Paint()..color = Colors.white70..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_CartPainter old) => old.turned != turned || old.open != open;
}

/// The plank with the shop's name.
class _Sign extends StatelessWidget {
  const _Sign({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: Text(
          text,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color.lerp(color, Colors.black, 0.45)),
        ),
      );
}

/// The till, with what came into it today. The number counts up when coins land.
class _Till extends StatelessWidget {
  const _Till({required this.till, required this.color});

  final int till;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('till'),
        width: 96,
        padding: const EdgeInsets.fromLTRB(6, 5, 6, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF3B3F4A),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12), bottom: Radius.circular(6)),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(Strings.shopTill, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 11, color: Color(0xFFB8C0CC))),
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFF9BE7A8), borderRadius: BorderRadius.circular(5)),
              child: TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: till),
                duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 1200),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Text(
                  '₪ $value',
                  key: const ValueKey('till-shown'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF14361C)),
                ),
              ),
            ),
          ],
        ),
      );
}

/// The wall, the awning and its lights, the shelves, and the door.
class _ShopPainter extends CustomPainter {
  const _ShopPainter({required this.a, required this.b, required this.closed, required this.twinkle});

  final Color a;
  final Color b;
  final bool closed;
  final double twinkle;

  /// The glass of the window, under the shelves and over the till.
  static Rect window(double w) => Rect.fromLTRB(w * 0.06, 212, w * 0.31, 250);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // The wall, a soft tint of the world's colour, and the floor under the counter.
    final wall = Color.lerp(Colors.white, a, closed ? 0.30 : 0.12)!;
    canvas.drawRect(Offset.zero & size, Paint()..color = wall);
    // Wallpaper dots, faint.
    final dot = Paint()..color = a.withValues(alpha: 0.10);
    for (var y = 70.0; y < h - 90; y += 26) {
      for (var x = (y ~/ 26).isEven ? 10.0 : 23.0; x < w; x += 26) {
        canvas.drawCircle(Offset(x, y), 2.2, dot);
      }
    }

    // The awning: stripes in the world's colour and white, with a scalloped edge.
    const awning = 46.0;
    const stripe = 30.0;
    final light = Color.lerp(b, Colors.white, 0.6)!;
    for (var x = 0.0, i = 0; x < w; x += stripe, i++) {
      final paint = Paint()..color = i.isEven ? a : light;
      canvas.drawRect(Rect.fromLTWH(x, 0, stripe, awning), paint);
      canvas.drawArc(Rect.fromLTWH(x, awning - stripe / 2, stripe, stripe), 0, math.pi, true, paint);
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, w, 6), Paint()..color = Color.lerp(a, Colors.black, 0.3)!);

    // String lights under the awning, twinkling one after another.
    final wire = Paint()
      ..color = const Color(0xFF5D4037)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()..moveTo(0, awning + 18);
    for (var x = 0.0; x < w; x += 60) {
      path.quadraticBezierTo(x + 30, awning + 30, x + 60, awning + 18);
    }
    canvas.drawPath(path, wire);
    const bulbs = [Color(0xFFFFD54F), Color(0xFFFF8A80), Color(0xFF80D8FF), Color(0xFFB9F6CA), Color(0xFFEA80FC)];
    for (var i = 0, x = 15.0; x < w; x += 30, i++) {
      final sag = math.sin((x % 60) / 60 * math.pi) * 9;
      final on = 0.55 + 0.45 * math.sin((twinkle + i / 7) * 2 * math.pi).abs();
      final c = bulbs[i % bulbs.length];
      canvas.drawCircle(Offset(x, awning + 22 + sag), 9, Paint()..color = c.withValues(alpha: 0.25 * on));
      canvas.drawCircle(Offset(x, awning + 22 + sag), 4.2, Paint()..color = c.withValues(alpha: 0.6 + 0.4 * on));
    }

    // Shelves on brackets.
    final wood = Paint()..color = const Color(0xFFB07A4F);
    final woodDark = Paint()..color = const Color(0xFF7E5232);
    for (final y in _ShopStageState._shelfY) {
      final left = w * 0.03;
      final right = w * 0.61;
      canvas.drawRRect(RRect.fromLTRBR(left, y, right, y + 9, const Radius.circular(3)), wood);
      canvas.drawRect(Rect.fromLTRB(left, y + 9, right, y + 12), woodDark);
      for (final x in [left + 14, right - 18]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y + 12)
            ..lineTo(x + 4, y + 12)
            ..lineTo(x + 4, y + 26)
            ..close(),
          woodDark,
        );
      }
    }

    // A window onto the street, with a sill for the learner's things.
    final pane = window(w);
    canvas.drawRRect(RRect.fromRectAndRadius(pane.inflate(4), const Radius.circular(8)), Paint()..color = const Color(0xFF8D6E63));
    canvas.drawRRect(
      RRect.fromRectAndRadius(pane, const Radius.circular(5)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: closed ? const [Color(0xFF1A2342), Color(0xFF3A3F7A)] : const [Color(0xFFBFE6FF), Color(0xFFEAF7FF)],
        ).createShader(pane),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(pane.left - 8, pane.bottom, pane.right + 8, pane.bottom + 7, const Radius.circular(3)),
      Paint()..color = const Color(0xFFB07A4F),
    );

    // The door, with its glass and handle.
    final door = Rect.fromLTRB(w * 0.67, 100, w * 0.95, h - 60);
    canvas.drawRRect(RRect.fromRectAndCorners(door, topLeft: const Radius.circular(14), topRight: const Radius.circular(14)),
        Paint()..color = const Color(0xFF8D6E63));
    final glass = door.deflate(9);
    final sky = closed
        ? [const Color(0xFF1A2342), const Color(0xFF3A3F7A)]
        : [const Color(0xFFBFE6FF), const Color(0xFFEAF7FF)];
    canvas.drawRRect(
      RRect.fromRectAndCorners(glass, topLeft: const Radius.circular(10), topRight: const Radius.circular(10)),
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky).createShader(glass),
    );
    // A shine across the glass.
    canvas.drawLine(
      Offset(glass.left + 8, glass.top + 40),
      Offset(glass.left + 30, glass.top + 10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(door.left + 9, door.center.dy + 30), 4, Paint()..color = const Color(0xFFFFD54F));

    // The floor.
    canvas.drawRect(Rect.fromLTWH(0, h - 20, w, 20), Paint()..color = Color.lerp(const Color(0xFFD7CCC8), a, 0.15)!);
  }

  @override
  bool shouldRepaint(_ShopPainter old) => old.twinkle != twinkle || old.closed != closed || old.a != a || old.b != b;
}

/// The counter, in front of whoever stands at it.
class _CounterPainter extends CustomPainter {
  const _CounterPainter({required this.a});

  final Color a;

  @override
  void paint(Canvas canvas, Size size) {
    final top = Rect.fromLTWH(0, 0, size.width, 16);
    canvas.drawRect(top, Paint()..color = const Color(0xFFE8D5C4));
    canvas.drawRect(Rect.fromLTWH(0, 14, size.width, 3), Paint()..color = const Color(0x22000000));
    final front = Rect.fromLTWH(0, 16, size.width, size.height - 16);
    canvas.drawRect(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(a, Colors.white, 0.25)!, Color.lerp(a, Colors.black, 0.15)!],
        ).createShader(front),
    );
    // Panels on the front of the counter.
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const panels = 4;
    final width = size.width / panels;
    for (var i = 0; i < panels; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i * width + 10, 28, width - 20, size.height - 44), const Radius.circular(8)),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_CounterPainter old) => old.a != a;
}

/// A rolling shutter: grey slats, drawn from the top down to where it has rolled up to.
class _ShutterPainter extends CustomPainter {
  const _ShutterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF9EA7B3));
    final slat = Paint()..color = const Color(0xFF7D8794);
    for (var y = size.height - 4; y > 0; y -= 14) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 3), slat);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(size.width / 2 - 24, size.height - 12, 48, 8), const Radius.circular(4)),
      Paint()..color = const Color(0xFF5D6570),
    );
  }

  @override
  bool shouldRepaint(_ShutterPainter old) => false;
}

/// The way into the shop from the home page: the shop front, with its awning and lights, and customers
/// waiting at the door, bobbing as if they cannot wait to come in.
class ShopDoorCard extends StatelessWidget {
  const ShopDoorCard({super.key, required this.world, required this.onOpen});

  final LessonWorld? world;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = world == null ? const Color(0xFF3F7D7B) : Color(world!.ingredientA.color);
    final b = world == null ? const Color(0xFFFFFFFF) : Color(world!.ingredientB.color);
    final place = world?.world ?? Strings.shopCardTitle;
    final ink = Color.lerp(a, Colors.black, 0.55)!;
    final waiting = [for (var i = 0; i < 3; i++) figureOf(place, i + 3, i.isEven ? '👩' : '🧑')];

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: InkWell(
        onTap: onOpen,
        child: Container(
          decoration: BoxDecoration(color: Color.lerp(Colors.white, a, 0.14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 64,
                child: CustomPaint(painter: _AwningPainter(a: a, b: b)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${world?.emoji ?? '🏪'} ${Strings.shopCardOpenTitle(place)}',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: ink),
                          ),
                          const SizedBox(height: 4),
                          Text(Strings.shopCardBody, style: theme.textTheme.bodyMedium?.copyWith(color: ink)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            key: const ValueKey('shop-open'),
                            onPressed: onOpen,
                            style: FilledButton.styleFrom(
                              backgroundColor: a,
                              foregroundColor: ThemeData.estimateBrightnessForColor(a) == Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                            ),
                            icon: const Icon(Icons.storefront),
                            label: const Text(Strings.shopOpen),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Customers at the door, crowding in, so the words keep the width.
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: Stack(
                        children: [
                          for (var i = 0; i < waiting.length; i++)
                            PositionedDirectional(
                              start: [0.0, 40.0, 20.0][i],
                              top: [8.0, 0.0, 44.0][i],
                              child: Bob(
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    border: Border.all(color: a, width: 2),
                                  ),
                                  child: ClipOval(child: Cartoon(figure: waiting[i], size: 50)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AwningPainter extends CustomPainter {
  const _AwningPainter({required this.a, required this.b});

  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    const stripe = 30.0;
    final depth = size.height - 22;
    final light = Color.lerp(b, Colors.white, 0.6)!;
    for (var x = 0.0, i = 0; x < size.width; x += stripe, i++) {
      final paint = Paint()..color = i.isEven ? a : light;
      canvas.drawRect(Rect.fromLTWH(x, 0, stripe, depth), paint);
      canvas.drawArc(Rect.fromLTWH(x, depth - stripe / 2, stripe, stripe), 0, math.pi, true, paint);
    }
    const bulbs = [Color(0xFFFFD54F), Color(0xFFFF8A80), Color(0xFF80D8FF), Color(0xFFB9F6CA), Color(0xFFEA80FC)];
    for (var i = 0, x = 15.0; x < size.width; x += 30, i++) {
      canvas.drawCircle(Offset(x, depth + 17), 4, Paint()..color = bulbs[i % bulbs.length]);
    }
  }

  @override
  bool shouldRepaint(_AwningPainter old) => old.a != a || old.b != b;
}
