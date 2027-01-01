# App architecture (intended)

Nothing here is built yet. This is the design the first Flutter code should follow, so the engine, the screens and the story files stay independent of each other. Change it when you learn something, and update this file in the same commit.

## Goals

1. **Offline first.** The whole game plays on the phone with no server. A server comes later for sync, purchase checks and content updates.
2. **Story is data.** The app reads the JSON in `story/`. No story text in Dart code.
3. **The engine is plain Dart** with no Flutter imports, so it is fast to unit test.
4. **Missing media never breaks a scene.** No audio file means the transcript shows. No image means the `alt` text shows. No call video means captions on a call screen.
5. **Accessible by default.** Everything spoken has text. Captions on calls. Text scales. Nothing important is said only by colour or sound.

## Folder layout

The Flutter app lives at the repo root, like `savvo.app`. Suggested first command:

```sh
flutter create --org <reverse-domain> --platforms=android --project-name last_seen_207 .
```

`flutter create` leaves existing files alone (it does not overwrite without `--overwrite`), so this repo's `README.md`, `.gitignore` and `CLAUDE.md` stay.

```
lib/
  main.dart
  app/            app widget, routes, theme tokens (colours, type, spacing)
  engine/         pure Dart. models, conditions, effects, the story engine, a Clock interface
  data/           story loader, save game, media lookup, notification scheduling
  features/
    inbox/        list of threads with last message and unread dot
    chat/         a thread: bubbles, typing indicator, reply bar, voice note player
    call/         incoming call screen with captions
    puzzle/       code, order and choose puzzles
    evidence/     the Evidence Board
    settings/     night mode, quiet hours, notification options
    shop/         the gem balance, free test gems, and the sheets that ask before gems are spent
  shared/         widgets used by more than one feature
story/            the story JSON (single source of truth, see DATA_MODEL.md)
assets/audio/     <clip>.m4a
assets/video/     <clip>.mp4
assets/images/    <asset>.webp
test/             mirrors lib/
tools/            story checker (Node)
```

Declare the story and media in `pubspec.yaml` straight from where they live, so there is only one copy:

```yaml
flutter:
  assets:
    - story/characters.json
    - story/threads.json
    - story/evidence.json
    - story/episodes/
    - assets/audio/
    - assets/video/
    - assets/images/
```

Asset directories are not recursive, and each listed directory must exist (the `.gitkeep` files keep the media ones in git).

## The engine

A `StoryEngine` takes an episode and a `GameState` and moves through the nodes described in [DATA_MODEL.md](DATA_MODEL.md).

| It must | Details |
|---|---|
| Keep state as data | `GameState` is immutable: flags, trust per character, collected evidence, gems, and for each episode the current node, the events already delivered, and any `resumeAt` time. `copyWith` for changes. |
| Run nodes until it needs something | `system`, `message`, `voice`, `image`, `call`, `evidence`, `set`, `branch`, `jump` run and continue. `choice` stops for the player. `wait` stops until a time. `puzzle` stops for the puzzle screen. `end` finishes. |
| Emit events, not widgets | It returns things like "show this message" or "ask this choice". Screens turn events into bubbles. |
| Take time from a `Clock` | Never call `DateTime.now()` directly. Tests pass a fake clock so a 4-minute wait takes no time. |
| Apply effects and conditions exactly as in DATA_MODEL.md | Unset flag is `false`, trust starts at 0, `branch` takes the first true case. |
| Charge gems safely | A premium option is taken only if the balance covers `gemCost`. If not, offer the shop or the free options. Gems never go below zero. |
| Never touch disk, network or Flutter | Saving and loading belong in `data/`. |

Suggested typing delay: about 300 ms plus 30 ms per character, clamped between 600 ms and 3500 ms, unless the message sets `typingMs`. It is a starting point to tune by feel.

A `ChangeNotifier` (for example `StoryPlayer`) wraps the engine for the UI and saves after every step. Use `ListenableBuilder` or `InheritedNotifier` in widgets. No state-management package for the MVP.

## Real time and notifications

- A `wait` node stores `resumeAt = now + seconds` in the save game. When the app opens or resumes, it compares with the clock and continues if the time has passed.
- Schedule a local notification for `resumeAt` with the node's `notification` text. The `flutter_local_notifications` package does this. When checked in January 2027 its latest version was 23.2.0 and `AndroidScheduleMode` was part of its API, so read its README for current names before using it.
- Android 13 and later ask the user for notification permission at runtime. Ask when it makes sense (after the first cliffhanger), not at first launch.
- `NotificationCenter` (`lib/app/`) decides what is planned, from the story and the settings, and plans it as soon as a wait begins, because the app may be closed at any moment. It takes the notification back when the wait is over or skipped. At most one is planned at a time. `NotificationService` (`lib/data/`) is the only code that talks to `flutter_local_notifications`, and tests give it a fake.
- The package needs `compileSdk` 37, Android Gradle Plugin 9.1.1 (with Gradle 9.3.1), core library desugaring, the `RECEIVE_BOOT_COMPLETED` permission and two receivers in the manifest. It was checked at version 23.2.0.
- The release build removes resources that only Dart names. `res/raw/keep.xml` keeps the notification icon. Always check notifications in a release build too.
- **Do not use exact alarms.** On Android 14 and later the exact-alarm permission is off by default for new installs, and Google restricts the `USE_EXACT_ALARM` permission to alarm clock and calendar apps. A story notification can arrive a little late, so use an inexact schedule mode. [Android documentation](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms).
- **Night mode is opt-in.** Default is quiet hours (no notifications between 22:00 and 08:00 local time). The player can turn night mode on per character, and change the hours. A notification that falls into quiet hours is moved to their end.
- Server push (Firebase Cloud Messaging) is for later, when content updates or live events need it. The MVP does not need it.

## Saving

Progress is small, so a JSON string in `shared_preferences` is enough for the MVP. Include a `saveVersion` number from day one. Save after every engine step, because the player may close the app in the middle of a wait. Never store anything the player could use to get free gems on the server side (see below).

## Media lookup

One small `MediaResolver` answers "is there a file for this clip or asset id?" and returns a path or `null`. Flutter can list what was bundled with `AssetManifest.loadFromAssetBundle(rootBundle)` and `listAssets()`, so check that list once at start-up instead of catching load errors per scene. Widgets take the answer and choose between the real player and the text fallback.

| Node | File present | File missing |
|---|---|---|
| `voice` | play button, waveform, transcript beneath | transcript only, with a small "audio coming soon" label in debug builds only |
| `image` | zoomable image, `alt` for screen readers | a grey card showing the `alt` text |
| `call` | call screen with audio or video, captions from `lines` | the call screen with captions scrolling on a timer |

`video_player` plays all of it. It plays sound files as well as film, so voice notes and calls need one package instead of two. `ClipDeck` (`lib/data/clip_player.dart`) is the only thing that touches it: it plays one clip at a time, and tests give it a fake player. When a file is there but cannot be played, the screen falls back to the text in the same way as when it is missing.

Captions on a call are spread over its length by how long each line is (`lib/features/call/captions.dart`). With a recording they follow the recording.

## Look and feel

Dark. Put every colour, size and spacing value in theme tokens in `lib/app/`, never in a screen.

| Token | Hex | Use |
|---|---|---|
| Ink | `#15142B` | background |
| Dusk | `#22204A` | cards, received bubbles |
| Liquid | `#3B3585` | player bubbles |
| Glow | `#7D74D8` | accents |
| Moon | `#FFD27A` | the one thing to look at on a screen |
| Paper | `#F6F1E7` | text on dark |

Fonts are Tenor Sans for headings and Figtree for text. Both are OFL. Copy the files and licence texts from `savvo.app/assets/fonts`.

## Tests

- **Engine unit tests** with a fake `Clock`: conditions, effects, gems, waits, puzzles and skip-after-attempts.
- **Story tests in Dart**: load every file in `story/episodes/`, then (a) walk the graph from `start` and confirm every path reaches an `end`, and (b) play one scripted walkthrough of the free choices to the end.
- **Widget tests** for the chat screen with a fake engine.
- The Node checker in `tools/` stays as the authoring tool and CI gate for story files. The Dart tests check the engine behaves.

## Money and the server (later)

- **Gems bought with real money must be verified on a server** (Google Play purchase tokens) before they count. A client-only balance can be edited by anyone.
- A Firebase or Supabase back end can also hold cloud saves and deliver new episodes as JSON, so new content does not need an app update. Node ids stay stable (see "Ids are permanent once shipped" in DATA_MODEL.md).
- Analytics to plan for: episode completion, drop-off node, choice popularity, purchase conversion. Collect nothing else, and update the Play Store data safety form before adding any of it.
