import 'package:flutter/material.dart';

import '../home/landscape.dart' show Clocked;
import '../home/look.dart';
import '../strings.dart';
import 'bot.dart';
import 'kingdom.dart';
import 'quest_painter.dart';
import 'world.dart';

/// The door to the adventure, and in it the adventure itself: a real level that plays on by itself.
class QuestDoorCard extends StatefulWidget {
  const QuestDoorCard({super.key, required this.onOpen, required this.onMap});

  final VoidCallback onOpen, onMap;

  @override
  State<QuestDoorCard> createState() => _QuestDoorCardState();
}

class _QuestDoorCardState extends State<QuestDoorCard> with SingleTickerProviderStateMixin, Clocked {
  static const _asked = ['40', '42', '48'];
  late World _game;
  late Bot _bot;
  final _camera = Camera();
  int _round = 0;
  double _before = 8;

  @override
  void initState() {
    super.initState();
    _begin();
    // A level already on its way is a better picture than one that only begins.
    for (var i = 0; i < 260; i++) {
      _go(1 / 60);
    }
    clock.addListener(() {
      final dt = (clock.value - _before).clamp(0.0, 0.05);
      _before = clock.value;
      if (_game.done) {
        final old = _game;
        setState(_begin);
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
      _go(dt);
    });
  }

  void _begin() {
    final game = _game = World(11 + _round++);
    game
      ..onAsk = (() => game.hang(_asked.length))
      ..onChoose = (i) => game.answer(i, i == 1);
    _bot = Bot(game, () => 1);
    _camera.follow(game, 0, still: true);
  }

  void _go(double dt) {
    if (dt > 0) {
      _bot.think(dt);
      _game.step(dt, _bot.pad);
      _camera.follow(_game, dt);
    }
  }

  @override
  void dispose() {
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        elevation: 14,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: InkWell(
          onTap: widget.onOpen,
          child: Column(
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: QuestPainter(
                        world: _game,
                        camera: _camera,
                        look: Look.of(const [LookKind.meadow, LookKind.space, LookKind.candy, LookKind.sea, LookKind.snow][(_round - 1) % 5]),
                        friend: Look.current,
                        answers: _asked,
                        calm: true,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF7A1FD1), Color(0xFF2B1A78)])),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(Strings.questTitle, style: play(32, color: Colors.white, height: 1.1)),
                          const SizedBox(height: 4),
                          Text(Strings.questCardBody, style: play(16, color: const Color(0xFFE6E2FF), weight: 500, height: 1.35)),
                        ],
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const ValueKey('quest-open'),
                          onPressed: widget.onOpen,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC53D),
                            foregroundColor: const Color(0xFF2A1700),
                            elevation: 8,
                            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                          ),
                          icon: const Icon(Icons.bolt_rounded),
                          label: Text(Strings.questOpen, style: play(20, color: const Color(0xFF2A1700))),
                        ),
                        TextButton(
                          key: const ValueKey('quest-kingdom-open'),
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const KingdomScreen())),
                          style: TextButton.styleFrom(foregroundColor: const Color(0xFFFFE27A)),
                          child: const Text(Strings.kingdomTitle),
                        ),
                        TextButton(key: const ValueKey('quest-topics'), onPressed: widget.onMap, style: TextButton.styleFrom(foregroundColor: Colors.white), child: const Text(Strings.questMap)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
