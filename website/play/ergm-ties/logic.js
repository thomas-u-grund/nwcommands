// What makes a tie likely? The network, the change statistics of an ERGM and the game state.
// Pure (no DOM); tested with node --test.
//
// The model is the one the do-file fits with nwergm:  edges gwesp(.5) nodematch(course).
// Definitions, as in nwergm (nwergm.sthlp and its Mata source, stat_gwesp/change_gwesp,
// undirected, the default UTP shared partners; all of them follow R's ergm):
//   edges             number of ties
//   nodematch(course) number of ties between two students of the same course
//   gwesp(.5)         sum over ties (i,j) of  e^a * (1 - (1 - e^-a)^p_ij),  a = 0.5 (the decay),
//                     p_ij = number of shared partners of i and j
// The change statistic of a dyad is the change in each statistic when the tie is added to
// the network without it. For gwesp it has two parts (as in nwergm's change_gwesp): the new
// tie's own term, and for every shared partner k the ties i-k and j-k each gain one partner.
// The conditional log-odds of a tie, given the rest of the network, is the sum of
// coefficient * change statistic.
import { makeGraph, adjacency, edgeKey } from '../src/graph.js';

export const GROUPS = {
  ma: { name: 'Maths', shape: 'circle', color: '#e07a5f' },
  hi: { name: 'History', shape: 'square', color: '#3f8fb5' },
  bi: { name: 'Biology', shape: 'diamond', color: '#6a9a4c' },
};

export const NODES = [
  { id: 1, name: 'Ada', group: 'ma', x: 110, y: 120 },
  { id: 2, name: 'Ben', group: 'ma', x: 290, y: 230 },
  { id: 3, name: 'Cleo', group: 'ma', x: 100, y: 330 },
  { id: 4, name: 'Dan', group: 'ma', x: 330, y: 440 },
  { id: 5, name: 'Eva', group: 'ma', x: 230, y: 560 },
  { id: 6, name: 'Femi', group: 'hi', x: 500, y: 90 },
  { id: 7, name: 'Gita', group: 'hi', x: 690, y: 80 },
  { id: 8, name: 'Hugo', group: 'hi', x: 650, y: 250 },
  { id: 9, name: 'Iris', group: 'hi', x: 870, y: 130 },
  { id: 10, name: 'Jack', group: 'hi', x: 890, y: 320 },
  { id: 11, name: 'Kai', group: 'bi', x: 450, y: 560 },
  { id: 12, name: 'Lena', group: 'bi', x: 560, y: 430 },
  { id: 13, name: 'Milo', group: 'bi', x: 760, y: 430 },
  { id: 14, name: 'Nora', group: 'bi', x: 860, y: 560 },
  { id: 15, name: 'Omar', group: 'bi', x: 440, y: 330 },
];

export const EDGES = [
  [1, 2], [1, 3], [2, 3], [2, 4], [3, 4], [4, 5], [2, 5], // Maths
  [6, 7], [6, 8], [7, 8], [8, 9], [8, 10], [9, 10], [7, 9], // History
  [11, 12], [11, 13], [12, 13], [12, 14], [13, 14], [12, 15], [13, 15], // Biology
  [2, 15], [4, 15], [8, 13], [10, 13], // between courses
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const ADJ = adjacency(GRAPH);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const groupOf = (id) => NODES.find((n) => n.id === id).group;
export const degreeOf = (id) => ADJ.get(id).size;
export const DECAY = 0.5;

/** The four pairs that are not (yet) friends, which the students compare. */
export const CANDIDATES = [
  { key: 'A', a: 2, b: 8 },
  { key: 'B', a: 10, b: 12 },
  { key: 'C', a: 11, b: 14 },
  { key: 'D', a: 1, b: 5 },
];
export const candidate = (key) => CANDIDATES.find((c) => c.key === key);

/**
 * Example coefficients (log-odds), NOT estimated in the browser. They are round numbers of the
 * size a fit of this network gives; the Stata card shows the real fit.
 */
export const EXAMPLE_THETA = { edges: -4, gwesp: 1, nodematch: 2 };

/** The three model terms, in the order nwergm reports them. */
export const TERMS = [
  { key: 'edges', name: 'edges', plain: 'one more tie' },
  { key: 'gwesp', name: 'gwesp(.5)', plain: 'closes triangles' },
  { key: 'nodematch', name: 'nodematch(course)', plain: 'same course' },
];

/** Models the student can switch between in the See step: which terms count. */
export const MODELS = {
  edges: ['edges'],
  match: ['edges', 'nodematch'],
  closure: ['edges', 'gwesp'],
  full: ['edges', 'gwesp', 'nodematch'],
};

export const gwKernel = (p, a = DECAY) => Math.exp(a) * (1 - (1 - Math.exp(-a)) ** p);

function adjOf(graph) { return graph === GRAPH ? ADJ : adjacency(graph); }

/** Shared partners (common neighbours) of i and j, sorted. */
export function sharedPartners(graph, i, j) {
  const adj = adjOf(graph);
  return [...adj.get(i)].filter((k) => k !== j && adj.get(j).has(k)).sort((x, y) => x - y);
}

/** The three statistics of a whole network. */
export function statistics(graph) {
  const adj = adjOf(graph);
  let gw = 0, match = 0;
  for (const [i, j] of graph.edges) {
    const p = [...adj.get(i)].filter((k) => k !== j && adj.get(j).has(k)).length;
    gw += gwKernel(p);
    if (groupOf(i) === groupOf(j)) match += 1;
  }
  return { edges: graph.edges.length, gwesp: gw, nodematch: match };
}

/** Triangles in the network. */
export function triangles(graph) {
  const adj = adjOf(graph);
  let t = 0;
  for (const [i, j] of graph.edges) t += [...adj.get(i)].filter((k) => k !== j && adj.get(j).has(k)).length;
  return t / 3;
}

/**
 * The change statistics of the dyad i-j: what adding the tie would add to each statistic, in
 * the network without that tie. Also returns the shared partners (the triangles it closes).
 */
export function changeStats(graph, i, j) {
  const k0 = edgeKey(i, j);
  const g = graph.edges.some(([x, y]) => edgeKey(x, y) === k0) ? makeGraph(graph.nodes, graph.edges.filter(([x, y]) => edgeKey(x, y) !== k0)) : graph;
  const adj = adjacency(g);
  const sp = [...adj.get(i)].filter((k) => adj.get(j).has(k)).sort((x, y) => x - y);
  const spCount = (x, y) => [...adj.get(x)].filter((k) => k !== y && adj.get(y).has(k)).length;
  let gw = gwKernel(sp.length);
  for (const k of sp) gw += gwKernel(spCount(i, k) + 1) - gwKernel(spCount(i, k)) + gwKernel(spCount(j, k) + 1) - gwKernel(spCount(j, k));
  return { edges: 1, gwesp: gw, nodematch: groupOf(i) === groupOf(j) ? 1 : 0, shared: sp };
}

/** Log-odds of the tie i-j given the rest of the network: sum of theta * change statistic. */
export function logOdds(change, theta = EXAMPLE_THETA, terms = MODELS.full) {
  return terms.reduce((s, t) => s + theta[t] * change[t], 0);
}
export const prob = (lo) => 1 / (1 + Math.exp(-lo));

/** Each candidate with its change statistics, log-odds and probability; best first. */
export function rankCandidates(theta = EXAMPLE_THETA, terms = MODELS.full) {
  return CANDIDATES.map((c) => {
    const change = changeStats(GRAPH, c.a, c.b);
    const lo = logOdds(change, theta, terms);
    return { ...c, change, lo, p: prob(lo) };
  }).sort((x, y) => y.lo - x.lo || x.key.localeCompare(y.key));
}

/**
 * Maximum pseudo-likelihood: a logit of every dyad's tie (0/1) on its change statistics.
 * Deterministic; it is what `nwergm ..., method(mple)` reports, and for the dyad-independent
 * model (edges nodematch) it is the maximum likelihood estimate. Only used for the Stata card
 * and the checks, not as the coefficients of the game.
 */
export function mple(graph = GRAPH, terms = MODELS.full) {
  const rows = [];
  const adj = adjOf(graph);
  const ids = graph.nodes;
  for (let x = 0; x < ids.length; x++) for (let y = x + 1; y < ids.length; y++) {
    const c = changeStats(graph, ids[x], ids[y]);
    rows.push({ z: terms.map((t) => c[t]), y: adj.get(ids[x]).has(ids[y]) ? 1 : 0 });
  }
  const P = terms.length;
  let b = new Array(P).fill(0);
  for (let it = 0; it < 100; it++) {
    const g = new Array(P).fill(0), H = Array.from({ length: P }, () => new Array(P).fill(0));
    for (const r of rows) {
      const p = prob(r.z.reduce((s, z, k) => s + z * b[k], 0));
      for (let k = 0; k < P; k++) {
        g[k] += (r.y - p) * r.z[k];
        for (let l = 0; l < P; l++) H[k][l] += p * (1 - p) * r.z[k] * r.z[l];
      }
    }
    const step = solve(H, g);
    b = b.map((v, k) => v + step[k]);
    if (Math.max(...step.map(Math.abs)) < 1e-12) break;
  }
  return Object.fromEntries(terms.map((t, k) => [t, b[k]]));
}

function solve(A, v) {
  const n = v.length, M = A.map((r, i) => [...r, v[i]]);
  for (let c = 0; c < n; c++) {
    let p = c;
    for (let r = c + 1; r < n; r++) if (Math.abs(M[r][c]) > Math.abs(M[p][c])) p = r;
    [M[c], M[p]] = [M[p], M[c]];
    for (let r = 0; r < n; r++) if (r !== c) {
      const f = M[r][c] / M[c][c];
      for (let k = c; k <= n; k++) M[r][k] -= f * M[c][k];
    }
  }
  return M.map((r, i) => r[n] / r[i]);
}

// ---------- game state ----------
// stage: 'question' -> 'try' -> 'see' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'question', guess: null, current: null, tried: [], model: 'full' };
}

export const setGuess = (s, key) => (candidate(key) ? { ...s, guess: key } : s);

export function startTry(s) {
  if (!s.guess) return s;
  return { ...s, stage: 'try' };
}

/** Look at one candidate tie: what would it add? */
export function tryCandidate(s, key) {
  if (!candidate(key) || (s.stage !== 'try' && s.stage !== 'see')) return s;
  return { ...s, current: key, tried: s.tried.includes(key) ? s.tried : [...s.tried, key] };
}

/** Which candidate (if any) has this node as one end; prefers the current one. */
export function candidateOfNode(s, id) {
  const ofNode = CANDIDATES.filter((c) => c.a === id || c.b === id);
  return ofNode.find((c) => c.key === s.current) ? ofNode.find((c) => c.key !== s.current)?.key ?? s.current : ofNode[0]?.key ?? null;
}

export const allTried = (s) => CANDIDATES.every((c) => s.tried.includes(c.key));
export const toSee = (s) => (allTried(s) ? { ...s, stage: 'see', model: 'full' } : s);
export const setModel = (s, m) => (MODELS[m] ? { ...s, model: m } : s);
export const best = (terms = MODELS.full) => rankCandidates(EXAMPLE_THETA, terms)[0].key;
