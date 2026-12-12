import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../math/topics.dart';
import '../shared/rewards.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';
import 'scene_player_screen.dart';

/// The scenes of a topic as a gentle path, with done marks.
class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<RewardsStore>().progress;
    // The first scene not yet done is highlighted as the suggested next step.
    final nextIndex = topic.scenes.indexWhere((s) => !progress.isDone(topic.id, s.id));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Icons.arrow_back,
                    semanticLabel: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 16),
                  Icon(topic.icon, size: 40, color: AppColors.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(topic.title, style: Theme.of(context).textTheme.titleLarge)),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(24),
                    itemCount: topic.scenes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, i) {
                      final scene = topic.scenes[i];
                      final done = progress.isDone(topic.id, scene.id);
                      final suggested = i == nextIndex;
                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        child: InkWell(
                          key: ValueKey('scene-${scene.id}'),
                          borderRadius: BorderRadius.circular(28),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ScenePlayerScreen(topic: topic, scene: scene),
                            ),
                          ),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 88),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: suggested ? AppColors.accent : AppColors.line,
                                width: suggested ? 3 : 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(scene.icon, size: 44, color: AppColors.accent),
                                const SizedBox(width: 20),
                                Expanded(child: Text(scene.title, style: Theme.of(context).textTheme.titleLarge)),
                                if (done)
                                  const Icon(Icons.check_circle, size: 40, color: AppColors.unit, semanticLabel: 'Fait'),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
