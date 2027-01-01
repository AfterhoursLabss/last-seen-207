# MVP checklist

Every requirement for the MVP, from the build brief, `CLAUDE.md` and the docs. An item is ticked only after it was
tested. The note after it says how.

How to read the notes: **unit** is a Dart test of pure logic, **widget** is a Flutter widget test, **device** is the
Android emulator (`jt`, Android 14, API 34), **review** is reading the code or the diff.

## A. Ground rules

- [ ] A1. `flutter doctor` was run and problems reported.
- [ ] A2. `npm ci`, `npm test` and `npm run check` pass before the build starts.
- [ ] A3. Work is on branch `mvp`, in build order, with small plain-word commits and no AI attribution.
- [ ] A4. Flutter app at the repo root, Android only, project name `last_seen_207`.
- [ ] A5. `applicationId` and `namespace` are `space.afterhourslabs.lastseen207`, and `MainActivity` is in that package.
- [ ] A6. App label is "Last Seen 2:07".
- [ ] A7. English only, portrait only, dark theme only.
- [ ] A8. No backend, payments, ads or analytics. The release build asks for no internet permission.
- [ ] A9. No media invented or downloaded. `assets/audio`, `assets/video` and `assets/images` hold no story media.
- [ ] A10. Figtree and Tenor Sans with their OFL texts are copied from savvo.app.
- [ ] A11. Every package was checked on pub.dev first, and the commit body says why it is needed.
- [ ] A12. No TODOs, dead buttons, placeholder screens or skipped tests.
- [ ] A13. `public_member_api_docs` is on and `flutter analyze` says "No issues found!".
- [ ] A14. The story check workflow is kept, and a workflow for `flutter analyze` and `flutter test` is added.
- [ ] A15. No secrets or keystores are committed.
- [ ] A16. No story text in Dart code.

## B. Engine (pure Dart)

- [ ] B1. Models are immutable, with `const` constructors and `copyWith` where state changes.
- [ ] B2. The engine has no Flutter imports and never touches disk or network.
- [ ] B3. All 13 node types load from JSON, and a broken file gives a clear error.
- [ ] B4. Conditions: unset flag is false, `equals`, evidence, trust from 0 with `min`, `all`, `any`, `not`.
- [ ] B5. `branch` takes the first true case, otherwise `else`.
- [ ] B6. Effects: flags, trust, gems, evidence.
- [ ] B7. Time comes from a `Clock`. Nothing in the engine calls `DateTime.now()` outside the system clock.
- [ ] B8. A premium option is taken only if the balance covers it. Gems never go below zero.
- [ ] B9. Code answers ignore case and spaces. Order and choose answers are checked.
- [ ] B10. A puzzle can be skipped after `skipAfterAttempts` wrong tries, and not before.
- [ ] B11. `evidenceOnSolve` adds its clues only when the puzzle is solved.
- [ ] B12. Every episode in `story/episodes/` is walked, and every path reaches an `end`.
- [ ] B13. A scripted walkthrough of Episode 1 plays to the end.
- [ ] B14. Typing delay is 300 ms plus 30 ms a character, from 600 to 3500 ms, unless `typingMs` is set.

## C. Save game

- [ ] C1. Progress is JSON in `shared_preferences` with a `saveVersion`.
- [ ] C2. The game is saved after every engine step.
- [ ] C3. A save survives a restart, mid-episode.
- [ ] C4. A damaged or newer save shows a message and a way forward. It is never wiped silently.

## D. Screens

- [ ] D1. First launch: short intro, fictional characters note, start button. Shown once.
- [ ] D2. Inbox: threads, last message, time, unread dots.
- [ ] D3. Chat: received and player bubbles, grouped.
- [ ] D4. Chat: sender names in group threads.
- [ ] D5. Chat: system lines.
- [ ] D6. Chat: typing indicator.
- [ ] D7. Chat: read receipts.
- [ ] D8. Chat: reply options, with the gem cost on premium ones.
- [ ] D9. Chat: locked options show their hint.
- [ ] D10. Chat: wait countdown with a skip button.
- [ ] D11. Voice note with transcript. Plays when the file exists, and shows the transcript when it does not.
- [ ] D12. Image viewer: zoomable, with the `alt` text. Shows the `alt` text when the file is missing.
- [ ] D13. Incoming call screen.
- [ ] D14. In-call screen with captions. Works with the file missing.
- [ ] D15. Code puzzle.
- [ ] D16. Order puzzle.
- [ ] D17. Choose puzzle.
- [ ] D18. Puzzles: hints one at a time, wrong-answer feedback, skip.
- [ ] D19. Evidence Board: list.
- [ ] D20. Evidence Board: detail.
- [ ] D21. Evidence Board: empty state.
- [ ] D22. Episode list, with each episode's state in words.
- [ ] D23. Episode end with the cliffhanger and the next episode.
- [ ] D24. Gems: balance, and a clear "not enough gems" state. No real purchases.
- [ ] D25. Settings: notifications.
- [ ] D26. Settings: quiet hours.
- [ ] D27. Settings: night mode, per character, off by default.
- [ ] D28. Settings: reset progress, with confirmation.
- [ ] D29. Settings: credits and font licences.
- [ ] D30. Original app icon in the brand colours, adaptive and themed.
- [ ] D31. Splash screen in the brand colours.

## E. Real time and notifications

- [ ] E1. A wait stores `resumeAt` in the save and continues when the time is up, even if the app was closed.
- [ ] E2. A local notification is scheduled for the end of the wait, with the node's text.
- [ ] E3. The schedule mode is inexact. No exact-alarm permission is asked for.
- [ ] E4. Permission is asked after the first cliffhanger, not at first launch.
- [ ] E5. Quiet hours by default: nothing arrives between 22:00 and 08:00.
- [ ] E6. Night mode for a character lets their notification through at night.
- [ ] E7. Notifications can be switched off in one place.
- [ ] E8. Skipping or finishing a wait cancels its notification.
- [ ] E9. Tapping the notification opens the right chat.
- [ ] E10. Moving the phone clock back cannot trap the player in a wait longer than the story asked for.

## F. Layout quality

- [ ] F1. All colours, type, spacing and radii come from theme tokens, on an 8-point grid.
- [ ] F2. No overflow at 320x640, 360x800 and 412x915 dp, at text scale 1.0, 1.3 and 2.0, on every screen.
- [ ] F3. Nothing is hidden behind the keyboard, status bar or gesture bar.
- [ ] F4. Tap targets are at least 48x48 dp.
- [ ] F5. Text contrast is at least 4.5:1.
- [ ] F6. Icon buttons have labels.
- [ ] F7. New messages scroll in smoothly when the player is at the bottom.
- [ ] F8. New messages never move the player who is reading older ones.
- [ ] F9. Loading, empty and error states where they apply.
- [ ] F10. Android back works on every screen.
- [ ] F11. Motion is short, and is off when the phone asks for reduced motion.
- [ ] F12. Moon is used only for the one thing to look at.
- [ ] F13. Every screen was screenshotted on a device, looked at, and fixed. Finals are in `docs/screenshots/`.

## G. Episode 2

- [ ] G1. `story/episodes/episode_02.json` follows the outline: Dev joins, the photo, the dormitory puzzle.
- [ ] G2. Original, in Episode 1's tone, with short lines.
- [ ] G3. At least one puzzle.
- [ ] G4. At least one premium choice.
- [ ] G5. Choices made in Episode 1 change something in Episode 2.
- [ ] G6. It ends on the outlined cliffhanger: the scratched name is Karthik, and the photo is nine years old.
- [ ] G7. The script is its own commit.
- [ ] G8. `npm run check` says "Story OK." and `docs/MEDIA_LIST.md` is up to date.

## H. Final test

- [ ] H1. Both episodes played start to finish on a device with free choices.
- [ ] H2. Both episodes played start to finish on a device with premium choices and puzzle skips.
- [ ] H3. Played offline.
- [ ] H4. App closed during a wait, then reopened.
- [ ] H5. App restarted mid-episode.
- [ ] H6. Notifications denied.
- [ ] H7. Quiet hours.
- [ ] H8. Zero gems.
- [ ] H9. All tests and checks pass.
- [ ] H10. `flutter build apk --release` succeeds.
- [ ] H11. The whole diff was reviewed strictly, and what was found is fixed.
- [ ] H12. Docs match the app: `CLAUDE.md` steps ticked, README, ARCHITECTURE and MANI_TODO updated.
- [ ] H13. `mvp` is pushed and a pull request to `main` is open.
