import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../math/topics.dart';
import '../shared/monster.dart';
import '../shared/monster_goal.dart';
import '../shared/monster_painter.dart';
import '../shared/rewards.dart';
import '../shared/settings.dart';
import '../shared/speech_service.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';
import 'collection_screen.dart';
import 'monster_editor_screen.dart';
import 'settings_screen.dart';
import 'topic_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final rewards = context.watch<RewardsStore>();
    final settings = context.watch<SettingsStore>().value;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 640;
              final monsterSize = (box.maxHeight * 0.3).clamp(120.0, 220.0);
              final tiles = [
                for (final t in topics)
                  _TopicTile(
                    topic: t,
                    done: rewards.progress.doneCountInTopic(t.id),
                    onTap: () => _push(context, TopicScreen(topic: t)),
                  ),
              ];
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight - 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            key: const ValueKey('monster'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _push(context, const MonsterEditorScreen()),
                            child: MonsterView(config: rewards.monster, size: monsterSize),
                          ),
                          if (settings.rewardsEnabled) ...[
                            const SizedBox(height: 8),
                            _GoalRow(
                              found: rewards.progress.unlockedFamilies,
                              base: rewards.monster,
                            ),
                          ],
                          const SizedBox(height: 16),
                          if (wide)
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var i = 0; i < tiles.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 24),
                                    Expanded(child: tiles[i]),
                                  ],
                                ],
                              ),
                            )
                          else
                            Column(
                              children: [
                                for (var i = 0; i < tiles.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 16),
                                  tiles[i],
                                ],
                              ],
                            ),
                          const SizedBox(height: 24),
                          if (settings.rewardsEnabled)
                            BigButton(
                              key: const ValueKey('collection'),
                              onPressed: () => _push(context, const CollectionScreen()),
                              color: AppColors.warmSoft,
                              foreground: AppColors.ink,
                              semanticLabel: 'Ma collection',
                              minSize: 80,
                              child: MonsterView(config: rewards.monster, size: 56),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            Positioned(
              top: 8,
              right: 8,
              child: LongPressGate(
                key: const ValueKey('settings-gate'),
                onCompleted: () => _push(context, const SettingsScreen()),
                child: const Icon(Icons.settings_outlined, size: 26, color: AppColors.inkSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.topic, required this.done, required this.onTap});
  final Topic topic;
  final int done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: topic.title,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        child: InkWell(
          key: ValueKey('topic-${topic.id}'),
          borderRadius: BorderRadius.circular(32),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: AppColors.line, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(topic.icon, size: 72, color: AppColors.accent),
                const SizedBox(height: 12),
                Text(topic.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < topic.scenes.length; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < done ? AppColors.unit : AppColors.line,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The goal made explicit: found monsters in color, the others as grey
/// silhouettes (the future families with a "?"), and a "1 / 6" count.
class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.found, required this.base});
  final Set<MonsterFamily> found;
  final MonsterConfig base;

  @override
  Widget build(BuildContext context) {
    final count = found.length;
    return Semantics(
      label: goalSpoken(count),
      child: GestureDetector(
        key: const ValueKey('goal'),
        behavior: HitTestBehavior.opaque,
        onTap: () => context.read<SpeechService>().speak(goalSpoken(count)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              children: [
                for (final f in MonsterFamily.values)
                  MonsterView(
                    key: ValueKey('goal-${f.name}'),
                    config: base.copyWith(family: f, clearAccessory: true),
                    size: 48,
                    silhouette: !found.contains(f),
                  ),
                for (var i = 0; i < futureMonsterLabels.length; i++)
                  SizedBox(
                    key: ValueKey('goal-future-$i'),
                    width: 48,
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        MonsterView(config: const MonsterConfig(), size: 48, silhouette: true),
                        const Text('?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(goalCount(count),
                key: const ValueKey('goal-count'),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
          ],
        ),
      ),
    );
  }
}
