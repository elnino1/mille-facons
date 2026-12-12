# Mille Façons

A calm, visual app that helps a child with dyscalculia understand numbers. Every quantity
is shown in several linked ways (dice pattern, ten-frame, hands, digit and word, part-whole
bar), every instruction is spoken in French, there is no timer, no score and no "wrong"
answer: a different answer gets a calm visual explanation and a new try, and "je ne sais
pas" is always a valid answer that opens a visual hint. Finished scenes earn accessories
for a customizable procedural monster.

This is the **v0.1 prototype**: topics "Voir les quantités" and "Compléments à 10"
(see `specs.md` §11.1 for the exact scope).

- Full specification: [`specs.md`](specs.md) (decisions and open questions in `todos.md`).
- Flutter app in [`app/`](app) (package `mille_facons`, bundle id `com.in.millefacons`).
- Dependencies: `flutter_tts`, `shared_preferences`, `provider` only.
- UI and spoken text are in French; code is in English.

## Run

```sh
cd app
flutter pub get
flutter run -d chrome   # web
flutter run -d macos    # macOS (needs Xcode)
flutter run -d <ipad>   # iOS / iPadOS
```

Settings (child's first name, voice, speed, rewards, reduced motion) are behind a
1.5 second long press on the small gear icon of the home screen.

## Test

```sh
cd app
flutter analyze
flutter test
```

## Layout

- `app/lib/shared/`: reusable, non-math code (speech service, settings, rewards, monsters,
  praise, generic widgets), meant to be extracted into a package later.
- `app/lib/math/`: number words, representations, topics and scenes.
- `app/lib/screens/`: home, topic, scene player, collection, monster editor, settings.
