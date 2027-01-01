# Last Seen 2:07

A real-time chat thriller for Android, made after the day job by [AfterHours Labs](https://afterhourslabs.space).

At 2:07 a.m. a stranger's whispered voice message lands on your phone. It was meant for a boy who vanished from a shut-down school nine years ago. You are not that boy, but she thinks you are. Through chat, voice notes, calls and photos, you find out where she went.

Working title. Story, characters and twists are original. Places are real (Yercaud, Salem district), but the school, the trust and every person in the story are invented.

## Status

Early. What exists so far:

| Done | Where |
|---|---|
| Game plan: story, characters, Season 1 outline, systems, money, roadmap | [`docs/GAME_PLAN.md`](docs/GAME_PLAN.md) |
| Story data model: a JSON format for episodes, with a schema and a checker | [`story/`](story/), [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) |
| Episode 1 written in that format | [`story/episodes/episode_01.json`](story/episodes/episode_01.json) |
| Intended app design | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |
| Audio, video and image files the story needs | [`docs/MEDIA_LIST.md`](docs/MEDIA_LIST.md) |
| Things only Mani can do (recording, Play Console, legal) | [`docs/MANI_TODO.md`](docs/MANI_TODO.md) |

Not started: the Flutter app, the backend, the audio and video files. Start with [`CLAUDE.md`](CLAUDE.md).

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
docs/        plan, data model, architecture, to-do list, generated media list
story/       characters, threads, evidence and episodes as JSON, plus the schema
tools/       story checker and media list generator (Node, one dependency)
assets/      audio, video and images go here (placeholders for now)
```

The Flutter app will live at the repo root, like `savvo.app`.

## Licence

Not chosen yet. Until one is added, all rights are reserved.
