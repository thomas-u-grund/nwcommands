// How did it grow? The three growth rules, with a seeded random number generator. Pure.
// The exercise does not run these at load time: their output is frozen in logic.js (FROZEN) so
// the networks and the CSV files never change; test/growing.test.mjs checks that these functions
// with the recorded seeds give exactly the frozen networks. Node indices here are 0..n-1; logic.js
// maps them to board ids with a seeded relabelling (so the labels give nothing away).

/** Seeded random numbers (mulberry32). */
export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * Chance (Erdős–Rényi, as nwrandom with density()): m ties, every pair equally likely.
 * Returns { order: [[a, b], …] } in the order the ties were drawn.
 */
export function growRandom(n, m, seed) {
  const r = rng(seed);
  const pairs = [];
  for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) pairs.push([i, j]);
  for (let i = 0; i < m; i++) {
    const j = i + Math.floor(r() * (pairs.length - i));
    [pairs[i], pairs[j]] = [pairs[j], pairs[i]];
  }
  return { order: pairs.slice(0, m) };
}

const ringDist = (n, a, b) => Math.min((a - b + n) % n, (b - a + n) % n);

/**
 * Ring and shortcuts (Watts–Strogatz, as nwsmall with prob()): a ring where everybody is tied to the
 * k nearest on each side; then every ring tie (i, i+d), in the order d = 1..k, i = 0..n-1, is moved
 * with probability p: it keeps i and goes to a node chosen at random among those farther than k
 * steps away on the ring and not yet tied to i.
 * Returns { lattice: [[a, b], …], rewires: [{ drop: [i, j], add: [i, c] }] }.
 */
export function growSmallWorld(n, k, p, seed) {
  const r = rng(seed);
  const lattice = [];
  for (let d = 1; d <= k; d++) for (let i = 0; i < n; i++) lattice.push([i, (i + d) % n]);
  const has = new Set(lattice.map(([a, b]) => `${Math.min(a, b)}-${Math.max(a, b)}`));
  const key = (a, b) => `${Math.min(a, b)}-${Math.max(a, b)}`;
  const rewires = [];
  for (const [i, j] of lattice) {
    if (r() >= p) continue;
    const options = [];
    for (let c = 0; c < n; c++) if (ringDist(n, i, c) > k && !has.has(key(i, c))) options.push(c);
    if (!options.length) continue;
    const c = options[Math.floor(r() * options.length)];
    has.delete(key(i, j));
    has.add(key(i, c));
    rewires.push({ drop: [i, j], add: [i, c] });
  }
  return { lattice, rewires };
}

/**
 * Rich get richer (Barabási–Albert, as nwpref with m0() and m()): start with m0 nodes all tied to
 * each other; every newcomer ties to m different earlier nodes, each picked with a probability
 * proportional to its number of ties at that moment.
 * Returns { founders: [0..m0-1], joins: [{ node, to: [a, b] }] }.
 */
export function growPref(n, m0, m, seed) {
  const r = rng(seed);
  const deg = new Array(n).fill(0);
  for (let i = 0; i < m0; i++) deg[i] = m0 - 1;
  const joins = [];
  for (let t = m0; t < n; t++) {
    const to = [];
    while (to.length < m) {
      const total = deg.slice(0, t).reduce((s, d, i) => s + (to.includes(i) ? 0 : d), 0);
      let x = r() * total, pick = -1;
      for (let i = 0; i < t; i++) {
        if (to.includes(i)) continue;
        x -= deg[i];
        if (x < 0) { pick = i; break; }
      }
      if (pick < 0) pick = [...Array(t).keys()].filter((i) => !to.includes(i)).at(-1);
      to.push(pick);
    }
    for (const i of to) deg[i] += 1;
    deg[t] = m;
    joins.push({ node: t, to });
  }
  return { founders: [...Array(m0).keys()], joins };
}

/** A seeded random order of 0..n-1 (Fisher-Yates). */
export function permutation(n, seed) {
  const r = rng(seed);
  const p = [...Array(n).keys()];
  for (let i = n - 1; i > 0; i--) {
    const j = Math.floor(r() * (i + 1));
    [p[i], p[j]] = [p[j], p[i]];
  }
  return p;
}
