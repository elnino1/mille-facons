# Questions et tâches

Sans réponse, la proposition indiquée entre crochets est appliquée (elle est marquée
**[proposal]** dans `specs.md`).

## Décisions prises

| # | Sujet | Décision |
|---|---|---|
| 1 | Public | D'abord pour mon enfant, puis pour tous |
| 2 | Validation | Orthophoniste (à confirmer s'il accepte) ; sinon programmes officiels, méthodes Singapour / Montessori, enseignant(e) |
| 3 | Usage | Seul et avec un adulte ; pas d'espace parent, réglages derrière un appui long |
| 4 | Plateformes | iPad, iPhone, Mac, Android, Windows + web, avec Flutter ; tests iPad + Mac + web d'abord |
| 5 | Appareil principal | iPad |
| 6 | Parcours | Choix libre du thème, avec un ordre conseillé |
| 7 | Portée | Base 10 jusqu'à 1000 ; fractions simples + comparaison |
| 8 | Couleurs | Code Montessori (voir `specs.md` §4) |
| 9 | Visuel | Pas de mascotte au début ; visuel doux et épuré, **pas enfantin** (voir tour 3) |
| 10 | Voix | Synthèse vocale |
| 11 | Langue | Français uniquement en v1 |
| 12 | Progrès | Suivi local + répétition espacée (phase 2) |
| 13 | Récompenses | ~~Discrètes~~ → **visibles et motivantes** (voir 22), désactivables pour d'autres enfants |
| 14 | Nom | **Mille Façons** |
| 15 | Diffusion | Web d'abord, stores plus tard ; gratuite et open source |
| 16 | Techno | Flutter (découverte pour moi) ; même techno pour adhd-reader-assistant si possible |
| 17 | Enfant | 10 ans, CM2, niveau maths CE1/CE2 (variable), gros manque de confiance en soi ; même enfant que adhd-reader-assistant (dysphasie) |
| 18 | Prototype | « Voir les quantités » + compléments à 10 |
| 19 | 70 / 90 | Ne pas parler de *septante* / *nonante* |
| 20 | Heure | Lit l'heure digitale, ne comprend pas le mécanisme ni les durées. Aiguilles + ruban 0–24 h, digital à côté ; « 8 h 15 » avant « et quart » ; mode heure réelle plus tard |
| 21 | Style | Neutre, pas enfantin ; aucun niveau scolaire affiché ; chaque séance commence par un succès ; écran « ce que je sais déjà » |
| 22 | Confiance | Perd confiance si corrigé ou pressé ; préfère « je ne sais pas » à l'erreur ; encouragé par les félicitations et les récompenses → « je ne sais pas » devient une vraie réponse qui ouvre une aide ; récompenses visibles, jamais perdues |
| 23 | Inspiration | Aime Anton (web) ; utilise Spotify, YouTube |
| 24 | Durées repères | Récré 15 min, épisode 20 min, trajet école 30 min, journée d'école 8 h |
| 25 | Décimaux / grands nombres | Après la v1 |
| 26 | Récompenses (forme) | Collection d'objets à débloquer + avatar à personnaliser avec des accessoires débloqués ; félicitations précises avec son prénom |
| 27 | Centres d'intérêt | Chats, musique (rap français) ; thème neutre au départ, ses goûts dans l'avatar et la collection |
| 28 | Voix | Il choisit (homme / femme) dans les réglages |
| 29 | Avatar | Monstres générés par le code : un monstre de départ personnalisable (couleur, nombre d'yeux, poils…) ; un nouveau monstre par thème (montagne, dragon, aquatique, volant, zombie…), des accessoires à gagner dans chaque thème |
| 30 | Musique | Compter en rythme sur un beat, après la v1 |

## Questions ouvertes

Aucune.


## Remarques sur l'utilisation

### Web

#### Général

- ajouter une petite musique
- ajouter des sons lors des manipulations
- possibilité de couper les musiques, les sons, les 2
- trouver une petite animation quand on fini un thème

#### Choisi comboen de doigts en tout

- les mains sont inversées par rapport à la main gauche et à la main droite qu'un enfant voit quand il compte

#### Choisi ce qui manque pour faire 10

- je pense qu'on pourrait afficher les cases d'unités pour aider à visualiser

#### Choisi le nombre montré par les blocs

- la distinction centaines, dizaines, unités n'est pas forcéments claire pour l'enfant, peut-être qu'il faudrait présenter ces blocs dans des colonnes avec un titre
- le nombre de dizaines n'est pas facile à compter du fait de la largeur trop réduite
- sous chaque colonne une case pourrai permettre d'afficher la valeur comptée
- en cliquant sur le bloc, il pourrait changer de teinte pour indiquer qu'il est compté et incrémenter la valeur de la colonne
- évidemment cela rend la question de l'exercice trop facile à répondre, peut-être qu'il faudrait changer quelque chose
- la voix pourrait dire, une fois tous les blocs comptés, 2 centaines + 3 dizaines + 7 unités font 237

#### Casse la barre

- de la même manière il faudrait afficher centaine/dizaine/centaine
- quand on clique sur un élément pour le compter, changer de teinte et incrémenter un compteur
- quand on regroupe les 10 unités en une dizaine, il faudrait garder le visuel des 10 unités de base et montrer, par une animation, qu'elles se regroupent en une dizaine
- pour une centaine c'est dix dizaines j'aimerais qu'on puisse continuer à casser les dizaines

## Tâches pour moi
- [X] Répondre aux questions des tours 1 et 2.
- [X] Relever le code couleur et le vocabulaire utilisés à l'école de l'enfant.
- [X] Répondre aux questions du tour 3.
- [X] Répondre aux questions du tour 4.
- [X] Installer Flutter.
- [X] Créer le dépôt GitHub `mille-facons`.
- [ ] Installer CocoaPods (`brew install cocoapods`) : nécessaire pour compiler sur Mac et iPad
      (le plugin de voix `flutter_tts` en dépend).
- [ ] Tester le prototype (`cd app && flutter run -d chrome`, puis `-d macos`) : voix
      française homme / femme, vitesse, prononciation des nombres, lisibilité des
      représentations, monstres.
- [ ] Faire tester les deux thèmes à l'enfant et noter ses réactions (ce qui l'aide,
      ce qui le bloque, ce qui le motive).
- [ ] Envoyer `questions-orthophoniste.md` à l'orthophoniste et lui demander s'il accepte
      de relire les représentations (`specs.md` §4–5).
- [ ] Observer quelle représentation l'enfant comprend le mieux (doigts, objets, droite
      numérique…) pour choisir celle mise en avant par défaut.
- [ ] Avant toute diffusion publique : demander à l'auteur de « Les (bonnes) notes de JR »
      (bonnesnotes.jejoueenclasse.fr) l'autorisation d'utiliser les dessins de mains de
      l'affiche 1-10, ou les remplacer (photos de mains, pictogrammes sous licence libre).
- [ ] Vérifier que « Mille Façons » est libre (App Store, Google Play, nom de domaine).
