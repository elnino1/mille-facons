import 'monster.dart';

/// Monster families planned but not yet unlockable. They only appear as "?"
/// silhouettes on the home screen so the goal (collect them all) is explicit.
const futureMonsterLabels = ['Aquatique', 'Volant', 'Zombie'];

/// Monsters to collect: the drawable families plus the future ones.
int get totalMonsters => MonsterFamily.values.length + futureMonsterLabels.length;

/// "1 / 6"
String goalCount(int found) => '$found / $totalMonsters';

/// Spoken goal: "Tu as trouvé 1 monstre sur 6."
String goalSpoken(int found) =>
    'Tu as trouvé $found monstre${found > 1 ? 's' : ''} sur $totalMonsters.';
