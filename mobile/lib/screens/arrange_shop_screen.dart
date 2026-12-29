import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../games/shop_stage.dart';
import '../strings.dart';
import '../widgets/crisis_button.dart';
import '../widgets/errors.dart';
import '../widgets/my_place.dart';
import '../widgets/read_aloud_button.dart';
import '../widgets/reading_text.dart';
import '../widgets/responsive.dart';
import '../widgets/scene.dart';
import '../widgets/sfx.dart';
import '../widgets/shop_spots.dart';
import '../widgets/speaker.dart';
import '../widgets/supports.dart';

/// The learner arranges the shop with the things they earned: choose a thing, then where it goes, with a
/// button or by touching the place in the picture. Each move is saved as it is made.
///
/// Nothing here costs anything, and nothing can be lost. A thing that is put away waits in the cupboard.
class ArrangeShopScreen extends StatefulWidget {
  const ArrangeShopScreen({
    super.key,
    required this.api,
    required this.child,
    required this.world,
    required this.products,
    required this.placed,
    required this.onPlaced,
  });

  final ApiClient api;
  final Child child;
  final LessonWorld? world;
  final List<ShopProduct> products;
  final List<PlacedThing> placed;

  /// Told of each move, so the shop behind this page is arranged too.
  final ValueChanged<List<PlacedThing>> onPlaced;

  @override
  State<ArrangeShopScreen> createState() => _ArrangeShopScreenState();
}

class _ArrangeShopScreenState extends State<ArrangeShopScreen> {
  late List<PlacedThing> _placed = widget.placed;
  int? _chosen;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (Support.on(Support.readAloud)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          readLines([const SpokenLine(Strings.shopArrangeHow, 'he-IL')], context: context);
        }
      });
    }
  }

  @override
  void dispose() {
    Speaker.stop();
    super.dispose();
  }

  Future<void> _move(String spot) async {
    final thing = _chosen;
    if (thing == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final placed = await widget.api.arrangeShop(widget.child.id, PlacedThing.moved(_placed, thing, spot));
      if (mounted) {
        Sfx.pick();
        setState(() => _placed = placed);
        widget.onPlaced(placed);
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final things = placeThings(widget.world);
    final chosen = _chosen;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(Strings.shopArrange),
        actions: const [CrisisButton()],
      ),
      body: Scene(
        world: widget.world,
        child: SafeArea(
          child: CenteredListView(
            maxWidth: 640,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ShopStage(
                world: widget.world,
                products: widget.products,
                turn: 0,
                figure: null,
                fromBack: false,
                highlight: null,
                served: false,
                waiting: const [],
                till: 0,
                paid: 0,
                carry: 0,
                placed: _placed,
                arranging: true,
                chosen: chosen,
                onSpot: chosen == null || _busy ? null : _move,
              ),
              const SizedBox(height: 12),
              ReadingText(Strings.shopArrangeHow, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
              const Center(child: ReadAloudButton(lines: [SpokenLine(Strings.shopArrangeHow, 'he-IL')])),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in _placed)
                    Semantics(
                      selected: p.thing == chosen,
                      button: true,
                      label: '${things[p.thing % things.length]}, ${Strings.shopSpots[p.spot]}',
                      excludeSemantics: true,
                      onTap: () => setState(() => _chosen = p.thing),
                      child: InkWell(
                        key: ValueKey('thing-${p.thing}'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _chosen = p.thing),
                        child: Container(
                          width: 60,
                          height: 60,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.thing == chosen ? theme.colorScheme.primaryContainer : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: p.thing == chosen ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                              width: p.thing == chosen ? 3 : 1,
                            ),
                          ),
                          child: Text(
                            things[p.thing % things.length],
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(fontSize: 30),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (chosen != null) ...[
                const SizedBox(height: 16),
                Text(
                  Strings.shopWhere(things[chosen % things.length]),
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                SpotButtons(placed: _placed, thing: chosen, cupboard: true, onPick: _busy ? null : _move),
              ],
              const SizedBox(height: 24),
              Center(
                child: FilledButton.icon(
                  key: const ValueKey('arrange-done'),
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                  icon: const Icon(Icons.storefront),
                  label: const Text(Strings.shopArrangeDone),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
