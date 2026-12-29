import 'package:flutter/material.dart';

/// A thing in flight across a game: it leaves [from], rises in an arc, and lands on [to]. Positions are in
/// the coordinates of the [Stack] the flight is placed in.
class Flight {
  Flight({
    required this.from,
    required this.to,
    required this.child,
    this.lift = 50,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 520),
    this.fade = false,
    this.size = 24,
  }) : id = _next++;

  static int _next = 0;

  final int id;
  final Offset from;
  final Offset to;
  final Widget child;

  /// How far above the higher of the two ends the arc rises.
  final double lift;
  final Duration delay;
  final Duration duration;

  /// True for a thing that leaves the game: it fades as it goes.
  final bool fade;

  /// The box the child is drawn in, centred on the path.
  final double size;
}

/// Draws the flights of a game over it. Each removes itself from [flights] through [onLanded] when it lands.
class FlightLayer extends StatelessWidget {
  const FlightLayer({super.key, required this.flights, required this.onLanded});

  final List<Flight> flights;
  final ValueChanged<Flight> onLanded;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (final flight in flights) _Flying(key: ValueKey(flight.id), flight: flight, onLanded: onLanded),
        ],
      );
}

class _Flying extends StatefulWidget {
  const _Flying({super.key, required this.flight, required this.onLanded});

  final Flight flight;
  final ValueChanged<Flight> onLanded;

  @override
  State<_Flying> createState() => _FlyingState();
}

class _FlyingState extends State<_Flying> with SingleTickerProviderStateMixin {
  late final AnimationController _run;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final f = widget.flight;
    final total = f.delay + f.duration;
    _run = AnimationController(vsync: this, duration: total);
    final start = total.inMicroseconds == 0 ? 0.0 : f.delay.inMicroseconds / total.inMicroseconds;
    _t = CurvedAnimation(parent: _run, curve: Interval(start, 1, curve: Curves.easeInOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_run.status == AnimationStatus.dismissed) {
      // With less motion asked for, the thing lands at once.
      if (MediaQuery.of(context).disableAnimations) {
        _run.duration = Duration.zero;
      }
      _run.forward().whenCompleteOrCancel(() {
        if (mounted) {
          widget.onLanded(widget.flight);
        }
      });
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.flight;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final t = _t.value;
        // A quadratic curve through a point above the middle of the way: a throw, not a slide.
        final top = (f.from.dy < f.to.dy ? f.from.dy : f.to.dy) - f.lift;
        final control = Offset((f.from.dx + f.to.dx) / 2, top);
        final u = 1 - t;
        final at = f.from * (u * u) + control * (2 * u * t) + f.to * (t * t);
        // Nothing shows before its delay is over.
        final started = _run.value > 0 && (f.delay == Duration.zero || t > 0);
        final opacity = !started ? 0.0 : (f.fade ? (1 - t).clamp(0.0, 1.0) : 1.0);
        final scale = 1 + 0.25 * (1 - (2 * t - 1) * (2 * t - 1));
        return Positioned(
          left: at.dx - f.size / 2,
          top: at.dy - f.size / 2,
          width: f.size,
          height: f.size,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(scale: scale, child: child),
            ),
          ),
        );
      },
      child: ExcludeSemantics(child: Center(child: f.child)),
    );
  }
}

/// Appears after [after], popping in, so it seems to arrive with a flight that lands on it.
class ArriveAfter extends StatelessWidget {
  const ArriveAfter({super.key, required this.child, this.after = Duration.zero});

  final Widget child;
  final Duration after;

  @override
  Widget build(BuildContext context) {
    const pop = Duration(milliseconds: 280);
    final still = MediaQuery.of(context).disableAnimations;
    final total = after + pop;
    final start = after.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: still ? Duration.zero : total,
      builder: (context, t, child) {
        final shown = Interval(start, 1, curve: Curves.easeOutBack).transform(t);
        return Opacity(opacity: shown.clamp(0.0, 1.0), child: Transform.scale(scale: shown, child: child));
      },
      child: child,
    );
  }
}

/// Lights its child up for a moment whenever [value] changes, so the eye goes to what just changed.
class Flash extends StatelessWidget {
  const Flash({super.key, required this.value, required this.child, required this.color, this.radius = 14});

  final Object value;
  final Widget child;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey(value),
        tween: Tween(begin: 1, end: 0),
        duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOut,
        builder: (context, t, child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [if (t > 0) BoxShadow(color: color.withValues(alpha: 0.6 * t), blurRadius: 22 * t, spreadRadius: 4 * t)],
          ),
          child: Transform.scale(scale: 1 + 0.08 * t, child: child),
        ),
        child: child,
      );
}

/// A line of mathematics written out character by character, as if on a board, so the learner watches it
/// being worked out. The whole line keeps its place from the start; what is not written yet is invisible.
class WriteOnText extends StatelessWidget {
  const WriteOnText(this.text, {super.key, this.style, this.perCharacter = const Duration(milliseconds: 45)});

  final String text;
  final TextStyle? style;
  final Duration perCharacter;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final length = text.characters.length;
    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween(begin: 0, end: length.toDouble()),
      duration: still ? Duration.zero : perCharacter * length,
      builder: (context, shown, _) {
        final n = shown.round().clamp(0, length);
        final written = text.characters.take(n).toString();
        final rest = text.characters.skip(n).toString();
        return Text.rich(
          TextSpan(children: [
            TextSpan(text: written),
            TextSpan(text: rest, style: const TextStyle(color: Colors.transparent)),
          ]),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: style,
        );
      },
    );
  }
}

/// Pieces of a line of mathematics written one after another, as on a board, so the learner sees it built.
class WriteOn extends StatelessWidget {
  const WriteOn({super.key, required this.pieces, required this.style, this.step = const Duration(milliseconds: 500)});

  final List<String> pieces;
  final TextStyle? style;
  final Duration step;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < pieces.length; i++)
            ArriveAfter(
              after: still ? Duration.zero : step * i,
              child: Text(pieces[i], style: style),
            ),
        ],
      ),
    );
  }
}

/// What a person of the world says when something comes out right, in its own bubble under the work,
/// so the question above stays where it was.
class CheerBanner extends StatelessWidget {
  const CheerBanner({super.key, required this.text, this.symbol = '✨'});

  final String text;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: ArriveAfter(
        child: Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.35), blurRadius: 16)],
          ),
          child: Text(
            '$symbol $text',
            style: theme.textTheme.titleMedium?.copyWith(color: scheme.onPrimaryContainer),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
