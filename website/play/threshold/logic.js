// Where do you draw the line? A valued network and a threshold. Pure; tested with node --test.
import { makeGraph, components } from '../src/graph.js';

export const GROUPS = {
  a: { name: 'Team A', shape: 'circle', color: '#e07a5f' },
  b: { name: 'Team B', shape: 'square', color: '#3f8fb5' },
  c: { name: 'Team C', shape: 'diamond', color: '#6a9a4c' },
};

export const NODES = [
  { id: 1, name: 'Ada', group: 'a', x: 110, y: 130 },
  { id: 2, name: 'Ben', group: 'a', x: 300, y: 110 },
  { id: 3, name: 'Cleo', group: 'a', x: 200, y: 280 },
  { id: 4, name: 'Dan', group: 'a', x: 90, y: 430 },
  { id: 5, name: 'Eva', group: 'a', x: 340, y: 410 },
  { id: 6, name: 'Femi', group: 'a', x: 220, y: 545 },
  { id: 7, name: 'Gita', group: 'b', x: 510, y: 320 },
  { id: 8, name: 'Hugo', group: 'b', x: 530, y: 530 },
  { id: 9, name: 'Ivy', group: 'b', x: 690, y: 470 },
  { id: 10, name: 'Jamal', group: 'b', x: 660, y: 280 },
  { id: 11, name: 'Kit', group: 'b', x: 810, y: 400 },
  { id: 12, name: 'Lena', group: 'c', x: 760, y: 120 },
  { id: 13, name: 'Milo', group: 'c', x: 910, y: 240 },
  { id: 14, name: 'Nadia', group: 'c', x: 920, y: 80 },
];

// [a, b, talks]: how many times the two talked in a month (each pair listed once).
export const EDGES = [
  [1, 2, 9], [1, 3, 6], [1, 4, 5], [2, 3, 8], [3, 4, 7], [3, 5, 2], [4, 5, 6], [4, 6, 1], [5, 6, 5], // Team A
  [5, 7, 3], [6, 8, 2], // the only two ties between Team A and Team B: weak ones
  [7, 8, 6], [7, 9, 1], [7, 10, 4], [8, 9, 10], [9, 10, 7], [9, 11, 2], [10, 11, 8], // Team B
  [10, 12, 6], [11, 13, 5], // Team B to Team C: two fairly strong ties
  [12, 13, 9], [12, 14, 4], [13, 14, 7], // Team C
];

export const N = NODES.length;
export const PAIRS = (N * (N - 1)) / 2;
export const MIN_T = 1;
export const MAX_T = Math.max(...EDGES.map((e) => e[2]));
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const groupOf = (id) => NODES.find((n) => n.id === id).group;

/** The ties that count at threshold t: value >= t (the rule of nwdichotomize, threshold(t)). */
export const tiesAt = (t, edges = EDGES) => edges.filter((e) => e[2] >= t);

/**
 * Everything the board and the panel show at threshold t. Density as nwsummarize computes it
 * for an undirected network: ties / (n(n-1)/2), here ties / 91. Components as nwcomponents
 * counts them: every node is in one, so an isolated person is a component of one.
 */
export function at(t, edges = EDGES) {
  const ties = tiesAt(t, edges);
  const graph = makeGraph(NODES.map((n) => n.id), ties);
  const comps = components(graph);
  const isolates = comps.filter((c) => c.length === 1).map((c) => c[0]).sort((a, b) => a - b);
  return { t, ties: ties.length, density: ties.length / PAIRS, components: comps.length, comps, isolates, graph };
}

export const TABLE = Array.from({ length: MAX_T - MIN_T + 1 }, (_, i) => at(MIN_T + i));

/** The smallest threshold at which there is more than one component. */
export const breakPoint = (edges = EDGES) => {
  for (let t = MIN_T; t <= MAX_T + 1; t++) if (at(t, edges).components > 1) return t;
  return null;
};
export const BREAK_AT = breakPoint();
/** The classroom follow-up: Eva and Gita talk 6 times instead of 3. */
export const FOLLOW_UP_EDGES = EDGES.map((e) => (e[0] === 5 && e[1] === 7 ? [5, 7, 6] : e));
export const FOLLOW_UP_BREAK = breakPoint(FOLLOW_UP_EDGES);
/** The ties lost exactly at the break: the bridge(s). */
export const BRIDGES = EDGES.filter((e) => e[2] === BREAK_AT - 1 && at(BREAK_AT).comps.some((c) => c.includes(e[0]) && !c.includes(e[1])));
/** How many of the ties still counted just before the break are stronger than the bridge. */
export const STRONGER_THAN_BRIDGE = tiesAt(BREAK_AT - 1).filter((e) => e[2] > BREAK_AT - 1).length;
/** The first threshold at which somebody has no tie left. */
export const FIRST_ISOLATE_AT = TABLE.find((r) => r.isolates.length > 0).t;

/** Format a density as nwsummarize prints it (.198). */
export const fmtDensity = (d) => d.toFixed(3).replace(/^0/, '');

/** Width class of a tie by its value (thicker = more talks). */
export const widthClass = (v) => (v >= 8 ? 'w4' : v >= 5 ? 'w3' : v >= 3 ? 'w2' : 'w1');

// ---------- game state ----------
// stage: 'guess' -> 'try' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'guess', guess: null, t: MIN_T, maxSeen: MIN_T, sawBreak: false };
}

export function setGuess(state, value) {
  const v = value === '' || value == null ? null : Number(value);
  return { ...state, guess: Number.isFinite(v) ? v : null };
}

export function startTry(state) {
  return { ...state, stage: 'try', t: MIN_T };
}

export function setThreshold(state, t) {
  const v = Math.max(MIN_T, Math.min(MAX_T, Math.round(Number(t))));
  return { ...state, t: v, maxSeen: Math.max(state.maxSeen, v), sawBreak: state.sawBreak || v >= BREAK_AT };
}

/** How the guess compares with the real break point: 'right' | 'early' | 'late' | null. */
export function judgeGuess(guess) {
  if (guess == null) return null;
  return guess === BREAK_AT ? 'right' : guess < BREAK_AT ? 'early' : 'late';
}
