# Story data model

The whole story is plain JSON in `story/`. Writers edit these files, the app reads them, and `npm run check` (in `tools/`) catches mistakes before anyone plays.

```
story/
  characters.json        who can speak
  threads.json           the chat conversations (direct and group)
  evidence.json          every clue the player can collect
  episodes/
    episode_01.json      one file per episode
  schema/
    episode.schema.json  the exact shape an episode must have
```

The player is never a character. Their replies come from `choice` nodes and appear as the player's own bubbles.

## The small files

**`characters.json`** maps a character id to `name`, `short` (used in notifications and bubbles), `role` (a one-line note for writers) and `color` (bubble accent).

**`threads.json`** maps a thread id to `title`, `kind` (`direct` or `group`) and `members` (character ids). Only members can speak in a thread. The checker enforces that.

**`evidence.json`** maps an evidence id (always starts with `ev_`) to `title` and `description`, as shown on the Evidence Board.

## An episode

```json
{
  "$schema": "../schema/episode.schema.json",
  "id": "episode_01",
  "number": 1,
  "title": "2:07",
  "summary": "One line for the episode list.",
  "start": "t_time",
  "puzzles": { "p_gate_code": { "...": "see Puzzles" } },
  "nodes": { "t_time": { "type": "system", "thread": "anu", "text": "Tuesday, 2:07 a.m.", "next": "t_unknown" } }
}
```

`id` and `number` must match the file name. `start` is the first node. `nodes` is a graph: each node says where the story goes next. There is no list order to keep in sync.

Node ids are lowercase letters, digits and underscores. Episode 1 uses short prefixes (`m_` message, `v_` voice, `c_` choice, `b_` branch, `w_` wait, `e_` evidence, `pz_` puzzle). That is a habit, not a rule.

## Node types

| `type` | What the player sees | Fields (required first) | Continues to |
|---|---|---|---|
| `system` | A centred line: a timestamp, "Anu is sharing her live location" | `thread`, `text` | `next` |
| `message` | A text bubble, after a typing indicator | `from`, `thread`, `text`; `typingMs` (200 to 8000) | `next` |
| `voice` | A voice note with its transcript | `from`, `thread`, `clip`, `durationSec`, `transcript` | `next` |
| `image` | A photo, zoomable | `from`, `thread`, `asset`, `alt`; `caption` | `next` |
| `call` | An incoming voice or video call, with captions | `from`, `thread`, `kind` (`voice` or `video`), `clip`, `durationSec`, `lines` | `next` |
| `choice` | 2 to 4 reply options | `thread`, `options`; `prompt` | the chosen option's `next` |
| `wait` | A real-time pause with a label and a skip button | `seconds` (5 to 86400), `label`; `thread`, `notification` | `next` |
| `evidence` | "Added to the Evidence Board" | `evidenceId` | `next` |
| `set` | Nothing. Applies effects silently | `effects` | `next` |
| `branch` | Nothing. Picks a path from the game state | `cases` (list of `if` and `next`), `else` | first true case, otherwise `else` |
| `puzzle` | A puzzle screen | `puzzleId`, `onSolved`, `onSkipped` | `onSolved` or `onSkipped` |
| `jump` | Nothing. Joins branches | `to` | `to` |
| `end` | The cliffhanger card | `cliffhanger`; `nextEpisode` | nothing |

`voice`, `image` and `call` point at media by id. The file may not exist yet. The app must show the transcript, `alt` text or `lines` instead (see [MEDIA_LIST.md](MEDIA_LIST.md)).

### Choices

```json
{
  "type": "choice",
  "thread": "anu",
  "prompt": "She thinks you are someone else.",
  "options": [
    { "text": "This isn't Karthik. Who are you?", "effects": { "flags": { "posing_as_karthik": false } }, "next": "truth_1" },
    { "text": "How did you get this number?", "gemCost": 2, "next": "src_1" }
  ]
}
```

An option has `text` and `next`, and optionally `gemCost` (a premium option), `requires` (a condition), `lockedHint` (shown while `requires` is not met) and `effects`.

**Rule: every choice keeps at least one free option** with no `gemCost` and no `requires`. Gems add depth, never access to the main story. The checker fails the build otherwise.

### Effects

Used by `set` nodes and by options.

```json
{ "flags": { "gate_slow": true }, "trust": { "anu": 1, "dev": -1 }, "gems": 1, "evidence": ["ev_overheard"] }
```

- `flags`: name to `true`/`false`, a whole number or a short string.
- `trust`: change per character, from -5 to 5. Hidden from the player, shown only through tone.
- `gems`: gems given to the player (never negative; costs use `gemCost`).
- `evidence`: evidence ids to collect.

### Conditions

Used by `branch` cases and option `requires`. Each condition has exactly one key.

```json
{ "flag": "posing_as_karthik" }
{ "flag": "visits", "equals": 2 }
{ "evidence": "ev_gate_plaque" }
{ "trust": { "char": "anu", "min": 2 } }
{ "all": [ { "flag": "a" }, { "not": { "evidence": "ev_overheard" } } ] }
{ "any": [ { "flag": "a" }, { "flag": "b" } ] }
```

How the engine must read them:

- A flag that was never set counts as `false`. `{ "flag": "x" }` means "x is true". With `equals`, the flag must equal that value.
- Trust starts at 0 for every character. `min` means "at least".
- `branch` checks its cases in order and takes the first that is true.

### Puzzles

Defined once in the episode's `puzzles` (ids start with `p_`) and opened by a `puzzle` node. Every puzzle has `title`, `prompt`, `hints` (shown one at a time), `hintCostGems` (0 means free) and `skipAfterAttempts`. After that many wrong tries the player can skip, and the story goes on through `onSkipped`. A puzzle can never block the story.

| `type` | Extra fields | Player does |
|---|---|---|
| `code` | `answers` (list), `digits` | Types a code or word. Compared ignoring case and spaces. |
| `order` | `items` (3 or more, each `id` and `text`), `correctOrder` (item ids) | Puts items in order. |
| `choose` | `options` (2 or more, each `id` and `text`), `correct` (an option id) | Picks one answer. |

`evidenceOnSolve` (optional, evidence ids) adds clues when the puzzle is solved.

### Waits

`wait` is the real-time mechanic. The app stores when the wait ends, schedules a local notification with the `notification` text, and continues the story when the time is up, even if the app was closed. The player can skip with gems. The price of skipping is an app setting, not part of the story.

## What the checker enforces

`npm run check` fails (exit code 1) when:

1. An episode does not match the schema, including unknown or missing fields.
2. `id` or `number` does not match the file name, or `start` does not exist.
3. A link points at a node that does not exist, or at its own node.
4. A node can never be reached from `start`, the story loops back on itself, or there is no `end`.
5. `from` is not a known character, `thread` is unknown, or the speaker is not a member of that thread.
6. Evidence, trust characters or puzzles are referenced but not defined. An `order` or `choose` puzzle has an answer that is not in its list.
7. A choice has no free option.
8. A flag is read but never set anywhere (usually a typo).
9. The same media id is used twice.

It only warns about a puzzle that is defined but unused, and about a `nextEpisode` that is not written yet.

## Ids are permanent once shipped

Players will have saved games pointing at node ids, flags and evidence ids. After an episode is released:

- Never rename or delete a node, flag, evidence id or media id. Add new ones.
- Fix typos in `text`, `transcript` and `alt` freely. Those are not ids.
- If a scene must change shape, add new nodes and repoint the old ones.

The node ids are also the keys for translation later (Tamil, Tanglish), so keep them stable.

## Adding an episode

1. Copy `episode_01.json` to `episode_NN.json` and change `id`, `number`, `title`, `summary`.
2. Add any new characters, threads and evidence to the small files first.
3. Write the nodes. Keep every character's line short, the way people text.
4. `cd tools && npm run check`. Fix what it reports.
5. `npm run media`, then commit `docs/MEDIA_LIST.md` with the episode. CI fails if it is stale.
6. Hand the media list to whoever records voices and makes images.
