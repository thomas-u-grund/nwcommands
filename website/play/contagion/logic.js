// Two friends needed: the network and the contagion rules. Pure; tested with node --test.
import { makeGraph, adjacency } from '../src/graph.js';

export const GROUPS = {
  f1: { name: 'Floor 1', shape: 'circle', color: '#f47230' },
  f2: { name: 'Floor 2', shape: 'square', color: '#257de0' },
  f3: { name: 'Floor 3', shape: 'diamond', color: '#00b894' },
};

export const NODES = [
  { id: 1, name: 'Abel', group: 'f1', x: 130, y: 150 },
  { id: 2, name: 'Bea', group: 'f1', x: 90, y: 350 },
  { id: 3, name: 'Caro', group: 'f1', x: 260, y: 260 },
  { id: 4, name: 'Dev', group: 'f1', x: 230, y: 490 },
  { id: 5, name: 'Elif', group: 'f1', x: 390, y: 380 },
  { id: 6, name: 'Finn', group: 'f2', x: 440, y: 560 },
  { id: 7, name: 'Gus', group: 'f2', x: 530, y: 330 },
  { id: 8, name: 'Hana', group: 'f2', x: 620, y: 530 },
  { id: 9, name: 'Ines', group: 'f2', x: 680, y: 330 },
  { id: 10, name: 'Jon', group: 'f2', x: 770, y: 500 },
  { id: 11, name: 'Kemal', group: 'f3', x: 880, y: 440 },
  { id: 12, name: 'Lina', group: 'f3', x: 920, y: 270 },
  { id: 13, name: 'Mo', group: 'f3', x: 800, y: 240 },
  { id: 14, name: 'Noor', group: 'f3', x: 870, y: 90 },
];

export const EDGES = [
  [1, 2], [1, 3], [2, 3], [2, 4], [3, 4], [3, 5], [4, 5], // Floor 1
  [4, 6], [5, 6], [5, 7], // a wide bridge: three ties between Floor 1 and Floor 2
  [6, 7], [6, 8], [7, 8], [7, 9], [8, 9], [8, 10], [9, 10], // Floor 2
  [10, 11], // a narrow bridge: one tie to Floor 3
  [11, 12], [11, 13], [12, 13], [12, 14], [13, 14], // Floor 3
  [1, 14], // a long shortcut across the hall
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const MAX_ROUNDS = 10;
export const CLUB_GOAL = 10;

/**
 * Threshold contagion in rounds. Everyone decides at the same time from the state of the
 * previous round: a node adopts when at least `threshold` of its neighbours have adopted.
 * Returns [{ round, newly, adopted, count }], round 0 being the starters; it stops when
 * nobody new adopts (or after maxRounds). This is nwdiffuse simulate, model(threshold):
 * round r is period r + 1 there.
 */
export function simulate(graph, seeds, threshold, maxRounds = MAX_ROUNDS) {
  const adj = adjacency(graph);
  const adopted = new Set(seeds);
  const history = [{ round: 0, newly: [...seeds].sort((a, b) => a - b), adopted: [...adopted].sort((a, b) => a - b), count: adopted.size }];
  for (let r = 1; r <= maxRounds; r++) {
    const newly = graph.nodes.filter((id) => !adopted.has(id) && [...adj.get(id)].filter((j) => adopted.has(j)).length >= threshold);
    if (!newly.length) break;
    newly.forEach((id) => adopted.add(id));
    history.push({ round: r, newly, adopted: [...adopted].sort((a, b) => a - b), count: adopted.size });
  }
  return history;
}

/** The final count for every pair of starters, best first. */
export function allPairs(graph, threshold) {
  const out = [];
  const ids = graph.nodes;
  for (let i = 0; i < ids.length; i++) for (let j = i + 1; j < ids.length; j++) {
    const h = simulate(graph, [ids[i], ids[j]], threshold);
    out.push({ seeds: [ids[i], ids[j]], count: h.at(-1).count, rounds: h.length - 1 });
  }
  return out.sort((a, b) => b.count - a.count || a.rounds - b.rounds);
}

/** Do two nodes share a neighbour, or are they tied? */
export function closeTogether(graph, a, b) {
  const adj = adjacency(graph);
  return adj.get(a).has(b) || [...adj.get(a)].some((x) => adj.get(b).has(x));
}

// ---------- game state ----------
// stage: 'news' -> 'club' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'news', selection: [], guess: null, clubGuess: null, run: null, tries: [], hint: false };
}

export function toggle(state, id) {
  if (state.stage === 'name' || state.stage === 'stata') return state;
  const sel = state.selection.includes(id) ? state.selection.filter((x) => x !== id)
    : state.selection.length >= 2 ? [state.selection[1], id] : [...state.selection, id];
  return { ...state, selection: sel, run: null };
}

export function start(state) {
  if (state.selection.length !== 2) return state;
  const threshold = state.stage === 'news' ? 1 : 2;
  const seeds = [...state.selection].sort((a, b) => a - b);
  const history = simulate(GRAPH, seeds, threshold);
  const run = { seeds, threshold, history, step: 0 };
  const tries = [...state.tries, { seeds, threshold, count: history.at(-1).count, rounds: history.length - 1 }];
  return { ...state, run, tries };
}

export const stepTo = (state, step) => (state.run ? { ...state, run: { ...state.run, step: Math.max(0, Math.min(step, state.run.history.length - 1)) } } : state);

export function toClub(state) {
  // Keep the news pair as the first suggestion for the club.
  const pair = state.tries.filter((t) => t.threshold === 1).at(-1)?.seeds ?? [];
  return { ...state, stage: 'club', selection: pair, run: null };
}

export const clubTries = (state) => state.tries.filter((t) => t.threshold === 2);
export const clubBest = (state) => Math.max(0, ...clubTries(state).map((t) => t.count));
export const clubWon = (state) => clubBest(state) >= CLUB_GOAL;
