import 'decomposition.dart';
import 'number_words.dart';

/// Every French sentence of the scenes (spoken and written) in one place, to
/// make reviews easy.
///
/// Writing rules:
/// - one action per sentence, the action verb first ("Touche…", "Choisis…");
/// - name what to look at ("les ronds verts", "les doigts pâles");
/// - written caption: about 10 words at most;
/// - the same word for the same thing in every scene (a "boîte", a "cadre",
///   les doigts "levés" / "pâles", "en tout");
/// - never "non", "faux", "erreur"; no technical word without its picture.
class Fr {
  Fr._();

  // Buttons and labels shared by the scenes.
  static const next = 'Suite';
  static const done = 'Terminé';
  static const dontKnow = 'Je ne sais pas';
  static const repeat = 'Répéter';
  static const back = 'Retour';
  static const plus = 'Plus';
  static const minus = 'Moins';
  static const seeAgain = 'Revoir';

  // Scene "Plusieurs façons".
  static const linkedSpoken = 'Touche plus ou moins. Le nombre change partout.';
  static const linkedCaption = 'Touche + ou − pour changer le nombre.';

  // Scene "Je vois".
  static const seeSpoken = 'Regarde les ronds verts. Choisis combien il y en a.';
  static const seeCaption = 'Choisis combien il y a de ronds verts.';
  static String seeExplanation(int v) => 'Regarde les ronds : ${decompositionSpoken(v)}.';
  static String seeHint(int v) => '${decompositionSpoken(v)}.';

  // Scene "Compter à partir de".
  static String countOnSpoken(int box) =>
      'La boîte contient ${spokenNumber(box)}. Touche chaque jeton : on part de ${spokenNumber(box)}.';
  static String countOnCaption(int box) => 'Touche chaque jeton. On part de $box.';
  static const countOnQuestionSpoken = 'Choisis combien il y a de jetons en tout.';
  static const countOnQuestionCaption = 'Choisis le nombre de jetons en tout.';
  static String countOnHint(int box, String counting, int total) =>
      'La boîte reste fermée : il y a ${spokenNumber(box)}. Ensuite : $counting. '
      'Ça fait ${spokenNumber(total)}.';
  static String countOnRetry(int box, String counting) =>
      'La boîte reste fermée : il y a ${spokenNumber(box)}. On continue : $counting.';
  static String countOnSolved(int box, int loose, int total) =>
      '${spokenNumber(box)} et ${spokenNumber(loose)} font ${spokenNumber(total)}.';

  // Scene "Doubles".
  static const doublesSpoken = 'Regarde les deux mains. Choisis combien de doigts il y a en tout.';
  static const doublesCaption = 'Choisis combien de doigts en tout.';
  static String doublesExplanation(int n) =>
      'Il y a ${spokenNumber(n)} doigts levés sur chaque main. Ça fait ${spokenNumber(2 * n)}.';
  static String doublesHint(int n) =>
      '${spokenNumber(n)} sur une main, ${spokenNumber(n)} sur l\'autre. Ensemble : ${spokenNumber(2 * n)}.';

  // Scene "Remplis le cadre".
  static String fillSpoken(int k) =>
      'Il y a déjà ${spokenNumber(k)} ronds verts. Touche les cases vides pour arriver à dix.';
  static const fillCaption = 'Touche les cases vides pour arriver à 10.';
  static String fillHint(int missing) =>
      'Regarde les cases vides. Il en manque ${spokenNumber(missing)}. Touche-les.';
  static String fillFacts(int k) => '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.';
  static String fillMissing(int n) => 'il en manque $n';
  static String fillDone(int k) => '$k et ${10 - k} font 10';

  // Scene "Deux mains".
  static String handsSpoken(int k) =>
      'Il y a ${spokenNumber(k)} doigts levés. Choisis combien de doigts manquent pour faire dix.';
  static const handsCaption = 'Choisis combien de doigts manquent pour faire 10.';
  static String handsExplanation(int k) =>
      'Il y a ${spokenNumber(k)} doigts levés. Les doigts pâles sont ceux qui manquent : il y en a ${spokenNumber(10 - k)}.';
  static String handsHint(int k) =>
      'Regarde les doigts pâles : ce sont ceux qui manquent. Compte-les. '
      '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.';

  // Scene "Les amis de 10".
  static const friendsSpoken = 'Regarde la barre. Choisis ce qui manque pour faire dix.';
  static const friendsCaption = 'Choisis ce qui manque pour faire 10.';
  static String friendsExplanation(int k) =>
      'Dix, c\'est ${spokenNumber(k)} et ${spokenNumber(10 - k)}. Les cases orange sont ce qui manque.';
  static String friendsHint(int k) =>
      'Regarde le cadre : ${spokenNumber(k)} cases sont pleines. Il en manque ${spokenNumber(10 - k)}. '
      '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.';
  static String friendsSolved(int k) => '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.';
  static String friendsAllSpoken() {
    final pairs = [for (var a = 1; a <= 9; a++) '${spokenNumber(a)} et ${spokenNumber(10 - a)}'];
    return 'Voici tous les amis de dix. ${pairs.join(', ')}. Ensemble, ils font toujours dix.';
  }

  static const friendsAllCaption = 'Regarde les amis de 10.';

  // Topic "Unités, dizaines, centaines": helpers.
  static String _plural(int n, String one, String many) => '${spokenNumber(n)} ${n > 1 ? many : one}';
  static String cubes(int n) => _plural(n, 'cube', 'cubes');
  static String _pluralF(int n, String one, String many) => n == 1 ? 'une $one' : '${spokenNumber(n)} $many';
  static String tensOf(int n) => _pluralF(n, 'dizaine', 'dizaines');
  static String hundredsOf(int n) => _pluralF(n, 'centaine', 'centaines');
  static String unitsOf(int n) => _pluralF(n, 'unité', 'unités');
  static const placeWords = ['unités', 'dizaines', 'centaines'];

  /// "deux centaines, quatre dizaines et trois unités" (zeros are said).
  static String placesSpoken(int h, int t, int u, {bool withHundreds = true}) {
    final parts = [
      if (withHundreds) hundredsOf(h),
      tensOf(t),
      unitsOf(u),
    ];
    return parts.length == 2 ? '${parts[0]} et ${parts[1]}' : '${parts.sublist(0, parts.length - 1).join(', ')} et ${parts.last}';
  }

  /// "deux centaines plus trois dizaines plus sept unités, ça fait deux cent trente sept"
  /// (zero places are left out).
  static String placeSumSpoken(int h, int t, int u) {
    final parts = [
      if (h > 0) hundredsOf(h),
      if (t > 0) tensOf(t),
      if (u > 0) unitsOf(u),
    ];
    return '${parts.join(' plus ')}, ça fait ${spokenNumber(h * 100 + t * 10 + u)}.';
  }

  // Scene "Paquets de 10".
  static const packSpoken = 'Touche dix cubes. Ils vont faire un paquet de dix.';
  static const packCaption = 'Touche 10 cubes pour faire un paquet.';
  static const packMerged = 'Un paquet de dix !';
  static const packHint = 'Regarde les cubes qui brillent. Touche-les : ça fait dix.';
  static String packDone(int tens, int units) =>
      '${_plural(tens, 'paquet', 'paquets')} de dix et ${spokenNumber(units)} tout seul${units > 1 ? 's' : ''} : '
      'ça fait ${spokenNumber(tens * 10 + units)}.';
  static String packDoneCaption(int tens, int units) =>
      '$tens paquet${tens > 1 ? 's' : ''} de 10 et $units tout seul${units > 1 ? 's' : ''} : ${tens * 10 + units}';

  // Scene "Casse la barre".
  static const breakRodSpoken = 'Touche la barre. Regarde ce qui se passe.';
  static const breakRodCaption = 'Touche la barre pour la casser.';
  static const breakRodDone = 'Une dizaine, c\'est dix unités. C\'est pareil.';
  static const breakRodDoneCaption = 'Une dizaine = 10 unités. C\'est pareil.';
  static const breakFlatSpoken = 'Maintenant, touche la plaque. Elle se casse en barres.';
  static const breakFlatCaption = 'Touche la plaque pour la casser.';
  static const breakFlatDone = 'Une centaine, c\'est dix dizaines. C\'est pareil.';
  static const breakFlatDoneCaption = 'Une centaine = 10 dizaines. C\'est pareil.';
  static const breakMoreSpoken = 'Tu peux aussi casser une barre.';
  static const breakMoreCaption = 'Touche une barre pour la casser.';
  static const regroup = 'Regrouper';
  static const breakQuestionSpoken = 'Choisis combien il y a de cubes dans une barre.';
  static const breakQuestionCaption = 'Combien de cubes dans une barre ?';
  static const breakQuestionExplanation = 'Regarde la barre cassée : il y a dix cubes.';
  static const breakQuestionHint = 'Compte les cubes de la barre : un, deux, trois, quatre, cinq, six, sept, huit, neuf, dix.';
  static const breakQuestionSolved = 'Une barre, c\'est dix cubes.';

  // Scene "De plus en plus grand".
  static const zoomTimes10 = '×10';
  static const zoomStartSpoken = 'Voici un cube. C\'est une unité. Touche fois dix pour voir plus grand.';
  static const zoomStartCaption = 'Touche ×10 pour voir plus grand.';
  static const zoomWords = ['unité', 'dizaine', 'centaine', 'millier'];
  static const zoomEveryday = ['un petit cube', 'un paquet de 10', 'une plaque de 100', 'un gros cube de 1000'];
  static const zoomCounts = [1, 10, 100, 1000];
  static const zoomSpoken = [
    'Voici un cube. C\'est une unité.',
    'Dix cubes ensemble font une barre. C\'est une dizaine : un paquet de dix.',
    'Dix barres ensemble font une plaque. C\'est une centaine : une plaque de cent.',
    'Dix plaques ensemble font un gros cube. C\'est un millier : un gros cube de mille.',
  ];
  static const zoomCaptions = [
    'Une unité : un petit cube.',
    'Une dizaine : un paquet de 10.',
    'Une centaine : une plaque de 100.',
    'Un millier : un gros cube de 1000.',
  ];
  static const zoomRecapSpoken = 'Un, dix, cent, mille. Chaque fois, c\'est dix fois plus grand.';
  static const zoomRecapCaption = 'Chaque fois, dix fois plus grand.';

  // Scene "Change d'unité".
  static String changeUnitIntro(int a, int b, int line) {
    final sum = a + b;
    final start = line == 0
        ? '${cubes(a)} plus ${cubes(b)}, ça fait ${cubes(sum)}. Maintenant les barres : ${tensOf(a)} plus ${tensOf(b)}.'
        : 'Maintenant les plaques : ${hundredsOf(a)} plus ${hundredsOf(b)}.';
    return '${start[0].toUpperCase()}${start.substring(1)} Choisis combien ça fait.';
  }

  static String changeUnitCaption(int line) =>
      line == 0 ? 'Choisis combien font les barres.' : 'Choisis combien font les plaques.';
  static String changeUnitExplanation(int a, int b, int line) {
    final word = line == 0 ? 'dizaines' : 'centaines';
    return 'Compte les ${line == 0 ? 'barres' : 'plaques'} comme les cubes : ${spokenNumber(a + b)} $word. '
        'Une ${line == 0 ? 'dizaine' : 'centaine'}, c\'est ${line == 0 ? 'dix' : 'cent'}.';
  }

  static String changeUnitHint(int a, int b, int line) {
    final one = line == 0 ? 'dizaine' : 'centaine';
    final m = line == 0 ? 10 : 100;
    final count = [for (var i = 1; i <= a + b; i++) i == 1 ? 'une $one' : '${spokenNumber(i)} ${one}s'].join(', ');
    return 'Compte : $count. Ça fait ${spokenNumber((a + b) * m)}.';
  }

  static String changeUnitSolved(int a, int b, int line) {
    final m = line == 0 ? 10 : 100;
    return '${spokenNumber(a * m)} plus ${spokenNumber(b * m)} font ${spokenNumber((a + b) * m)}.';
  }

  // Scene "Lis le nombre".
  static const readSpoken = 'Touche chaque bloc pour le compter. Puis choisis le nombre.';
  static const readCaption = 'Compte les blocs, puis choisis le nombre.';
  static String readExplanation(int h, int t, int u) =>
      'Compte les blocs : ${placesSpoken(h, t, u, withHundreds: h > 0)}.';
  static String readHint(int h, int t, int u, int n) => '${readExplanation(h, t, u)} Ça fait ${spokenNumber(n)}.';
  static String readSolved(int n) => 'Ça s\'écrit $n : ${spokenNumber(n)}.';

  // Scene "Construis le nombre".
  static String buildSpoken(int n) => 'Construis ${spokenNumber(n)}. Utilise les boutons plus et moins.';
  static String buildCaption(int n) => 'Construis $n avec les boutons.';
  static const buildCubesMerged = 'Dix cubes font une barre !';
  static const buildRodsMerged = 'Dix barres font une plaque !';
  static const buildValidate = 'Valider';
  static const buildCompareCaption = 'Compare chaque colonne.';
  static const buildDontKnowCaption = 'Fais comme dans le tableau.';
  static const buildTargetLabel = 'Le nombre à construire';
  static String buildPlusLabel(String shape) => 'Ajouter : $shape';
  static String buildMinusLabel(String shape) => 'Enlever : $shape';
  static const buildShapes = ['cube', 'barre', 'plaque'];

  /// Column-by-column comparison, calm and without any judgement.
  static String buildCompare(int target, int h, int t, int u) {
    final goal = (h: target ~/ 100, t: (target ~/ 10) % 10, u: target % 10);
    final parts = <String>[];
    void column(String name, int want, int have) {
      parts.add(want == have
          ? 'Les $name sont bonnes.'
          : '${name[0].toUpperCase()}${name.substring(1)} : il en faut ${spokenNumber(want)}, il y en a ${spokenNumber(have)}.');
    }

    if (goal.h > 0 || h > 0) column('centaines', goal.h, h);
    column('dizaines', goal.t, t);
    column('unités', goal.u, u);
    return 'Regardons colonne par colonne. ${parts.join(' ')} Change les blocs, puis touche valider.';
  }

  static String buildDontKnow(int target) {
    final d = (h: target ~/ 100, t: (target ~/ 10) % 10, u: target % 10);
    return 'Regarde le tableau : ${placesSpoken(d.h, d.t, d.u, withHundreds: d.h > 0)}. Fais pareil avec les boutons.';
  }

  static String buildSolved(int n) => 'C\'est ${spokenNumber(n)}, exactement.';

  // Scene "Cache-cache".
  static String hideSpoken(int visible) =>
      'Le monstre cache des jetons sous la couverture. On en voit ${spokenNumber(visible)}. '
      'Choisis combien de jetons sont cachés.';
  static const hideCaption = 'Choisis combien de jetons sont cachés.';
  static String hideExplanation(int visible) =>
      'On voit ${spokenNumber(visible)} jetons. Avec les jetons cachés, il y en a dix en tout.';
  static String hideHint(int visible) =>
      'La couverture se lève. On voit ${spokenNumber(visible)} jetons, et ${spokenNumber(10 - visible)} sont cachés. '
      '${spokenNumber(visible)} et ${spokenNumber(10 - visible)} font dix.';
  static String hideSolved(int visible) =>
      'La couverture se lève. ${spokenNumber(visible)} et ${spokenNumber(10 - visible)} font dix.';

  // Scene "Le saut jusqu'à 10".
  static String jumpSpoken(int k) =>
      'Le monstre est sur ${spokenNumber(k)}. Choisis la taille du saut jusqu\'à dix.';
  static const jumpCaption = 'Choisis la taille du saut jusqu\'à 10.';
  static String jumpExplanation(int k) =>
      'Regarde la droite : de ${spokenNumber(k)} à dix, il y a ${spokenNumber(10 - k)} pas.';
  static const jumpHint = 'Faisons des petits sauts de un, jusqu\'à dix.';
  static List<String> jumpHops(int k) => [for (var i = 1; i <= 10 - k; i++) spokenNumber(i)];
  static String jumpSolved(int k) =>
      'Un saut de ${spokenNumber(10 - k)}. ${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.';

  // Scene "Memory des amis de 10".
  static const memorySpoken = 'Retourne deux cartes. Cherche deux amis qui font dix.';
  static const memoryCaption = 'Retourne 2 cartes qui font 10.';
  static String memoryFound(int a, int b) => '${spokenNumber(a)} et ${spokenNumber(b)} font dix.';
  static const memoryMissSpoken = 'Ces deux cartes ne font pas dix. Touche le bouton pour les retourner.';
  static const memoryMissCaption = 'Touche le bouton pour les retourner.';
  static const memoryFlipBack = 'Retourner';
  static String memoryHint(int v) => 'Cherche l\'ami de ${spokenNumber(v)}. Je le fais briller.';
  static const memoryDone = 'Tu as trouvé tous les amis de dix.';
  static String memoryCardLabel(int value, bool digit) => digit ? '$value' : 'Constellation de $value';
  static const memoryFaceDown = 'Carte cachée';

  // Scene "Les amis de 100".
  static String hundredSpoken(int a) =>
      '${spokenNumber(a)} et ${spokenNumber(10 - a)} font dix. '
      'Maintenant avec les barres : ${spokenNumber(a * 10)} plus ${spokenNumber((10 - a) * 10)}. Choisis combien ça fait.';
  static const hundredCaption = 'Choisis combien font les barres ensemble.';
  static String hundredExplanation(int a) =>
      'Compte les barres : ${tensOf(a)} et ${tensOf(10 - a)}, ça fait dix dizaines.';
  static String hundredHint(int a) =>
      '${tensOf(a)} et ${tensOf(10 - a)}, ça fait dix dizaines. Dix dizaines, c\'est cent.';
  static String hundredSolved(int a) =>
      '${spokenNumber(a * 10)} et ${spokenNumber((10 - a) * 10)} font cent.';

  // Topic completion.
  static String topicDoneTitle(String name) => name.isEmpty ? 'Bravo !' : 'Bravo $name !';
  static String topicDoneLand(String land) => 'Tu as terminé le pays $land !';
  static String topicDoneSpoken(String name, String land) =>
      '${name.isEmpty ? 'Bravo' : 'Bravo $name'}, tu as terminé le pays $land !';

  // Introduction and goal.
  static String monstersToFind(int total) => '$total monstres à retrouver';
  static String monstersFoundLabel(int found, int total) => 'Monstres retrouvés : $found / $total';
  static String monstersFoundSpoken(int found, int total) =>
      'Tu as retrouvé $found monstre${found > 1 ? 's' : ''} sur $total.';
  static String introGreeting(String name) => name.isEmpty ? 'Bonjour !' : 'Bonjour $name !';
  static String introHello(String name) =>
      '${introGreeting(name)} Je suis le monstre rond. Mes amis se sont cachés.';
  static const introHelloCaption = 'Mes amis monstres se sont cachés.';
  static const introLands = 'Chaque thème est un pays. Un monstre se cache dans chaque pays.';
  static const introLandsCaption = 'Un monstre se cache dans chaque thème.';
  static String introGoal(int total) =>
      'Ton but : retrouver les ${spokenNumber(total)} monstres. On y va ?';
  static const introGoalLabel = 'C\'est parti';
}
