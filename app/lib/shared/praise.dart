import 'dart:math';

enum PraiseStrategy {
  generic,
  countedOn,
  seen,
  doubles,
  filled,
  complement,
  tried,
  retried,
  sceneDone,
  grouped,
  sameCalc,
  readNumber,
  built,
  hid,
  jumped,
  memory,
  hundred,
  broke,
}

/// Generates varied, spoken praise. Templates use `<name>` for the child's first
/// name and `{key}` for arguments. Praise targets the strategy and the attempt,
/// never speed. Nothing here ever says "non", "faux" or "erreur".
class PraiseGenerator {
  PraiseGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  static const templates = <PraiseStrategy, List<String>>{
    PraiseStrategy.generic: [
      'Bravo <name> !',
      'Super <name> !',
      "C'est ça, <name> !",
      'Bien joué <name> !',
      'Très bien <name> !',
      'Tu as trouvé, <name> !',
    ],
    PraiseStrategy.countedOn: [
      'Bravo <name>, tu as compté à partir de {n} !',
      'Super <name>, tu es parti de {n}, sans tout recompter !',
      'Bien joué <name> : tu as continué à partir de {n} !',
    ],
    PraiseStrategy.seen: [
      "Bravo <name>, tu as vu {n} d'un coup d'œil !",
      'Super <name>, tu as reconnu {n} tout de suite !',
      'Bien vu <name> : {n} !',
    ],
    PraiseStrategy.doubles: [
      'Bravo <name>, {n} et {n} font {total} !',
      'Super <name>, tu connais le double de {n} !',
      'Bien joué <name> : {n} et {n}, ça fait {total} !',
    ],
    PraiseStrategy.filled: [
      'Bravo <name>, tu as rempli le cadre !',
      "Super <name>, tu as complété jusqu'à dix !",
      'Bien joué <name>, le cadre est plein !',
    ],
    PraiseStrategy.complement: [
      'Bravo <name>, {a} et {b} font dix !',
      'Super <name>, {a} et {b}, ce sont des amis de dix !',
      'Bien joué <name> : {a} et {b} font dix !',
    ],
    PraiseStrategy.tried: [
      'Merci <name>, on regarde ensemble !',
      "Bonne idée de demander, <name> !",
      "C'est très bien de demander de l'aide, <name> !",
    ],
    PraiseStrategy.retried: [
      'Bravo <name>, tu as réessayé et tu as trouvé !',
      "Super <name>, tu n'as pas lâché !",
      'Bien joué <name>, essayer, ça fait avancer !',
    ],
    PraiseStrategy.grouped: [
      'Bravo <name>, tu as fait des paquets de dix !',
      'Super <name>, dix cubes, un paquet !',
      'Bien joué <name>, tu as bien groupé les cubes !',
    ],
    PraiseStrategy.sameCalc: [
      "Bravo <name>, tu as vu que c'est le même calcul !",
      "Super <name>, c'est le même calcul avec d'autres blocs !",
      'Bien vu <name> : on compte pareil, seule la taille change !',
    ],
    PraiseStrategy.readNumber: [
      'Bravo <name>, tu as bien lu les blocs !',
      'Super <name>, tu as regardé chaque colonne !',
      'Bien joué <name>, tu lis les nombres avec les blocs !',
    ],
    PraiseStrategy.built: [
      'Bravo <name>, tu as construit le bon nombre !',
      'Super <name>, tu as bien rangé chaque colonne !',
      'Bien joué <name>, ton nombre est construit !',
    ],
    PraiseStrategy.hid: [
      'Bravo <name>, tu as trouvé les jetons cachés !',
      'Super <name>, {a} et {b} font dix !',
      'Bien joué <name>, tu as deviné ce qui est caché !',
    ],
    PraiseStrategy.jumped: [
      'Bravo <name>, tu as vu la taille du saut !',
      'Super <name>, un saut de {b} pour aller à dix !',
      'Bien joué <name>, {a} et {b} font dix !',
    ],
    PraiseStrategy.memory: [
      'Bravo <name>, tu as trouvé deux amis de dix !',
      'Super <name>, ces deux cartes font dix !',
      'Bien vu <name>, quelle bonne mémoire !',
    ],
    PraiseStrategy.hundred: [
      'Bravo <name>, avec les dizaines, on compte pareil !',
      'Super <name>, dix dizaines, ça fait cent !',
      'Bien joué <name>, tu as trouvé les amis de cent !',
    ],
    PraiseStrategy.broke: [
      'Bravo <name>, une barre, ce sont dix cubes !',
      'Super <name>, tu sais ce qu\'il y a dans une barre !',
      'Bien joué <name>, tu as retenu : dix cubes !',
    ],
    PraiseStrategy.sceneDone: [
      'Bravo <name>, tu as terminé !',
      'Super <name>, quel beau travail !',
      'Bien joué <name>, tu as bien avancé !',
    ],
  };

  static const calmIntros = [
    'Regardons ensemble.',
    'Je te montre.',
    'Voyons ça ensemble.',
    'Regarde avec moi.',
  ];

  static const retryInvitations = [
    'Tu peux réessayer.',
    'Tu veux essayer encore ?',
    'À toi de rejouer.',
  ];

  /// Substitutes `<name>` (dropping it cleanly when empty) and `{key}` args.
  static String fill(String template, {String? name, Map<String, Object> args = const {}}) {
    final clean = name?.trim() ?? '';
    var text = clean.isEmpty
        ? template.replaceAll(RegExp(r',?\s*<name>'), '')
        : template.replaceAll('<name>', clean);
    args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    return text;
  }

  String praise(PraiseStrategy strategy, {String? name, Map<String, Object> args = const {}}) {
    final list = templates[strategy]!;
    return fill(list[_random.nextInt(list.length)], name: name, args: args);
  }

  String calmIntro() => calmIntros[_random.nextInt(calmIntros.length)];
  String retryInvitation() => retryInvitations[_random.nextInt(retryInvitations.length)];
}
