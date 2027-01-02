// The small grammars inside a script line: conditions, and the {…} groups at the end of a line.

/** A mistake in a script, with the place where it is. */
export class ScriptError extends Error {
  constructor(message, where) {
    super(where ? `${where}: ${message}` : message);
    this.name = 'ScriptError';
  }
}

/** Words that stand for a condition of their own. `ira` and `joel` say who the love interest is. */
const shortcuts = {
  ira: { var: 'li', is: 'ira' },
  joel: { var: 'li', is: 'joel' },
  pass: { pass: true },
};

/**
 * Reads a condition such as `asked & !lied | li>=4`.
 *
 * Atoms: a flag name, `who>=3` for closeness, `var=value`, `clue:id`, `ira`, `joel`, `pass`.
 */
export function parseCondition(source) {
  const tokens = source.match(/>=|[&|!()]|[^\s&|!()<>]+/g) ?? [];
  let at = 0;
  const fail = (why) => {
    throw new ScriptError(`condition "${source.trim()}": ${why}`);
  };
  const list = (operator, key, part) => {
    const parts = [part()];
    while (tokens[at] === operator) {
      at++;
      parts.push(part());
    }
    return parts.length === 1 ? parts[0] : { [key]: parts };
  };
  const either = () => list('|', 'any', both);
  const both = () => list('&', 'all', single);
  const single = () => {
    const token = tokens[at++];
    if (token === undefined) fail('something is missing');
    if (token === '!') return { not: single() };
    if (token === '(') {
      const inner = either();
      if (tokens[at++] !== ')') fail('a bracket is not closed');
      return inner;
    }
    if (/^[&|)]$|^>=$/.test(token)) fail(`"${token}" is in the wrong place`);
    if (tokens[at] === '>=') {
      at++;
      const min = Number(tokens[at++]);
      if (!Number.isInteger(min)) fail('">=" needs a whole number');
      return { trust: token, min };
    }
    if (token.startsWith('clue:')) return { clue: token.slice(5) };
    if (token.includes('=')) {
      const [name, value] = token.split('=');
      if (!name || !value) fail(`"${token}" is not complete`);
      return { var: name, is: value };
    }
    if (!/^[a-z][a-z0-9_]*$/.test(token)) fail(`"${token}" is not a name`);
    return shortcuts[token] ?? { flag: token };
  };
  const result = either();
  if (at < tokens.length) fail(`"${tokens[at]}" is in the wrong place`);
  return result;
}

/** Calls visit(kind, value) for everything a condition asks about. */
export function walkCondition(condition, visit) {
  if (condition.flag !== undefined) visit('flag', condition.flag);
  if (condition.trust !== undefined) visit('trust', condition.trust);
  if (condition.clue !== undefined) visit('clue', condition.clue);
  if (condition.var !== undefined) visit('var', condition.var);
  for (const part of [...(condition.all ?? []), ...(condition.any ?? [])]) walkCondition(part, visit);
  if (condition.not) walkCondition(condition.not, visit);
}

/** Two conditions that must both hold. Either can be missing. */
export const bothOf = (a, b) => (a && b ? { all: [a, b] } : (a ?? b));

/** Which version of the story a condition belongs to: 'ira', 'joel', or null for both. */
export function versionOf(condition) {
  if (!condition) return null;
  if (condition.var === 'li') return condition.is;
  for (const part of condition.all ?? []) {
    const version = versionOf(part);
    if (version) return version;
  }
  return null;
}

/**
 * Takes the {…} groups off the start and the end of a line.
 *
 * `{name}` and the other text variables stay, because they are part of the sentence.
 */
export function splitGroups(line, isVariable) {
  let text = line;
  const groups = [];
  const first = /^\{([^{}]+)\}\s+(.*)$/s.exec(text);
  if (first && !isVariable(first[1])) {
    groups.push(first[1].trim());
    text = first[2];
  }
  const front = groups.length;
  for (;;) {
    const match = /^(.*?)\s*\{([^{}]*)\}$/s.exec(text);
    if (!match || isVariable(match[2])) break;
    groups.splice(front, 0, match[2].trim());
    text = match[1];
  }
  return { text, groups };
}

const empty = () => ({
  effects: {},
  cost: 0,
  pass: false,
  if: null,
  lock: null,
  pace: null,
  deleted: false,
  edit: null,
  quote: null,
  id: null,
  as: null,
  picture: null,
  tile: null,
});

/** Reads the {…} groups of one line into effects and options. */
export function parseGroups(groups) {
  const out = empty();
  const { effects } = out;
  for (const group of groups) {
    if (group.startsWith('?')) {
      const match = /^\?([^"]*)(?:"([^"]*)")?$/.exec(group);
      if (!match) throw new ScriptError(`cannot read {${group}}`);
      out.if = bothOf(out.if, parseCondition(match[1]));
      if (match[2]) out.lock = match[2];
      continue;
    }
    const tokens = group.match(/[^\s"]*"[^"]*"|\S+/g) ?? [];
    for (let i = 0; i < tokens.length; i++) {
      const token = tokens[i];
      const quoted = () => {
        const next = tokens[++i];
        if (!next?.startsWith('"')) throw new ScriptError(`"${token}" needs a text in quotes`);
        return next.slice(1, -1);
      };
      let match;
      if ((match = /^gems\+(\d+)$/.exec(token))) {
        effects.gems = (effects.gems ?? 0) + Number(match[1]);
      } else if ((match = /^([a-z][a-z0-9_]*)([+-]\d+)$/.exec(token))) {
        effects.trust = { ...effects.trust, [match[1]]: Number(match[2]) };
      } else if ((match = /^\+([a-z][a-z0-9_]*)$/.exec(token))) {
        effects.flags = { ...effects.flags, [match[1]]: true };
      } else if ((match = /^-([a-z][a-z0-9_]*)$/.exec(token))) {
        effects.flags = { ...effects.flags, [match[1]]: false };
      } else if ((match = /^([a-z][a-z0-9_]*)=(?:"([^"]*)"|(\S+))$/.exec(token))) {
        effects.vars = { ...effects.vars, [match[1]]: match[2] ?? match[3] };
      } else if ((match = /^clue:([a-z][a-z0-9_]*)$/.exec(token))) {
        effects.clues = [...(effects.clues ?? []), match[1]];
      } else if ((match = /^pic:([a-z][a-z0-9_]*)(?:@([a-z]+))?$/.exec(token))) {
        out.picture = match[1];
        out.tile = match[2] ?? null;
      } else if ((match = /^(\d+)g$/.exec(token))) {
        out.cost = Number(match[1]);
      } else if ((match = /^#([a-z][a-z0-9_]*)$/.exec(token))) {
        out.id = match[1];
      } else if (['hes', 'slow', 'fast', 'now'].includes(token)) {
        out.pace = token;
      } else if (token === 'pass') {
        out.pass = true;
      } else if (token === 'del') {
        out.deleted = true;
      } else if (token === 'edit') {
        out.edit = quoted();
      } else if (token === 'as') {
        out.as = tokens[++i];
      } else if (token === 're') {
        const day = /^[ds]\d\d$/.test(tokens[i + 1] ?? '') ? tokens[++i] : null;
        out.quote = { day, text: quoted() };
      } else {
        throw new ScriptError(`cannot read "${token}" in {${group}}`);
      }
    }
  }
  return out;
}
