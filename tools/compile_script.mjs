// Turns a script (story/script/*.story) into the JSON the app plays.
//
// The script format is explained in docs/DATA_MODEL.md. In short: one line is one message, `==` changes
// the chat, `*` is a reply, and a deeper line belongs to the line above it.

import { ScriptError, bothOf, parseCondition, parseGroups, splitGroups, versionOf } from './script_lines.mjs';

/** Splits a script into a tree: a line owns the deeper lines below it. */
export function toTree(source) {
  const root = { indent: -1, children: [] };
  const stack = [root];
  source.split('\n').forEach((raw, index) => {
    const text = raw.trim();
    if (!text || text.startsWith('//')) return;
    const indent = raw.length - raw.trimStart().length;
    while (stack.at(-1).indent >= indent) stack.pop();
    const line = { text, number: index + 1, indent, children: [] };
    stack.at(-1).children.push(line);
    stack.push(line);
  });
  return root.children;
}

/** A short id made from the content, so inserting a line does not change the ids of the others. */
function hash(text) {
  let value = 0x811c9dc5;
  for (let i = 0; i < text.length; i++) {
    value = Math.imul(value ^ text.charCodeAt(i), 0x01000193) >>> 0;
  }
  return value.toString(36).padStart(7, '0').slice(-6);
}

const minutes = (clock) => {
  const match = /^(\d\d):(\d\d)$/.exec(clock);
  if (!match || Number(match[1]) > 23 || Number(match[2]) > 59) throw new ScriptError(`"${clock}" is not a time`);
  return Number(match[1]) * 60 + Number(match[2]);
};

const dayNumber = (date) => {
  const value = Date.parse(`${date}T00:00:00Z`);
  if (!/^\d{4}-\d\d-\d\d$/.test(date) || Number.isNaN(value)) throw new ScriptError(`"${date}" is not a date`);
  return value / 86400000;
};

const isEmpty = (object) => Object.keys(object).length === 0;

/** Removes what the app assumes anyway, to keep the files small. */
const compact = (object) =>
  Object.fromEntries(
    Object.entries(object).filter(
      ([, value]) =>
        value !== undefined && value !== null && value !== false && !(typeof value === 'object' && isEmpty(value)),
    ),
  );

const puzzleKinds = ['code', 'word', 'order', 'choose', 'connect', 'mark', 'morse', 'spot', 'tiles', 'tune', 'pattern'];

const commands = new Set(
  ('episode day side date == @ set :: -> beat window seen ticks rename react retract clue fact ask puzzle end ending').split(' '),
);

/** Writes the nodes of one script. */
class Writer {
  constructor(world, file, earlier) {
    this.world = world;
    this.file = file;
    this.earlier = earlier; // days compiled before this one, for quotes
    this.nodes = [];
    this.clues = {};
    this.open = []; // setters that wait for the id of the next node
    this.labels = new Map();
    this.jumps = [];
    this.ids = new Set();
    this.thread = null;
    this.quiet = false;
    this.condition = null; // what the blocks around this line ask for
    this.seconds = null;
    this.baseDay = null;
    this.day = 0;
    this.call = null;
    this.info = {};
  }

  /** Runs [work] and adds the file and line to any mistake in it. */
  at(line, work) {
    try {
      return work();
    } catch (error) {
      if (!(error instanceof ScriptError) || error.located) throw error;
      const located = new ScriptError(error.message, `${this.file}:${line.number}`);
      located.located = true;
      throw located;
    }
  }

  isVariable(word) {
    return Object.hasOwn(this.world.words.words, word.charAt(0).toLowerCase() + word.slice(1));
  }

  checkText(text) {
    for (const match of text.matchAll(/\{([^}]*)\}/g)) {
      if (!this.isVariable(match[1])) throw new ScriptError(`there is no word {${match[1]}} in words.json`);
    }
    return text;
  }

  isPerson(id) {
    return Object.hasOwn(this.world.people, id) || Object.hasOwn(this.world.words.roles, id);
  }

  newId(seed, wanted) {
    if (wanted) {
      if (this.ids.has(wanted)) throw new ScriptError(`the id "${wanted}" is used twice`);
      this.ids.add(wanted);
      return wanted;
    }
    const base = hash(seed);
    let id = base;
    for (let n = 2; this.ids.has(id); n++) id = `${base}_${n}`;
    this.ids.add(id);
    return id;
  }

  /** A seed for lines that look the same everywhere: the line before them tells them apart. */
  after(text) {
    return `${this.nodes.at(-1)?.id}|${text}`;
  }

  /** Adds a node after the ones before it. */
  add(type, seed, fields, { flows = true, id } = {}) {
    const node = { id: this.newId(`${type}|${this.thread}|${seed}`, id), type, ...fields };
    for (const set of this.open) set(node.id);
    this.open = flows ? [(next) => (node.next = next)] : [];
    this.nodes.push(node);
    return node;
  }

  place() {
    if (!this.thread) throw new ScriptError('say in which chat this happens first, with "== chat"');
    if (this.seconds === null) throw new ScriptError('say what time it is first, with "@ 21:40"');
    return { thread: this.thread, at: this.seconds, quiet: this.quiet };
  }

  pass(seconds) {
    if (this.seconds !== null) this.seconds += Math.max(1, Math.round(seconds));
  }

  setClock(clock) {
    const wanted = (this.day * 1440 + minutes(clock)) * 60;
    // An earlier time than now means the night went on.
    this.seconds = this.seconds !== null && wanted < this.seconds - 59 ? wanted + 86400 : wanted;
    this.day = Math.floor(this.seconds / 86400);
  }

  setDate(date) {
    const day = dayNumber(date);
    this.baseDay ??= day;
    this.day = day - this.baseDay;
    this.seconds = null;
  }

  quote(quote) {
    if (!quote) return undefined;
    const source = quote.day ? this.earlier.get(quote.day)?.nodes : this.nodes;
    if (!source) throw new ScriptError(`there is no day "${quote.day}" before this one`);
    const has = (text) => text?.includes(quote.text);
    const found = source.filter(
      (node) => node.thread === this.thread && (has(node.text) || node.options?.some((option) => has(option.text))),
    );
    if (found.length === 0) throw new ScriptError(`no message in this chat says "${quote.text}"`);
    return quote.day ? `${quote.day}/${found[0].id}` : found.at(-1).id;
  }

  picture(id) {
    if (!Object.hasOwn(this.world.pictures, id)) throw new ScriptError(`there is no picture "${id}" in pictures.json`);
    return id;
  }

  write(lines) {
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      this.at(line, () => {
        if (line.text.startsWith('* ')) {
          const options = [line];
          while (lines[i + 1]?.text.startsWith('* ')) options.push(lines[++i]);
          this.choice(options);
        } else if (/^if\s/.test(line.text)) {
          const cases = [line];
          while (/^(elif\s|else$)/.test(lines[i + 1]?.text ?? '')) cases.push(lines[++i]);
          this.branch(cases);
        } else {
          this.line(line);
        }
      });
    }
  }

  line(line) {
    const marked = /^(I|J)\|\s*(.*)$/s.exec(line.text) ?? /^\{\?([^}"]+)\}\s*(.*)$/s.exec(line.text);
    if (marked) {
      const source = { I: 'ira', J: 'joel' }[marked[1]] ?? marked[1];
      const inner = { ...line, text: marked[2] };
      // A message carries its condition itself. Anything else becomes an "if" with one line.
      if (!this.isMessage(inner.text)) {
        this.branch([{ ...line, text: `if ${source}`, children: [inner] }]);
        return;
      }
      this.speech(inner, parseCondition(source));
      return;
    }
    const { text } = line;
    const [word] = text.split(/\s/, 1);
    const rest = text.slice(word.length).trim();
    switch (word) {
      case 'episode':
      case 'day':
      case 'side': {
        const match = /^(\d+):\s*(.+)$/.exec(rest);
        if (!match) throw new ScriptError(`write "${word} 1: Title"`);
        this.info[word] = Number(match[1]);
        if (word !== 'episode') this.info.title = match[2];
        return;
      }
      case 'date':
        this.info.date ??= rest;
        this.setDate(rest);
        return;
      case '==': {
        const match = /^([a-z]+)(\s+quiet)?(?:\s+@\s*(\S+))?$/.exec(rest);
        if (!match) throw new ScriptError('write "== chat", "== chat quiet" or "== chat @ 21:40"');
        if (!Object.hasOwn(this.world.threads, match[1])) throw new ScriptError(`there is no chat "${match[1]}"`);
        this.thread = match[1];
        this.quiet = Boolean(match[2]);
        if (match[3]) this.setClock(match[3]);
        return;
      }
      case '@':
        this.setClock(rest);
        return;
      case 'set': {
        const { effects } = parseGroups([rest]);
        if (isEmpty(effects)) throw new ScriptError('"set" changes nothing');
        this.add('set', text, { effects });
        return;
      }
      case '::': {
        this.open.push((next) => this.labels.set(rest, next));
        return;
      }
      case '->': {
        this.jumps.push(...this.open.map((set) => ({ set, to: rest })));
        this.open = [];
        return;
      }
      case 'beat':
        if (!/^[1-6]$/.test(rest)) throw new ScriptError('a beat is 1 to 6 seconds');
        this.add('beat', this.after(text), { thread: this.thread, seconds: Number(rest) });
        this.pass(Number(rest));
        return;
      case 'window': {
        if (rest !== 'open' && rest !== 'close') throw new ScriptError('write "window open" or "window close"');
        if (rest === 'open') this.setClock('02:07');
        else this.setClock('02:10');
        this.add('window', text, { ...this.place(), open: rest === 'open' });
        return;
      }
      case 'seen':
        this.add('seen', text, { thread: this.thread, text: rest === 'auto' ? undefined : this.unquote(rest) });
        return;
      case 'ticks':
        if (!['sent', 'delivered', 'read'].includes(rest)) throw new ScriptError('write: ticks sent, ticks delivered or ticks read');
        this.add('ticks', text, { thread: this.thread, level: rest });
        return;
      case 'rename': {
        const match = /^"([^"]+)"(?:\s+as\s+([a-z]+))?$/.exec(rest);
        if (!match) throw new ScriptError('write: rename "New title"');
        if (match[2] && !this.isPerson(match[2])) throw new ScriptError(`there is no person "${match[2]}"`);
        this.add('rename', text, { thread: this.thread, title: this.checkText(match[1]), face: match[2] });
        return;
      }
      case 'react': {
        const match = /^([a-z]+)\s+(\S+)\s+"([^"]+)"$/.exec(rest);
        if (!match) throw new ScriptError('write: react who ❤️ "part of the message"');
        if (match[1] !== 'me' && !this.isPerson(match[1])) throw new ScriptError(`there is no person "${match[1]}"`);
        this.pass(2);
        this.add('react', text, {
          ...this.place(),
          from: match[1],
          emoji: match[2],
          of: this.quote({ text: match[3] }),
        });
        return;
      }
      case 'retract': {
        this.pass(3);
        this.add('retract', text, { ...this.place(), of: this.quote({ text: this.unquote(rest) }) });
        return;
      }
      case 'clue':
        this.clue(rest);
        return;
      case 'fact': {
        const match = /^([a-z]+):\s*(.+)$/.exec(rest);
        if (!match || (match[1] !== 'me' && !this.isPerson(match[1]))) throw new ScriptError('write "fact who: text"');
        this.add('fact', text, { about: match[1], text: this.checkText(match[2]) });
        return;
      }
      case 'ask': {
        const match = /^([a-z_]+)\s+"([^"]+)"\s+(\d+):\s*(.+)$/.exec(rest);
        if (!match) throw new ScriptError('write: ask name "Hint" 20: {name}');
        if (this.world.words.values[match[1]] !== null) throw new ScriptError(`"${match[1]}" cannot be typed`);
        this.pass(4);
        this.add('ask', text, {
          ...this.place(),
          var: match[1],
          hint: match[2],
          max: Number(match[3]),
          text: this.checkText(match[4]),
        });
        return;
      }
      case 'puzzle':
        this.puzzle(line, rest);
        return;
      case 'end':
        this.add('end', text, { text: this.checkText(this.unquote(rest)) }, { flows: false });
        return;
      case 'ending': {
        const match = /^([a-z_]+)\s+"([^"]+)":\s*(.+)$/.exec(rest);
        if (!match) throw new ScriptError('write: ending id "Title": text');
        const fields = { ending: match[1], title: match[2], text: this.checkText(match[3]) };
        this.add('end', text, fields, { flows: false });
        return;
      }
      default:
        this.speech(line, null);
    }
  }

  isMessage(text) {
    return !commands.has(text.split(/\s/, 1)[0]) && !/^[a-z]+ call /.test(text);
  }

  unquote(text) {
    const match = /^"([^"]*)"$/.exec(text);
    if (!match) throw new ScriptError(`put the text in quotes: ${text}`);
    return match[1];
  }

  /** `who: text`, `who voice: text`, `who photo id: caption` and so on. */
  speech(line, condition) {
    let source = line.text;
    // "photo sea: …" without a name comes from the main person of the chat.
    const main = this.world.threads[this.thread]?.with;
    if (main && /^(voice|photo|doc|place)\b[^:]*:/.test(source)) source = `${main} ${source}`;
    const match = /^([a-z]+)((?:\s+[a-z]+)?)(?:\s+([a-z0-9_]+))?(?:\s+"([^"]*)")?\s*:\s*(.*)$/s.exec(source);
    const known =
      match && (['me', 'note'].includes(match[1]) || (match[1] === 'sheet' && this.call) || this.isPerson(match[1]));
    const call = /^([a-z]+) call (voice|video)( out| missed)?( [a-z0-9_]+)?$/.exec(source);
    if (call) {
      this.startCall(line, call);
      return;
    }
    let from;
    let form = '';
    let id;
    let title;
    let words = source;
    if (known) {
      from = match[1];
      form = match[2].trim();
      id = match[3];
      title = match[4];
      words = match[5];
    } else {
      const thread = this.world.threads[this.thread];
      if (!thread) throw new ScriptError('say in which chat this happens first, with "== chat"');
      if (thread.kind !== 'direct') throw new ScriptError('say who writes this: a group has no main person');
      from = thread.with;
    }
    const { text, groups } = splitGroups(words, (word) => this.isVariable(word));
    const extra = parseGroups(groups);
    condition = bothOf(condition, extra.if);
    if (extra.cost || extra.lock || (extra.pass && form !== 'photo')) {
      throw new ScriptError('only a reply can have a price, and only replies and photos can be for the pass');
    }
    this.checkText(text);
    this.checkMember(from);
    const effects = isEmpty(extra.effects) ? undefined : extra.effects;
    const speed = from === 'me' ? 50 : (this.world.people[from]?.speed ?? 55);
    const seed = `${from}|${form}|${id ?? ''}|${text}|${condition ? JSON.stringify(condition) : ''}`;
    if (!text && !form && extra.pace === 'hes') {
      // Somebody starts to type and stops again.
      this.pass(3);
      this.add('typing', this.after(seed), { ...this.place(), from, if: condition });
      return;
    }
    const common = (type, fields) => {
      if (!text && !['photo', 'doc', 'place'].includes(type)) throw new ScriptError('this line has no text');
      const node = this.add(
        type,
        seed,
        { ...this.place(), from, ...fields, if: condition, quote: this.quote(extra.quote), pace: extra.pace, effects },
        { id: extra.id },
      );
      return node;
    };
    if (this.call) {
      if (form) throw new ScriptError('a call has only spoken lines and notes');
      this.pass(text.length / 14);
      if (extra.tile) this.checkMember(extra.tile);
      const shown = extra.picture
        ? { picture: this.picture(extra.picture), tile: extra.tile ?? (this.isPerson(from) ? from : undefined) }
        : {};
      if (from === 'note') this.add('sound', seed, { ...this.place(), text, if: condition, ...shown });
      else if (from === 'sheet') this.add('sheet', seed, { ...this.place(), text, if: condition, ...shown });
      else common('line', { text, ...this.sound(from, text, condition, extra.as), ...shown });
      return;
    }
    if (extra.picture) throw new ScriptError('only the lines of a call can change its picture');
    switch (form) {
      case '':
        if (from === 'note') {
          this.add('note', seed, { ...this.place(), text, if: condition });
          return;
        }
        this.pass(Math.min(30, (text.length * speed) / 1000 + 2));
        common('say', { text });
        if (extra.deleted || extra.edit) {
          const said = this.nodes.at(-1);
          this.pass(4);
          this.add(extra.deleted ? 'retract' : 'edit', `${seed}|after`, {
            ...this.place(),
            of: said.id,
            text: extra.edit ? this.checkText(extra.edit) : undefined,
            if: condition,
          });
        }
        return;
      case 'voice':
        this.pass(text.length / 12 + 3);
        common('voice', { text, ...this.sound(from, text, condition, extra.as) });
        return;
      case 'photo':
        this.pass(12);
        common('photo', { picture: this.picture(id), text, pass: extra.pass });
        return;
      case 'doc': {
        this.pass(12);
        if (!title) throw new ScriptError('a document needs a title in quotes');
        const rows = line.children.map((row) => this.checkText(row.text).split('|').map((cell) => cell.trim()));
        if (rows.length === 0) throw new ScriptError('a document needs rows below it');
        common('doc', { title: this.checkText(title), text, rows });
        return;
      }
      case 'place':
        this.pass(8);
        if (!title) throw new ScriptError('a place needs a title in quotes');
        common('place', { title, text });
        return;
      default:
        throw new ScriptError(`a message cannot be "${form}"`);
    }
  }

  checkMember(from) {
    if (['me', 'note', 'sheet'].includes(from)) return;
    const thread = this.world.threads[this.thread];
    if (!thread) throw new ScriptError('say in which chat this happens first, with "== chat"');
    const { roles } = this.world.words;
    const everybody = (id) => (roles[id] ? [id, ...Object.values(roles[id])] : [id]);
    const members = (thread.members ?? [thread.with]).flatMap(everybody);
    if (!this.call && !everybody(from).some((id) => members.includes(id))) {
      throw new ScriptError(`"${from}" is not in the chat "${this.thread}"`);
    }
  }

  /** The sound of a spoken line. `as` is for somebody who imitates somebody else. */
  sound(from, text, condition, as) {
    if (as && !this.world.people[as]) throw new ScriptError(`there is no person "${as}"`);
    if (from === 'me' && !as) return {};
    return { audio: this.audio(as ?? from, text, condition), voice: as ?? undefined };
  }

  /** The sound file of a spoken line, and who can speak it. */
  audio(from, text, condition) {
    if (text.includes('{')) throw new ScriptError('a recording cannot say a word that changes, such as {name}');
    const role = this.world.words.roles[from];
    const version = versionOf(bothOf(this.condition, condition));
    const people = role ? (version ? [role[version]] : [...new Set(Object.values(role).filter((p) => this.world.people[p]))]) : [from];
    const id = `${this.prefix}_${hash(`${from}|${text}`)}`;
    this.sounds ??= [];
    for (const person of people) this.sounds.push({ file: `${id}_${person}`, person, text });
    return id;
  }

  startCall(line, [, from, medium, way, picture]) {
    if (from !== 'me' && !this.isPerson(from)) throw new ScriptError(`there is no person "${from}"`);
    if (this.call) throw new ScriptError('a call cannot start inside a call');
    const kind = way?.trim();
    this.pass(20);
    if (kind === 'missed') {
      this.add('missed', this.after(line.text), { ...this.place(), from, video: medium === 'video' });
      return;
    }
    if (line.children.length === 0) throw new ScriptError('a call needs lines below it');
    const face = picture?.trim();
    this.add('call', this.after(line.text), {
      ...this.place(),
      from,
      video: medium === 'video',
      out: kind === 'out',
      picture: face ? this.picture(face) : undefined,
    });
    if (medium === 'video' && !face) throw new ScriptError('a video call needs a picture id');
    this.call = line;
    this.write(line.children);
    this.call = null;
    this.add('hangup', this.after(line.text), this.place());
  }

  choice(lines) {
    const start = this.seconds;
    const day = this.day;
    const exits = [];
    let latest = start;
    const options = [];
    const node = this.add('choice', lines.map((line) => line.text).join('|'), { ...this.place(), options }, { flows: false });
    for (const line of lines) {
      this.at(line, () => {
        const { text: source, groups } = splitGroups(line.text.slice(2), (word) => this.isVariable(word));
        const extra = parseGroups(groups);
        const match = /^\[([^\]]+)\]\s*(.*)$/s.exec(source);
        const label = match ? this.checkText(match[1]) : undefined;
        const text = this.checkText(match ? match[2] : source);
        const option = compact({
          label,
          text: text || undefined,
          cost: extra.cost || undefined,
          pass: extra.pass,
          if: extra.if,
          lock: extra.lock,
          effects: extra.effects,
        });
        options.push(option);
        this.seconds = start;
        this.day = day;
        this.pass(3);
        this.open = [(next) => (option.next = next)];
        const around = [this.thread, this.quiet, this.condition];
        this.condition = bothOf(this.condition, extra.if);
        this.write(line.children);
        [this.thread, this.quiet, this.condition] = around;
        exits.push(...this.open);
        latest = Math.max(latest, this.seconds);
      });
    }
    this.open = exits;
    this.seconds = latest;
    this.day = Math.floor(latest / 86400);
    return node;
  }

  branch(lines) {
    const start = this.seconds;
    const day = this.day;
    const exits = [];
    let latest = start;
    let closed = false;
    const cases = [];
    const node = this.add('branch', this.after(lines.map((line) => line.text).join('|')), { cases }, { flows: false });
    for (const line of lines) {
      this.at(line, () => {
        const condition = line.text === 'else' ? null : parseCondition(line.text.replace(/^(el)?if\s+/, ''));
        if (condition) {
          const branch = { if: condition };
          cases.push(branch);
          this.open = [(next) => (branch.next = next)];
        } else {
          closed = true;
          this.open = [(next) => (node.next = next)];
        }
        if (line.children.length === 0) throw new ScriptError('this case is empty');
        this.seconds = start;
        this.day = day;
        const around = [this.thread, this.quiet, this.condition];
        // "if ira … else …" has two versions: inside "else" it is Joel.
        const other = { ira: 'joel', joel: 'ira' }[versionOf(cases[0]?.if)];
        this.condition = bothOf(this.condition, condition ?? (other && lines.length === 2 ? { var: 'li', is: other } : null));
        this.write(line.children);
        [this.thread, this.quiet, this.condition] = around;
        exits.push(...this.open);
        if (this.seconds !== null) latest = Math.max(latest ?? 0, this.seconds);
      });
    }
    if (!closed) exits.push((next) => (node.next = next));
    this.open = exits;
    this.seconds = latest;
    if (latest !== null) this.day = Math.floor(latest / 86400);
  }

  clue(rest) {
    const match = /^([a-z][a-z0-9_]*)(?:\s+"([^"]+)"(?:\s+picture=([a-z0-9_]+))?:\s*(.+))?$/.exec(rest);
    if (!match) throw new ScriptError('write: clue id "Title": text');
    const [, id, title, picture, text] = match;
    if (title) {
      if (this.clues[id]) throw new ScriptError(`the clue "${id}" is described twice`);
      const words = this.checkText(text);
      this.clues[id] = compact({ title: this.checkText(title), text: words, picture: picture && this.picture(picture) });
    }
    this.add('clue', id, { clue: id, thread: this.thread, at: this.seconds });
  }

  puzzle(line, rest) {
    const match = /^([a-z]+)\s+([a-z][a-z0-9_]*)\s+"([^"]+)"$/.exec(rest);
    if (!match || !puzzleKinds.includes(match[1])) {
      throw new ScriptError(`write: puzzle kind id "Title". Kinds: ${puzzleKinds.join(', ')}`);
    }
    const [, kind, id, title] = match;
    const puzzle = { kind, title: this.checkText(title), ask: null, hints: [], reward: 1, tries: 3 };
    const list = (key) => (puzzle[key] ??= []);
    for (const child of line.children) {
      this.at(child, () => {
        const item = /^([+-])\s+(.+?)(?:\s*=>\s*(.+))?$/.exec(child.text);
        if (item) {
          list('items').push(compact({ text: this.checkText(item[2]), right: item[1] === '+', why: item[3] && this.checkText(item[3]) }));
          return;
        }
        const field = /^([a-z]+)(?:\s+([^:"]*?))?(?:\s*"([^"]*)")?\s*:\s*(.*)$/s.exec(child.text);
        if (!field) throw new ScriptError('cannot read this line of the puzzle');
        const [, key, name, quoted, value] = field;
        switch (key) {
          case 'ask':
          case 'done':
            puzzle[key] = this.checkText(value);
            return;
          case 'hint':
            puzzle.hints.push(this.checkText(value));
            return;
          case 'answer':
          case 'letters':
          case 'unit':
            puzzle[key] = value;
            return;
          case 'picture':
            puzzle.picture = this.picture(value);
            return;
          case 'sound':
            puzzle.sound = value;
            return;
          case 'size':
          case 'tries':
          case 'reward':
          case 'min':
          case 'max':
          case 'near':
            puzzle[key] = Number(value);
            return;
          case 'wrong':
            list('wrong').push({ answer: name, text: this.checkText(value) });
            return;
          case 'show':
            // What the puzzle plays or prints above the answer, for example the voice behind the noise.
            puzzle.show = this.checkText(value);
            return;
          case 'voice': {
            if (!this.isPerson(name)) throw new ScriptError(`there is no person "${name}"`);
            puzzle.show = this.checkText(value);
            puzzle.audio = this.audio(name, value, null);
            puzzle.voice = name;
            return;
          }
          case 'cards':
            puzzle.cards = value.split(/\s+/);
            return;
          case 'link': {
            const ends = /^([a-z0-9_]+)\s*-\s*([a-z0-9_]+)$/.exec(name ?? '');
            if (!ends) throw new ScriptError('write: link one - two: what it means');
            list('links').push({ a: ends[1], b: ends[2], text: this.checkText(value) });
            return;
          }
          case 'spot': {
            const numbers = (name ?? '').split(/\s+/).map(Number);
            if (numbers.length !== 3 || numbers.some(Number.isNaN)) throw new ScriptError('write: spot x y size "Name": text');
            list('spots').push({ x: numbers[0], y: numbers[1], r: numbers[2], name: quoted, text: this.checkText(value) });
            return;
          }
          default:
            throw new ScriptError(`a puzzle has no "${key}"`);
        }
      });
    }
    this.checkPuzzle(puzzle);
    this.add('puzzle', id, { thread: this.thread, at: this.seconds, puzzle: compact(puzzle) }, { id });
  }

  checkPuzzle(puzzle) {
    const need = (test, what) => {
      if (!test) throw new ScriptError(`this puzzle needs ${what}`);
    };
    const right = puzzle.items?.filter((item) => item.right).length ?? 0;
    need(puzzle.ask, '"ask:"');
    need(puzzle.done, '"done:"');
    need(puzzle.hints.length >= 1, 'at least one "hint:"');
    switch (puzzle.kind) {
      case 'code':
        need(/^\d{3,8}$/.test(puzzle.answer ?? ''), 'an "answer:" of 3 to 8 digits');
        break;
      case 'word':
      case 'morse':
        need(/^[A-Z0-9 ]{2,16}$/.test(puzzle.answer ?? ''), 'an "answer:" in capital letters');
        if (puzzle.letters) {
          const left = [...puzzle.letters];
          for (const letter of puzzle.answer.replaceAll(' ', '')) {
            const index = left.indexOf(letter);
            need(index >= 0, `the letter ${letter} in "letters:"`);
            left.splice(index, 1);
          }
        }
        break;
      case 'order':
        need((puzzle.items?.length ?? 0) >= 3, 'at least three "- " lines, in the right order');
        break;
      case 'choose':
        need(right === 1 && puzzle.items.length >= 3, 'three or more lines, with exactly one "+ "');
        break;
      case 'mark':
        need(right >= 2 && right < puzzle.items.length, 'two or more "+ " lines and some "- " lines');
        break;
      case 'connect': {
        need((puzzle.cards?.length ?? 0) >= 4, '"cards:" with at least four clues');
        need((puzzle.links?.length ?? 0) >= 2, 'at least two "link" lines');
        for (const { a, b } of puzzle.links) {
          need(puzzle.cards.includes(a) && puzzle.cards.includes(b), `the cards of the link ${a} - ${b}`);
        }
        break;
      }
      case 'spot':
        need(puzzle.picture && (puzzle.spots?.length ?? 0) >= 2, '"picture:" and at least two "spot" lines');
        break;
      case 'tiles':
        need(puzzle.picture, '"picture:"');
        puzzle.size ??= 3;
        break;
      case 'tune':
        need(Number.isInteger(Number(puzzle.answer)) && puzzle.min < puzzle.max && puzzle.near > 0, '"answer:", "min:", "max:" and "near:"');
        break;
      case 'pattern':
        need(/^[1-9](-[1-9]){3,8}$/.test(puzzle.answer ?? ''), 'an "answer:" such as 1-2-5-8');
        need(new Set(puzzle.answer.split('-')).size === puzzle.answer.split('-').length, 'every dot only once');
        break;
    }
  }

  finish() {
    for (const { set, to } of this.jumps) {
      const target = this.labels.get(to);
      if (!target) throw new ScriptError(`there is no label "${to}"`, this.file);
      set(target);
    }
    if (this.open.length > 0) throw new ScriptError('the story stops without an "end"', this.file);
    return this.nodes.map((node, index) => {
      const following = this.nodes[index + 1]?.id;
      const { next, ...rest } = node;
      return compact(next === following ? rest : node);
    });
  }
}

/**
 * Compiles one script.
 *
 * @param {string} source the script
 * @param {{file: string, id: string, world: object, earlier?: Map<string, object>}} context
 * @returns {{day: object, sounds: object[]}} what the app reads, and the sound files it needs
 */
export function compileScript(source, { file, id, world, earlier = new Map() }) {
  const writer = new Writer(world, file, earlier);
  writer.prefix = id;
  writer.write(toTree(source));
  const nodes = writer.finish();
  const { info } = writer;
  if (!info.title || !info.date || !info.episode) {
    throw new ScriptError('a script starts with "episode 1: …", "day 1: …" and "date 2026-09-08"', file);
  }
  return {
    day: {
      id,
      kind: info.side ? 'side' : 'day',
      episode: info.episode,
      number: info.side ?? info.day,
      title: info.title,
      date: info.date,
      clues: writer.clues,
      nodes,
    },
    sounds: writer.sounds ?? [],
  };
}
