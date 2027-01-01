// Checks the story files in ../story.
//
//   npm run check     validate everything and print a short summary
//
// What it checks:
//   1. Every episode matches story/schema/episode.schema.json.
//   2. Every link points at a node that exists, nothing is unreachable, nothing loops.
//   3. Characters, threads, evidence, puzzles and flags are all defined before they are used.
//   4. Design rules: every choice keeps a free option, speakers belong to their thread,
//      media ids are unique.
//
// The checks live in validateStory() so tests can feed it broken stories.

import { readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import Ajv from 'ajv';

const here = dirname(fileURLToPath(import.meta.url));

/** Folder that holds characters.json, threads.json, evidence.json and episodes/. */
export const storyDir = resolve(here, '..', 'story');

/** Reads every story file from disk. Throws with the file name if one is not valid JSON. */
export function loadStory(dir = storyDir) {
  const read = (relativePath) => {
    try {
      return JSON.parse(readFileSync(join(dir, relativePath), 'utf8'));
    } catch (e) {
      throw new Error(`${relativePath}: ${e.message}`);
    }
  };
  const files = readdirSync(join(dir, 'episodes'))
    .filter((f) => /^episode_\d{2}\.json$/.test(f))
    .sort();
  return {
    schema: read('schema/episode.schema.json'),
    characters: read('characters.json'),
    threads: read('threads.json'),
    evidence: read('evidence.json'),
    episodes: files.map((file) => ({ file, data: read(`episodes/${file}`) })),
  };
}

/** The node ids a node can lead to. */
export function targetsOf(node) {
  switch (node.type) {
    case 'choice':
      return node.options.map((o) => o.next);
    case 'branch':
      return [...node.cases.map((c) => c.next), node.else];
    case 'puzzle':
      return [node.onSolved, node.onSkipped];
    case 'jump':
      return [node.to];
    case 'end':
      return [];
    default:
      return [node.next];
  }
}

/** Walks a condition and calls visit(kind, value) for every flag, evidence id and trust character in it. */
function walkCondition(cond, visit) {
  if (cond.flag !== undefined) visit('flag', cond.flag);
  if (cond.evidence !== undefined) visit('evidence', cond.evidence);
  if (cond.trust !== undefined) visit('trust', cond.trust.char);
  for (const key of ['all', 'any']) {
    if (cond[key]) cond[key].forEach((c) => walkCondition(c, visit));
  }
  if (cond.not) walkCondition(cond.not, visit);
}

function formatSchemaError(e) {
  const where = e.instancePath || '(top level)';
  const extra = e.params && e.params.additionalProperty ? ` "${e.params.additionalProperty}"` : '';
  const missing = e.params && e.params.missingProperty ? ` "${e.params.missingProperty}"` : '';
  return `${where} ${e.message}${extra}${missing}`;
}

/**
 * Validates a whole story.
 * @returns {{errors: string[], warnings: string[], media: {audio: object[], video: object[], images: object[]}, stats: object[]}}
 */
export function validateStory({ schema, characters, threads, evidence, episodes }) {
  const errors = [];
  const warnings = [];
  const media = { audio: [], video: [], images: [] };
  const stats = [];

  const ajv = new Ajv({ allErrors: true, strict: true, allowUnionTypes: true });
  const validateShape = ajv.compile(schema);

  const characterIds = new Set(Object.keys(characters));
  const threadIds = new Set(Object.keys(threads));
  const evidenceIds = new Set(Object.keys(evidence));
  const episodeIds = new Set(episodes.map((e) => e.data && e.data.id));

  for (const [threadId, thread] of Object.entries(threads)) {
    for (const member of thread.members) {
      if (!characterIds.has(member)) {
        errors.push(`threads.json: thread "${threadId}" has unknown member "${member}"`);
      }
    }
  }

  const flagsSet = new Set();
  const flagsRead = []; // { flag, where }
  const mediaOwners = new Map(); // asset id -> where it is used

  for (const { file, data: ep } of episodes) {
    const fail = (msg) => errors.push(`${file}: ${msg}`);
    const warn = (msg) => warnings.push(`${file}: ${msg}`);

    if (!validateShape(ep)) {
      for (const e of validateShape.errors) {
        if (e.keyword === 'if') continue; // noise: the real problem is reported by the "then" branch
        fail(formatSchemaError(e));
      }
      continue; // the graph checks below assume a well-formed episode
    }

    const expectedId = file.replace(/\.json$/, '');
    if (ep.id !== expectedId) fail(`id "${ep.id}" must match the file name "${expectedId}"`);
    if (ep.number !== Number(expectedId.slice(-2))) fail(`number ${ep.number} must match the file name`);

    const nodes = ep.nodes;
    const puzzles = ep.puzzles || {};
    if (!nodes[ep.start]) fail(`start node "${ep.start}" does not exist`);

    const typeCounts = {};
    let freeOptions = 0;
    let premiumOptions = 0;
    let words = 0;
    const puzzlesUsed = new Set();

    const checkCondition = (cond, where) =>
      walkCondition(cond, (kind, value) => {
        if (kind === 'flag') flagsRead.push({ flag: value, where: `${file} ${where}` });
        if (kind === 'evidence' && !evidenceIds.has(value)) fail(`${where}: unknown evidence "${value}"`);
        if (kind === 'trust' && !characterIds.has(value)) fail(`${where}: unknown character "${value}"`);
      });

    const checkEffects = (effects, where) => {
      if (!effects) return;
      for (const flag of Object.keys(effects.flags || {})) flagsSet.add(flag);
      for (const c of Object.keys(effects.trust || {})) {
        if (!characterIds.has(c)) fail(`${where}: trust change for unknown character "${c}"`);
      }
      for (const id of effects.evidence || []) {
        if (!evidenceIds.has(id)) fail(`${where}: unknown evidence "${id}"`);
      }
    };

    const claimAsset = (id, where) => {
      if (mediaOwners.has(id)) fail(`${where}: media id "${id}" is already used at ${mediaOwners.get(id)}`);
      else mediaOwners.set(id, `${file} ${where}`);
    };

    for (const [id, node] of Object.entries(nodes)) {
      typeCounts[node.type] = (typeCounts[node.type] || 0) + 1;

      // Links
      for (const target of targetsOf(node)) {
        if (!nodes[target]) fail(`${id}: points at "${target}", which does not exist`);
        else if (target === id) fail(`${id}: points at itself`);
      }

      // Speakers and threads
      if (node.thread !== undefined && !threadIds.has(node.thread)) {
        fail(`${id}: unknown thread "${node.thread}"`);
      }
      if (node.from !== undefined) {
        if (!characterIds.has(node.from)) {
          fail(`${id}: unknown character "${node.from}"`);
        } else if (threadIds.has(node.thread) && !threads[node.thread].members.includes(node.from)) {
          fail(`${id}: "${node.from}" is not a member of thread "${node.thread}"`);
        }
      }

      // Word count, for a rough sense of volume
      if (node.text) words += node.text.split(/\s+/).length;
      if (node.transcript) words += node.transcript.split(/\s+/).length;

      switch (node.type) {
        case 'voice':
          claimAsset(node.clip, id);
          media.audio.push({ episode: ep.id, node: id, clip: node.clip, from: node.from, durationSec: node.durationSec, transcript: node.transcript });
          break;
        case 'image':
          claimAsset(node.asset, id);
          media.images.push({ episode: ep.id, node: id, asset: node.asset, from: node.from, alt: node.alt, caption: node.caption || '' });
          break;
        case 'call':
          claimAsset(node.clip, id);
          media[node.kind === 'video' ? 'video' : 'audio'].push({
            episode: ep.id, node: id, clip: node.clip, from: node.from, durationSec: node.durationSec, transcript: node.lines.join(' / '), call: true,
          });
          break;
        case 'evidence':
          if (!evidenceIds.has(node.evidenceId)) fail(`${id}: unknown evidence "${node.evidenceId}"`);
          break;
        case 'set':
          checkEffects(node.effects, id);
          break;
        case 'branch':
          node.cases.forEach((c, i) => checkCondition(c.if, `${id} case ${i + 1}`));
          break;
        case 'puzzle':
          puzzlesUsed.add(node.puzzleId);
          if (!puzzles[node.puzzleId]) fail(`${id}: puzzle "${node.puzzleId}" is not defined in this episode`);
          break;
        case 'wait':
          break;
        case 'end':
          if (node.nextEpisode && !episodeIds.has(node.nextEpisode)) {
            warn(`${id}: next episode "${node.nextEpisode}" is not written yet`);
          }
          break;
        case 'choice': {
          const free = node.options.filter((o) => !o.gemCost && !o.requires);
          if (free.length === 0) {
            fail(`${id}: a choice needs at least one free option with no gem cost and no requirement`);
          }
          node.options.forEach((o, i) => {
            if (o.gemCost) premiumOptions += 1;
            else freeOptions += 1;
            if (o.requires) checkCondition(o.requires, `${id} option ${i + 1}`);
            checkEffects(o.effects, `${id} option ${i + 1}`);
          });
          break;
        }
        default:
          break;
      }
    }

    // Puzzles
    for (const [pid, p] of Object.entries(puzzles)) {
      if (!puzzlesUsed.has(pid)) warn(`puzzle "${pid}" is defined but never used`);
      for (const id of p.evidenceOnSolve || []) {
        if (!evidenceIds.has(id)) fail(`puzzle "${pid}": unknown evidence "${id}"`);
      }
      if (p.type === 'order') {
        const ids = p.items.map((i) => i.id);
        const sorted = [...p.correctOrder].sort().join(',');
        if (new Set(ids).size !== ids.length) fail(`puzzle "${pid}": item ids must be unique`);
        if (sorted !== [...ids].sort().join(',')) fail(`puzzle "${pid}": correctOrder must list every item exactly once`);
      }
      if (p.type === 'choose') {
        const ids = p.options.map((o) => o.id);
        if (new Set(ids).size !== ids.length) fail(`puzzle "${pid}": option ids must be unique`);
        if (!ids.includes(p.correct)) fail(`puzzle "${pid}": "correct" must be one of the option ids`);
      }
    }

    // Reachability and loops (depth-first from the start node)
    if (nodes[ep.start]) {
      const state = new Map(); // id -> 'open' | 'done'
      const visit = (id, path) => {
        if (state.get(id) === 'done') return;
        if (state.get(id) === 'open') {
          fail(`loop in the story: ${[...path.slice(path.indexOf(id)), id].join(' -> ')}`);
          return;
        }
        state.set(id, 'open');
        for (const t of targetsOf(nodes[id])) {
          if (nodes[t]) visit(t, [...path, id]);
        }
        state.set(id, 'done');
      };
      visit(ep.start, []);
      for (const id of Object.keys(nodes)) {
        if (!state.has(id)) fail(`${id}: can never be reached from the start`);
      }
      if (!Object.values(nodes).some((n) => n.type === 'end')) fail('the episode has no "end" node');
    }

    stats.push({ episode: ep.id, title: ep.title, nodes: Object.keys(nodes).length, typeCounts, freeOptions, premiumOptions, words });
  }

  // A flag that is read must be set somewhere, or it is probably a typo.
  for (const { flag, where } of flagsRead) {
    if (!flagsSet.has(flag)) errors.push(`${where}: flag "${flag}" is read but never set anywhere`);
  }

  return { errors, warnings, media, stats };
}

function main() {
  let story;
  try {
    story = loadStory();
  } catch (e) {
    console.error(`Could not read the story files. ${e.message}`);
    process.exit(2);
  }
  const { errors, warnings, stats } = validateStory(story);
  for (const w of warnings) console.warn(`warning: ${w}`);
  for (const e of errors) console.error(`error: ${e}`);
  for (const s of stats) {
    console.log(`${s.episode} "${s.title}": ${s.nodes} nodes, ${s.freeOptions} free and ${s.premiumOptions} premium options, about ${s.words} words`);
  }
  if (errors.length > 0) {
    console.error(`\n${errors.length} problem${errors.length === 1 ? '' : 's'} found.`);
    process.exit(1);
  }
  console.log('Story OK.');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main();
}
