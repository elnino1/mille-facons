import 'decomposition.dart';
import 'number_words.dart';

/// Every French sentence of the scenes (spoken and written) in one place, to
/// make reviews easy.
///
/// Writing rules:
/// - one action per sentence, the action verb first ("Touche…", "Choisis…");
/// - name what to look at ("les ronds verts", "les doigts repliés");
/// - written caption: about 10 words at most;
/// - the same word for the same thing in every scene (a "boîte", a "cadre",
///   les doigts "levés" / "repliés", "en tout");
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
      'Il y a ${spokenNumber(k)} doigts levés. Choisis combien de doigts sont repliés.';
  static const handsCaption = 'Choisis combien de doigts sont repliés.';
  static String handsExplanation(int k) =>
      'Il y a ${spokenNumber(k)} doigts levés. Les doigts repliés sont en bleu : il y en a ${spokenNumber(10 - k)}.';
  static String handsHint(int k) =>
      'Regarde les doigts repliés, en bleu. Il y en a ${spokenNumber(10 - k)}. '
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
