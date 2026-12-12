import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../shared/monster.dart';
import '../shared/monster_painter.dart';
import '../shared/rewards.dart';
import '../shared/ui/app_theme.dart';
import '../shared/ui/widgets.dart';

/// Change body color, number of eyes, fur, family and accessory at any time.
class MonsterEditorScreen extends StatelessWidget {
  const MonsterEditorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rewards = context.watch<RewardsStore>();
    final monster = rewards.monster;
    final progress = rewards.progress;
    void set(MonsterConfig c) => rewards.updateMonster(c);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  RoundIconButton(
                    key: const ValueKey('editor-back'),
                    icon: Icons.arrow_back,
                    semanticLabel: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final preview = MonsterView(config: monster, size: box.maxWidth >= 800 ? 320 : 220);
                final controls = Column(
                  children: [
                        _Row(icon: Icons.palette_outlined, children: [
                          for (var i = 0; i < monsterColors.length; i++)
                            _Chip(
                              key: ValueKey('color-$i'),
                              selected: monster.colorIndex == i,
                              semanticLabel: 'Couleur ${i + 1}',
                              onTap: () => set(rewards.monster.copyWith(colorIndex: i)),
                              child: CircleAvatar(radius: 22, backgroundColor: monsterColors[i]),
                            ),
                        ]),
                        _Row(icon: Icons.visibility_outlined, children: [
                          for (var n = minEyes; n <= maxEyes; n++)
                            _Chip(
                              key: ValueKey('eyes-$n'),
                              selected: monster.eyes == n,
                              semanticLabel: '$n yeux',
                              onTap: () => set(rewards.monster.copyWith(eyes: n)),
                              child: Text('$n', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
                            ),
                        ]),
                        _Row(icon: Icons.grass_outlined, children: [
                          for (final f in Fur.values)
                            _Chip(
                              key: ValueKey('fur-${f.name}'),
                              selected: monster.fur == f,
                              semanticLabel: f.label,
                              wide: true,
                              onTap: () => set(rewards.monster.copyWith(fur: f)),
                              child: Text(f.label, style: const TextStyle(fontSize: 20)),
                            ),
                        ]),
                        _Row(icon: Icons.pets_outlined, children: [
                          for (final f in MonsterFamily.values)
                            _Chip(
                              key: ValueKey('family-${f.name}'),
                              selected: monster.family == f,
                              enabled: progress.unlockedFamilies.contains(f),
                              semanticLabel: f.label,
                              onTap: () => set(rewards.monster.copyWith(family: f)),
                              child: progress.unlockedFamilies.contains(f)
                                  ? MonsterView(config: monster.copyWith(family: f, clearAccessory: true), size: 48)
                                  : const Icon(Icons.lock_outline, color: AppColors.inkSoft),
                            ),
                        ]),
                        _Row(icon: Icons.star_outline_rounded, children: [
                          _Chip(
                            key: const ValueKey('accessory-none'),
                            selected: monster.accessory == null,
                            semanticLabel: 'Aucun accessoire',
                            onTap: () => set(rewards.monster.copyWith(clearAccessory: true)),
                            child: const Icon(Icons.block, color: AppColors.inkSoft),
                          ),
                          for (final a in progress.accessories)
                            _Chip(
                              key: ValueKey('accessory-${a.name}'),
                              selected: monster.accessory == a,
                              semanticLabel: a.label,
                              onTap: () => set(rewards.monster.copyWith(accessory: a)),
                              child: MonsterView(config: monster.copyWith(clearAccessory: true), size: 48, accessory: a),
                            ),
                        ]),
                  ],
                );
                if (box.maxWidth >= 800) {
                  return Row(
                    children: [
                      Expanded(child: Center(child: preview)),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(8, 0, 32, 24),
                          child: controls,
                        ),
                      ),
                    ],
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(children: [preview, const SizedBox(height: 16), controls]),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.children});
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 36, color: AppColors.inkSoft),
          const SizedBox(width: 16),
          Expanded(child: Wrap(spacing: 12, runSpacing: 12, children: children)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.child,
    required this.selected,
    required this.onTap,
    required this.semanticLabel,
    this.enabled = true,
    this.wide = false,
  });

  final Widget child;
  final bool selected;
  final bool enabled;
  final bool wide;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: enabled ? onTap : null,
          child: Container(
            constraints: BoxConstraints(minWidth: wide ? 96 : kMinTarget, minHeight: kMinTarget),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 3 : 2),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Opacity(opacity: enabled ? 1 : 0.5, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
