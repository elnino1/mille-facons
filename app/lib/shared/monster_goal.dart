import '../math/texts_fr.dart';
import 'monster.dart';

/// Monster families planned but not yet unlockable. They only appear as "?"
/// silhouettes on the home screen so the goal (collect them all) is explicit.
const futureMonsterLabels = ['Aquatique', 'Volant', 'Zombie'];

/// Monsters to collect: the drawable families plus the future ones.
int get totalMonsters => MonsterFamily.values.length + futureMonsterLabels.length;

/// Written goal: "Monstres retrouvés : 1 / 6".
String goalLabel(int found) => Fr.monstersFoundLabel(found, totalMonsters);

/// Spoken goal: "Tu as retrouvé 1 monstre sur 6."
String goalSpoken(int found) => Fr.monstersFoundSpoken(found, totalMonsters);
