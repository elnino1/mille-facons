# Mille Façons — Specification (draft v0.2)

> App name: **Mille Façons** (decided; availability on stores / domain to be checked).
> Folder name: `dyscalculie-assistant`.
> Status: draft for discussion. Items tagged **[proposal]** are suggestions not yet validated
> by the user; they are to be accepted, postponed or dropped. Open questions are tracked in
> `todos.md`.

## 1. Purpose

A multi-platform app that helps children with dyscalculia (or simply struggling with
numbers) **understand the meaning** of basic number concepts, through highly visual,
manipulable explanations, each concept being shown under several representations so that
the child can rely on the one that speaks to them most.

- **Phase 1 — Explore**: interactive explanations of the core concepts (no grading).
- **Phase 2 — Practice**: exercises on each concept.

Guiding principles:

- **Meaning before procedure**: the app shows *why*, not only *how*. No rote rules without
  a visual model behind them.
- **Several representations, linked together** **[proposal]**: every quantity is shown at
  the same time as objects, a pattern, a ten-frame, fingers, a position on the number line,
  digits, a word and a spoken voice. Acting on one representation updates all the others
  (based on Dehaene's *triple code* model: quantity / spoken word / Arabic digits — the
  links between them are what is weak in dyscalculia).
- **Concrete → Pictorial → Abstract** **[proposal]**: each concept starts with
  manipulation, then a drawing, and only then symbols (Singapore method / CPA, close to
  Montessori and MHM).
- **Confidence first**: no timer, no red "wrong" marks, no score shown as a judgement.
  Mistakes are answered with a visual explanation, never with a penalty. "I don't know" is
  always a valid answer, and trying is praised more than succeeding.
- **Low cognitive load**: one idea per screen, few buttons, large touch targets, calm
  visuals, animations that explain rather than decorate. Every effect can be switched off.
- **No reading required, but text as a reminder**: every instruction is spoken aloud, and
  also shown as a short written reminder (one line) so the child can re-read it after the
  voice; the topic and exercise names are always visible. Icons over text for buttons.
- **Plain words** (the child has dysphasia): short sentences, everyday words. A technical
  word (*dizaine*, *soustraction*, *numérateur*, *et quart*…) is never used alone: it is
  always introduced with a picture, a voice and an everyday equivalent, and the same word
  is always used for the same thing.
- **Short sessions**: 5–15 minutes.
- **Private by design**: offline, no account, no tracking, no ads.
- **French first**: French number words and school conventions (e.g. *dizaines/unités*,
  French irregular numbers *soixante-dix, quatre-vingts*). Other languages out of scope for v1.

## 2. Users

| User | Needs |
|---|---|
| Child, 6–10 years (CP to CM2) | Understand, manipulate, succeed, never feel judged |
| Parent | Uses the app alone or together with the child; tunes a few settings |
| Speech therapist | Validate representations and progression — *to be confirmed (may decline)* |

Audience: first the user's own child, then all children (public release later).
The child uses the app alone or with an adult. No dedicated parent area in v1: settings sit
behind a discreet button protected by a long press **[proposal]**.

### 2.1 First user's profile and what it implies

Observed by the parent (2026-12). The child is **10 years old, in CM2, with a math level
around CE1/CE2** (variable; can succeed with help) and a **strong lack of self-confidence**.

| Observation | Design response |
|---|---|
| 10 years old working on CE1/CE2 notions; low self-confidence | Neutral, non-childish visual style and voice; **no school level ever shown** (no "CP", "CE1"); every session starts with something already mastered; a "what I already know" screen shows progress without grades **[proposal]** |
| Does not "see" 4 without counting | Subitizing scenes: structured patterns (dice, ten-frame, fingers), shown briefly then kept on screen (§5.0) |
| Counts from 1 on fingers (5 + 2 → 1, 2, 3…7) | Counting-on scenes: the first collection is hidden in a box labelled "5", counting starts from it (§5.0, §5.4) |
| Knows number bonds to 10 and doubles, but not automatically | Bonds and doubles always shown as a pattern (ten-frame, two hands); short, untimed recall games with spaced repetition (§6) |
| Strong difficulty with subtraction | Subtraction shown in several ways (take away, distance, missing part), always linked to addition through a part–whole bar (§5.5) |
| Stuck on 70 and 90 | French number names decomposed visually: *soixante-dix* = 60 + 10 (§5.3) |
| Does not transfer from units to tens (1 + 1 = 2 but 10 + 10 = ?) | "Change the unit" scenes: same calculation with cubes, then rods, then hundreds (§5.1, §5.4) |
| Dysphasia: technical vocabulary is a barrier | "Plain words" principle (§1) |
| Loses confidence when corrected or rushed | No timer anywhere; never "wrong": a mistake triggers a visual explanation on the representation, not a correction |
| Prefers saying "I don't know" to trying and being wrong | "Je ne sais pas" is a first-class, always-visible answer: it opens a progressive visual hint, never counts as a failure. Low-stakes formats: "show me roughly", choose between 2, estimate then check. Trying is praised, whatever the result |
| Encouraged by congratulations and rewards | Rewards are a real motivator (not just discreet): specific praise of the strategy used ("tu as compté à partir de 5 !"), a visible collection / unlockables. Rewards are only gained, never lost (no streak to break, no lives) |
| Enjoys the educational web app *Anton*; uses Spotify, YouTube | Inspiration for the motivation loop (short lessons, earned rewards); audio-first, narrated animated explanations feel familiar |
| Same child as adhd-reader-assistant (attention, reading) | No text to read, very short scenes |
| Reads digital time, but does not understand the clock mechanism nor durations ("is it a long time?") | Time topic starts from the digital time he knows, then links it to the dial and the day ribbon; durations compared to familiar reference durations (§5.9) |

## 3. Platforms & technical constraints

### 3.1 Platforms

Multi-platform is a requirement (decided):

- Primary device: iPad (touch, large screen).
- Also: iPhone, Mac, Android, Windows, web.
- Test order **[proposal]**: iPad + Mac + web first, Android / Windows later.
- Public distribution **[proposal]**: web first (no store account needed), App Store /
  Google Play later. Free and open source.

### 3.2 Technology (decided)

**Flutter** (Dart), single code base for iOS, iPadOS, macOS, Android, Windows and web.

Rationale:
- The app needs no Apple-only API (unlike the reading assistant's on-device speech
  recognition); text-to-speech is available on every platform (`flutter_tts`).
- Flutter is strong at custom drawing (`CustomPainter`), animations and drag-and-drop —
  the core of this app.
- Web build allows use on any computer (school, grandparents) without installation.

Alternative: Swift + SwiftUI if the scope is Apple-only (iPad + iPhone + Mac).

### 3.3 Constraints

- Deployment on the user's own devices: `ios-updater` currently expects an XcodeGen
  project (`project.yml`). With Flutter, `ios-updater` must be extended to build Flutter
  apps (`flutter build ios` then sign/install), or the Flutter iOS runner must be wrapped.
  Bundle id to define once and never change.
- Fully offline; all content bundled in the app.
- Accessibility: large fonts, dyslexia-friendly font option, color-blind-safe palette
  (never color as the only cue), reduced motion option.

## 4. Representations (shared building blocks)

Reusable interactive widgets, used across all topics:

| Representation | Description |
|---|---|
| Counters | Free objects (tokens, fruits) the child can drag, group, split |
| Patterns / dice | Structured constellations (5 + 2) to recognise without counting (subitizing) |
| Ten-frame | 2 × 5 grid; shows "how many to 10" at a glance |
| Fingers / hands | 5 per hand, a full hand = 5 |
| Number line | Zoomable line, jumps shown as arcs |
| Base-ten blocks | Cubes (1), rods (10), flats (100); rods can be broken into cubes and vice versa |
| Bars (Cuisenaire-like) | Length = value; part–whole models |
| Place-value table | Columns *centaines / dizaines / unités* filled automatically |
| Hundred chart | 10 × 10 grid, patterns highlighted |
| Digits + word + voice | "7", *sept*, spoken aloud |
| Story | A short contextual sentence ("7 pommes dans le panier") |
| Part–whole bar | A bar split in two parts; the whole and the parts are linked (addition ↔ subtraction) |
| Clock | Analog clock with draggable hands, geared like a real clock (§5.9) |
| Day ribbon | The day as a horizontal time line with activity pictograms (§5.9) |

A **linked view** **[proposal]** shows 2 to 4 of these side by side for the same quantity;
changing one updates the others with an animation.

The child (or parent) can pin a **favourite representation** **[proposal]**, shown first
everywhere.

Color convention (decided — the school uses none): **Montessori** place-value colors,
used everywhere (blocks, place-value table, digits):

| Place | Color | Shape |
|---|---|---|
| Units | green | small cube |
| Tens | blue | rod |
| Hundreds | red | flat |

Green and red are hard to tell apart for color-blind children, so places are always also
distinguished by shape and column position. Colors can be turned off in settings.
Shape marks (cube / rod / flat) only appear in topics that introduce base-ten blocks; under
plain digits they are confusing (feedback 2026-12), so digits only carry the color.

## 5. Topics (Phase 1 — Explore)

Each topic is a short sequence of interactive "scenes" following Concrete → Pictorial →
Abstract. The scope per topic (number range, depth) is to be confirmed.

### 5.0 Seeing quantities **[proposal]** (added for the first user's profile)
- Subitizing up to 5, then up to 10 with structure (5 + something): dice patterns,
  ten-frame, hands. A pattern appears, the child says / taps how many, then the pattern
  stays and is decomposed ("4 = 2 et 2").
- Counting on: "there are 5 in the box" — the box stays closed, the child counts the
  extra counters from 6. Same with a hand of 5 fingers shown as a whole.
- Doubles as symmetric patterns (two identical hands, mirror on the ten-frame).

### 5.1 Base 10
- Counting a pile of cubes is hard → group them by 10 → 10 cubes **merge** into a rod
  (animation), a rod **breaks** back into 10 cubes.
- The place-value table fills itself as the child groups.
- Same number shown as blocks / table / digits / word (*trente-quatre* = 3 dizaines et 4).
- **Change the unit**: "1 cube + 1 cube = 2 cubes" → "1 rod + 1 rod = 2 rods" → "1 dizaine
  + 1 dizaine = 2 dizaines = 20". Everyday analogy: 1 bag of 10 sweets + 1 bag = 2 bags.
- Extension: 10 rods → 1 flat (hundreds) → 10 flats → 1 big cube (thousands).

Detailed scenes for the next topic (**v0.2**, topic name *« Unités, dizaines, centaines »*,
unlocks the **water monster**):

1. **Paquets de 10**: a pile of loose cubes (12–45). The child drags / taps to gather 10
   cubes → they merge into a rod. At the end: "3 paquets de 10 et 4 tout seuls = 34". The
   place-value table (centaines / dizaines / unités columns, Montessori colors + shape
   marks) fills itself.
2. **Casse la barre**: a rod breaks into 10 cubes and back; then a flat breaks into 10 rods.
   "Une dizaine, c'est 10 unités, c'est pareil."
3. **De plus en plus grand** (zoom): 1 cube → ×10 → rod → ×10 → flat → ×10 → big cube.
   The camera zooms out at each step so the child *feels* the size: 1, 10, 100, 1000
   cubes. Everyday anchors **[proposal]**: 100 ≈ the squares of a chessboard-like grid,
   1000 ≈ a box of sugar cubes (to be refined).
4. **Change d'unité**: the same fact with cubes, rods, flats side by side:
   1 + 1 = 2 → 1 dizaine + 1 dizaine = 2 dizaines = 20 → 1 centaine + 1 centaine = 200;
   then 3 + 4 → 30 + 40 → 300 + 400. The child answers the second and third line after
   seeing the first.
5. **Lis le nombre**: blocks shown (e.g. 2 flats, 4 rods, 3 cubes) → the child picks the
   number among 3 (243 / 234 / 423 — place confusions as distractors); the table and the
   word appear.
6. **Construis le nombre**: the voice says a number (up to 999); the child builds it by
   tapping "+ cube", "+ barre", "+ plaque" (and "−"); 10 cubes auto-merge into a rod
   (optional setting).

Vocabulary (dysphasia): *unité*, *dizaine*, *centaine*, *millier* are always introduced
with the block, the everyday word ("paquet de 10", "plaque de 100") and the voice.
Shape marks under digits are used **only** in this topic.

### 5.2 Number bonds to 10 (compléments à 10)
- Ten-frame with empty cells: "how many are missing?"
- Two hands: fingers up / fingers down.
- "Friends of 10" pairs (1+9, 2+8…), bar split in two.

New scenes **[proposal]** (to balance with "Voir les quantités", v0.2):

4. **Cache-cache**: 10 counters, the monster hides some of them under a blanket; "combien
   sont cachés ?". The blanket lifts to check. Prepares subtraction (10 − 3) without the
   word.
5. **Le saut jusqu'à 10**: number line 0–10, a frog / the monster stands on 7; how big is
   the jump to 10? The jump is drawn as an arc with its length. Same strategy later for
   *passage par 10* and the clock (jump to the round hour).
6. **Memory des amis de 10**: untimed pair game, cards show patterns or digits (3 with 7…).
   Found pairs stay visible as ten-frames.
7. **Les amis de 100**: 3 + 7 = 10 → 30 + 70 = 100 with rods (bridge to "change the unit",
   only after topic "Unités, dizaines, centaines" is started, or shown as a bonus).

### 5.3 Number sequence (suite numérique)
- Number line: before / after, jumps of 1, 2, 10.
- Hundred chart: rows = tens, columns = units; patterns appear.
- Spoken counting with highlight; tricky French numbers decomposed visually:
  *onze* to *seize*, *soixante-dix* = 60 + 10 (6 rods, then 1 more rod shown separately),
  *quatre-vingts* = 4 × 20, *quatre-vingt-dix* = 80 + 10. Dedicated practice on 70–79 and
  90–99.
- Comparing numbers: which is bigger, using blocks and the line.

### 5.4 Addition
- Merging two collections; counting on from the larger one.
- Jumps on the number line.
- Making 10 (*passage par 10*): 8 + 5 = 8 + 2 + 3, shown with the ten-frame.
- Base-ten blocks: carrying = 10 cubes merging into a rod.
- Same fact, other unit: 3 + 4 = 7 → 30 + 40 = 70 → 300 + 400 = 700, shown with cubes,
  rods, flats side by side.

### 5.5 Subtraction
More scenes than other topics (strong difficulty for the first user).
- Taking away (objects disappear), finding the difference (comparing two bars),
  jumping back on the line.
- Missing part: "I have 7, I want 10, how many more?" — subtraction as counting up, linked
  to number bonds.
- Part–whole bar: the same bar reads 3 + 4 = 7, 7 − 4 = 3 and 7 − 3 = 4 (number families).
- Through 10: 13 − 5 = 13 − 3 − 2.
- Borrowing = breaking a rod into 10 cubes.

### 5.6 Multiplication
- Equal groups ("3 bags of 4 apples").
- Arrays / rectangles: rotating shows 3 × 4 = 4 × 3.
- Regular jumps on the number line, skip counting.
- Tables built visually rather than memorised.

### 5.7 Division
- Fair sharing (dealing sweets to plates, one by one).
- Grouping ("how many bags of 4?").
- The remainder is visible (what cannot be shared).
- Link with multiplication (same rectangle, read the other way).

### 5.8 Fractions
- Cutting a whole into **equal** parts (pizza, chocolate bar, strip).
- Naming: denominator = number of parts, numerator = parts taken.
- Fraction of a quantity (½ of 8 counters).
- Place on the number line; comparing simple fractions (½ vs ¼).

### 5.9 Time: the analog clock
Goal: not only reading the time, but **understanding the mechanism** so the child can
answer "dans combien de temps il sera 10 h ?".

- **Start from what the child knows**: the digital time (8:40) is always shown next to the
  dial; the first scenes map digital → dial → day ribbon.
- **Feeling durations**: reference durations the child knows, shown as colored blocks on
  the ribbon and on the dial. "40 minutes = 2 episodes" makes "long / short" concrete.
  Reference durations (given by the parent, editable in settings):

  | Reference | Duration |
  |---|---|
  | Recess (*récré*) | 15 min |
  | Cartoon episode | 20 min |
  | Trip to school | 30 min |
  | School day | 8 h |

- **Two hands, two speeds**: the clock is geared like a real one. Dragging the minute hand
  makes the hour hand move slowly between two numbers. One full turn of the big hand = the
  small hand moves to the next number = 1 hour.
- **Why the hour hand is "between" numbers**: at 8 h 30 it is halfway between 8 and 9;
  the child sees it travel.
- **Minutes**: 60 small marks; counting by 5 around the dial (link with multiplication),
  the "5-minute numbers" shown on an outer ring that can be hidden later.
- **Clock ↔ line**: the dial unrolls into a ribbon (a number line from 0 to 60 for
  minutes, from 0 h to 24 h for the day ribbon) and rolls back — the clock is a number line
  bent in a circle.
- **Durations ("dans combien de temps")**: the elapsed time is painted on the dial as a
  colored sector and shown as jumps on the day ribbon. Same strategy as *passage par 10*:
  8 h 40 → 10 h = jump to the round hour (+20 min to 9 h), then +1 h.
- **Words**: "8 h 15 / 8 h 30 / 8 h 45" first (decided); *et quart*, *et demie*,
  *moins le quart* introduced later and only with the picture (quarter / half of the dial
  colored); *midi*,
  *minuit*, morning / afternoon (14 h = 2 h de l'après-midi) on the day ribbon with
  pictograms (school, lunch, bedtime).
- **Real time** (decided, later than v1): a mode showing the current time and the child's
  next activity ("goûter dans 40 minutes"), from a day schedule entered by the parent.

## 6. Exercises (Phase 2) — outline

To be detailed after Phase 1. Ideas **[proposal]**:

- Exercises reuse the same representations; the child can always open a visual helper.
- On a mistake: show the answer on the representation (e.g. the ten-frame), then offer a
  similar exercise. Never "wrong" in red.
- Adaptive difficulty; spaced repetition on fragile notions.
- **Automaticity without time pressure**: bonds to 10 and doubles become automatic through
  short, frequent, untimed recall games, each fact shown with its pattern; never a
  stopwatch.
- Answer modes adapted to young children: drag, tap, choose among 2–3 options, number pad.
- Decimals and large numbers (CM2 program): after v1.

### 6.1 Motivation and rewards (decided, applies to Phase 1 and Phase 2)

Rewards motivate the first user, so they are visible, but only ever gained, never lost
(no streak to break, no lives, no countdown). They can be turned off for other children.

- **Praise**: specific to what the child did ("Bravo <prénom>, tu as compté à partir de 5 !"),
  spoken with the child's first name (entered in settings, stored on the device only).
  Praise targets the strategy and the attempt, not speed.
- **Collection**: items earned by finishing scenes, trying, or using "je ne sais pas"
  then the hint. Shown in a collection screen.
- **Avatar: monsters** (decided). The child starts with one monster and a small set of
  customization options (body color, number of eyes, fur…), changeable at any time.
  - Each **topic** unlocks a **new monster family** (mountain monster, dragon, water
    monster, flying monster, zombie…).
  - Inside a topic, the child earns **accessories** for that monster.
  - Monsters are drawn procedurally (vector shapes + parameters), so no hand-made art is
    needed and combinations are cheap to add.
- **Goal made explicit**: on first launch, a short spoken intro explains the goal ("collect
  the monsters: each topic wakes up a new monster, each exercise gives it an accessory").
  The home screen shows the monsters already found and the ones still to discover (grey
  silhouettes), e.g. "2 / 6". The collection button shows a monster, not a star.
- **Theme**: neutral at start; the child's interests (cats, music) can appear in the
  collection, not in the math scenes.
- **Later** **[proposal]**: skip counting on a beat (by 2, 5, 10), linked to music.

## 7. Main screens **[proposal]**

1. **Home**: big topic tiles with icons (no reading needed); free choice, with the
   recommended order shown as a gentle hint.
2. **Topic map**: the scenes of a topic, as a path.
3. **Scene**: the interactive explanation (fullscreen, voice, "repeat" and "next" buttons).
4. **Settings** (behind a long press): voice, display, effects. A full parent area
   (progress, topic restriction) is postponed.

## 8. Settings **[proposal]**

- Child's first name (for praise; stored on the device only).
- Voice on/off, male / female voice (the child chooses), speed; text size;
  dyslexia-friendly font.
- Rewards on/off.
- Reference durations for the time topic (§5.9).
- Reduced motion; sound effects on/off.
- Favourite representation; color scheme for place value.
- Number range limit per topic (e.g. up to 20 / 100 / 1000).

## 9. Architecture (outline)

- `content/`: topic and scene definitions as data (JSON/YAML), so new scenes can be added
  without code.
- `representations/`: one widget per representation, all driven by a shared quantity model.
- `engine/`: scene sequencing, voice, progress (Phase 2).
- Local storage only (settings, progress).

## 10. Privacy

No account, no network access, no analytics. Progress stays on the device.

## 11. Phasing (suggested)

1. **v0.1 — prototype** (decided): shared representations + seeing quantities (§5.0)
   and number bonds to 10, on iPad, to test with the child (matches the first difficulties
   observed: subitizing, counting on).
2. **v0.2**: topic « Unités, dizaines, centaines » (base 10 up to 1000, §5.1) and new
   number-bond scenes (§5.2).
3. **v0.2.x**: number sequence (70 / 90), addition, subtraction.
4. **v0.3**: time (clock), multiplication, division, fractions.
5. **v1.0**: polish, parent area, all platforms.
6. **Phase 2**: exercises.

### 11.1 Prototype v0.1 scope

Goal: test the representations, the voice and the motivation loop with the child, on iPad,
Mac and web.

- **Project**: Flutter app in `app/` (package `mille_facons`), platforms iOS, macOS, web.
  Bundle id `com.in.millefacons` — never change it once installed.
- **Screens**: Home (topic tiles, avatar, settings behind a long press) · Scene player
  (fullscreen scene, "repeat" / "next" / "je ne sais pas") · Monster editor · Collection ·
  Settings.
- **Topic "Voir les quantités"** (§5.0), scenes:
  1. *Linked view*: a number 0–10 shown at once as dice pattern, ten-frame, hands, digit,
     word and voice; "+" / "−" buttons update all of them.
  2. *I see*: a pattern (1–6, then structured up to 10, then up to 20 as "10 and n" with a
     double ten-frame) appears; the child picks among 2–3
     answers or says "je ne sais pas" → the pattern is decomposed (4 = 2 et 2). Replay is
     always possible; nothing is timed.
  3. *Count on*: a closed box labelled with a number (e.g. 5) + a few loose counters; the
     child taps the counters and the voice counts from the box number ("6, 7").
  4. *Doubles*: mirrored patterns (two hands, two rows of the ten-frame).
- **Topic "Compléments à 10"** (§5.2), scenes:
  1. *Fill the frame*: ten-frame partly filled; how many to make 10? Answer by filling the
     empty cells.
  2. *Two hands*: fingers up / fingers down.
  3. *Friends of 10*: part–whole bar split, the pairs 1+9 … 9+1.
- **Shared**: French TTS (`flutter_tts`) for every instruction; praise with the child's first
  name; each finished scene gives an accessory; the starting monster is customizable (body
  color, number of eyes, fur), drawn with `CustomPainter`; topic 2 unlocks a second
  monster family. Montessori colors. Settings and progress stored locally
  (`shared_preferences`). No network.
- **Content**: scenes defined as Dart data for the prototype (move to JSON later).
- **Tests**: unit tests for French number words, answer logic and monster model; widget
  smoke tests for each scene.
- **Out of scope**: the other topics, exercises with spaced repetition, Android / Windows
  builds, CI, deployment via `ios-updater` (separate task).

## 12. Risks & open questions

- Validation of representations and progression by a professional.
- Stimulation level: too many animations or colors can overload some children.
- Voice quality of system TTS in French (numbers especially).
- Deployment pipeline for Flutter via `ios-updater`.
- See `todos.md` for the full list of open questions.
