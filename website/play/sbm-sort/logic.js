// Sort the matrix: blocks in an adjacency matrix. Pure; tested with node --test.
//
// A stochastic block model (help nwsbm, Bernoulli model, undirected): every person is in one
// block, and the chance of a tie depends only on the two blocks (the connectivity matrix e(pi)).
// The browser does not run nwsbm's variational EM. For a split into two blocks it computes the
// share of ties in each rectangle of the sorted matrix (block densities, the maximum-likelihood
// e(pi) for those memberships), and it finds the best split of all 2^12 by the classification
// log likelihood  sum over block pairs of  t log p + (n - t) log(1 - p)  (t ties among n pairs).
import { makeGraph, adjacency } from '../src/graph.js';

export const GROUPS = {
  design: { name: 'Design team', shape: 'circle', color: '#f47230' },
  sales: { name: 'Sales team', shape: 'square', color: '#257de0' },
};

// The board is shorter than usual: the matrix sits under it.
export const VIEWBOX = '0 0 1000 420';
export const NODES = [
  { id: 1, name: 'Ana', group: 'design', x: 163, y: 227 },
  { id: 2, name: 'Bo', group: 'design', x: 266, y: 145 },
  { id: 3, name: 'Cem', group: 'design', x: 292, y: 350 },
  { id: 4, name: 'Dina', group: 'design', x: 137, y: 94 },
  { id: 5, name: 'Eli', group: 'design', x: 459, y: 350 },
  { id: 6, name: 'Fay', group: 'design', x: 90, y: 337 },
  { id: 7, name: 'Gil', group: 'sales', x: 703, y: 233 },
  { id: 8, name: 'Hana', group: 'sales', x: 779, y: 121 },
  { id: 9, name: 'Ivo', group: 'sales', x: 659, y: 70 },
  { id: 10, name: 'Jade', group: 'sales', x: 910, y: 347 },
  { id: 11, name: 'Kai', group: 'sales', x: 760, y: 350 },
  { id: 12, name: 'Lou', group: 'sales', x: 905, y: 172 },
];

// Four busy people (two in each team) work with each other and with most others;
// the other eight work mostly with the busy four, across the teams as much as inside them.
export const CORE = [1, 2, 7, 8];
const WORKS_WITH = { 3: [1, 2, 7], 4: [1, 2, 8], 5: [2, 7, 8], 6: [1, 7, 8], 9: [1, 7, 8], 10: [2, 7, 8], 11: [1, 2, 8], 12: [1, 2, 7] };
export const EDGES = [
  [1, 2], [1, 7], [1, 8], [2, 7], [2, 8], [7, 8],
  ...Object.entries(WORKS_WITH).flatMap(([p, cs]) => cs.map((c) => [c, Number(p)])),
  [3, 4], [10, 11],
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const IDS = GRAPH.nodes;
export const N = IDS.length;
const ADJ = adjacency(GRAPH);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const teamOf = (id) => NODES.find((n) => n.id === id).group;
export const tied = (a, b) => ADJ.get(a).has(b);
export const neighbours = (id) => [...ADJ.get(id)].sort((a, b) => a - b);
export const degree = (id) => ADJ.get(id).size;
export const N_PAIRS = (N * (N - 1)) / 2;

/** The scrambled order the matrix starts in. */
export const START_ORDER = [5, 9, 1, 11, 3, 8, 12, 4, 7, 10, 2, 6];
export const START_LINE = 6;

/**
 * Two blocks: `top` (rows 1..line of the order) and the rest. Returns the four rectangles as
 * { ties, pairs, density } for top–top, top–bottom and bottom–bottom (undirected: each pair once),
 * the classification log likelihood, and `fits`: the pairs that agree with the majority of their
 * rectangle (a tie in a mostly full rectangle, no tie in a mostly empty one).
 */
export function split(top) {
  const inTop = new Set(top);
  const r = { tt: { ties: 0, pairs: 0 }, tb: { ties: 0, pairs: 0 }, bb: { ties: 0, pairs: 0 } };
  for (let i = 0; i < IDS.length; i++) for (let j = i + 1; j < IDS.length; j++) {
    const a = IDS[i], b = IDS[j];
    const k = inTop.has(a) && inTop.has(b) ? 'tt' : inTop.has(a) || inTop.has(b) ? 'tb' : 'bb';
    r[k].pairs++;
    if (tied(a, b)) r[k].ties++;
  }
  let ll = 0, fits = 0;
  for (const k of Object.keys(r)) {
    const { ties, pairs } = r[k];
    r[k].density = pairs ? ties / pairs : null;
    if (pairs && ties > 0 && ties < pairs) ll += ties * Math.log(ties / pairs) + (pairs - ties) * Math.log(1 - ties / pairs);
    fits += Math.max(ties, pairs - ties);
  }
  return { ...r, ll, fits };
}

/** One block: everyone together. */
export const ONE_BLOCK = (() => {
  const t = EDGES.length, n = N_PAIRS;
  return { ties: t, pairs: n, density: t / n, ll: t * Math.log(t / n) + (n - t) * Math.log(1 - t / n), fits: Math.max(t, n - t) };
})();

/** The best two-block split of all 2^12 by the log likelihood (the block with person 1 first). */
export const BEST = (() => {
  let best = null;
  for (let m = 1; m < 2 ** N; m++) {
    if (!(m & 1)) continue; // person 1 always in the first block: each split once
    const top = IDS.filter((_, i) => (m >> i) & 1);
    if (top.length === N) continue;
    const s = split(top);
    if (!best || s.ll > best.ll + 1e-12) best = { top, ...s };
  }
  return best;
})();
export const BEST_FITS = Math.max(...(() => {
  const out = [];
  for (let m = 1; m < 2 ** N; m += 2) out.push(split(IDS.filter((_, i) => (m >> i) & 1)).fits);
  return out;
})());

export const TEAM_SPLIT = split(IDS.filter((id) => teamOf(id) === 'design')); // the Design team against Sales
export const CORE_SPLIT = split(CORE);

/** The split a given order and line make (rows above the line). */
export const topOf = (order, line) => order.slice(0, line);

/** Same two blocks (in either order)? */
export function samePartition(top, other) {
  const a = new Set(top);
  const inA = other.filter((x) => a.has(x)).length;
  return (inA === a.size && other.length === a.size) || (inA === 0 && other.length === N - a.size);
}

export const pct = (x) => (x == null ? '–' : `${Math.round(100 * x)}%`);

/**
 * Approximate ICL of the best split with Q blocks: classification log likelihood (with the
 * block-proportion term) minus  Q(Q+1)/4 log(pairs) + (Q-1)/2 log(N), the penalty of nwsbm's
 * default ICL (blockmodels). Used in the tests to check that two blocks should win in Stata.
 */
export function iclApprox(Q) {
  let best = -Infinity;
  const total = Q ** N;
  for (let m = 0; m < total; m++) {
    const z = []; let x = m;
    for (let i = 0; i < N; i++) { z.push(x % Q); x = Math.floor(x / Q); }
    if (new Set(z).size < Q) continue;
    const t = Array.from({ length: Q }, () => Array(Q).fill(0)), n = Array.from({ length: Q }, () => Array(Q).fill(0));
    for (let i = 0; i < N; i++) for (let j = i + 1; j < N; j++) {
      const q = Math.min(z[i], z[j]), l = Math.max(z[i], z[j]);
      n[q][l]++;
      if (tied(IDS[i], IDS[j])) t[q][l]++;
    }
    let ll = 0;
    for (let q = 0; q < Q; q++) for (let l = q; l < Q; l++) {
      const p = n[q][l] ? t[q][l] / n[q][l] : 0;
      if (p > 0 && p < 1) ll += t[q][l] * Math.log(p) + (n[q][l] - t[q][l]) * Math.log(1 - p);
    }
    for (let q = 0; q < Q; q++) { const c = z.filter((v) => v === q).length; ll += c * Math.log(c / N); }
    best = Math.max(best, ll);
  }
  return best - (Q * (Q + 1)) / 4 * Math.log(N_PAIRS) - (Q - 1) / 2 * Math.log(N);
}

// ---------- game state ----------
// stage: 'guess' -> 'try' -> 'see' -> 'name' -> 'stata'

export const GUESSES = [
  ['teams', 'The two teams: many ties inside each team, few between them'],
  ['core', 'A few busy people tied to almost everyone, the rest tied mostly to them'],
  ['none', 'No pattern: the ties are spread at random'],
];
export const TEAM = IDS.filter((id) => teamOf(id) === 'design');
export const ANSWER = samePartition(BEST.top, CORE) ? 'core' : samePartition(BEST.top, TEAM) ? 'teams' : 'none';

export function initialState() {
  return { stage: 'guess', guess: null, order: START_ORDER, line: START_LINE, sel: null, moves: 0, sorts: [] };
}

export const toTry = (s) => (s.guess ? { ...s, stage: 'try' } : s);
export const select = (s, id) => ({ ...s, sel: s.sel === id ? null : id });

/** Move the selected person (row and column together): 'up', 'down', 'top', 'bottom'. */
export function move(s, dir) {
  if (s.sel == null || (s.stage !== 'try' && s.stage !== 'see')) return s;
  const order = [...s.order];
  const i = order.indexOf(s.sel);
  const j = dir === 'up' ? i - 1 : dir === 'down' ? i + 1 : dir === 'top' ? 0 : order.length - 1;
  if (j < 0 || j >= order.length || j === i) return s;
  order.splice(i, 1);
  order.splice(j, 0, s.sel);
  return { ...s, order, moves: s.moves + 1 };
}

/** Quick sorts: by team (then id), by number of ties (most first, then id), or back to the scramble. */
export function sortBy(s, how) {
  if (s.stage !== 'try' && s.stage !== 'see') return s;
  let order;
  if (how === 'team') order = [...IDS].sort((a, b) => (teamOf(a) === teamOf(b) ? a - b : teamOf(a) === 'design' ? -1 : 1));
  else if (how === 'ties') order = [...IDS].sort((a, b) => degree(b) - degree(a) || a - b);
  else order = START_ORDER;
  const line = how === 'team' ? 6 : how === 'ties' ? CORE.length : s.line;
  return { ...s, order, line, moves: s.moves + 1, sorts: s.sorts.includes(how) ? s.sorts : [...s.sorts, how] };
}

export const setLine = (s, line) => ({ ...s, line: Math.max(1, Math.min(N - 1, line)) });
export const check = (s) => ({ ...s, stage: 'see' });
