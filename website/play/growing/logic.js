// How did it grow? Three frozen networks, their growth replays and their fingerprints. Pure; tested with node --test.
//
// The networks were made once with generate.js (seeds in SEEDS) and frozen here, with the order in
// which their ties were added, so the exercise, the replays and the CSV files never change.
// Fingerprints use the nwcommands definitions: degree = number of ties (nwdegree); clustering =
// nwclustering's global coefficient r(cluster_global), closed triples / all connected triples
// (3 x triangles / sum of d(d-1)/2); average path length = nwgeodesic's r(avgpath), the mean
// shortest-path length over all pairs (every network here is connected).
import { makeGraph, adjacency, distancesFrom, edgeKey } from '../src/graph.js';

export const N = 16;
export const IDS = Array.from({ length: N }, (_, i) => i + 1);

/** The seeds and settings that made the frozen networks (see generate.js). label: the relabelling. */
export const SEEDS = {
  random: { n: N, m: 30, grow: 58, label: 701 },
  smallworld: { n: N, k: 2, p: 0.15, grow: 17, label: 702 },
  pref: { n: N, m0: 3, m: 2, grow: 2, label: 703 },
};

export const FROZEN = {
  random: {
    order: [[7, 9], [4, 9], [8, 3], [2, 7], [3, 13], [7, 5], [2, 15], [9, 10], [16, 12], [7, 8], [12, 10], [8, 16], [14, 7], [15, 10], [6, 5], [6, 11], [15, 3], [3, 12], [14, 3], [1, 9], [5, 13], [1, 10], [1, 11], [11, 13], [6, 8], [6, 3], [15, 4], [16, 13], [15, 6], [4, 13]],
    spring: {
      1: { x: 100, y: 315 },
      2: { x: 380, y: 455 },
      3: { x: 730, y: 210 },
      4: { x: 260, y: 370 },
      5: { x: 550, y: 415 },
      6: { x: 620, y: 305 },
      7: { x: 510, y: 535 },
      8: { x: 900, y: 245 },
      9: { x: 130, y: 450 },
      10: { x: 250, y: 255 },
      11: { x: 290, y: 140 },
      12: { x: 555, y: 185 },
      13: { x: 460, y: 85 },
      14: { x: 710, y: 465 },
      15: { x: 430, y: 305 },
      16: { x: 655, y: 85 },
    },
  },
  smallworld: {
    ring: [9, 7, 3, 5, 13, 15, 1, 2, 6, 14, 11, 12, 4, 16, 10, 8],
    rewires: [{drop: [13, 15], add: [13, 16]}, {drop: [2, 14], add: [2, 9]}, {drop: [16, 8], add: [16, 3]}, {drop: [8, 7], add: [8, 4]}],
    spring: {
      1: { x: 645, y: 500 },
      2: { x: 640, y: 380 },
      3: { x: 295, y: 325 },
      4: { x: 530, y: 155 },
      5: { x: 250, y: 440 },
      6: { x: 835, y: 345 },
      7: { x: 100, y: 340 },
      8: { x: 285, y: 85 },
      9: { x: 160, y: 230 },
      10: { x: 345, y: 195 },
      11: { x: 705, y: 255 },
      12: { x: 725, y: 140 },
      13: { x: 445, y: 400 },
      14: { x: 900, y: 230 },
      15: { x: 455, y: 515 },
      16: { x: 495, y: 270 },
    },
  },
  pref: {
    founders: [4, 11, 6],
    joins: [{node: 5, to: [6, 4]}, {node: 2, to: [4, 6]}, {node: 10, to: [2, 6]}, {node: 1, to: [6, 11]}, {node: 12, to: [2, 4]}, {node: 16, to: [10, 4]}, {node: 8, to: [6, 12]}, {node: 15, to: [2, 4]}, {node: 3, to: [10, 6]}, {node: 14, to: [3, 4]}, {node: 13, to: [3, 4]}, {node: 7, to: [4, 6]}, {node: 9, to: [4, 13]}],
    spring: {
      1: { x: 375, y: 460 },
      2: { x: 650, y: 270 },
      3: { x: 435, y: 85 },
      4: { x: 380, y: 345 },
      5: { x: 510, y: 545 },
      6: { x: 570, y: 375 },
      7: { x: 665, y: 480 },
      8: { x: 750, y: 370 },
      9: { x: 180, y: 265 },
      10: { x: 570, y: 165 },
      11: { x: 210, y: 405 },
      12: { x: 900, y: 290 },
      13: { x: 100, y: 135 },
      14: { x: 280, y: 155 },
      15: { x: 750, y: 160 },
      16: { x: 420, y: 230 },
    },
  },
};

export const RULES = {
  random: { short: 'Chance', title: 'Chance', text: 'Every pair of people is equally likely to be tied. Ties are dropped in one by one at random.', name: 'Random network (Erdős–Rényi)', cmd: 'nwrandom' },
  smallworld: { short: 'Ring + shortcuts', title: 'Ring and shortcuts', text: 'People sit in a circle and know their two nearest neighbours on each side. Then a few ties are moved to someone at random across the circle.', name: 'Small world (Watts–Strogatz)', cmd: 'nwsmall' },
  pref: { short: 'Rich get richer', title: 'Rich get richer', text: 'People arrive one by one. Each newcomer ties to two people already there, preferring those who already have many ties.', name: 'Preferential attachment (Barabási–Albert)', cmd: 'nwpref' },
};
export const RULE_KEYS = ['random', 'smallworld', 'pref'];

/** The networks as students see them: A, B, C. */
export const NETS = { A: 'random', B: 'pref', C: 'smallworld' };
export const LETTERS = ['A', 'B', 'C'];

const k2 = edgeKey;

/**
 * The replay of a rule: a list of steps, each { edges, added, dropped, present, newcomer, label }.
 * edges: all ties after the step; added: ties new in this step; dropped: a tie moved away in this
 * step; present: ids that exist (preferential attachment grows the people too); newcomer: id or null.
 */
export function replay(rule) {
  const F = FROZEN[rule];
  const steps = [];
  if (rule === 'random') {
    steps.push({ edges: [], added: [], dropped: null, present: IDS, newcomer: null, label: '16 people, no ties yet.' });
    for (let i = 5; i <= F.order.length; i += 5) {
      steps.push({ edges: F.order.slice(0, i), added: F.order.slice(i - 5, i), dropped: null, present: IDS, newcomer: null, label: `${i} ties drawn at random.` });
    }
  } else if (rule === 'smallworld') {
    const ring = F.ring;
    const lat = (d) => ring.map((a, i) => [a, ring[(i + d) % N]]);
    steps.push({ edges: [], added: [], dropped: null, present: IDS, newcomer: null, label: '16 people in a circle.' });
    steps.push({ edges: lat(1), added: lat(1), dropped: null, present: IDS, newcomer: null, label: 'Everyone ties to the next person round the circle.' });
    let edges = [...lat(1), ...lat(2)];
    steps.push({ edges, added: lat(2), dropped: null, present: IDS, newcomer: null, label: 'And to the person after that: a ring where neighbours of neighbours know each other.' });
    F.rewires.forEach((rw, j) => {
      edges = [...edges.filter(([a, b]) => k2(a, b) !== k2(...rw.drop)), rw.add];
      steps.push({ edges, added: [rw.add], dropped: rw.drop, present: IDS, newcomer: null, label: `Shortcut ${j + 1}: a tie of ${rw.drop[0]} moves from ${rw.drop[1]} to ${rw.add[1]}, across the circle.` });
    });
  } else {
    const [a, b, c] = F.founders;
    let edges = [[a, b], [a, c], [b, c]];
    let present = [a, b, c];
    steps.push({ edges, added: edges, dropped: null, present, newcomer: null, label: `Three founders, ${a}, ${b} and ${c}, all tied.` });
    for (const j of F.joins) {
      const added = j.to.map((t) => [j.node, t]);
      edges = [...edges, ...added];
      present = [...present, j.node];
      steps.push({ edges, added, dropped: null, present, newcomer: j.node, label: `${j.node} arrives and ties to ${j.to[0]} and ${j.to[1]}.` });
    }
  }
  return steps;
}

/** The final ties of a rule's network, in the order they were added (moved ties at the end). */
export const edgesOf = (rule) => replay(rule).at(-1).edges;
export const graphOf = (rule) => makeGraph(IDS, edgesOf(rule));

/** The step (1-based in the CSV) at which each final tie was added. */
export function addedAt(rule) {
  const steps = replay(rule);
  const at = new Map();
  steps.forEach((s, i) => s.added.forEach(([a, b]) => at.set(k2(a, b), i)));
  return edgesOf(rule).map(([a, b]) => at.get(k2(a, b)));
}

/** Positions: 'spring' (frozen force-directed layout) or 'circle' (in the order the rule uses). */
export function positions(rule, layout = 'spring') {
  if (layout === 'spring') return new Map(IDS.map((id) => [id, FROZEN[rule].spring[id]]));
  const order = rule === 'smallworld' ? FROZEN.smallworld.ring : rule === 'pref' ? [...FROZEN.pref.founders, ...FROZEN.pref.joins.map((j) => j.node)] : IDS;
  return new Map(order.map((id, i) => {
    const t = -Math.PI / 2 + (2 * Math.PI * i) / N;
    return [id, { x: Math.round(500 + 400 * Math.cos(t)), y: Math.round(310 + 235 * Math.sin(t)) }];
  }));
}

// ---------- fingerprints ----------

export function degreeMap(edges) {
  const d = new Map(IDS.map((id) => [id, 0]));
  for (const [a, b] of edges) { d.set(a, d.get(a) + 1); d.set(b, d.get(b) + 1); }
  return d;
}

/** Number of people with 0, 1, 2, … ties. */
export function degreeCounts(edges) {
  const d = [...degreeMap(edges).values()];
  const out = new Array(Math.max(...d) + 1).fill(0);
  for (const k of d) out[k] += 1;
  return out;
}

export function triangleCount(edges) {
  const adj = adjacency(makeGraph(IDS, edges));
  let t = 0;
  for (const [a, b] of edges) for (const c of adj.get(a)) if (c !== b && adj.get(b).has(c)) t += 1;
  return t / 3;
}

/** nwclustering r(cluster_global): 3 x triangles / connected triples. */
export function clustering(edges) {
  const triples = [...degreeMap(edges).values()].reduce((s, d) => s + (d * (d - 1)) / 2, 0);
  return (3 * triangleCount(edges)) / triples;
}

/** nwgeodesic r(avgpath): the mean distance over all pairs (null if some pair is not connected). */
export function avgPath(edges) {
  const g = makeGraph(IDS, edges);
  let sum = 0, pairs = 0;
  for (const s of IDS) {
    const d = distancesFrom(g, [s]);
    if (d.size < N) return null;
    for (const t of IDS) if (t !== s) { sum += d.get(t); pairs += 1; }
  }
  return sum / pairs;
}

export function fingerprint(rule) {
  const e = edgesOf(rule);
  const deg = degreeMap(e);
  const max = Math.max(...deg.values());
  return {
    ties: e.length,
    counts: degreeCounts(e),
    max,
    hubs: IDS.filter((id) => deg.get(id) === max),
    min: Math.min(...deg.values()),
    triangles: triangleCount(e),
    clustering: clustering(e),
    avgPath: avgPath(e),
  };
}

// ---------- game state ----------
// stage: 'guess' -> 'prints' -> 'reveal' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'guess', net: 'A', guesses: { A: null, B: null, C: null }, firstGuesses: null, step: { A: null, B: null, C: null }, layout: 'spring' };
}
export const assign = (s, letter, rule) => (s.stage === 'guess' || s.stage === 'prints' ? { ...s, guesses: { ...s.guesses, [letter]: rule } } : s);
export const allGuessed = (s) => LETTERS.every((l) => s.guesses[l]);
export const toPrints = (s) => (allGuessed(s) ? { ...s, stage: 'prints', firstGuesses: { ...s.guesses } } : s);
export const reveal = (s) => ({ ...s, stage: 'reveal', layout: 'spring' });
export const right = (guesses) => LETTERS.filter((l) => guesses?.[l] === NETS[l]).length;
/** The replay step shown for a network (null: the finished network). */
export function stepTo(s, letter, step) {
  const last = replay(NETS[letter]).length - 1;
  return { ...s, net: letter, step: { ...s.step, [letter]: Math.max(0, Math.min(last, step)) } };
}
