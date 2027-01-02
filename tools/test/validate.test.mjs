import test from 'node:test';
import assert from 'node:assert/strict';
import { loadStory, validateStory } from '../validate_story.mjs';

/** A fresh copy of the real story, so each test can break it in its own way. */
const fresh = () => structuredClone(loadStory());
const nodesOf = (story) => story.episodes[0].data.nodes;
const problems = (story) => validateStory(story).errors;

test('the real story is valid', () => {
  assert.deepEqual(problems(fresh()), []);
});

test('reports a link to a node that does not exist', () => {
  const story = fresh();
  nodesOf(story).m_karthik.next = 'nowhere';
  assert.ok(problems(story).some((e) => e.includes('"nowhere"')));
});

test('reports a node that can never be reached', () => {
  const story = fresh();
  nodesOf(story).lonely = { type: 'system', thread: 'anu', text: 'Nobody comes here', next: 'the_end' };
  assert.ok(problems(story).some((e) => e.startsWith('episode_01.json: lonely') && e.includes('never be reached')));
});

test('reports a loop in the story', () => {
  const story = fresh();
  nodesOf(story).m_there.next = 'm_karthik';
  assert.ok(problems(story).some((e) => e.includes('loop in the story')));
});

test('a choice must keep a free option', () => {
  const story = fresh();
  for (const option of nodesOf(story).c_identity.options) option.gemCost = 1;
  assert.ok(problems(story).some((e) => e.includes('at least one free option')));
});

test('a character can only speak in a thread they belong to', () => {
  const story = fresh();
  nodesOf(story).m_karthik.from = 'dev';
  assert.ok(problems(story).some((e) => e.includes('"dev" is not a member of thread "anu"')));
});

test('reports an unknown character', () => {
  const story = fresh();
  nodesOf(story).m_karthik.from = 'ghost';
  assert.ok(problems(story).some((e) => e.includes('unknown character "ghost"')));
});

test('reports unknown evidence', () => {
  const story = fresh();
  nodesOf(story).e_voice.evidenceId = 'ev_missing';
  assert.ok(problems(story).some((e) => e.includes('unknown evidence "ev_missing"')));
});

test('reports a flag that is read but never set', () => {
  const story = fresh();
  nodesOf(story).b_gate.cases[0].if = { flag: 'ghost_flag' };
  assert.ok(problems(story).some((e) => e.includes('flag "ghost_flag" is read but never set')));
});

test('reports a puzzle that is not defined', () => {
  const story = fresh();
  nodesOf(story).pz_gate.puzzleId = 'p_missing';
  assert.ok(problems(story).some((e) => e.includes('puzzle "p_missing" is not defined')));
});

test('reports a media id used twice', () => {
  const story = fresh();
  nodesOf(story).heard_1.clip = 'ep01_anu_001';
  assert.ok(problems(story).some((e) => e.includes('media id "ep01_anu_001" is already used')));
});

test('reports a missing field against the schema', () => {
  const story = fresh();
  delete nodesOf(story).m_karthik.text;
  assert.ok(problems(story).some((e) => e.includes('m_karthik') && e.includes('text')));
});

test('reports an unknown field against the schema', () => {
  const story = fresh();
  nodesOf(story).m_karthik.volume = 11;
  assert.ok(problems(story).some((e) => e.includes('volume')));
});

test('collects the audio and image files the story needs', () => {
  const { media } = validateStory(fresh());
  assert.deepEqual(media.audio.map((a) => a.clip), ['ep01_anu_001', 'ep01_anu_002', 'ep02_dev_001']);
  assert.deepEqual(media.images.map((i) => i.asset), ['ep01_plaque', 'ep02_letter', 'ep02_dormitory']);
});
