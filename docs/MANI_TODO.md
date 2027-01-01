# What to do on your side

Things the code cannot do for you: decisions, recordings, accounts and legal checks. Tick them off as you go.

## 1. Try the MVP

- [x] Decide the **app id**: `space.afterhourslabs.lastseen207`. It cannot change after the app is on the Play Store.
- [x] Confirm **Flutter** for the app.
- [ ] Play both episodes on a real phone. So far the app has only run on an Android 14 emulator.
- [ ] On that phone, close the app during a wait and see that the notification comes. Some makers stop apps in the background more strictly than the emulator does.
- [ ] Turn on TalkBack (the Android screen reader) and play a few minutes. The labels are tested, but nobody has listened to the app yet.

## 2. Story decisions for you and the Lab

These are the open questions from the plan (section 11).

- [ ] Do you like the mistaken-identity hook (Anu thinks you are Karthik) enough to build on?
- [ ] Language at launch: English only, or Tamil and Tanglish too? This changes how much you record.
- [ ] Voices for version 1: real people or AI voices?
- [ ] Who owns the story and who owns the engine?
- [ ] Start now, or after Reviva launches?
- [ ] **Review the Episode 2 script** ([`story/episodes/episode_02.json`](../story/episodes/episode_02.json)). Claude drafted it from the outline. Ids cannot change once it has shipped, so change them now if you want to. These details are not in the plan, so check that you want them in the story:
  - The dormitory photo was taken at 2:07 a.m., nine years ago.
  - At 2:34 Anu's phone sent Dev a contact card with your number, saved as Karthik.
  - The premium scene: three weeks ago Anu got an unsigned letter, "The warden's register did not burn. Last page, in pencil."
  - The hill road is closed at night for repairs, so somebody let the car through.
  - The Unknown Number knows the dormitory wall: "I know the wall. Count the names."
- [ ] Check no real school is called Marigold Hall. If one is, rename it everywhere (the schema and checker will catch missing references).
- [ ] Re-check the real-place facts in the plan (names, distances, access) before each release.

## 3. Audio (placeholders for now)

The exact list of lines to record is generated in [MEDIA_LIST.md](MEDIA_LIST.md). Episode 1 needs 2 voice notes, both from Anu. Episode 2 needs 1 voice call, from Dev.

- [ ] Record each line, or generate prototypes with a text-to-speech tool.
- [ ] Save the **compressed** file as `assets/audio/<clip>.m4a`, for example `assets/audio/ep01_anu_001.m4a`. The clip name must match the list exactly.
- [ ] Suggested format: mono AAC in an `.m4a`, 48 kHz, about 64 kbps. It is clear for speech and small.
- [ ] Keep raw recordings in `assets/_raw/` on your own disk. Git ignores that folder and `.wav` files.
- [ ] Anu is scared and whispering, not shouting. Record close to the mic, in a quiet room, and add a little real room sound.
- [ ] If you use AI voices: read the tool's terms for commercial use, and never clone a real person's voice without their written permission.
- [ ] If you use voice actors: agree in writing on payment, credit, and the right to use and edit the recording in a paid game.

Until a file exists, the app shows the transcript, so nothing is blocked.

## 4. Images and video

- [ ] `ep01_plaque`: a photo of a weathered brass plaque reading MARIGOLD HALL, EST. MCMLVIII. Make it a prop or generate it. Do not photograph a real school's sign. Save as `assets/images/ep01_plaque.webp` (or `.png`). Keep it under about 300 KB.
- [ ] `ep02_letter` and `ep02_dormitory`, as described in [MEDIA_LIST.md](MEDIA_LIST.md). The dormitory puzzle depends on the second one: the sloping ceiling and the six names must be easy to see.
- [ ] Check each file in the app once it is there. Playback and zoom were only tried with generated test files.
- [ ] Video calls: Episodes 1 and 2 have none. Leave `assets/video/` empty for the MVP. Later, keep each call clip short and compressed, and do not commit raw masters. GitHub rejects any file over 100 MiB, so big videos will need another home.
- [ ] Music and sound effects: use only what you made or what is licensed for commercial games. Note the source and licence of each file in a `assets/CREDITS.md`.

## 5. Google Play

Follow the same route you used for Savvo.

- [ ] Make an upload key and set up release signing. Release builds use the debug key for now, which the Play Store refuses. Keep the keystore and `key.properties` out of git.
- [ ] Take the "Add 10 gems for testing" button out, or hide it, before anybody outside the test group gets the app.

- [ ] Create the new app in Play Console with the final app id.
- [ ] Privacy policy page on the AfterHours Labs site (required for store listings).
- [ ] Data safety form: list only what the app collects. Update it before adding analytics, ads or accounts.
- [ ] Content rating questionnaire. The themes are suspense and a missing person, with violence kept off-screen, so answer it honestly.
- [ ] Store listing text that says the characters are fictional.
- [ ] In-app products (gem packs, season pass) only after the MVP works. Prices need a look at Play Console first, because the fee depends on your account and region.
- [ ] Closed testing with real friends before any public release.

## 6. Accounts and services (later, not for the MVP)

- [ ] Firebase or Supabase project, if you want cloud saves, push and content updates.
- [ ] AdMob account, only if you add rewarded ads. India ad rates are low, so do not count on them.
- [ ] Crash reporting, if you want it.

## 7. Legal and safety checks

This is a checklist, not legal advice. Ask someone qualified if you are unsure.

- [ ] Real places, invented wrongdoing: the school, trust, police officer and everyone accused of anything are fictional. No real institution or person is named as guilty.
- [ ] "Fictional characters" note in the store listing. The app shows it on the first screen and under Settings, Credits.
- [x] Night notifications stay opt-in and easy to mute.
- [ ] Choose a licence or keep all rights reserved. Savvo is MIT, but a paid game's story, audio and art are usually kept proprietary. Decide with the Lab, then add a `LICENSE` file.

## 8. When you finish a piece of the above

Tell Claude Code what changed (for example "ep01 audio recorded, added to assets/audio"). It should run `npm run check` and `npm run media`, and commit the result.
