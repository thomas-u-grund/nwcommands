// Compared with what? Triangles against random networks of the same size and density. Pure; tested with node --test.
//
// The statistic is the number of triangles (three people who are all tied), which is r(_300) of
// nwtriads on an undirected network. The baseline is nwcug's default, condition(density): random
// networks drawn uniformly from all networks with the same number of nodes and the same density.
// nwrandom's density() draws exactly that number of ties (density times the possible ties), so a
// draw is a uniform random network with the same number of nodes and ties (G(n, m)); the browser
// draws the same way. nwcug's upper-tail p-value, r(p_greater), counts the observed network as one
// more draw: (1 + draws >= observed) / (draws + 1). The browser shows the plain share.
import { makeGraph } from '../src/graph.js';

export const PEOPLE = ['Ana', 'Bo', 'Caz', 'Dee', 'Eli', 'Fay', 'Gus', 'Hal', 'Ivy', 'Jay', 'Kim', 'Liv', 'Moe', 'Ned'];
export const N = PEOPLE.length;
export const IDS = PEOPLE.map((_, i) => i + 1);
export const nameOf = (id) => PEOPLE[id - 1];

// Lunch: a circle, with the two halves of the class alternating around it.
const LUNCH_ORDER = [1, 8, 2, 9, 3, 10, 4, 11, 5, 12, 6, 13, 7, 14];
const ellipse = (order) => Object.fromEntries(order.map((id, i) => {
  const t = -Math.PI / 2 + (2 * Math.PI * i) / order.length;
  return [id, { x: Math.round(500 + 400 * Math.cos(t)), y: Math.round(310 + 235 * Math.sin(t)) }];
}));

export const NETS = {
  friends: {
    title: 'Friends',
    what: 'friendships',
    // Two foursomes in which everybody is friends with everybody (4 triangles each), joined by a tree.
    edges: [[1, 2], [1, 3], [1, 4], [2, 3], [2, 4], [3, 4], [9, 10], [9, 11], [9, 12], [10, 11], [10, 12], [11, 12],
      [4, 5], [5, 6], [6, 10], [2, 7], [7, 8], [12, 13], [11, 14]],
    pos: {
      1: { x: 207, y: 265 }, 2: { x: 120, y: 120 }, 3: { x: 120, y: 420 }, 4: { x: 380, y: 265 }, 5: { x: 500, y: 180 },
      6: { x: 620, y: 300 }, 7: { x: 300, y: 80 }, 8: { x: 480, y: 70 }, 9: { x: 855, y: 290 }, 10: { x: 745, y: 300 },
      11: { x: 910, y: 110 }, 12: { x: 910, y: 460 }, 13: { x: 720, y: 520 }, 14: { x: 700, y: 110 },
    },
    seed: 1901,
  },
  lunch: {
    title: 'Lunch',
    what: 'lunch ties',
    // Most lunch ties join the two halves of the class (no triangles); five ties inside a half make 8.
    edges: [[1, 3], [1, 8], [1, 9], [1, 10], [1, 13], [1, 14], [2, 10], [2, 11], [2, 12], [2, 14], [3, 9], [3, 12], [3, 14],
      [4, 8], [4, 10], [4, 12], [5, 7], [5, 10], [5, 11], [5, 12], [5, 13], [5, 14], [6, 9], [6, 11], [6, 14], [7, 8],
      [7, 11], [8, 12], [8, 13], [10, 12]],
    pos: ellipse(LUNCH_ORDER),
    seed: 1902,
  },
};

export const graphOf = (net) => makeGraph(IDS, NETS[net].edges);
export const PAIRS = (N * (N - 1)) / 2;
export const density = (net) => NETS[net].edges.length / PAIRS;
export const DRAWS = 1000;

/** The triangles of an edge list: [[a, b, c]] with a < b < c. */
export function triangles(edges) {
  const adj = new Map(IDS.map((id) => [id, new Set()]));
  for (const [a, b] of edges) { adj.get(a).add(b); adj.get(b).add(a); }
  const out = [];
  for (const a of IDS) for (const b of adj.get(a)) if (b > a) for (const c of adj.get(b)) if (c > b && adj.get(a).has(c)) out.push([a, b, c]);
  return out;
}

/** Global clustering (nwclustering r(cluster_global)): closed triples / connected triples = 3 triangles / sum C(d, 2). */
export function transitivity(edges) {
  const deg = new Map(IDS.map((id) => [id, 0]));
  for (const [a, b] of edges) { deg.set(a, deg.get(a) + 1); deg.set(b, deg.get(b) + 1); }
  const triples = [...deg.values()].reduce((s, d) => s + (d * (d - 1)) / 2, 0);
  return (3 * triangles(edges).length) / triples;
}

/** Seeded random numbers (mulberry32), so every run shows the same draws. */
export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const ALL_PAIRS = [];
for (let i = 1; i <= N; i++) for (let j = i + 1; j <= N; j++) ALL_PAIRS.push([i, j]);

/** count random networks with N nodes and m ties, each pair equally likely (partial Fisher-Yates). */
export function randomNetworks(m, count, seed) {
  const r = rng(seed);
  const out = [];
  for (let k = 0; k < count; k++) {
    const p = [...ALL_PAIRS];
    for (let i = 0; i < m; i++) {
      const j = i + Math.floor(r() * (p.length - i));
      [p[i], p[j]] = [p[j], p[i]];
    }
    const edges = p.slice(0, m).sort((x, y) => x[0] - y[0] || x[1] - y[1]);
    out.push({ edges, t: triangles(edges).length });
  }
  return out;
}

const cache = {};
/** The first n random networks for a network (same size and number of ties). */
export function draws(net, n) {
  cache[net] ??= randomNetworks(NETS[net].edges.length, DRAWS, NETS[net].seed);
  return cache[net].slice(0, n);
}

/** Observed triangles against the draws. */
export function compare(net, ds) {
  const obs = triangles(NETS[net].edges).length;
  const atLeast = ds.filter((d) => d.t >= obs).length;
  const atMost = ds.filter((d) => d.t <= obs).length;
  const mean = ds.length ? ds.reduce((s, d) => s + d.t, 0) / ds.length : null;
  return { obs, n: ds.length, atLeast, atMost, share: ds.length ? atLeast / ds.length : null, mean, max: Math.max(0, ...ds.map((d) => d.t)) };
}

/** Expected number of triangles in G(n, m): C(n,3) * m(m-1)(m-2) / (D(D-1)(D-2)), D = possible ties. */
export function expectedTriangles(m) {
  const D = PAIRS;
  return ((N * (N - 1) * (N - 2)) / 6) * ((m * (m - 1) * (m - 2)) / (D * (D - 1) * (D - 2)));
}

// ---------- game state ----------
// stage: 'friends' -> 'lunch' -> 'name' -> 'stata'; per network: guess, n (draws), shown (index on the board or null), seen (triangles shown)
/** The guesses; {n} is the observed number of triangles. */
export const GUESSES = [['fewer', 'Fewer than {n}: so {n} is a lot'], ['same', 'About {n}'], ['more', 'More than {n}: so {n} is not a lot']];
export const guessText = (key, n) => GUESSES.find(([k]) => k === key)[1].replaceAll('{n}', String(n));

export function initialState() {
  const one = () => ({ guess: null, n: 0, shown: null });
  return { stage: 'friends', nets: { friends: one(), lunch: one() }, pick: 'friends' };
}
const setNet = (s, net, patch) => ({ ...s, nets: { ...s.nets, [net]: { ...s.nets[net], ...patch } } });
export const guess = (s, net, value) => setNet(s, net, { guess: value });
/** One more draw, or (k > 1) draw on to the next multiple of k (at most DRAWS); the last draw is shown. */
export function draw(s, net, k) {
  const cur = s.nets[net].n;
  const n = Math.min(DRAWS, k === 1 ? cur + 1 : (Math.floor(cur / k) + 1) * k);
  return setNet(s, net, { n, shown: n - 1 });
}
export const showReal = (s, net) => setNet(s, net, { shown: null });
export const done = (s, net) => s.nets[net].n >= 100;
/** The right answer to the guess: 'fewer' when under 5% of the draws reach the observed count, else 'more' when the draws average more, else 'same'. */
export function verdict(net, ds = draws(net, DRAWS)) {
  const c = compare(net, ds);
  if (c.share < 0.05) return 'fewer';
  if (c.mean > c.obs) return 'more';
  return 'same';
}
