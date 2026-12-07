// Who could replace whom? Structural equivalence and the similarity of tie profiles. Pure; tested with node --test.
//
// Similarity = nwsimilar, type(jaccard) on an undirected network (nwsimilar.ado, jaccard_similarity):
//   J(i, j) = |N(i) ∩ N(j)| / |N(i) ∪ N(j)|, where positions i and j themselves are left out of both tie
//   profiles. So the tie between i and j (if any) counts neither for nor against them; only their ties to the
//   other people are compared. On the diagonal nwsimilar stores 1 (a node is maximally similar to itself);
//   the browser does not show the diagonal. With context(both) the out- and in-ties are pooled, which for an
//   undirected network gives the same value as one profile.
// Two people are structurally equivalent when J = 1: the same ties to the same others.
import { makeGraph, adjacency } from '../src/graph.js';

export const GROUPS = {
  p: { name: 'Choir member', shape: 'circle', color: '#9b7fd1' },
};

export const NODES = [
  { id: 1, name: 'Kai', x: 110, y: 260 },
  { id: 2, name: 'Lea', x: 260, y: 100 },
  { id: 3, name: 'Mira', x: 420, y: 280 },
  { id: 4, name: 'Omar', x: 180, y: 480 },
  { id: 5, name: 'Pia', x: 380, y: 520 },
  { id: 6, name: 'Rui', x: 720, y: 330 },
  { id: 7, name: 'Sam', x: 600, y: 100 },
  { id: 8, name: 'Tess', x: 810, y: 100 },
  { id: 9, name: 'Uma', x: 900, y: 360 },
  { id: 10, name: 'Vic', x: 760, y: 540 },
  { id: 11, name: 'Wen', x: 920, y: 190 },
  { id: 12, name: 'Yara', x: 540, y: 420 },
].map((n) => ({ ...n, group: 'p' }));

export const EDGES = [
  [1, 2], [1, 4], [1, 5], // Kai
  [2, 3], [3, 4], [3, 5], // Mira: the same three as Kai
  [2, 4], [2, 7], // Lea
  [6, 7], [6, 8], [6, 9], [6, 10], // Rui
  [7, 11], [8, 11], [9, 11], // Wen: three of Rui's four
  [4, 12], [5, 12], [7, 12], [8, 12], [9, 12], [10, 12], // Yara: all four of Rui's, and two more
  [8, 10],
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
const ADJ = adjacency(GRAPH);
export const IDS = NODES.map((n) => n.id);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const idOf = (name) => NODES.find((n) => n.name === name).id;
export const tied = (a, b) => ADJ.get(a).has(b);
export const friends = (id) => [...ADJ.get(id)].sort((a, b) => a - b);

/** The comparison of two tie profiles, leaving out i and j themselves (as nwsimilar). */
export function compare(i, j) {
  const A = new Set([...ADJ.get(i)].filter((x) => x !== j));
  const B = new Set([...ADJ.get(j)].filter((x) => x !== i));
  const both = [...A].filter((x) => B.has(x)).sort((a, b) => a - b);
  const onlyI = [...A].filter((x) => !B.has(x)).sort((a, b) => a - b);
  const onlyJ = [...B].filter((x) => !A.has(x)).sort((a, b) => a - b);
  const union = both.length + onlyI.length + onlyJ.length;
  return { both, onlyI, onlyJ, union, jaccard: union ? both.length / union : null, tied: tied(i, j) };
}
export const jaccard = (i, j) => compare(i, j).jaccard;

/** Everyone else ranked by similarity to `who`, most similar first (ties broken by id). */
export function rankFor(who) {
  return IDS.filter((x) => x !== who).map((x) => ({ id: x, ...compare(who, x) }))
    .sort((a, b) => b.jaccard - a.jaccard || a.id - b.id);
}

/** All pairs, most similar first. */
export function allPairs() {
  const out = [];
  for (let i = 0; i < IDS.length; i++) for (let j = i + 1; j < IDS.length; j++) out.push({ pair: [IDS[i], IDS[j]], ...compare(IDS[i], IDS[j]) });
  return out.sort((a, b) => b.jaccard - a.jaccard || a.pair[0] - b.pair[0] || a.pair[1] - b.pair[1]);
}

/** Two decimals, as a share: 0.75 -> ".75", 1 -> "1". */
export const fmt2 = (x) => (x == null ? '.' : x === 1 ? '1' : x === 0 ? '0' : (Math.round(x * 100) / 100).toFixed(2).replace(/^0\./, '.'));

export const ROUNDS = [
  { target: idOf('Kai'), answer: idOf('Mira') },
  { target: idOf('Rui'), answer: idOf('Wen') },
];

// ---------- game state ----------
// stage: 'r1' -> 'r2' -> 'name' -> 'stata'; per round: guess (first pick), pick (current), tried, revealed

const emptyRound = () => ({ guess: null, pick: null, tried: [], revealed: false });
export function initialState() {
  return { stage: 'r1', rounds: [emptyRound(), emptyRound()] };
}
export const roundIndex = (state) => (state.stage === 'r1' ? 0 : state.stage === 'r2' ? 1 : null);

/** Pick a person to compare with the round's target. The first pick is the guess. */
export function pick(state, id) {
  const r = roundIndex(state);
  if (r == null || id === ROUNDS[r].target) return state;
  const cur = state.rounds[r];
  const next = { ...cur, pick: id, guess: cur.guess ?? id, tried: cur.tried.includes(id) ? cur.tried : [...cur.tried, id] };
  const rounds = state.rounds.map((x, i) => (i === r ? next : x));
  return { ...state, rounds };
}

export function reveal(state) {
  const r = roundIndex(state);
  if (r == null || state.rounds[r].guess == null) return state;
  const rounds = state.rounds.map((x, i) => (i === r ? { ...x, revealed: true, pick: ROUNDS[r].answer } : x));
  return { ...state, rounds };
}

export const toRound2 = (state) => ({ ...state, stage: 'r2' });
