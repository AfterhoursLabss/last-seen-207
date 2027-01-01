# Last Seen 2:07

A real-time chat thriller for Android, made after the day job by [AfterHours Labs](https://afterhourslabs.space).

At 2:07 a.m. a stranger's whispered voice message lands on your phone. It was meant for a boy who vanished from a shut-down school nine years ago. You are not that boy, but she thinks you are. Through chat, voice notes, calls and photos, you find out where she went.

Working title. Story, characters and twists are original. Places are real (Yercaud, Salem district), but the school, the trust and every person in the story are invented.

## Status

The MVP is playable: Episodes 1 and 2 on Android, offline, with test gems. There is no server, no payment, no ad and no analytics, and the app asks for no internet permission.

<p>
  <img src="docs/screenshots/04-chat-replies.png" width="200" alt="A chat with a voice note shown as text, and three replies to pick from">
  <img src="docs/screenshots/07-puzzle-code.png" width="200" alt="The side-gate padlock puzzle with four digits filled in">
  <img src="docs/screenshots/11-incoming-call.png" width="200" alt="An incoming voice call from Dev Sekar">
  <img src="docs/screenshots/23-evidence.png" width="200" alt="The Evidence Board with six clues">
</p>

The recordings and pictures do not exist yet. Until they do, the app shows what is said and what is in each picture as text.

| What | Where |
|---|---|
| Game plan: story, characters, Season 1 outline, systems, money, roadmap | [`docs/GAME_PLAN.md`](docs/GAME_PLAN.md) |
| How the app is built | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |
| The story format, with a schema and a checker | [`story/`](story/), [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) |
| What the MVP had to do, and how each point was tested | [`docs/MVP_CHECKLIST.md`](docs/MVP_CHECKLIST.md) |
| Every screen | [`docs/screenshots/`](docs/screenshots/) |
| Audio, video and image files the story needs | [`docs/MEDIA_LIST.md`](docs/MEDIA_LIST.md) |
| Things only Mani can do (recording, Play Console, legal) | [`docs/MANI_TODO.md`](docs/MANI_TODO.md) |

Working on it? Read [`CLAUDE.md`](CLAUDE.md) first.

## Run the app

It needs Flutter 3.44 or newer and an Android phone or emulator (Android 7 or newer).

```sh
flutter pub get
flutter run                  # a debug build on the connected phone
flutter build apk --release  # build/app/outputs/flutter-apk/app-release.apk
```

Release builds are signed with the debug key for now, so they cannot go to the Play Store yet.

```sh
dart format lib test
flutter analyze
flutter test
```

## Check the story

```sh
cd tools
npm ci
npm test          # the checker's own tests
npm run check     # validates story/ (links, characters, evidence, flags, design rules)
npm run media     # rewrites docs/MEDIA_LIST.md from the story
```

## Layout

```
lib/         the app: engine (plain Dart), data, features, shared, app
test/        mirrors lib/, plus whole playthroughs in test/app/playthrough_test.dart
android/     the Android project
story/       characters, threads, evidence and episodes as JSON, plus the schema
tools/       story checker and media list generator (Node, one dependency)
assets/      fonts, and the audio, video and images once they exist
docs/        plan, data model, architecture, checklist, screenshots, to-do list, media list
```

## Licence

Not chosen yet. Until one is added, all rights are reserved.
