import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../shared/monster.dart';
import '../shared/monster_painter.dart';
import '../shared/rewards.dart';
import '../shared/speech_service.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';

/// Earned items (and greyed future ones). Tapping an earned accessory wears it.
class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rewards = context.watch<RewardsStore>();
    final progress = rewards.progress;
    final base = rewards.monster.copyWith(clearAccessory: true);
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
                  Text('Ma collection', style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 20,
                          runSpacing: 20,
                          children: [
                            for (final f in MonsterFamily.values)
                              _Tile(
                                key: ValueKey('family-${f.name}'),
                                label: f.label,
                                owned: progress.unlockedFamilies.contains(f),
                                selected: rewards.monster.family == f,
                                preview: (owned) => MonsterView(
                                  config: base.copyWith(family: f),
                                  size: 120,
                                  silhouette: !owned,
                                ),
                                onTap: () => rewards.updateMonster(rewards.monster.copyWith(family: f)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        Wrap(
                          spacing: 20,
                          runSpacing: 20,
                          children: [
                            for (final a in Accessory.values)
                              _Tile(
                                key: ValueKey('accessory-${a.name}'),
                                label: a.label,
                                owned: progress.accessories.contains(a),
                                selected: rewards.monster.accessory == a,
                                preview: (owned) {
                                  final m = MonsterView(config: base, size: 120, accessory: a);
                                  return owned ? m : greyedOut(m);
                                },
                                onTap: () {
                                  final worn = rewards.monster.accessory == a;
                                  rewards.updateMonster(worn
                                      ? rewards.monster.copyWith(clearAccessory: true)
                                      : rewards.monster.copyWith(accessory: a));
                                  if (!worn) context.read<SpeechService>().speak(a.label);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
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

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.owned,
    required this.selected,
    required this.preview,
    required this.onTap,
  });

  final String label;
  final bool owned;
  final bool selected;
  final Widget Function(bool owned) preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: owned,
      label: owned ? label : '$label, pas encore gagné',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: owned ? onTap : null,
          child: Container(
            width: 160,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 3 : 2),
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    preview(owned),
                    if (!owned) const Icon(Icons.lock_outline, size: 32, color: AppColors.inkSoft),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: owned ? AppColors.ink : AppColors.inkSoft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
