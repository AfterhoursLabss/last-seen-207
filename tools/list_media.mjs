// Writes docs/MEDIA_LIST.md: every recording, picture and sound of the story, with its file name and its words.
//
//   npm run media
//
// Run it again whenever you add or change a voice note, a call, a photo or a sound in the story.

import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { compileAll, loadWorld, readScripts, storyDir } from './story.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');

/** Where the media of the app live. */
export const folders = { voice: 'assets/media/voice', pictures: 'assets/media/pictures', sound: 'assets/media/sound' };

const cell = (text) => String(text).replace(/\|/g, '\\|').replace(/\s+/g, ' ').trim();

/** Every sound that a puzzle plays. */
function soundsOf(days) {
  const sounds = new Map();
  for (const day of days.values()) {
    for (const node of day.nodes) {
      if (node.puzzle?.sound) sounds.set(node.puzzle.sound, `${day.id}, puzzle "${node.puzzle.title}"`);
    }
  }
  return sounds;
}

/** Everything the story plays or shows. */
export function collectMedia(world, days, recordings) {
  return {
    recordings: [...new Map(recordings.map((sound) => [sound.file, sound])).values()],
    pictures: Object.entries(world.pictures).map(([id, picture]) => ({ id, alt: picture.alt })),
    sounds: [...soundsOf(days)].map(([id, where]) => ({ id, where })),
  };
}

/** The list as Markdown. */
export function write({ recordings, pictures, sounds }, world, prompts) {
  const name = (id) => world.people[id]?.full ?? id;
  const lines = [
    '# Media list',
    '',
    'Written by `npm run media` in `tools/`. Do not edit it by hand.',
    '',
    'To replace a recording or a picture, save your file under the same name. Nothing else has to change.',
    '',
    `## Pictures (${pictures.length})`,
    '',
    `Folder: \`${folders.pictures}/\`. Format: WebP.`,
    '',
    '| File | What it shows | Prompt |',
    '|---|---|---|',
    ...pictures.map(({ id, alt }) => `| \`${id}.webp\` | ${cell(alt)} | ${cell(prompts[id] ?? 'Drawn by the app.')} |`),
    '',
    `## Recordings (${recordings.length})`,
    '',
    `Folder: \`${folders.voice}/\`. Format: AAC in an M4A file, mono.`,
    '',
    '| File | Day | Voice | Words |',
    '|---|---|---|---|',
    ...recordings.map((sound) => `| \`${sound.file}.m4a\` | ${sound.day} | ${cell(name(sound.person))} | ${cell(sound.text)} |`),
    '',
    `## Sounds in puzzles (${sounds.length})`,
    '',
    `Folder: \`${folders.sound}/\`.`,
    '',
    '| File | Where |',
    '|---|---|',
    ...sounds.map(({ id, where }) => `| \`${id}.m4a\` | ${cell(where)} |`),
    '',
  ];
  return lines.join('\n');
}

function main() {
  const world = loadWorld();
  const { days, sounds, errors } = compileAll(world, readScripts(world));
  if (errors.length > 0) {
    console.error('Fix the story first (npm run check), then run this again.');
    process.exitCode = 1;
    return;
  }
  const file = join(storyDir, 'picture_prompts.json');
  const prompts = existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {};
  const media = collectMedia(world, days, sounds);
  writeFileSync(join(root, 'docs', 'MEDIA_LIST.md'), write(media, world, prompts));
  console.log(`${media.pictures.length} pictures, ${media.recordings.length} recordings, ${media.sounds.length} sounds.`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main();
