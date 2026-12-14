import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../base_ten.dart';
import '../representations/dice_pattern.dart';
import '../representations/ten_frame.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// Untimed memory game: flip two cards; two that make 10 stay visible (and
/// are shown as a full ten-frame in two colors), otherwise the child taps a
/// button to flip them back. No timer anywhere.
class MemoryScene extends StatefulWidget {
  const MemoryScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Pairs per game: 4 pairs (8 cards), then 5 pairs (10 cards).
  static const games = [4, 5];

  @override
  State<MemoryScene> createState() => _MemorySceneState();
}

class _MemorySceneState extends State<MemoryScene> with SceneHelpers {
  late final Random _rng = widget.random ?? Random();
  int _game = 0;
  late List<MemoryCard> _deck = buildMemoryDeck(_rng, pairs: MemoryScene.games[0]);
  final List<int> _up = [];
  final Set<int> _matched = {};
  final List<(int, int)> _found = [];
  int? _highlight;
  bool _pendingMiss = false;
  bool _hinted = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted) return;
    widget.controller.setDontKnow(_onDontKnow);
    widget.controller.say(Fr.memorySpoken, caption: Fr.memoryCaption);
  }

  void _tap(int i) {
    if (_done || _pendingMiss || _matched.contains(i) || _up.contains(i)) return;
    setState(() {
      _up.add(i);
      _highlight = null;
    });
    widget.controller.sfx(Sfx.flip);
    if (_up.length == 2) _evaluate();
  }

  void _evaluate() {
    final a = _deck[_up[0]];
    final b = _deck[_up[1]];
    if (makesTen(a, b)) {
      setState(() {
        _matched.addAll(_up);
        _found.add((a.value, b.value));
        _up.clear();
      });
      widget.controller.sfx(Sfx.correct);
      final facts = Fr.memoryFound(a.value, b.value);
      if (_matched.length == _deck.length) {
        setState(() => _done = true);
        final p = praise(_hinted ? PraiseStrategy.tried : PraiseStrategy.memory);
        widget.controller.say('$facts $p ${Fr.memoryDone}', caption: Fr.memoryDone);
      } else {
        widget.controller.speak(facts);
      }
    } else {
      setState(() => _pendingMiss = true);
      widget.controller.say(Fr.memoryMissSpoken, caption: Fr.memoryMissCaption);
    }
  }

  void _flipBack() {
    if (!_pendingMiss) return;
    setState(() {
      _up.clear();
      _pendingMiss = false;
    });
    widget.controller.say(Fr.memorySpoken, caption: Fr.memoryCaption);
  }

  void _onDontKnow() {
    if (_done) return;
    if (_pendingMiss) {
      _up.clear();
      _pendingMiss = false;
    }
    final free = [for (var i = 0; i < _deck.length; i++) if (!_matched.contains(i)) i];
    if (_up.isEmpty && free.isNotEmpty) _up.add(free.first);
    final first = _up.first;
    final value = _deck[first].value;
    final mate = free.where((i) => i != first && _deck[i].value == 10 - value).toList();
    setState(() {
      _hinted = true;
      _highlight = mate.isEmpty ? null : mate.first;
    });
    widget.controller.speak('${praise(PraiseStrategy.tried)} ${Fr.memoryHint(value)}');
  }

  void _next() {
    if (_game + 1 >= MemoryScene.games.length) {
      widget.controller.finish();
      return;
    }
    setState(() {
      _game++;
      _deck = buildMemoryDeck(_rng, pairs: MemoryScene.games[_game]);
      _up.clear();
      _matched.clear();
      _found.clear();
      _highlight = null;
      _pendingMiss = false;
      _hinted = false;
      _done = false;
    });
    _start();
  }

  @override
  Widget build(BuildContext context) {
    final cols = _deck.length <= 8 ? 4 : 5;
    const card = 92.0;
    const gap = 12.0;
    return SceneLayout(
      progress: ProgressDots(total: MemoryScene.games.length, current: _game),
      visual: SizedBox(
        width: cols * (card + gap),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              key: const ValueKey('memory-grid'),
              alignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < _deck.length; i++)
                  _CardView(
                    key: ValueKey('card-$i'),
                    card: _deck[i],
                    size: card,
                    faceUp: _up.contains(i) || _matched.contains(i),
                    matched: _matched.contains(i),
                    highlight: _highlight == i,
                    onTap: () => _tap(i),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              key: const ValueKey('found-pairs'),
              height: 64,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                children: [
                  for (final (a, _) in _found)
                    TenFrame(
                      filled: {for (var i = 0; i < a; i++) i},
                      accent: {for (var i = a; i < 10; i++) i},
                      width: 100,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      controls: SizedBox(
        height: 96,
        child: _pendingMiss
            ? Center(
                child: BigButton(
                  key: const ValueKey('flipback'),
                  onPressed: _flipBack,
                  icon: Icons.flip,
                  label: Fr.memoryFlipBack,
                  color: AppColors.warmSoft,
                  foreground: AppColors.ink,
                  semanticLabel: Fr.memoryFlipBack,
                ),
              )
            : null,
      ),
      action: NextSlot(onPressed: _done ? _next : null),
    );
  }
}

class _CardView extends StatelessWidget {
  const _CardView({
    super.key,
    required this.card,
    required this.size,
    required this.faceUp,
    required this.matched,
    required this.highlight,
    required this.onTap,
  });

  final MemoryCard card;
  final double size;
  final bool faceUp;
  final bool matched;
  final bool highlight;
  final VoidCallback onTap;

  Widget _face() {
    if (card.asDigit) {
      return Text('${card.value}',
          style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1));
    }
    if (card.value <= 6) return DicePattern(value: card.value, size: size * 0.6);
    return TenFrame.sequential(card.value, width: size * 0.8);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: !faceUp,
      label: faceUp ? Fr.memoryCardLabel(card.value, card.asDigit) : Fr.memoryFaceDown,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: motionDuration(context, 200),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: faceUp ? (matched ? AppColors.unit.withValues(alpha: 0.2) : Colors.white) : AppColors.accent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: highlight ? AppColors.warm : (faceUp ? (matched ? AppColors.unit : AppColors.line) : AppColors.accent),
              width: highlight ? 6 : 3,
            ),
          ),
          alignment: Alignment.center,
          child: faceUp
              ? FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.all(8), child: _face()))
              : Icon(Icons.star_rounded, size: 40, color: Colors.white.withValues(alpha: 0.7)),
        ),
      ),
    );
  }
}
