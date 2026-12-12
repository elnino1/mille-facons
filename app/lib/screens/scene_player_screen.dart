import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../math/scenes/scene_base.dart';
import '../math/topics.dart';
import '../shared/monster.dart';
import '../shared/monster_painter.dart';
import '../shared/praise.dart';
import '../shared/rewards.dart';
import '../shared/settings.dart';
import '../shared/speech_service.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';

enum _Stage { playing, end, unlock }

/// Fullscreen scene with a top bar (back, repeat) and the "je ne sais pas"
/// button when the scene asks for it; then an end screen with praise + reward.
class ScenePlayerScreen extends StatefulWidget {
  const ScenePlayerScreen({super.key, required this.topic, required this.scene});
  final Topic topic;
  final SceneDef scene;

  @override
  State<ScenePlayerScreen> createState() => _ScenePlayerScreenState();
}

class _ScenePlayerScreenState extends State<ScenePlayerScreen> {
  late final SpeechService _speech = context.read<SpeechService>();
  late final SceneController _ctrl = SceneController(_speech)..onFinished = _onFinished;
  _Stage _stage = _Stage.playing;
  CompletionResult _result = const CompletionResult();
  bool _busy = false;

  @override
  void dispose() {
    _speech.stop();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onFinished() async {
    if (_busy || _stage != _Stage.playing) return;
    _busy = true;
    final rewards = context.read<RewardsStore>();
    final name = context.read<SettingsStore>().value.name;
    final enabled = context.read<SettingsStore>().value.rewardsEnabled;
    final result = await rewards.completeScene(
      topicId: widget.topic.id,
      sceneId: widget.scene.id,
      accessory: widget.scene.reward,
      topicFamily: widget.topic.unlocks,
    );
    if (!mounted) return;
    setState(() {
      _result = result;
      _stage = _Stage.end;
    });
    _ctrl.setDontKnow(null);
    final praise = PraiseGenerator(Random()).praise(PraiseStrategy.sceneDone, name: name);
    final gift = (enabled && result.newAccessory != null)
        ? ' Tu as gagné : ${result.newAccessory!.label.toLowerCase()}.'
        : '';
    _speech.speak('$praise$gift');
    _busy = false;
  }

  void _afterEnd() {
    final enabled = context.read<SettingsStore>().value.rewardsEnabled;
    if (enabled && _result.newFamily != null) {
      setState(() => _stage = _Stage.unlock);
      _speech.speak('Un nouveau monstre t\'attend : ${_result.newFamily!.spoken}.');
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  RoundIconButton(
                    key: const ValueKey('back'),
                    icon: Icons.arrow_back,
                    semanticLabel: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '${widget.topic.title} · ${widget.scene.title}',
                        key: const ValueKey('scene-title'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                      ),
                    ),
                  ),
                  if (_stage == _Stage.playing)
                    RoundIconButton(
                      key: const ValueKey('repeat'),
                      icon: Icons.volume_up_rounded,
                      semanticLabel: 'Répéter',
                      color: AppColors.accent,
                      iconColor: Colors.white,
                      onPressed: _ctrl.repeat,
                    )
                  else
                    const SizedBox(width: kMinTarget),
                ],
              ),
            ),
            if (_stage == _Stage.playing)
              ListenableBuilder(
                listenable: _ctrl,
                builder: (context, _) => _ctrl.caption.isEmpty
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                        child: Text(
                          _ctrl.caption,
                          key: const ValueKey('caption'),
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: MediaQuery.sizeOf(context).width < 600 ? 24 : 32,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                        ),
                      ),
              ),
            Expanded(child: _body()),
            if (_stage == _Stage.playing)
              ListenableBuilder(
                listenable: _ctrl,
                builder: (context, _) => _ctrl.onDontKnow == null
                    ? const SizedBox(height: 16)
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        child: DontKnowButton(key: const ValueKey('dontknow'), onPressed: _ctrl.onDontKnow!),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    switch (_stage) {
      case _Stage.playing:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: widget.scene.builder(context, _ctrl),
        );
      case _Stage.end:
        return _EndView(result: _result, onContinue: _afterEnd);
      case _Stage.unlock:
        return _UnlockView(family: _result.newFamily!, onDone: () => Navigator.of(context).pop());
    }
  }
}

class _EndView extends StatelessWidget {
  const _EndView({required this.result, required this.onContinue});
  final CompletionResult result;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final rewards = context.watch<RewardsStore>();
    final enabled = context.watch<SettingsStore>().value.rewardsEnabled;
    final gift = enabled ? result.newAccessory : null;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MonsterView(config: rewards.monster, size: 220, accessory: gift),
            const SizedBox(height: 16),
            if (gift != null)
              Text(gift.label, style: Theme.of(context).textTheme.headlineMedium)
            else
              const Icon(Icons.celebration_outlined, size: 56, color: AppColors.warm),
            const SizedBox(height: 24),
            BigButton(
              key: const ValueKey('continue'),
              onPressed: onContinue,
              icon: Icons.check,
              color: AppColors.unit,
              semanticLabel: 'Continuer',
              minSize: 88,
            ),
          ],
        ),
      ),
    );
  }
}

class _UnlockView extends StatelessWidget {
  const _UnlockView({required this.family, required this.onDone});
  final MonsterFamily family;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final rewards = context.watch<RewardsStore>();
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Nouveau monstre !', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            MonsterView(config: rewards.monster.copyWith(family: family, clearAccessory: true), size: 240),
            Text(family.label, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BigButton(
                  key: const ValueKey('use-monster'),
                  onPressed: () {
                    rewards.updateMonster(rewards.monster.copyWith(family: family));
                    onDone();
                  },
                  icon: Icons.pets_outlined,
                  semanticLabel: 'Choisir ce monstre',
                  minSize: 88,
                ),
                const SizedBox(width: 24),
                BigButton(
                  key: const ValueKey('later'),
                  onPressed: onDone,
                  icon: Icons.check,
                  color: AppColors.unit,
                  semanticLabel: 'Continuer',
                  minSize: 88,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
