// Who is most important? Four centrality measures on one network. Pure; tested with node --test.
import { makeGraph, adjacency, betweenness as pairBetweenness, distancesFrom } from '../src/graph.js';

export const GROUPS = {
  office: { name: 'Office', shape: 'circle', color: '#3f8fb5' },
  new: { name: 'New starters', shape: 'triangle', color: '#e0a03a' },
  depot: { name: 'Depot', shape: 'square', color: '#6a9a4c' },
};

export const NODES = [
  { id: 1, name: 'Ana', group: 'office', x: 350, y: 90 },
  { id: 2, name: 'Bilal', group: 'office', x: 215, y: 450 },
  { id: 3, name: 'Chen', group: 'office', x: 185, y: 190 },
  { id: 4, name: 'Dana', group: 'office', x: 345, y: 235 },
  { id: 5, name: 'Emil', group: 'office', x: 385, y: 360 },
  { id: 6, name: 'Femi', group: 'office', x: 545, y: 180 },
  { id: 7, name: 'Greta', group: 'office', x: 575, y: 450 },
  { id: 8, name: 'Hugo', group: 'depot', x: 715, y: 300 },
  { id: 9, name: 'Ines', group: 'depot', x: 835, y: 205 },
  { id: 10, name: 'Jonas', group: 'depot', x: 900, y: 85 },
  { id: 11, name: 'Kofi', group: 'new', x: 80, y: 330 },
  { id: 12, name: 'Lena', group: 'new', x: 395, y: 560 },
  { id: 13, name: 'Mira', group: 'new', x: 95, y: 530 },
  { id: 14, name: 'Noah', group: 'depot', x: 830, y: 440 },
];

// Krackhardt's kite (ids 1-10) with three new starters around Bilal and one more person at the depot.
export const EDGES = [
  [1, 2], [1, 3], [1, 4], [1, 6], [2, 4], [2, 5], [2, 7], [3, 4], [3, 6], [4, 5], [4, 6], [4, 7], [5, 7], [6, 7], // office
  [6, 8], [7, 8], // the only ties between the office and the depot
  [8, 9], [9, 10], [8, 14], // depot
  [2, 11], [2, 12], [7, 12], [2, 13], // new starters
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
const ADJ = adjacency(GRAPH);
const IDS = GRAPH.nodes;

/** nwdegree (unvalued, undirected, no standardize): the number of ties. */
export function degree(graph = GRAPH) {
  const adj = adjacency(graph);
  return new Map(graph.nodes.map((id) => [id, adj.get(id).size]));
}

/**
 * nwcloseness, connected undirected network: farness_i = sum of shortest-path lengths to all
 * others, closeness_i = (nodes - 1) / farness_i. (On a connected network this is also
 * "reach / farness", the formula nwcloseness uses for unconnected ones.)
 */
export function closeness(graph = GRAPH) {
  return new Map(graph.nodes.map((id) => {
    const d = distancesFrom(graph, [id]);
    let far = 0;
    for (const v of d.values()) far += v;
    return [id, (d.size - 1) / far];
  }));
}
export function farness(graph = GRAPH) {
  return new Map(graph.nodes.map((id) => [id, [...distancesFrom(graph, [id]).values()].reduce((s, v) => s + v, 0)]));
}

/**
 * nwbetween (undirected, unvalued, no standardize): sum over unordered pairs s,t of the
 * share of shortest s-t paths through i (Brandes). Same as src/graph.js betweenness.
 */
export const betweenness = (graph = GRAPH) => pairBetweenness(graph);

/**
 * nwevcent (undirected, unvalued): the dominant eigenvector of the adjacency matrix, scaled to
 * unit length (sum of squares = 1), all entries positive. Computed as nwevcent does: power
 * iteration on A + cI with c = largest degree + 1, starting from 1/sqrt(n).
 */
export function eigenvector(graph = GRAPH) {
  const adj = adjacency(graph);
  const ids = graph.nodes;
  const idx = new Map(ids.map((id, k) => [id, k]));
  const c = Math.max(...ids.map((id) => adj.get(id).size)) + 1;
  let x = ids.map(() => 1 / Math.sqrt(ids.length));
  for (let it = 0; it < 10000; it++) {
    const y = ids.map((id, k) => c * x[k] + [...adj.get(id)].reduce((s, j) => s + x[idx.get(j)], 0));
    const norm = Math.hypot(...y);
    const z = y.map((v) => v / norm);
    const diff = Math.max(...z.map((v, k) => Math.abs(v - x[k])));
    x = z;
    if (diff < 1e-14) break;
  }
  return new Map(ids.map((id, k) => [id, x[k]]));
}

export const MEASURES = [
  { key: 'degree', name: 'Degree', short: 'ties', stata: 'degree', fmt: (v) => String(v), compute: degree,
    question: 'Who has the most ties?' },
  { key: 'closeness', name: 'Closeness', short: 'closeness', stata: 'closeness', fmt: (v) => v.toFixed(3), compute: closeness,
    question: 'Who is the fewest steps away from everyone?' },
  { key: 'betweenness', name: 'Betweenness', short: 'between', stata: 'between', fmt: (v) => (Number.isInteger(v) ? String(v) : v.toFixed(2)), compute: betweenness,
    question: 'Who sits on the shortest paths between the others?' },
  { key: 'eigenvector', name: 'Eigenvector', short: 'eigen', stata: 'eigen', fmt: (v) => v.toFixed(3), compute: eigenvector,
    question: 'Whose friends are themselves well connected?' },
];

/** Every measure for every node: { degree: Map, closeness: Map, ... }. */
export const SCORES = Object.fromEntries(MEASURES.map((m) => [m.key, m.compute(GRAPH)]));

export const FARNESS = farness(GRAPH);
/** Eccentricity: the largest number of steps from a person to anyone else. */
export const ECC = new Map(IDS.map((id) => [id, Math.max(...distancesFrom(GRAPH, [id]).values())]));

/** Ranking for one measure: [{ id, value, rank }], best first; equal values share a rank. */
export function ranking(key) {
  const s = SCORES[key];
  const sorted = IDS.map((id) => ({ id, value: s.get(id) })).sort((a, b) => b.value - a.value || a.id - b.id);
  let rank = 0;
  sorted.forEach((r, i) => { rank = i > 0 && Math.abs(r.value - sorted[i - 1].value) < 1e-9 ? rank : i + 1; r.rank = rank; });
  return sorted;
}
export const rankOf = (key, id) => ranking(key).find((r) => r.id === id).rank;
/** The single top person on a measure (the network is built so that there is no tie at the top). */
export const winner = (key) => ranking(key)[0].id;
export const WINNERS = Object.fromEntries(MEASURES.map((m) => [m.key, winner(m.key)]));
/** How many measures put this person first. */
export const topCount = (id) => MEASURES.filter((m) => WINNERS[m.key] === id).length;
export const neighbours = (id) => [...ADJ.get(id)].sort((a, b) => a - b);

// ---------- game state ----------
// stage: 'pick' -> 'reveal' (shown = 0..4 measures revealed) -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'pick', pick: null, shown: 0, measure: null };
}

export function pick(state, id) {
  if (state.stage !== 'pick') return state;
  return { ...state, pick: state.pick === id ? null : id };
}

export function startReveal(state) {
  if (state.pick == null) return state;
  return { ...state, stage: 'reveal', shown: 1, measure: MEASURES[0].key };
}

export function revealNext(state) {
  if (state.stage !== 'reveal' || state.shown >= MEASURES.length) return state;
  return { ...state, shown: state.shown + 1, measure: MEASURES[state.shown].key };
}

/** Show the values of an already revealed measure on the board. */
export function showMeasure(state, key) {
  const i = MEASURES.findIndex((m) => m.key === key);
  if (i < 0 || (state.stage === 'reveal' && i >= state.shown)) return state;
  return { ...state, measure: key };
}

export const allShown = (state) => state.stage !== 'pick' && (state.stage !== 'reveal' || state.shown === MEASURES.length);
