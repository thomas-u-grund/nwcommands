// Close the triangle: triadic closure and structural balance. Pure; tested with node --test.
//
// Definitions, matched to nwcommands:
// - Open triad: three people with exactly two ties among them; closed triad (triangle): all three ties.
//   In nwtriads on an undirected network these are the census types 201 and 300.
// - Global clustering coefficient = closed triples / connected triples = 3 × triangles / (3 × triangles + open
//   triads). This is r(cluster_global) of nwclustering and r(transitivity) of nwtriads ("the ratio of the
//   total count of closed triples to the total count of potential triples across the whole network").
// - Balance (nwbalance): a closed triad is balanced when the product of its three tie signs is positive,
//   i.e. it has 0 or 2 negative ties. Only closed triads (triangles) are judged; open triads are not.
import { makeGraph, adjacency, edgeKey } from '../src/graph.js';

export const GROUPS = {
  a: { name: 'Course A', shape: 'circle', color: '#e07a5f' },
  b: { name: 'Course B', shape: 'square', color: '#3f8fb5' },
  s: { name: 'Flatmates', shape: 'diamond', color: '#6a9a4c' },
};

// ---------- Part 1: who becomes friends next? ----------
export const NODES = [
  { id: 1, name: 'Ada', group: 'a', x: 90, y: 110 },
  { id: 2, name: 'Ben', group: 'a', x: 290, y: 100 },
  { id: 3, name: 'Cleo', group: 'a', x: 370, y: 390 },
  { id: 4, name: 'Dan', group: 'a', x: 90, y: 480 },
  { id: 5, name: 'Eva', group: 'b', x: 560, y: 560 },
  { id: 6, name: 'Femi', group: 'a', x: 510, y: 90 },
  { id: 7, name: 'Gita', group: 'a', x: 480, y: 250 },
  { id: 8, name: 'Hugo', group: 'b', x: 760, y: 110 },
  { id: 9, name: 'Iris', group: 'b', x: 700, y: 330 },
  { id: 10, name: 'Jon', group: 'b', x: 910, y: 180 },
  { id: 11, name: 'Kim', group: 'b', x: 890, y: 450 },
  { id: 12, name: 'Lina', group: 'b', x: 540, y: 430 },
  { id: 13, name: 'Mo', group: 'a', x: 260, y: 260 },
];

export const EDGES = [
  [1, 2], [1, 4], [1, 13], [2, 13], [2, 4], [2, 6], [2, 7], // Ben: five friends
  [4, 13], [3, 4], [3, 5], [3, 7], [3, 12], // Cleo: four
  [6, 8], [8, 9], [8, 10], [8, 11], [8, 12], // Hugo: five friends
  [5, 9], [7, 9], [9, 12], [10, 11], // Iris: four
];

/** The pairs on the shortlist: not yet friends. */
export const CANDIDATES = [[2, 8], [4, 7], [3, 9], [6, 10]];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const nameOf = (id) => (NODES.find((n) => n.id === id) ?? SIGNED_NODES.find((n) => n.id === id)).name;
export const pairName = ([a, b]) => `${nameOf(a)} & ${nameOf(b)}`;
export const pairKey = ([a, b]) => edgeKey(a, b);

/** Friends that a and b have in common (sorted ids). */
export function common(graph, a, b) {
  const adj = adjacency(graph);
  return [...adj.get(a)].filter((x) => adj.get(b).has(x)).sort((x, y) => x - y);
}

/** Every pair of nodes that is not tied, with the number of friends in common, most first. */
export function openPairs(graph) {
  const adj = adjacency(graph);
  const ids = [...graph.nodes].sort((a, b) => a - b);
  const out = [];
  for (let i = 0; i < ids.length; i++) for (let j = i + 1; j < ids.length; j++) {
    if (adj.get(ids[i]).has(ids[j])) continue;
    out.push({ pair: [ids[i], ids[j]], common: common(graph, ids[i], ids[j]).length });
  }
  return out.sort((x, y) => y.common - x.common || x.pair[0] - y.pair[0] || x.pair[1] - y.pair[1]);
}

/** Triad counts of an undirected graph: closed (300), open (201), and the global clustering coefficient. */
export function triads(graph) {
  const adj = adjacency(graph);
  let triangles = 0, connected = 0; // connected triples = sum over nodes of C(deg, 2)
  for (const v of graph.nodes) {
    const nb = [...adj.get(v)];
    connected += (nb.length * (nb.length - 1)) / 2;
    for (let i = 0; i < nb.length; i++) for (let j = i + 1; j < nb.length; j++) if (adj.get(nb[i]).has(nb[j])) triangles += 1;
  }
  triangles /= 3; // each triangle is seen from its three corners
  const open = connected - 3 * triangles;
  return { closed: triangles, open, clustering: connected ? (3 * triangles) / connected : 0 };
}

/** Local clustering of one node: share of pairs of its friends who are friends (null below 2 friends), as nwclustering. */
export function localClustering(graph, v) {
  const adj = adjacency(graph);
  const nb = [...adj.get(v)];
  if (nb.length < 2) return null;
  let closed = 0;
  for (let i = 0; i < nb.length; i++) for (let j = i + 1; j < nb.length; j++) if (adj.get(nb[i]).has(nb[j])) closed += 1;
  return closed / ((nb.length * (nb.length - 1)) / 2);
}

export const withTie = (graph, [a, b]) => makeGraph(graph.nodes, [...graph.edges, [a, b]]);

/** For each candidate: friends in common, and the triad counts if that tie formed next. */
export function candidateTable(graph = GRAPH) {
  return CANDIDATES.map((p) => ({ pair: p, common: common(graph, ...p), after: triads(withTie(graph, p)) }));
}

/** The tie that forms next: the shortlisted pair with the most friends in common. */
export const NEXT = candidateTable().reduce((m, c) => (c.common.length > m.common.length ? c : m)).pair;
export const BEFORE = triads(GRAPH);
export const AFTER = triads(withTie(GRAPH, NEXT));
export const GRAPH_AFTER = withTie(GRAPH, NEXT);

/** Round a coefficient the way the panel shows it (3 decimals, as nwclustering prints). */
export const fmt3 = (x) => (x === 0 ? '0' : (Math.round(x * 1000) / 1000).toFixed(3).replace(/^0\./, '.'));

// ---------- Part 2: friends and enemies ----------
// A flat of seven. Theo (centre) gets on with everyone; the six others sit in a ring.
export const SIGNED_NODES = [
  { id: 14, name: 'Theo', group: 's', x: 500, y: 320 },
  { id: 15, name: 'Uma', group: 's', x: 500, y: 90 },
  { id: 16, name: 'Vik', group: 's', x: 770, y: 200 },
  { id: 17, name: 'Wes', group: 's', x: 770, y: 450 },
  { id: 18, name: 'Xia', group: 's', x: 500, y: 550 },
  { id: 19, name: 'Yoko', group: 's', x: 230, y: 450 },
  { id: 20, name: 'Zane', group: 's', x: 230, y: 200 },
];
// [a, b, sign]: +1 friends, -1 enemies.
export const SIGNED_EDGES = [
  [14, 15, 1], [14, 16, 1], [14, 17, 1], [14, 18, 1], [14, 19, 1], [14, 20, 1],
  [15, 16, -1], [16, 17, -1], [17, 18, 1], [18, 19, -1], [19, 20, -1], [20, 15, 1],
];
export const SIGNED_IDS = SIGNED_NODES.map((n) => n.id);

/** Triangles of the signed network: [[a, b, c], …] with a < b < c. */
export function signedTriangles(edges = SIGNED_EDGES) {
  const has = new Set(edges.map(([a, b]) => edgeKey(a, b)));
  const ids = [...new Set(edges.flatMap(([a, b]) => [a, b]))].sort((a, b) => a - b);
  const out = [];
  for (let i = 0; i < ids.length; i++) for (let j = i + 1; j < ids.length; j++) for (let k = j + 1; k < ids.length; k++) {
    const [a, b, c] = [ids[i], ids[j], ids[k]];
    if (has.has(edgeKey(a, b)) && has.has(edgeKey(a, c)) && has.has(edgeKey(b, c))) out.push([a, b, c]);
  }
  return out;
}
export const TRIANGLES = signedTriangles();
/** The one person who sits in every triangle of the flat. */
export const HUB = SIGNED_IDS.find((id) => TRIANGLES.every((t) => t.includes(id)));

/** Signs after flipping the ties in `flips` (a Set or array of edge keys). Map edgeKey -> +1 / -1. */
export function signsAfter(flips, edges = SIGNED_EDGES) {
  const f = new Set(flips);
  return new Map(edges.map(([a, b, s]) => [edgeKey(a, b), f.has(edgeKey(a, b)) ? -s : s]));
}

/** nwbalance's counts: closed triads, balanced (product of signs > 0), unbalanced. */
export function balance(signs, triangles = TRIANGLES) {
  const unbalanced = triangles.filter(([a, b, c]) => signs.get(edgeKey(a, b)) * signs.get(edgeKey(a, c)) * signs.get(edgeKey(b, c)) < 0);
  return { closed: triangles.length, balanced: triangles.length - unbalanced.length, unbalanced };
}

/** The fewest flips that balance every triangle, by trying every set of ties (2^12 sets). */
export function minimumFlips(edges = SIGNED_EDGES) {
  const keys = edges.map(([a, b]) => edgeKey(a, b));
  const tris = signedTriangles(edges);
  let best = null;
  const solutions = [];
  for (let mask = 0; mask < 1 << keys.length; mask++) {
    const flips = keys.filter((_, i) => mask & (1 << i));
    if (best != null && flips.length > best) continue;
    if (balance(signsAfter(flips, edges), tris).unbalanced.length) continue;
    if (best == null || flips.length < best) { best = flips.length; solutions.length = 0; }
    solutions.push(flips);
  }
  return { min: best, solutions };
}

/**
 * Two camps if the whole signed network is balanced: friends in the same camp, enemies across.
 * Returns [campA, campB] (sorted ids) or null when no such split exists.
 */
export function camps(signs, ids = SIGNED_IDS) {
  const side = new Map([[ids[0], 0]]);
  const queue = [ids[0]];
  while (queue.length) {
    const v = queue.shift();
    for (const [k, s] of signs) {
      const [a, b] = k.split('-').map(Number);
      if (a !== v && b !== v) continue;
      const w = a === v ? b : a;
      const want = s > 0 ? side.get(v) : 1 - side.get(v);
      if (!side.has(w)) { side.set(w, want); queue.push(w); } else if (side.get(w) !== want) return null;
    }
  }
  return [0, 1].map((c) => ids.filter((id) => side.get(id) === c));
}

// ---------- game state ----------
// stage: 'closure' -> 'balance' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'closure', guess: null, look: null, looked: [], revealed: false, flipGuess: null, flips: [], pick: null, moves: 0, showMin: false, best: null };
}

/** Look closer at one candidate pair (index into CANDIDATES). */
export function look(state, i) {
  if (state.stage !== 'closure') return state;
  const looked = state.looked.includes(i) ? state.looked : [...state.looked, i];
  return { ...state, look: i, looked };
}

export const reveal = (state) => (state.guess == null ? state : { ...state, revealed: true, look: null });

export const toBalance = (state) => ({ ...state, stage: 'balance', look: null });

/** Flip the tie a-b (if it exists in the signed network). */
export function flip(state, key) {
  if (state.stage !== 'balance' || !SIGNED_EDGES.some(([a, b]) => edgeKey(a, b) === key)) return state;
  const flips = state.flips.includes(key) ? state.flips.filter((k) => k !== key) : [...state.flips, key];
  const next = { ...state, flips, pick: null, moves: state.moves + 1 };
  if (!balance(signsAfter(flips)).unbalanced.length) next.best = next.best == null ? flips.length : Math.min(next.best, flips.length);
  return next;
}

/** Click on a node in part 2: the first click picks a person, the second flips the tie between the two. */
export function pickNode(state, id) {
  if (state.stage !== 'balance' || !SIGNED_IDS.includes(id)) return { state, flipped: null };
  if (state.pick == null || state.pick === id) return { state: { ...state, pick: state.pick === id ? null : id }, flipped: null };
  const key = edgeKey(state.pick, id);
  if (!SIGNED_EDGES.some(([a, b]) => edgeKey(a, b) === key)) return { state: { ...state, pick: id }, flipped: null, noTie: [state.pick, id] };
  return { state: flip(state, key), flipped: key };
}

export const resetFlips = (state) => ({ ...state, flips: [], pick: null });
export const unbalancedNow = (state) => balance(signsAfter(state.flips)).unbalanced;
export const solved = (state) => unbalancedNow(state).length === 0;
