// Same network? One network, several drawings. Pure; tested with node --test.
import { makeGraph, adjacency, betweenness } from '../src/graph.js';

export const GROUPS = {
  choir: { name: 'Choir', shape: 'circle', color: '#e07a5f' },
  band: { name: 'Band', shape: 'square', color: '#3f8fb5' },
  crew: { name: 'Stage crew', shape: 'triangle', color: '#e0a03a' },
};

export const NODES = [
  { id: 1, name: 'Zoe', group: 'choir' },
  { id: 2, name: 'Ali', group: 'choir' },
  { id: 3, name: 'Bea', group: 'choir' },
  { id: 4, name: 'Cat', group: 'choir' },
  { id: 5, name: 'Dan', group: 'choir' },
  { id: 6, name: 'Eve', group: 'band' },
  { id: 7, name: 'Gus', group: 'band' },
  { id: 8, name: 'Hal', group: 'band' },
  { id: 9, name: 'Ivy', group: 'crew' },
  { id: 10, name: 'Jo', group: 'crew' },
  { id: 11, name: 'Kim', group: 'crew' },
  { id: 12, name: 'Liv', group: 'band' },
];

export const EDGES = [
  [1, 2], [1, 3], [1, 4], [1, 5], [1, 6], [2, 3], [4, 5], // Zoe and her friends in the choir
  [6, 7], [7, 8], [8, 9], [9, 10], [10, 11], [11, 12], [12, 6], // a ring through the band and the crew
  [9, 12], [7, 11], // two ties across the ring
];

const P = (o) => Object.fromEntries(Object.entries(o).map(([id, [x, y]]) => [id, { x, y }]));
/** Drawing 1 puts Ivy in the middle; drawing 2 puts Kim there. Zoe is on the edge in both. */
export const LAYOUTS = {
  1: P({ 1: [150, 250], 2: [90, 90], 3: [260, 100], 4: [85, 420], 5: [220, 520], 6: [330, 330], 7: [720, 150], 8: [500, 130], 9: [500, 320], 10: [720, 470], 11: [880, 320], 12: [420, 520] }),
  2: P({ 1: [850, 420], 2: [900, 250], 3: [920, 560], 4: [720, 570], 5: [560, 570], 6: [720, 250], 7: [500, 140], 8: [260, 230], 9: [140, 420], 10: [320, 520], 11: [500, 320], 12: [680, 410] }),
  // A drawing without any crossing ties (shown after the untangle task).
  3: P({ 1: [170, 320], 2: [90, 160], 3: [240, 170], 4: [90, 480], 5: [240, 480], 6: [330, 320], 7: [560, 90], 8: [560, 210], 9: [560, 350], 10: [700, 340], 11: [840, 320], 12: [560, 560] }),
};
export const CENTRE_OF = { 1: 9, 2: 11 }; // who sits in the middle of each drawing

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const IDS = GRAPH.nodes;
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
const ADJ = adjacency(GRAPH);
export const neighbours = (id) => [...ADJ.get(id)].sort((a, b) => a - b);
/** nwdegree (undirected, unvalued): the number of ties. It does not depend on the drawing. */
export const DEGREE = new Map(IDS.map((id) => [id, ADJ.get(id).size]));
export const BETWEENNESS = betweenness(GRAPH);
export const HUB = [...DEGREE].sort((a, b) => b[1] - a[1] || a[0] - b[0])[0][0];

/** The node nearest the centre of the board (500, 320) in a set of positions. */
export function middleOf(pos) {
  return IDS.reduce((best, id) => (Math.hypot(pos[id].x - 500, pos[id].y - 320) < Math.hypot(pos[best].x - 500, pos[best].y - 320) ? id : best), IDS[0]);
}

/** Number of pairs of ties that cross in a drawing (ties sharing a person never count). */
export function crossings(pos, edges = EDGES) {
  const o = (p, q, r) => Math.sign((q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x));
  let c = 0;
  for (let i = 0; i < edges.length; i++) for (let j = i + 1; j < edges.length; j++) {
    const [a, b] = edges[i], [e, f] = edges[j];
    if (new Set([a, b, e, f]).size < 4) continue;
    const A = pos[a], B = pos[b], C = pos[e], D = pos[f];
    if (o(A, B, C) * o(A, B, D) < 0 && o(C, D, A) * o(C, D, B) < 0) c += 1;
  }
  return c;
}

/** The ties in a drawing, read off it: a sorted list of "a-b". Same for every layout. */
export const tieList = (edges = EDGES) => edges.map(([a, b]) => `${Math.min(a, b)}-${Math.max(a, b)}`).sort();

/** Positions between two layouts, t from 0 to 1. */
export function between(from, to, t) {
  return Object.fromEntries(IDS.map((id) => [id, { x: Math.round(from[id].x + (to[id].x - from[id].x) * t), y: Math.round(from[id].y + (to[id].y - from[id].y) * t) }]));
}

export const MORPH_STEPS = 10;
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));

// ---------- game state ----------
// stage: 'look1' -> 'look2' -> 'reveal' (morph 0..MORPH_STEPS) -> 'drag' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'look1', pick1: null, pick2: null, same: null, morph: 0, pos: LAYOUTS[1], showing: 1, moves: 0, best: null };
}

export function pick(state, id) {
  if (state.stage === 'look1') return { ...state, pick1: state.pick1 === id ? null : id };
  if (state.stage === 'look2') return { ...state, pick2: state.pick2 === id ? null : id };
  return state;
}

export const toLook2 = (state) => (state.pick1 == null ? state : { ...state, stage: 'look2', pos: LAYOUTS[2], showing: 2 });
export const check = (state) => (state.pick2 == null || !state.same ? state : { ...state, stage: 'reveal', morph: 0, pos: LAYOUTS[2], showing: 2 });

/** One step of turning drawing 2 into drawing 1. */
export function morphTo(state, step) {
  const t = clamp(step, 0, MORPH_STEPS);
  return { ...state, morph: t, pos: between(LAYOUTS[2], LAYOUTS[1], t / MORPH_STEPS), showing: t === MORPH_STEPS ? 1 : null };
}

export const show = (state, n) => ({ ...state, pos: LAYOUTS[n], showing: n });

export function toDrag(state) {
  return { ...state, stage: 'drag', pos: LAYOUTS[1], showing: 1, moves: 0, best: crossings(LAYOUTS[1]) };
}

/** Move one person (dragging or arrow keys). Positions stay inside the board. */
export function move(state, id, x, y, done = true) {
  const pos = { ...state.pos, [id]: { x: Math.round(clamp(x, 70, 930)), y: Math.round(clamp(y, 70, 570)) } };
  const c = crossings(pos);
  return { ...state, pos, showing: null, moves: state.moves + (done ? 1 : 0), best: done ? Math.min(state.best ?? c, c) : state.best };
}
