import assert from 'node:assert/strict';
import { test } from 'node:test';
import { compileScript } from '../compile_script.mjs';
import { parseCondition, parseGroups, splitGroups, versionOf } from '../script_lines.mjs';
import { newGame, holds, playDay } from '../simulate.mjs';
import { checkDays, compileAll, loadWorld, playSeason, readScripts } from '../story.mjs';

const world = { ...loadWorld(), pictures: { sea: { alt: 'The sea.' } } };

const head = 'episode 1: One\nday 1: First\ndate 2026-09-08\n== li @ 21:40\n';
const compile = (body, { id = 'd01', earlier } = {}) =>
  compileScript(`${head}${body}\nend "Done."`, { file: `${id}.story`, id, world, earlier });
const nodes = (body, options) => compile(body, options).day.nodes;
const puzzle = (id) => `puzzle code ${id} "Lock"\n    ask: Code?\n    answer: 1234\n    hint: No.\n    done: Yes.`;

test('conditions follow the usual order: not, and, or', () => {
  assert.deepEqual(parseCondition('a & !b | li>=3'), {
    any: [{ all: [{ flag: 'a' }, { not: { flag: 'b' } }] }, { trust: 'li', min: 3 }],
  });
  assert.deepEqual(parseCondition('(a | b) & work=nurse'), {
    all: [{ any: [{ flag: 'a' }, { flag: 'b' }] }, { var: 'work', is: 'nurse' }],
  });
  assert.deepEqual(parseCondition('ira & clue:x & pass'), {
    all: [{ var: 'li', is: 'ira' }, { clue: 'x' }, { pass: true }],
  });
  for (const broken of ['', 'a &', '(a', 'a b', 'li>=x', 'work=']) {
    assert.throws(() => parseCondition(broken), /condition/, broken);
  }
});

test('the version of a condition is found inside "and"', () => {
  assert.equal(versionOf(parseCondition('a & joel')), 'joel');
  assert.equal(versionOf(parseCondition('a')), null);
});

test('groups come off both ends of a line, and words stay', () => {
  const isWord = (word) => word === 'name';
  assert.deepEqual(splitGroups('{hes} Hi {name} {li+1}', isWord), { text: 'Hi {name}', groups: ['hes', 'li+1'] });
  assert.deepEqual(splitGroups('{name} is here {name}', isWord), { text: '{name} is here {name}', groups: [] });
});

test('groups hold effects, prices, conditions and quotes', () => {
  const read = parseGroups(['3g li+2 amma-1 +kept -lost city=chennai clue:x gems+2', '?a "Ask first"', 're "hello you"']);
  assert.deepEqual(read.effects, {
    trust: { li: 2, amma: -1 },
    flags: { kept: true, lost: false },
    vars: { city: 'chennai' },
    clues: ['x'],
    gems: 2,
  });
  assert.equal(read.cost, 3);
  assert.deepEqual(read.if, { flag: 'a' });
  assert.equal(read.lock, 'Ask first');
  assert.deepEqual(read.quote, { day: null, text: 'hello you' });
  assert.throws(() => parseGroups(['banana']), /cannot read "banana"/);
});

test('a line without a name comes from the main person of the chat', () => {
  const [first, second] = nodes('Hello.\nme: Hi.');
  assert.equal(first.from, 'li');
  assert.equal(second.from, 'me');
  assert.throws(() => nodes('== block\nHello.'), /d01.story:6: say who writes this/);
  assert.throws(() => nodes('== amma\nselvi: Hello.'), /"selvi" is not in the chat "amma"/);
});

test('replies branch and come together again', () => {
  const day = compile('* Yes {+yes}\n    Good.\n* [Shrug]\nAnyway.').day;
  const [choice, good, anyway] = day.nodes;
  assert.deepEqual(choice.options, [
    { text: 'Yes', effects: { flags: { yes: true } }, next: good.id },
    { label: 'Shrug', next: anyway.id },
  ]);
  assert.equal(good.next, undefined, 'the next line in the file follows by itself');
});

test('"if" leads to one case, and "else" catches the rest', () => {
  const day = compile('* A {+a}\n* B\nif a\n    You said A.\nelse\n    You said B.\nBye.').day;
  for (const [option, expected] of [[0, 'You said A.'], [1, 'You said B.']]) {
    const seen = [];
    playDay(day, newGame(), () => option, (node) => node.type === 'say' && seen.push(node.text));
    assert.deepEqual(seen, [expected, 'Bye.']);
  }
});

test('marks show a line to one version only', () => {
  const [ira, joel] = nodes('I| ayyo\nJ| Aiyo.');
  assert.deepEqual(ira.if, { var: 'li', is: 'ira' });
  assert.deepEqual(joel.if, { var: 'li', is: 'joel' });
  const wrapped = nodes('I| fact li: Sings.\nHello.');
  assert.equal(wrapped[0].type, 'branch', 'anything that is not a message becomes an "if"');
});

test('the clock follows the typing, and an earlier time is the next day', () => {
  const at = nodes('One.\n@ 23:58\nTwo.\n@ 02:07\nThree.').map((node) => node.at);
  assert.ok(at[0] > 21 * 3600 + 40 * 60);
  assert.equal(Math.floor(at[1] / 60), 23 * 60 + 58);
  assert.equal(Math.floor(at[2] / 60), 24 * 60 + 2 * 60 + 7);
});

test('a reply does not take longer than its slowest way', () => {
  const [, long, , after] = nodes('* A\n    A very long answer, which needs some time to write down.\n* B\n    No.\nAfter.');
  assert.ok(after.at > long.at);
});

test('an earlier date is before the first day', () => {
  const [old] = nodes('date 2026-03-13\n@ 19:20\nDid you eat.');
  assert.ok(old.at < 0);
});

test('quotes, reactions and deletions find their message', () => {
  const [first, answer, react, gone, retract] = nodes('Hello you.\nme: Hi. {re "Hello"}\nreact me ❤️ "Hello"\nI know {del}');
  assert.equal(answer.quote, first.id);
  assert.equal(react.of, first.id);
  assert.equal(retract.type, 'retract');
  assert.equal(retract.of, gone.id);
  assert.throws(() => nodes('me: Hi. {re "Never said"}'), /no message in this chat says/);
  const earlier = new Map([['d01', compile('Hello you.').day]]);
  const [later] = nodes('me: Hi. {re d01 "Hello"}', { id: 'd02', earlier });
  assert.match(later.quote, /^d01\//);
});

test('a recording has one file for each voice that can speak it', () => {
  const files = (body) => compile(body).sounds.map((sound) => sound.file.split('_').at(-1));
  assert.deepEqual(files('voice: Hello'), ['ira', 'joel']);
  assert.deepEqual(files('I| voice: Hello'), ['ira']);
  assert.deepEqual(files('if ira\n    voice: Hello\nelse\n    voice: Hello again'), ['ira', 'joel']);
  assert.throws(() => compile('voice: Hello {name}'), /a recording cannot say/);
});

test('a call holds its own lines and replies', () => {
  const types = nodes('li call voice\n    li: Hello.\n    note: Rain.\n    * Hi\n        li: You came.').map((node) => node.type);
  assert.deepEqual(types, ['call', 'line', 'sound', 'choice', 'line', 'hangup', 'end']);
  assert.throws(() => nodes('li call video\n    li: Hello.'), /a video call needs a picture/);
});

test('a line of a call can change the picture, of one person too', () => {
  const [, turned, spoken] = nodes('li call video sea\n    note: A fan. {pic:sea@bala}\n    li: Hello. {pic:sea}');
  assert.equal(turned.picture, 'sea');
  assert.equal(turned.tile, 'bala');
  assert.equal(spoken.tile, 'li');
  assert.throws(() => nodes('li: Hello. {pic:sea}'), /only the lines of a call/);
  assert.throws(() => nodes('li call video sea\n    note: A fan. {pic:moon}'), /no picture "moon"/);
});

test('messages can stay without a second tick', () => {
  const [ticks] = nodes('ticks sent\nme: Hello.');
  assert.deepEqual([ticks.type, ticks.level], ['ticks', 'sent']);
  assert.throws(() => nodes('ticks green'), /ticks sent/);
});

test('a silent call shows sheets of paper, and only a call can', () => {
  const [call, sheet, sound] = nodes('li call video sea\n    sheet: hi {name}\n    note: No sound.');
  assert.equal(call.type, 'call');
  assert.deepEqual([sheet.type, sheet.text], ['sheet', 'hi {name}']);
  assert.equal(sound.type, 'sound');
  // Outside a call the word is not known, so it is part of the sentence.
  assert.equal(nodes('sheet: hi')[0].text, 'sheet: hi');
});

test('somebody can speak with the voice of somebody else', () => {
  const { day, sounds } = compile('== li\nbala voice: Open the gate. {as coach}');
  const [voice] = day.nodes;
  assert.deepEqual([voice.from, voice.voice], ['bala', 'coach']);
  assert.deepEqual(sounds.map((sound) => sound.person), ['coach']);
  assert.throws(() => compile('bala voice: Hello. {as nobody}'), /there is no person "nobody"/);
});

test('ids stay the same when a line is added', () => {
  const before = nodes('One.\nTwo.').map((node) => node.id);
  const after = nodes('One.\nNew.\nTwo.').map((node) => node.id);
  assert.deepEqual(after.filter((id) => before.includes(id)), before);
});

test('mistakes are reported with the line', () => {
  const cases = [
    ['Hello {nmae}.', /d01.story:5: there is no word \{nmae\}/],
    ['photo moon: Look', /there is no picture "moon"/],
    ['== mars', /there is no chat "mars"/],
    ['Hello.\n-> nowhere', /there is no label "nowhere"/],
    ['puzzle code x "Lock"\n    ask: ?\n    hint: -\n    done: -', /needs an "answer:"/],
    ['puzzle choose x "Who"\n    ask: ?\n    - a\n    - b\n    - c\n    hint: -\n    done: -', /exactly one/],
    ['Hello. {3g}', /only a reply can have a price/],
  ];
  for (const [body, expected] of cases) assert.throws(() => compile(body), expected);
});

test('the checker finds what the author forgot', () => {
  const problems = (body) => checkDays(world, new Map([['d01', compile(body).day]])).errors.join('\n');
  assert.match(problems('if never\n    Hello.'), /asks for the flag "never", which nothing sets/);
  assert.match(problems('* Buy {3g}\n* Beg {pass}'), /no free reply/);
  assert.match(problems('clue ghost'), /the clue "ghost" is not described yet/);
  assert.match(problems('set nobody+1'), /nobody is called "nobody"/);
  assert.match(problems('set pron=it'), /"it" is not one of he, she, they/);
  assert.equal(problems('* {?ira} I\n* {?joel} J'), '', 'one free reply for each version is enough');
});

test('a day has three puzzles, and the night chat comes after them', () => {
  const errors = (body) => playSeason(new Map([['d01', compile(body).day]]), { games: 1 }).errors.join();
  const three = ['a', 'b', 'c'].map(puzzle).join('\n');
  assert.equal(errors(`${three}\nwindow open\nHi.\nwindow close`), '');
  assert.match(errors(`${puzzle('a')}\nwindow open\nHi.`), /opens after 1 puzzles/);
  assert.match(errors(puzzle('a')), /has 1 puzzles instead of three/);
});

test('conditions are judged the way the app judges them', () => {
  const state = { ...newGame(), vars: { name: 'KARTHIK' }, trust: { li: 2 } };
  assert.ok(holds(parseCondition('name=karthik & li>=2 & !pass'), state));
  assert.ok(!holds(parseCondition('li>=3 | never'), state));
});

test('the real story compiles and can be played with and without the pass', () => {
  const real = loadWorld();
  const { days, errors } = compileAll(real, readScripts(real));
  assert.deepEqual(errors, []);
  assert.deepEqual(checkDays(real, days).errors, []);
  for (const pass of [false, true]) assert.deepEqual(playSeason(days, { games: 20, pass }).errors, []);
});
