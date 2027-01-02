# MVP checklist

Every requirement for the MVP, from the build brief, `CLAUDE.md` and the docs. An item is ticked only after it was
tested. The note after it says how.

How to read the notes: **unit** is a Dart test of pure logic, **widget** is a Flutter widget test, **device** is the
Android emulator (Android 14, API 34), **review** is reading the code or the diff. "Every size" means 320x640, 360x800
and 412x915 dp, each with text at 1.0, 1.3 and 2.0.

Not tested: a physical phone, TalkBack, other Android versions, and real recordings and pictures, which do not exist
yet.

## A. Ground rules

- [x] A1. `flutter doctor` was run and problems reported.
  *run at the start. Flutter and the Android SDK are fine. Open: "Some Android licenses not accepted", which only the owner can accept. Xcode and CocoaPods are missing and not needed for Android.*
- [x] A2. `npm ci`, `npm test` and `npm run check` pass before the build starts.
  *all three passed before the first commit.*
- [x] A3. Work is on branch `mvp`, in build order, with small plain-word commits and no AI attribution.
  *review of `git log main..mvp`: subjects are plain, in build order, with no attribution lines.*
- [x] A4. Flutter app at the repo root, Android only, project name `last_seen_207`.
  *review: only `android/` exists next to `lib/`.*
- [x] A5. `applicationId` and `namespace` are `space.afterhourslabs.lastseen207`, and `MainActivity` is in that package.
  *review, and `aapt2 dump badging` of the release APK.*
- [x] A6. App label is "Last Seen 2:07".
  *`aapt2 dump badging` of the release APK, and the name under the icon on the device.*
- [x] A7. English only, portrait only, dark theme only.
  *review of the manifest and theme, widget test "the app is dark", device. From Android 16 on, the system can ignore the portrait lock on tablets. Not tested on a tablet.*
- [x] A8. No backend, payments, ads or analytics. The release build asks for no internet permission.
  *review, and the permissions in the release APK: no `INTERNET`.*
- [x] A9. No media invented or downloaded. `assets/audio`, `assets/video` and `assets/images` hold no story media.
  *review: each folder holds only `.gitkeep`.*
- [x] A10. Figtree and Tenor Sans with their OFL texts are copied from savvo.app.
  *review: same files as in savvo.app. Both licences open in the app (device).*
- [x] A11. Every package was checked on pub.dev first, and the commit body says why it is needed.
  *review of the commits that touch `pubspec.yaml`: shared_preferences, video_player, flutter_local_notifications with timezone.*
- [x] A12. No TODOs, dead buttons, placeholder screens or skipped tests.
  *searched `lib`, `test`, `tools` and `android` for TODO, FIXME, skip and placeholder. Every button was pressed in a widget test or on the device.*
- [x] A13. `public_member_api_docs` is on and `flutter analyze` says "No issues found!".
  *`flutter analyze`, also in a fresh clone.*
- [x] A14. The story check workflow is kept, and a workflow for `flutter analyze` and `flutter test` is added.
  *review. Both workflows pass on the pull request.*
- [x] A15. No secrets or keystores are committed.
  *searched the names of all changed files. `.gitignore` covers keystores and keys.*
- [x] A16. No story text in Dart code.
  *searched `lib` for names and places of the story. Only the fiction note names Yercaud.*

## B. Engine (pure Dart)

- [x] B1. Models are immutable, with `const` constructors and `copyWith` where state changes.
  *review, and unit test "a state cannot be changed from outside".*
- [x] B2. The engine has no Flutter imports and never touches disk or network.
  *searched the imports of `lib/engine`: no Flutter, no `dart:io`.*
- [x] B3. All 13 node types load from JSON, and a broken file gives a clear error.
  *unit: `test/engine/story_test.dart` and `test/data/story_loader_test.dart`.*
- [x] B4. Conditions: unset flag is false, `equals`, evidence, trust from 0 with `min`, `all`, `any`, `not`.
  *unit: `test/engine/condition_test.dart`.*
- [x] B5. `branch` takes the first true case, otherwise `else`.
  *unit: `test/engine/story_engine_test.dart`.*
- [x] B6. Effects: flags, trust, gems, evidence.
  *unit: `test/engine/story_engine_test.dart` and `episode_02_test.dart`.*
- [x] B7. Time comes from a `Clock`. Nothing in the engine calls `DateTime.now()` outside the system clock.
  *searched `lib` for `DateTime.now()`: one place, `SystemClock`.*
- [x] B8. A premium option is taken only if the balance covers it. Gems never go below zero.
  *unit, plus every route through both episodes with 0 gems. Device: spent down to 0.*
- [x] B9. Code answers ignore case and spaces. Order and choose answers are checked.
  *unit: `test/engine/puzzle_test.dart`.*
- [x] B10. A puzzle can be skipped after `skipAfterAttempts` wrong tries, and not before.
  *unit and widget: "a puzzle can be skipped after enough tries, not before".*
- [x] B11. `evidenceOnSolve` adds its clues only when the puzzle is solved.
  *unit: "the right answer goes on and gives the clue". Widget: a skip gives no clue.*
- [x] B12. Every episode in `story/episodes/` is walked, and every path reaches an `end`.
  *unit: `test/engine/episodes_test.dart`, with 0 and with 100000 gems.*
- [x] B13. A scripted walkthrough of Episode 1 plays to the end.
  *unit: "a scripted walkthrough of Episode 1, with free choices".*
- [x] B14. Typing delay is 300 ms plus 30 ms a character, from 600 to 3500 ms, unless `typingMs` is set.
  *unit: `test/engine/pacing_test.dart`.*

## C. Save game

- [x] C1. Progress is JSON in `shared_preferences` with a `saveVersion`.
  *unit: `test/data/save_store_test.dart`.*
- [x] C2. The game is saved after every engine step.
  *widget: "every step is saved".*
- [x] C3. A save survives a restart, mid-episode.
  *device: app killed in the middle of both episodes, it went on at the same line.*
- [x] C4. A damaged or newer save shows a message and a way forward. It is never wiped silently.
  *unit: "a save that cannot be read is an error, and is kept". Widget: "a damaged save is only deleted when the player says so".*

## D. Screens

- [x] D1. First launch: short intro, fictional characters note, start button. Shown once.
  *widget at every size, "the intro shows once", device.*
- [x] D2. Inbox: threads, last message, time, unread dots.
  *widget at every size, device.*
- [x] D3. Chat: received and player bubbles, grouped.
  *widget at every size, device.*
- [x] D4. Chat: sender names in group threads.
  *widget at every size, device (Find Anu).*
- [x] D5. Chat: system lines.
  *widget at every size, device.*
- [x] D6. Chat: typing indicator.
  *widget at every size, device.*
- [x] D7. Chat: read receipts.
  *widget: "a reply is delivered, and then read", device.*
- [x] D8. Chat: reply options, with the gem cost on premium ones.
  *widget at every size, device.*
- [x] D9. Chat: locked options show their hint.
  *widget: "a locked reply cannot be sent", device.*
- [x] D10. Chat: wait countdown with a skip button.
  *widget: "a wait counts down" and "skipping a wait costs a gem", device.*
- [x] D11. Voice note with transcript. Plays when the file exists, and shows the transcript when it does not.
  *widget with and without the file, device without it. With a file: on the emulator with a generated test tone in a throwaway copy. No real recording exists yet.*
- [x] D12. Image viewer: zoomable, with the `alt` text. Shows the `alt` text when the file is missing.
  *widget with and without the file, zoom by buttons and fingers, device without it. With a file: on the emulator with a generated test picture in a throwaway copy.*
- [x] D13. Incoming call screen.
  *widget at every size, device.*
- [x] D14. In-call screen with captions. Works with the file missing.
  *widget: captions one by one, with a recording and with a broken file. Device without the file.*
- [x] D15. Code puzzle.
  *widget at every size, device.*
- [x] D16. Order puzzle.
  *widget at every size, by arrows and by dragging, device (both ways).*
- [x] D17. Choose puzzle.
  *widget at every size, device.*
- [x] D18. Puzzles: hints one at a time, wrong-answer feedback, skip.
  *widget and device, for all three puzzles.*
- [x] D19. Evidence Board: list.
  *widget at every size, device.*
- [x] D20. Evidence Board: detail.
  *widget at every size, device.*
- [x] D21. Evidence Board: empty state.
  *widget at every size, device at 412x915.*
- [x] D22. Episode list, with each episode's state in words.
  *widget at every size, device.*
- [x] D23. Episode end with the cliffhanger and the next episode.
  *widget at every size, device, for both episodes.*
- [x] D24. Gems: balance, and a clear "not enough gems" state. No real purchases.
  *widget at every size, device with 0 gems.*
- [x] D25. Settings: notifications.
  *widget and device: on, off, blocked by the phone, and the way to the phone settings.*
- [x] D26. Settings: quiet hours.
  *unit, widget and device.*
- [x] D27. Settings: night mode, per character, off by default.
  *widget: "night mode lets one person through", device.*
- [x] D28. Settings: reset progress, with confirmation.
  *widget: "starting over asks first", device.*
- [x] D29. Settings: credits and font licences.
  *widget at every size, device.*
- [x] D30. Original app icon in the brand colours, adaptive and themed.
  *device: app drawer and system settings. Drawn for this app, sources in `android/app/src/main/res`.*
- [x] D31. Splash screen in the brand colours.
  *device.*

## E. Real time and notifications

- [x] E1. A wait stores `resumeAt` in the save and continues when the time is up, even if the app was closed.
  *widget: "a wait that ended while the app was closed goes on", device with the app killed.*
- [x] E2. A local notification is scheduled for the end of the wait, with the node's text.
  *widget, device: a real notification with the app killed, in a release build.*
- [x] E3. The schedule mode is inexact. No exact-alarm permission is asked for.
  *review of `notification_service.dart` and of the permissions in the APK.*
- [x] E4. Permission is asked after the first cliffhanger, not at first launch.
  *widget: the phone is not asked before the end of Episode 1. Device.*
- [x] E5. Quiet hours by default: nothing arrives between 22:00 and 08:00.
  *unit and widget. Device: a wait ending at 2:41 a.m. was planned for 8:00. Android may deliver it a little later, as the alarm is inexact.*
- [x] E6. Night mode for a character lets their notification through at night.
  *widget. Device: with night mode on for Anu, the same notification moved to 2:41, and back to 8:00 with it off.*
- [x] E7. Notifications can be switched off in one place.
  *widget: "notifications go off and on".*
- [x] E8. Skipping or finishing a wait cancels its notification.
  *widget: "it is taken back when the wait is skipped" and "… ends".*
- [x] E9. Tapping the notification opens the right chat.
  *widget, device with the app killed.*
- [x] E10. Moving the phone clock back cannot trap the player in a wait longer than the story asked for.
  *unit: "moving the clock back cannot make a wait longer".*

## F. Layout quality

- [x] F1. All colours, type, spacing and radii come from theme tokens, on an 8-point grid.
  *unit: `test/app/theme_test.dart`. Searched `lib` for raw colours and sizes.*
- [x] F2. No overflow at 320x640, 360x800 and 412x915 dp, at text scale 1.0, 1.3 and 2.0, on every screen.
  *widget: `testEverySize` runs every screen at the 9 combinations and fails on overflow, cut titles and broken words. Device: every screen at 320x640 x2.0, 320x640 x1.0, 360x800 x1.3 and 412x915 x1.0, except the empty Evidence Board (412x915 only).*
- [x] F3. Nothing is hidden behind the keyboard, status bar or gesture bar.
  *widget: "the keyboard covers neither the code nor the button", device at the same sizes.*
- [x] F4. Tap targets are at least 48x48 dp.
  *widget: checked at the end of every `testEverySize` test.*
- [x] F5. Text contrast is at least 4.5:1.
  *unit for the tokens, widget at the end of every `testEverySize` test.*
- [x] F6. Icon buttons have labels.
  *widget at the end of every `testEverySize` test. Nobody has listened with TalkBack yet.*
- [x] F7. New messages scroll in smoothly when the player is at the bottom.
  *widget: "new messages stay in view at the bottom" and "new lines slide in without a jump or a bounce", device.*
- [x] F8. New messages never move the player who is reading older ones.
  *widget: "reading older messages is never disturbed", device.*
- [x] F9. Loading, empty and error states where they apply.
  *widget at every size: story that cannot be loaded, damaged save, empty inbox, empty board.*
- [x] F10. Android back works on every screen.
  *widget for home, chat, evidence, puzzle and calls. Device.*
- [x] F11. Motion is short, and is off when the phone asks for reduced motion.
  *widget: "nothing moves when the phone asks for reduced motion", for chats and calls.*
- [x] F12. Moon is used only for the one thing to look at.
  *review of every use of `moon`: unread dots, the main button, the pin of a clue, and the brand mark. Dev's colour in `story/characters.json` is the same yellow. That was there before, and is left to the team.*
- [x] F13. Every screen was screenshotted on a device, looked at, and fixed. Finals are in `docs/screenshots/`.
  *device, release build.*

## G. Episode 2

- [x] G1. `story/episodes/episode_02.json` follows the outline: Dev joins, the photo, the dormitory puzzle.
  *review against the plan, `npm run check`.*
- [x] G2. Original, in Episode 1's tone, with short lines.
  *review. Mani still has to read it.*
- [x] G3. At least one puzzle.
  *two: order and choose. Unit and device.*
- [x] G4. At least one premium choice.
  *one, for 3 gems. Unit and device.*
- [x] G5. Choices made in Episode 1 change something in Episode 2.
  *unit: 12 tests in `test/engine/episode_02_test.dart`. Device: three of the routes.*
- [x] G6. It ends on the outlined cliffhanger: the scratched name is Karthik, and the photo is nine years old.
  *unit and device.*
- [x] G7. The script is its own commit.
  *review: commit "write Episode 2, Wrong Number".*
- [x] G8. `npm run check` says "Story OK." and `docs/MEDIA_LIST.md` is up to date.
  *both run in a fresh clone.*

## H. Final test

- [x] H1. Both episodes played start to finish on a device with free choices.
  *device, release build, as a new player. All 10 gems were left at the end.*
- [x] H2. Both episodes played start to finish on a device with premium choices and puzzle skips.
  *device, release build. All premium replies, a hint and all three puzzles skipped. It ended with 0 gems.*
- [x] H3. Played offline.
  *device: the premium run was played in airplane mode.*
- [x] H4. App closed during a wait, then reopened.
  *device, with the app killed during the wait.*
- [x] H5. App restarted mid-episode.
  *device.*
- [x] H6. Notifications denied.
  *device: denied at the end of Episode 1. Episode 2 played to the end and nothing was planned.*
- [x] H7. Quiet hours.
  *device, see E5 and E6.*
- [x] H8. Zero gems.
  *device: replies and skips were refused, and Episode 2 was finished with 0 gems.*
- [x] H9. All tests and checks pass.
  *`dart format`, `flutter analyze`, `flutter test` (536 tests), `npm test`, `npm run check` and `npm run media`. Also on GitHub, on the pull request.*
- [x] H10. `flutter build apk --release` succeeds.
  *53.5 MB, signed with the debug key.*
- [x] H11. The whole diff was reviewed strictly, and what was found is fixed.
  *done. It led to the last commits on the branch: the end of an episode, clips that are tapped quickly, quiet nights, load errors, and the way out of a puzzle.*
- [x] H12. Docs match the app: `CLAUDE.md` steps ticked, README, ARCHITECTURE and MANI_TODO updated.
  *review.*
- [x] H13. `mvp` is pushed and a pull request to `main` is open.
  *pull request #1.*
