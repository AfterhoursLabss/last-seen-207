# CLAUDE.md

Rules for anyone (human or AI) working in this repo. Read this first, then `docs/GAME_PLAN.md` for the product,
`docs/DATA_MODEL.md` for the story format and `docs/ARCHITECTURE.md` for how the app should be built.

## What this is

*Last Seen 2:07* is a real-time chat thriller for Android. The player gets messages, voice notes, calls and photos
from characters in a story set around Yercaud, Tamil Nadu, and decides what to say and who to trust. Episodes end on
cliffhangers. Some replies cost gems and open extra story. It is built by AfterHours Labs, the same team as
`savvo.app` and `kinplay.app`.

## Where things stand

Only the plan, the story data model, Episode 1 and the story checker exist. **There is no app yet.** The first job is
to create the Flutter app at the repo root and build the MVP described in `docs/GAME_PLAN.md`, section 10:
Episodes 1 and 2 playable, with the chat engine, one puzzle, one premium choice and real-time timers.

Episode 2 is not written. Episodes 3 to 8 are outlined in the plan only. No voice, image or video files exist yet.

## Build order

Do these in order, one logical commit each (or several), and tick them here as they land.

1. [x] **App shell.** `flutter create` at the root, theme tokens, fonts, an empty home screen. Turn on the
   `public_member_api_docs` lint in `analysis_options.yaml`. `flutter analyze` and `flutter test` pass.
2. [x] **Engine (pure Dart).** Models, loader for the JSON in `story/`, conditions, effects, `StoryEngine`, `Clock`.
   Tests that walk every episode to an `end` and play a scripted walkthrough of Episode 1.
3. [x] **Save game** in `shared_preferences`, with a `saveVersion`.
4. [x] **Inbox and chat screens.** Bubbles, typing indicator, system lines, reply bar. Episode 1 playable with text only.
5. [ ] **Media with fallbacks.** Voice note player, image viewer, call screen with captions. Every one works with the
   file missing.
6. [ ] **Puzzles.** Code first (Episode 1 uses it), then order and choose. Hints, skip after the allowed attempts.
7. [ ] **Waits and notifications.** `resumeAt` in the save, local notification, quiet hours, night mode opt-in.
8. [ ] **Evidence Board.**
9. [ ] **Gems and premium options** with test gems only. Real Play Billing comes after the MVP works.
10. [ ] **Episode 2.** Write it in `story/episodes/episode_02.json`, check it, then play it.

Then the closed beta (plan, phase 3).

## Commands

```sh
cd tools && npm ci          # once
cd tools && npm test        # tests for the story checker
cd tools && npm run check   # must say "Story OK." before every commit that touches story/
cd tools && npm run media   # rewrite docs/MEDIA_LIST.md after changing a voice note, call or image
```

Once the app exists, these must also pass before every commit:

```sh
flutter analyze        # "No issues found!"
flutter test
dart format lib test
```

## Defaults

These are the starting choices. Change one on purpose, with the team, and update this file when you do.

- **Flutter, Android first**, same as the other AfterHours apps. (The plan said "Flutter or React Native"; the repo
  assumes Flutter.) The app lives at the repo root (`lib/`, `android/`, `test/`), not in a subfolder. Suggested first
  command: `flutter create --org <reverse-domain> --platforms=android --project-name last_seen_207 .`
  The application id is still open: Mani picks it (Savvo uses `com.oxvishall.savvo`). Ask before you choose one.
- **Material widgets are fine here.** Savvo's "Cupertino only" rule is Savvo's, because Savvo also ships on iOS.
- **Offline first.** The whole story runs on the phone. A server comes later for sync, purchase checks and content
  updates, and the app must still play without it.
- **The story engine is plain Dart** with no Flutter imports, so it can be unit tested. It reads the JSON in `story/`.
- **No state-management package.** Use `ChangeNotifier` and `InheritedNotifier`/`ListenableBuilder`. Prefer no new
  packages; if one is needed, say why in the commit body and update `docs/ARCHITECTURE.md`.
- **Look and feel:** dark, AfterHours brand. Ink `#15142B`, Dusk `#22204A`, Liquid `#3B3585`, Glow `#7D74D8`,
  Moon `#FFD27A` (only for the one thing to look at), Paper `#F6F1E7`. Tenor Sans for headings, Figtree for text, both
  OFL. The font files are in `savvo.app/assets/fonts`. Put colours, sizes and spacing in theme tokens, never in screens.

## Story rules (non-negotiable)

- **Original.** Inspired by the chat-thriller genre only. Never reuse another game's characters, plot points, twists,
  names or wording. If a line feels familiar, rewrite it.
- **Real places, invented wrongdoing.** Geography can be real and accurate (Yercaud, Salem, the Bengaluru route).
  The school, the trust, the police officer and anyone accused of anything are fictional. No real institution, police
  station or person is named as guilty. Show a "fictional characters" note in the app and the store listing. Before
  launch, check no real school is called "Marigold Hall".
- **Gems never block the main ending.** Every `choice` keeps at least one free option. Premium options add depth
  (a scene, a clue, a better outcome for a side character), never access to the true ending. The checker enforces this.
- **Puzzles always have a way out.** After `skipAfterAttempts` wrong tries the player can skip, and the story goes on.
- **Fear from suspense, not gore.** Keep violence off-screen. Decide the age rating early.
- **Night notifications are opt-in.** Default is quiet hours. Muting must be easy.
- **Missing media must never crash the app.** If a voice note, call video or image file is not there yet, show the
  transcript, captions or description instead. Every piece of media has a text version, which also serves accessibility.

## Git rules

Same as `savvo.app`.

- **One logical change per commit.** Setup, each screen, each service, each docs update: separate commits.
- Commit subjects are plain words, never `feat:`, `fix:`, `chore:`: "add the chat screen". Imperative, lowercase,
  72 characters or fewer, with a short body when the "why" is not obvious.
- **No `Co-Authored-By` trailers or any AI attribution** in commit messages or PR bodies.
- Never commit secrets: keystores (`*.jks`), `key.properties`, service accounts, `.env`, API keys. Keys go in
  `--dart-define` or a gitignored file.
- The checker and the tests must pass on every commit.

## Code rules (for when the app exists)

- Feature-first layout (see `docs/ARCHITECTURE.md`). Models are immutable: `final` fields, `const` constructors,
  `copyWith`.
- Document every public class, function and field with `///` comments.
- Pure logic (engine, conditions, gems, timers) gets unit tests in `test/` that mirror `lib/`. Test the real
  `story/episodes/*.json` too: load every episode and check the engine can play every path to an `end`.
- Money: never let the client be the only judge of a purchase. Gems bought with real money are checked by the server
  before they count (when the server exists).
- Privacy: collect nothing beyond the save game unless the Play Store data safety form is updated first.

## Things only Mani can do

Recording voices, making videos, Play Console, legal checks. See `docs/MANI_TODO.md`. Do not fake or skip them: build
the placeholder path and list what is still missing.

## Keeping docs current

- Changing the story format: update `story/schema/episode.schema.json`, the checker in `tools/`, its tests and
  `docs/DATA_MODEL.md` in the same commit.
- Changing product scope, episodes or monetisation: update `docs/GAME_PLAN.md`.
- Adding a folder, layer or package: update `docs/ARCHITECTURE.md`.
- Adding or changing a voice note, call or image in a script: run `npm run media` and commit `docs/MEDIA_LIST.md`.
  CI fails if it is stale.
- Finishing a step of the build order above: tick it.
