import 'package:material_ui/material_ui.dart';

import '../monster.dart';
import '../monster_goal.dart';
import '../monster_painter.dart';
import 'app_theme.dart';
import 'pop_in.dart';

/// All the monsters to find: those in [found] in color, the others as grey
/// silhouettes (the future families with a "?"). With [pop] the silhouettes
/// pop in one after the other (instantly when reduced motion is on).
class MonsterLineup extends StatelessWidget {
  const MonsterLineup({
    super.key,
    required this.found,
    required this.base,
    this.size = 48,
    this.pop = false,
  });

  final Set<MonsterFamily> found;
  final MonsterConfig base;
  final double size;
  final bool pop;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      for (final f in MonsterFamily.values)
        MonsterView(
          key: ValueKey('goal-${f.name}'),
          config: base.copyWith(family: f, clearAccessory: true),
          size: size,
          silhouette: !found.contains(f),
        ),
      for (var i = 0; i < futureMonsterLabels.length; i++)
        SizedBox(
          key: ValueKey('goal-future-$i'),
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              MonsterView(config: const MonsterConfig(), size: size, silhouette: true),
              Text('?',
                  style: TextStyle(fontSize: size * 0.46, fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
            ],
          ),
        ),
    ];
    if (pop) return PopIn(spacing: size * 0.15, runSpacing: size * 0.15, children: items);
    return Wrap(alignment: WrapAlignment.center, spacing: 6, children: items);
  }
}
