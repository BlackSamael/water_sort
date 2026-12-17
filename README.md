# Water Sort

Water Sort is a portrait puzzle game: sort each tube until every non-empty tube contains four units of a single colour.

## Stack

- Flutter 3.50.3 (stable)
- Dart 3.14.3
- Material UI, with `shared_preferences` for the furthest level reached
- Android APK target

## Run

```sh
flutter pub get
flutter run
```

## Build the release APK

```sh
flutter build apk --release --split-per-abi
```

Flutter writes one APK per CPU architecture under `build/app/outputs/flutter-apk/`. For most current Android phones, use `app-arm64-v8a-release.apk`. This avoids shipping native libraries for architectures the phone cannot run. The unsplit `flutter build apk --release` command still produces the larger universal `app-release.apk`.

## Rules

- A pour is legal when the source is non-empty, the target has room, and the target is empty or has the same colour on top.
- A legal pour moves the whole consecutive run of the source's top colour, stopping when the run ends or the target fills.
- Each pour counts as one move; Undo restores the previous board and move count without counting as a move.
- The board is solved when every tube is empty or contains four units of one colour.

## Level generation

Each level starts from a solved board with 4–8 colours and two empty tubes. The generator applies seeded reverse pours and records them. Reversing those pours restores the solved board, so the generated level has a solution by construction. Levels run from 1 to 100; the colour count grows to eight, then later levels add more reverse pours. The solver is used for hints and tests.

## Folder layout

- `android/` — Android app, manifests, Gradle configuration, and launcher icons.
- `lib/game/` — Pure Dart tube rules, seeded level generator, and solver.
- `lib/models/` — Reserved for game model organization.
- `lib/ui/` — Flutter play screen, tube painter, and colour palette.
- `test/` — Rule and generated-level tests.

## Deliberate scope

There is no sound, backend, online leaderboard, analytics, ads, or crash reporting. The Android release build currently uses debug signing and is not store-release signed.

This project was built in about two days as a focused exercise.
