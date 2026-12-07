// How many handshakes? Distance, reachability with one-way ties, ego networks.
// Pure; tested with node --test.
import { makeGraph, adjacency, edgeKey } from '../src/graph.js';

export const GROUPS = {
  west: { name: 'West End', shape: 'circle', color: '#e07a5f' },
  centre: { name: 'Centre', shape: 'square', color: '#3f8fb5' },
  east: { name: 'East End', shape: 'diamond', color: '#6a9a4c' },
};

export const NODES = [
  { id: 1, name: 'Ava', group: 'west', x: 95, y: 320 },
  { id: 2, name: 'Ben', group: 'west', x: 230, y: 205 },
  { id: 3, name: 'Cleo', group: 'west', x: 230, y: 435 },
  { id: 4, name: 'Dev', group: 'centre', x: 370, y: 320 },
  { id: 5, name: 'Eli', group: 'centre', x: 500, y: 200 },
  { id: 6, name: 'Fay', group: 'centre', x: 500, y: 440 },
  { id: 7, name: 'Gil', group: 'centre', x: 630, y: 320 },
  { id: 8, name: 'Hal', group: 'east', x: 765, y: 205 },
  { id: 9, name: 'Ivo', group: 'east', x: 740, y: 385 },
  { id: 10, name: 'Ruth', group: 'east', x: 905, y: 300 },
  { id: 11, name: 'Kit', group: 'west', x: 330, y: 560 },
  { id: 12, name: 'Lou', group: 'east', x: 700, y: 560 },
  { id: 13, name: 'Mona', group: 'west', x: 360, y: 85 },
  { id: 14, name: 'Ned', group: 'east', x: 640, y: 85 },
];

/** Who knows whom: undirected, each tie listed once. */
export const EDGES = [
  [1, 2], [1, 3], [2, 3], [2, 4], [3, 4], [4, 5], [4, 6], [5, 7], [6, 7], [7, 8], [7, 9], [8, 9], [8, 10], [9, 10],
  [3, 11], [11, 12], [12, 10], // along the bottom: Kit and Lou know each other from work
  [2, 13], [13, 14], [14, 8], // along the top
];

/**
 * Who sends messages to whom: the same ties, each with a direction. [a, b] means a writes
 * to b. Three ties go both ways and are listed twice.
 */
export const ARCS = [
  [1, 2], [1, 3], [3, 2], [2, 4], [4, 2], [3, 4], [4, 5], [6, 4], [5, 7], [7, 6], [7, 8], [9, 7],
  [8, 9], [8, 10], [10, 8], [10, 9], [3, 11], [11, 12], [12, 10], [2, 13], [13, 14], [14, 13], [14, 8],
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const IDS = GRAPH.nodes;
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const idOf = (name) => NODES.find((n) => n.name === name).id;
export const START = { from: 1, to: 10 }; // Ava and Ruth

const ADJ = adjacency(GRAPH);
const OUT = new Map(IDS.map((id) => [id, ARCS.filter(([a]) => a === id).map(([, b]) => b).sort((x, y) => x - y)]));
const IN = new Map(IDS.map((id) => [id, ARCS.filter(([, b]) => b === id).map(([a]) => a).sort((x, y) => x - y)]));
export const neighbours = (id) => [...ADJ.get(id)].sort((a, b) => a - b);
export const outOf = (id) => OUT.get(id);
export const inOf = (id) => IN.get(id);

/** Breadth-first search: Map id -> steps from `from` (unreachable ids absent). next(id) lists the next nodes. */
function bfs(from, next) {
  const dist = new Map([[from, 0]]);
  const queue = [from];
  while (queue.length) {
    const v = queue.shift();
    for (const w of next(v)) if (!dist.has(w)) { dist.set(w, dist.get(v) + 1); queue.push(w); }
  }
  return dist;
}

/**
 * Geodesic distance as nwgeodesic / nwpath (unvalued): the fewest ties between two people.
 * mode 'both' = the undirected network; 'out' = along the arrows from `from`;
 * 'in' = against the arrows (who can reach `from`). Map id -> steps.
 */
export function distances(from, mode = 'both') {
  const next = mode === 'both' ? neighbours : mode === 'out' ? outOf : inOf;
  return bfs(from, next);
}
export const distance = (a, b, mode = 'both') => distances(a, mode).get(b) ?? null;

/** All shortest paths from a to b (arrays of ids), as nwpath lists them. mode 'both' or 'out'. */
export function shortestPaths(a, b, mode = 'both') {
  const da = distances(a, mode);
  if (!da.has(b)) return [];
  const next = mode === 'both' ? neighbours : outOf;
  const out = [];
  const walk = (path) => {
    const v = path.at(-1);
    if (v === b) { out.push(path); return; }
    for (const w of next(v)) if (da.get(w) === da.get(v) + 1 && (distance(w, b, mode) ?? Infinity) === da.get(b) - da.get(w)) walk([...path, w]);
  };
  walk([a]);
  return out;
}

/** Eccentricity (nwgeodesic generate()): the longest of a person's shortest paths. Diameter: the largest. */
export const eccentricity = (id) => Math.max(...distances(id).values());
export const DIAMETER = Math.max(...IDS.map(eccentricity));

/**
 * nwreach on the directed network: who can reach whom along the arrows. reaches(id) = the
 * others id can reach (the outdegree in the reach network), reachedBy(id) = the others who can
 * reach id (the indegree). The diagonal does not count.
 */
export const reachSet = (id) => [...distances(id, 'out').keys()].filter((j) => j !== id).sort((a, b) => a - b);
export const reachedBySet = (id) => [...distances(id, 'in').keys()].filter((j) => j !== id).sort((a, b) => a - b);
export const REACH_PAIRS = IDS.reduce((s, id) => s + reachSet(id).length, 0); // ordered pairs (i, j), i reaches j
export const ALL_PAIRS = IDS.length * (IDS.length - 1);

/**
 * nwego on the undirected network: alters = neighbours; size = number of alters; density =
 * ties among the alters / (k (k - 1) / 2), missing (null) for fewer than 2 alters.
 */
export function ego(id) {
  const alters = neighbours(id);
  const set = new Set(alters);
  const ties = EDGES.filter(([a, b]) => set.has(a) && set.has(b));
  const k = alters.length;
  return { alters, ties, size: k, possible: (k * (k - 1)) / 2, density: k < 2 ? null : ties.length / ((k * (k - 1)) / 2) };
}

/** The tie between a and b as listed (for drawing), or null. */
export const tieOf = (a, b) => EDGES.find(([x, y]) => edgeKey(x, y) === edgeKey(a, b)) ?? null;

// ---------- game state ----------
// stage: 'dist' -> 'reach' -> 'ego' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'dist', guess: null, revealed: false, pair: [START.from, START.to], reachGuess: null, answered: false, focus: START.to, mode: 'out', ego: null, egoSeen: [] };
}

export function reveal(state) {
  return { ...state, revealed: true, pair: [START.from, START.to] };
}

/** Clicking a person: part 1 builds a pair, part 2 chooses whose reach to show, part 3 whose ego network. */
export function click(state, id) {
  if (state.stage === 'dist') {
    if (!state.revealed) return state;
    const [a, b] = state.pair;
    if (id === a || id === b) return state;
    return { ...state, pair: b == null ? [a, id] : [b, id] };
  }
  if (state.stage === 'reach') return state.answered ? { ...state, focus: id } : state;
  if (state.stage === 'ego') return { ...state, ego: id, egoSeen: state.egoSeen.includes(id) ? state.egoSeen : [...state.egoSeen, id] };
  return state;
}

export const toReach = (state) => ({ ...state, stage: 'reach', focus: START.to, mode: 'out' });
export const answerReach = (state) => (state.reachGuess ? { ...state, answered: true, focus: START.to, mode: 'out' } : state);
export const toEgo = (state) => ({ ...state, stage: 'ego', ego: null });
/** The right answer to "Can Ruth reach Ava?" */
export const REACH_ANSWER = distance(START.to, START.from, 'out') == null ? 'no' : distance(START.to, START.from, 'out') > distance(START.from, START.to, 'out') ? 'longer' : 'same';
