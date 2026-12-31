import 'package:flutter/material.dart';

import '../strings.dart';

/// Parts shared by the games of making: the nail studio and the arena.

const studioNight = Color(0xFF170A26);

ThemeData studioDark(BuildContext context, {Color seed = const Color(0xFFFF5FA8)}) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      fontFamilyFallback: Theme.of(context).textTheme.bodyMedium?.fontFamilyFallback,
    );

/// Something to pick up from a shelf. What is held is lifted into the light.
class StudioItem extends StatelessWidget {
  const StudioItem({super.key, required this.label, required this.chosen, required this.onTap, required this.size, required this.child});

  final String label;
  final bool chosen;
  final VoidCallback onTap;
  final Size size;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: chosen,
        label: label,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              width: size.width,
              height: size.height,
              // What is held is lifted into the light.
              transform: Matrix4.translationValues(0, chosen ? -3 : 0, 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: chosen ? const Color(0x4DFFD36B) : null,
                border: Border.all(color: chosen ? const Color(0xFFFFD36B) : Colors.transparent, width: 2),
                boxShadow: chosen ? const [BoxShadow(color: Color(0x80FFC93C), blurRadius: 12)] : null,
              ),
              child: child,
            ),
          ),
        ),
      );
}

/// One shelf of a game: its symbol, its name, and a lock when it is not open yet.
class StudioTab extends StatelessWidget {
  const StudioTab({super.key, required this.icon, required this.label, required this.chosen, required this.locked, required this.onTap, this.accent = const [Color(0xFFFF86BE), Color(0xFFE22B86)]});

  final String icon;
  final String label;
  final bool chosen;
  final bool locked;

  /// The two colours of the shelf that is open.
  final List<Color> accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: chosen,
        hint: locked ? Strings.studioLocked : null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: chosen ? accent : const [Color(0x40FFFFFF), Color(0x1AFFFFFF)],
                        ),
                        boxShadow: chosen ? [BoxShadow(color: accent.first.withValues(alpha: 0.6), blurRadius: 14)] : null,
                      ),
                      child: ExcludeSemantics(child: Text(icon, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 22))),
                    ),
                    if (locked)
                      const PositionedDirectional(
                        end: -3,
                        bottom: -3,
                        child: ExcludeSemantics(child: Text('🔒', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 15))),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: TextStyle(color: chosen ? Color.lerp(accent.first, Colors.white, 0.65) : Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      );
}

/// A round button over a scene.
class GlassButton extends StatelessWidget {
  const GlassButton({super.key, required this.label, required this.onTap, required this.child, this.tint = const Color(0x8C2A0F3A)});

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final Color tint;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Material(
          color: tint,
          shape: const CircleBorder(side: BorderSide(color: Color(0x66FFD3EA))),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: SizedBox(width: 48, height: 48, child: Center(child: child))),
        ),
      );
}

/// Comes in with a small spring, once.
class Arrive extends StatelessWidget {
  const Arrive({super.key, required this.child, this.turn = 0});

  final Widget child;
  final double turn;

  @override
  Widget build(BuildContext context) => MediaQuery.of(context).disableAnimations
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.rotate(angle: (1 - v) * turn, child: Transform.scale(scale: 0.6 + 0.4 * v, child: child)),
          child: child,
        );
}
