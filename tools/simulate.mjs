// A small player for the checker. It plays days the way the app does, without pictures or timing,
// so the checker can look for dead ends and count how long a day is.

/** A new game. */
export const newGame = () => ({ vars: {}, flags: {}, trust: {}, clues: new Set(), pass: false, gems: 10 });

/** Whether [condition] holds in [state]. No condition always holds. */
export function holds(condition, state) {
  if (!condition) return true;
  if (condition.flag !== undefined) return state.flags[condition.flag] === true;
  if (condition.trust !== undefined) return (state.trust[condition.trust] ?? 0) >= condition.min;
  if (condition.clue !== undefined) return state.clues.has(condition.clue);
  if (condition.var !== undefined) {
    return (state.vars[condition.var] ?? '').toLowerCase() === condition.is.toLowerCase();
  }
  if (condition.pass !== undefined) return state.pass;
  if (condition.all) return condition.all.every((part) => holds(part, state));
  if (condition.any) return condition.any.some((part) => holds(part, state));
  return !holds(condition.not, state);
}

/** Applies the effects of a line or a reply. */
export function apply(effects, state) {
  Object.assign(state.flags, effects?.flags);
  Object.assign(state.vars, effects?.vars);
  for (const [who, amount] of Object.entries(effects?.trust ?? {})) {
    state.trust[who] = (state.trust[who] ?? 0) + amount;
  }
  for (const clue of effects?.clues ?? []) state.clues.add(clue);
  state.gems += effects?.gems ?? 0;
}

const shown = new Set(['say', 'voice', 'photo', 'doc', 'place', 'line', 'sheet', 'note']);

/**
 * Plays one day.
 *
 * @param {object} day a compiled day
 * @param {object} state changed in place
 * @param {(options: object[], node: object) => number} pick chooses one of the open replies
 * @param {(node: object) => void} [see] called for everything that happens
 */
export function playDay(day, state, pick, see = () => {}) {
  const index = new Map(day.nodes.map((node, i) => [node.id, i]));
  const after = (node, next) => (next ? index.get(next) : index.get(node.id) + 1);
  const count = { lines: 0, words: 0, choices: 0, puzzles: 0 };
  let at = 0;
  for (let steps = 0; steps < 5000; steps++) {
    const node = day.nodes[at];
    if (!node) throw new Error(`${day.id}: ran past the last line`);
    if (!holds(node.if, state)) {
      at = after(node, node.next);
      continue;
    }
    see(node);
    if (shown.has(node.type)) {
      count.lines++;
      count.words += (node.text ?? '').split(/\s+/).filter(Boolean).length;
      apply(node.effects, state);
    }
    switch (node.type) {
      case 'set':
        apply(node.effects, state);
        break;
      case 'clue':
        state.clues.add(node.clue);
        break;
      case 'ask':
        state.vars[node.var] ??= 'Arun';
        count.lines++;
        break;
      case 'puzzle':
        count.puzzles++;
        state.gems += node.puzzle.reward;
        break;
      case 'branch': {
        const chosen = node.cases.find((branch) => holds(branch.if, state));
        at = after(node, chosen ? chosen.next : node.next);
        continue;
      }
      case 'choice': {
        const open = node.options.filter(
          (option) => holds(option.if, state) && (state.pass || (!option.pass && (option.cost ?? 0) <= state.gems)),
        );
        if (open.length === 0) throw new Error(`${day.id}: no reply is open at ${node.id}`);
        const option = open[pick(open, node)];
        count.choices++;
        if (!state.pass) state.gems -= option.cost ?? 0;
        if (option.text) {
          count.lines++;
          count.words += option.text.split(/\s+/).length;
        }
        apply(option.effects, state);
        at = after(node, option.next);
        continue;
      }
      case 'end':
        return { ...count, end: node };
    }
    at = after(node, node.next);
  }
  throw new Error(`${day.id}: does not end`);
}

/** A random number maker that gives the same numbers for the same seed. */
export function random(seed) {
  let value = seed >>> 0;
  return () => {
    value = (value + 0x6d2b79f5) >>> 0;
    let t = Math.imul(value ^ (value >>> 15), 1 | value);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
