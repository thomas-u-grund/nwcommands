// Draw the groups: components, k-cores and communities. Pure; tested with node --test.
//
// Definitions, matched to nwcommands:
// - Components (nwcomponents): sets of nodes that can reach each other through ties.
// - k-core (nwkcore): the largest subgraph in which every node has at least k ties inside it; found by
//   repeatedly removing nodes with fewer than k ties. A node's coreness is the largest k whose core it is in.
// - Modularity (nwmodularity / nwcommunity, binary, resolution 1): Newman's
//     Q = sum over groups c of [ L_c / m - (d_c / 2m)^2 ],
//   L_c the ties inside group c, d_c the sum of the degrees of its members, m the number of ties.
//   Every node must be in some group; a node without a group counts as a group of its own.
// - Communities: nwcommunity's default is Louvain (deterministic: fixed sweep order, ignores seed()). The
//   browser runs a Louvain search in node order (louvain() below) and the tests check by exhaustive search
//   that no partition into up to 4 groups has a higher modularity (up to 5 groups was checked once, offline). The Stata check compares
//   nwcommunity's r(modularity) and groups with this best partition.
import { makeGraph, adjacency, components } from '../src/graph.js';

export const GROUPS = {
  s: { name: 'Student', shape: 'circle', color: '#b9aed0' },
};

export const NODES = [
  { id: 1, name: 'Ana', x: 110, y: 130 },
  { id: 2, name: 'Bo', x: 290, y: 110 },
  { id: 3, name: 'Cy', x: 400, y: 300 },
  { id: 4, name: 'Di', x: 130, y: 330 },
  { id: 5, name: 'Ed', x: 100, y: 530 },
  { id: 6, name: 'Fay', x: 560, y: 250 },
  { id: 7, name: 'Gil', x: 520, y: 450 },
  { id: 8, name: 'Hal', x: 700, y: 510 },
  { id: 9, name: 'Ivy', x: 720, y: 320 },
  { id: 10, name: 'Jo', x: 880, y: 540 },
  { id: 11, name: 'Kit', x: 760, y: 170 },
  { id: 12, name: 'Lev', x: 520, y: 90 },
  { id: 13, name: 'Max', x: 900, y: 90 },
  { id: 14, name: 'Noa', x: 900, y: 330 },
  { id: 15, name: 'Ola', x: 250, y: 560 },
  { id: 16, name: 'Pat', x: 330, y: 450 },
].map((n) => ({ ...n, group: 's' }));

export const EDGES = [
  [1, 2], [1, 3], [1, 4], [2, 3], [2, 4], [3, 4], [4, 5], // a close four, and Ed
  [6, 7], [6, 8], [6, 9], [7, 8], [7, 9], [8, 9], [8, 10], [9, 10], // another four, and Jo
  [11, 12], [11, 13], [11, 14], [12, 13], [13, 14], // a looser five...
  [3, 6], [3, 7], [9, 11], [2, 12], // between the groups
  [15, 16], // two who know only each other
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const IDS = NODES.map((n) => n.id);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const M = EDGES.length;

/** Normalise a partition: Map id -> label (unassigned ids get their own singleton label). */
export function complete(assign, ids = IDS) {
  const out = new Map();
  for (const id of ids) {
    const g = assign.get(id);
    out.set(id, g == null || g === '' ? `solo-${id}` : String(g));
  }
  return out;
}

/** Newman's modularity of a partition (Map id -> label), binary, resolution 1. */
export function modularity(assign, graph = GRAPH) {
  const part = complete(assign, graph.nodes);
  const m = graph.edges.length;
  const inside = new Map(), deg = new Map();
  for (const [a, b] of graph.edges) {
    const ga = part.get(a), gb = part.get(b);
    deg.set(ga, (deg.get(ga) ?? 0) + 1);
    deg.set(gb, (deg.get(gb) ?? 0) + 1);
    if (ga === gb) inside.set(ga, (inside.get(ga) ?? 0) + 1);
  }
  let q = 0;
  for (const [g, d] of deg) q += (inside.get(g) ?? 0) / m - (d / (2 * m)) ** 2;
  return q;
}

/** Groups of a partition as sorted id arrays, ordered by their smallest member. */
export function groupsOf(assign, ids = IDS) {
  const part = complete(assign, ids);
  const by = new Map();
  for (const id of ids) {
    const g = part.get(id);
    if (!by.has(g)) by.set(g, []);
    by.get(g).push(id);
  }
  return [...by.values()].map((g) => g.sort((a, b) => a - b)).sort((x, y) => x[0] - y[0]);
}

/** A partition from a list of groups: Map id -> 1, 2, ... in the order given. */
export const fromGroups = (groups) => new Map(groups.flatMap((g, i) => g.map((id) => [id, i + 1])));

/**
 * Louvain (Blondel et al. 2008) in node order: move each node to the neighbouring group with the largest
 * modularity gain (only if the gain is positive; ties go to the group met first), repeat until nothing
 * moves, then merge the groups into super-nodes and repeat. Returns the groups (sorted id arrays).
 */
export function louvain(graph = GRAPH) {
  // weighted multigraph on super-nodes: w[i][j] (i != j) and self[i] (ties inside, counted once)
  let members = graph.nodes.map((id) => [id]);
  const idx = new Map(graph.nodes.map((id, i) => [id, i]));
  let n = members.length;
  let w = Array.from({ length: n }, () => new Map());
  let self = new Array(n).fill(0);
  for (const [a, b] of graph.edges) {
    const i = idx.get(a), j = idx.get(b);
    w[i].set(j, (w[i].get(j) ?? 0) + 1);
    w[j].set(i, (w[j].get(i) ?? 0) + 1);
  }
  const m = graph.edges.length;
  for (;;) {
    const k = Array.from({ length: n }, (_, i) => 2 * self[i] + [...w[i].values()].reduce((s, x) => s + x, 0));
    const comm = Array.from({ length: n }, (_, i) => i);
    const tot = [...k];
    let movedAny = false;
    for (let improved = true; improved;) {
      improved = false;
      for (let i = 0; i < n; i++) {
        const ci = comm[i];
        const links = new Map();
        for (const [j, x] of w[i]) links.set(comm[j], (links.get(comm[j]) ?? 0) + x);
        tot[ci] -= k[i];
        const gain = (c) => (links.get(c) ?? 0) - (tot[c] * k[i]) / (2 * m);
        let best = ci, bestGain = gain(ci);
        for (const c of links.keys()) {
          const g = gain(c);
          if (g > bestGain + 1e-12) { best = c; bestGain = g; }
        }
        tot[best] += k[i];
        if (best !== ci) { comm[i] = best; improved = true; movedAny = true; }
      }
    }
    if (!movedAny) break;
    const labels = [...new Set(comm)];
    const li = new Map(labels.map((c, i) => [c, i]));
    const n2 = labels.length;
    const w2 = Array.from({ length: n2 }, () => new Map());
    const self2 = new Array(n2).fill(0);
    const members2 = Array.from({ length: n2 }, () => []);
    for (let i = 0; i < n; i++) {
      const a = li.get(comm[i]);
      members2[a].push(...members[i]);
      self2[a] += self[i];
      for (const [j, x] of w[i]) {
        const b = li.get(comm[j]);
        if (a === b) { if (i < j) self2[a] += x; } else w2[a].set(b, (w2[a].get(b) ?? 0) + x);
      }
    }
    members = members2; w = w2; self = self2; n = n2;
  }
  return members.map((g) => g.sort((a, b) => a - b)).sort((x, y) => x[0] - y[0]);
}

export const COMPONENTS = components(GRAPH).map((c) => [...c]).sort((x, y) => x[0] - y[0]);

/**
 * Peeling for one k: rounds of removing every node with fewer than k ties among those left.
 * Returns [{ removed: id[], left: id[] }], round 0 being everybody (removed empty).
 */
export function peel(k, graph = GRAPH) {
  const adj = adjacency(graph);
  let left = new Set(graph.nodes);
  const rounds = [{ removed: [], left: [...left].sort((a, b) => a - b) }];
  for (;;) {
    const removed = [...left].filter((id) => [...adj.get(id)].filter((j) => left.has(j)).length < k).sort((a, b) => a - b);
    if (!removed.length) break;
    removed.forEach((id) => left.delete(id));
    rounds.push({ removed, left: [...left].sort((a, b) => a - b) });
  }
  return rounds;
}

/** Coreness of every node (nwkcore): the largest k whose k-core contains it. */
export function coreness(graph = GRAPH) {
  const out = new Map(graph.nodes.map((id) => [id, 0]));
  for (let k = 1; ; k++) {
    const left = peel(k, graph).at(-1).left;
    if (!left.length) break;
    left.forEach((id) => out.set(id, k));
  }
  return out;
}
export const CORENESS = coreness();
export const MAXCORE = Math.max(...CORENESS.values());

export const BEST = louvain();
export const BEST_Q = modularity(fromGroups(BEST));

/** A grouping that looks right on the board but scores lower: Cy, drawn next to Fay, with Fay's group. */
export const PLAUSIBLE = [[1, 2, 4, 5], [3, 6, 7, 8, 9, 10], [11, 12, 13, 14], [15, 16]];

export const fmt3 = (x) => {
  const s = (Math.round(x * 1000) / 1000).toFixed(3);
  return s.replace(/^(-?)0\./, '$1.');
};

// ---------- game state ----------
// stage: 'draw' -> 'compare' -> 'name' -> 'stata'
export const LABELS = ['A', 'B', 'C', 'D'];

export function initialState() {
  return { stage: 'draw', brush: 'A', assign: {}, committed: null, lens: null, seen: [], k: 2, round: 0 };
}

/** Paint a node with the current brush ('' = no group); painting a node with its own label clears it. */
export function paint(state, id) {
  if (!(state.stage === 'draw' || (state.stage === 'compare' && state.lens === 'yours'))) return state;
  const assign = { ...state.assign };
  if (state.brush === '' || assign[id] === state.brush) delete assign[id];
  else assign[id] = state.brush;
  return { ...state, assign };
}

export const assignMap = (state) => new Map(Object.entries(state.assign).map(([k, v]) => [Number(k), v]));
export const usedLabels = (state) => LABELS.filter((l) => Object.values(state.assign).includes(l));

export function commit(state) {
  if (usedLabels(state).length < 2) return state;
  return { ...state, stage: 'compare', committed: { ...state.assign }, lens: 'components', seen: ['components'] };
}

export function setLens(state, lens) {
  if (state.stage !== 'compare') return state;
  return { ...state, lens, seen: state.seen.includes(lens) ? state.seen : [...state.seen, lens], round: lens === 'kcore' ? 0 : state.round };
}

/** The best single change to a partition: move one node to another group (or a group of its own). */
export function bestMove(assign) {
  const part = complete(assign);
  const base = modularity(part);
  const labels = [...new Set(part.values())];
  let best = null;
  for (const id of IDS) {
    for (const g of [...labels, `solo-${id}`]) {
      if (g === part.get(id)) continue;
      const next = new Map(part);
      next.set(id, g);
      const q = modularity(next);
      if (q > base + 1e-9 && (!best || q > best.q + 1e-12)) best = { id, to: g, q, gain: q - base };
    }
  }
  return best;
}

/** How a partition differs from another: for each node, is it with the same people? (pairs agreement) */
export function samePartition(a, b) {
  const ga = groupsOf(a).map((g) => g.join(',')).sort();
  const gb = groupsOf(b).map((g) => g.join(',')).sort();
  return ga.length === gb.length && ga.every((x, i) => x === gb[i]);
}
