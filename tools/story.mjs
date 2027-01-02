// Compiles the scripts and checks the whole story.
//
//   npm run build     write story/days/*.json from story/script/*.story
//   npm run check     check the story, and that the JSON is up to date
//
// What is checked, besides the script format itself:
//   1. Every line can be reached, and every path ends.
//   2. Flags and clues exist before something asks for them.
//   3. Design rules: every choice has a free way on, the night chat opens after three puzzles,
//      a recording exists once, ids are unique.

import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { compileScript } from './compile_script.mjs';
import { ScriptError, walkCondition } from './script_lines.mjs';
import { newGame, playDay, random } from './simulate.mjs';

const here = dirname(fileURLToPath(import.meta.url));

/** The folder with the story. */
export const storyDir = resolve(here, '..', 'story');

/** Reads the people, chats, words and pictures. */
export function loadWorld(dir = storyDir) {
  const read = (name) => {
    try {
      return JSON.parse(readFileSync(join(dir, 'world', `${name}.json`), 'utf8'));
    } catch (error) {
      throw new Error(`world/${name}.json: ${error.message}`);
    }
  };
  return {
    people: read('people'),
    threads: read('threads'),
    words: read('words'),
    pictures: read('pictures'),
    season: read('season'),
  };
}

/** Compiles every script, in the order of the season. Side stories come after their episode. */
export function compileAll(world, scripts) {
  const errors = [];
  const days = new Map();
  const sounds = [];
  for (const [id, source] of scripts) {
    try {
      const compiled = compileScript(source, { file: `${id}.story`, id, world, earlier: days });
      days.set(id, compiled.day);
      sounds.push(...compiled.sounds.map((sound) => ({ ...sound, day: id })));
    } catch (error) {
      if (!(error instanceof ScriptError)) throw error;
      errors.push(error.message);
    }
  }
  return { days, sounds, errors };
}

/** The scripts of a folder, in playing order. */
export function readScripts(world, dir = storyDir) {
  const order = world.season.episodes.flatMap((episode) => [...episode.days, episode.side]).filter(Boolean);
  const scripts = new Map();
  for (const id of order) {
    const file = join(dir, 'script', `${id}.story`);
    if (existsSync(file)) scripts.set(id, readFileSync(file, 'utf8'));
  }
  return scripts;
}

/** Where a node can lead. */
function targets(node, following) {
  const next = node.next ?? following;
  switch (node.type) {
    case 'choice':
      return node.options.map((option) => option.next);
    case 'branch':
      return [...node.cases.map((branch) => branch.next), next];
    case 'end':
      return [];
    default:
      return [next];
  }
}

/** Checks compiled days against each other and against the design rules. */
export function checkDays(world, days) {
  const errors = [];
  const warnings = [];
  const flags = new Map(); // flag -> where it is set
  const clues = new Set();
  const asked = [];
  const people = new Set([...Object.keys(world.people), ...Object.keys(world.words.roles)]);

  for (const day of days.values()) {
    const fail = (message) => errors.push(`${day.id}: ${message}`);
    const say = (node) => `"${(node.text ?? node.puzzle?.title ?? node.options?.[0]?.text ?? node.type).slice(0, 40)}"`;
    const index = new Map(day.nodes.map((node, i) => [node.id, i]));
    Object.keys(day.clues).forEach((clue) => clues.add(clue));

    const effects = (found) => {
      for (const flag of Object.keys(found?.flags ?? {})) flags.set(flag, day.id);
      for (const clue of found?.clues ?? []) if (!clues.has(clue)) fail(`the clue "${clue}" is not described yet`);
      for (const who of Object.keys(found?.trust ?? {})) if (!people.has(who)) fail(`nobody is called "${who}"`);
      for (const [name, value] of Object.entries(found?.vars ?? {})) {
        const allowed = world.words.values[name];
        if (allowed === undefined) fail(`there is no value "${name}" in words.json`);
        else if (allowed !== null && !allowed.includes(value)) fail(`"${value}" is not one of ${allowed.join(', ')}`);
      }
    };
    const ask = (condition) => condition && walkCondition(condition, (kind, name) => asked.push({ kind, name, day }));

    // Loops would make a day endless, so every link must lead on.
    const reached = new Set([0]);
    day.nodes.forEach((node, i) => {
      if (!reached.has(i)) fail(`${say(node)} can never be reached`);
      const following = day.nodes[i + 1]?.id;
      for (const target of targets(node, following)) {
        const to = index.get(target);
        if (to === undefined) fail(`${say(node)} leads nowhere`);
        else if (to <= i) fail(`${say(node)} leads back`);
        else reached.add(to);
      }
      ask(node.if);
      effects(node.effects);
      if (node.type === 'clue' && !clues.has(node.clue)) fail(`the clue "${node.clue}" is not described yet`);
      if (node.type === 'choice') {
        const free = node.options.some((option) => !option.cost && !option.pass && !option.if);
        const covered = ['ira', 'joel'].every((version) =>
          node.options.some(
            (option) => !option.cost && !option.pass && (!option.if || JSON.stringify(option.if) === JSON.stringify({ var: 'li', is: version })),
          ),
        );
        if (!free && !covered) fail(`the choice ${say(node)} has no free reply that is always open`);
        if (node.options.length > 4) fail(`the choice ${say(node)} has more than four replies`);
        for (const option of node.options) {
          ask(option.if);
          effects(option.effects);
          if (!option.text && !option.label) fail(`a reply of ${say(node)} is empty`);
        }
      }
      if (node.type === 'branch') node.cases.forEach((branch) => ask(branch.if));
      if (node.type === 'puzzle') {
        for (const card of node.puzzle.cards ?? []) {
          if (!clues.has(card)) fail(`the puzzle ${say(node)} uses the clue "${card}", which is not described yet`);
        }
      }
      if (node.type === 'say' && node.text.length > 260) warnings.push(`${day.id}: long message ${say(node)}`);
    });

  }
  for (const { kind, name, day } of asked) {
    if (kind === 'flag' && !flags.has(name)) errors.push(`${day.id}: asks for the flag "${name}", which nothing sets`);
    if (kind === 'clue' && !clues.has(name)) errors.push(`${day.id}: asks for the clue "${name}", which does not exist`);
    if (kind === 'trust' && !people.has(name)) errors.push(`${day.id}: nobody is called "${name}"`);
    if (kind === 'var' && world.words.values[name] === undefined) errors.push(`${day.id}: there is no value "${name}"`);
  }
  const read = new Set(asked.filter((a) => a.kind === 'flag').map((a) => a.name));
  const unused = [...flags.keys()].filter((flag) => !read.has(flag));
  if (unused.length > 0) warnings.push(`set but never asked for: ${unused.join(', ')}`);
  return { errors, warnings };
}

/** Plays the whole season many times with random replies. Returns how long the days are, and how it ends. */
export function playSeason(days, { games = 60, pass = false } = {}) {
  const errors = new Set();
  const length = new Map();
  const endings = {};
  for (let game = 0; game < games; game++) {
    const next = random(game + 1);
    const state = { ...newGame(), pass };
    for (const day of days.values()) {
      if (day.kind === 'side' && !pass) continue;
      try {
        let solved = 0;
        const played = playDay(day, state, (open) => Math.floor(next() * open.length), (node) => {
          if (node.type === 'puzzle') solved++;
          if (node.type === 'window' && node.open && solved !== 3) {
            throw new Error(`${day.id}: the 2:07 chat opens after ${solved} puzzles instead of three`);
          }
        });
        if (day.kind === 'day' && solved !== 3) throw new Error(`${day.id}: has ${solved} puzzles instead of three`);
        const total = length.get(day.id) ?? { lines: 0, words: 0, choices: 0, puzzles: 0 };
        for (const key of Object.keys(total)) total[key] += played[key] / games;
        length.set(day.id, total);
        if (played.end.ending) endings[played.end.ending] = (endings[played.end.ending] ?? 0) + 1;
      } catch (error) {
        errors.add(error.message);
        break;
      }
    }
  }
  return { errors: [...errors], length, endings };
}

/** One line for each node, so changes are easy to read in a review. */
const format = (day) => {
  const { nodes, clues, ...head } = day;
  const lines = nodes.map((node) => `    ${JSON.stringify(node)}`);
  const cards = Object.entries(clues).map(([id, clue]) => `    ${JSON.stringify(id)}: ${JSON.stringify(clue)}`);
  const top = Object.entries(head).map(([key, value]) => `  ${JSON.stringify(key)}: ${JSON.stringify(value)},`);
  const block = (items) => (items.length ? `\n${items.join(',\n')}\n  ` : '');
  return `{\n${top.join('\n')}\n  "clues": {${block(cards)}},\n  "nodes": [${block(lines)}]\n}\n`;
};

function main(command) {
  const world = loadWorld();
  const { days, sounds, errors } = compileAll(world, readScripts(world));
  const folder = join(storyDir, 'days');
  mkdirSync(folder, { recursive: true });
  const problems = [...errors];
  let warnings = [];
  if (errors.length === 0) {
    const checked = checkDays(world, days);
    problems.push(...checked.errors);
    warnings = checked.warnings;
  }
  if (problems.length === 0) {
    for (const pass of [false, true]) problems.push(...playSeason(days, { pass }).errors);
  }
  if (command === 'build' && errors.length === 0) {
    for (const file of readdirSync(folder)) if (!days.has(file.replace('.json', ''))) rmSync(join(folder, file));
    for (const day of days.values()) writeFileSync(join(folder, `${day.id}.json`), format(day));
  } else if (problems.length === 0) {
    for (const day of days.values()) {
      const file = join(folder, `${day.id}.json`);
      if (!existsSync(file) || readFileSync(file, 'utf8') !== format(day)) {
        problems.push(`story/days/${day.id}.json is out of date: run "npm run build"`);
      }
    }
  }
  warnings.forEach((warning) => console.log(`note: ${warning}`));
  if (problems.length > 0) {
    problems.forEach((problem) => console.error(`error: ${problem}`));
    console.error(`\n${problems.length} problem(s).`);
    process.exitCode = 1;
    return;
  }
  const { length, endings } = playSeason(days, { pass: true });
  let lines = 0;
  for (const [id, day] of length) {
    lines += day.lines;
    const row = [`${Math.round(day.lines)} lines`, `${Math.round(day.words)} words`, `${Math.round(day.choices)} choices`];
    console.log(`${id}  ${row.join(', ')}, ${Math.round(day.puzzles)} puzzles  ${days.get(id).title}`);
  }
  console.log(`In one game: about ${Math.round(lines)} lines. Recordings: ${new Set(sounds.map((s) => s.file)).size}.`);
  if (Object.keys(endings).length) console.log('Endings of 60 random games:', endings);
  console.log('Story OK.');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main(process.argv[2] ?? 'check');
