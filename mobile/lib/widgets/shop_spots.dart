import 'package:flutter/material.dart';

import '../api/models.dart';
import '../strings.dart';

/// Buttons for where a thing can stand in the shop. A spot with no room left says so. The spot the thing
/// stands in now is marked, and choosing another moves it.
class SpotButtons extends StatelessWidget {
  const SpotButtons({super.key, required this.placed, required this.thing, required this.onPick, this.cupboard = false});

  final List<PlacedThing> placed;
  final int thing;

  /// Null while a move is being saved.
  final ValueChanged<String>? onPick;

  /// Whether the thing can also be put away.
  final bool cupboard;

  @override
  Widget build(BuildContext context) {
    final now = placed.where((p) => p.thing == thing).firstOrNull?.spot;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final spot in [...PlacedThing.room.keys, if (cupboard) PlacedThing.cupboard])
          _button(context, spot, here: spot == now),
      ],
    );
  }

  Widget _button(BuildContext context, String spot, {required bool here}) {
    final full = !here && !PlacedThing.hasRoom(placed, spot);
    final label = Strings.shopSpots[spot]!;
    return ChoiceChip(
      key: ValueKey('spot-$spot'),
      selected: here,
      label: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Text(full ? Strings.shopSpotFull(label) : label),
      ),
      onSelected: full || onPick == null
          ? null
          : (_) {
              if (!here) {
                onPick!(spot);
              }
            },
    );
  }
}
