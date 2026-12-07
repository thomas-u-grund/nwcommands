// Catching it from friends? Smoking on a friendship network: contagion or a shared reason.
// Pure (no DOM); tested with node --test.
//
// The statistics are those of nwalaam for an undirected network (nwalaam.sthlp, Effects):
//   density     number of students with the outcome (smokers)
//   contagion   ties between two students with the outcome
//   ego(job)    sum of the covariate job over the students with the outcome (job is 0/1, so:
//               smokers with a job)
// The exact maximum likelihood estimate (nwalaam ..., method(exact)) enumerates all 2^n outcome
// vectors; exactMLE() below does the same and is used for the Stata card and the checks only.
// The game itself draws outcomes WITHOUT any friend effect, from two simple models:
//   'random'  the same number of smokers, placed at random (every set equally likely)
//   'job'     each student smokes on their own, with the share of smokers among students
//             with / without a job (independent draws, nobody copies anybody)
import { makeGraph, adjacency } from '../src/graph.js';

export const GROUPS = {
  y11: { name: 'Class 11A', shape: 'circle', color: '#ee7fac' },
};

export const NODES = [
  { id: 1, name: 'Amir', job: 1, x: 300, y: 110 },
  { id: 2, name: 'Bella', job: 1, x: 150, y: 210 },
  { id: 3, name: 'Carlos', job: 1, x: 330, y: 280 },
  { id: 4, name: 'Dina', job: 1, x: 170, y: 390 },
  { id: 5, name: 'Emil', job: 1, x: 340, y: 470 },
  { id: 6, name: 'Fay', job: 1, x: 170, y: 560 },
  { id: 7, name: 'Gus', job: 0, x: 520, y: 90 },
  { id: 8, name: 'Hanna', job: 0, x: 700, y: 90 },
  { id: 9, name: 'Ivo', job: 0, x: 620, y: 230 },
  { id: 10, name: 'Jade', job: 0, x: 850, y: 170 },
  { id: 11, name: 'Kofi', job: 0, x: 800, y: 330 },
  { id: 12, name: 'Lisa', job: 0, x: 620, y: 400 },
  { id: 13, name: 'Marta', job: 0, x: 900, y: 470 },
  { id: 14, name: 'Nils', job: 0, x: 530, y: 560 },
  { id: 15, name: 'Olga', job: 0, x: 740, y: 560 },
  { id: 16, name: 'Pavel', job: 0, x: 470, y: 330 },
];

export const EDGES = [
  [1, 2], [1, 3], [2, 3], [2, 4], [3, 4], [3, 5], [4, 5], [4, 6], [5, 6], // the market job crowd
  [7, 8], [7, 9], [8, 9], [8, 10], [9, 10], [10, 11], [9, 11], [11, 12], [11, 13], [12, 13],
  [12, 14], [12, 15], [13, 15], [14, 15], [9, 16], [12, 16], // the others
  [1, 7], [5, 14], [3, 16], // between them
];

/** Who smokes (the observed outcome). */
export const SMOKERS = [1, 2, 3, 4, 5, 13];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const ADJ = adjacency(GRAPH);
export const N = NODES.length;
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const hasJob = (id) => NODES.find((n) => n.id === id).job === 1;
export const JOB = NODES.filter((n) => n.job).map((n) => n.id);

/** Ties between two smokers (the contagion statistic), as [a, b] pairs. */
export function smokerTies(smokers, edges = EDGES) {
  const s = new Set(smokers);
  return edges.filter(([a, b]) => s.has(a) && s.has(b));
}
export const contagion = (smokers) => smokerTies(smokers).length;

/** The three statistics of nwalaam for an outcome (the list of ids with outcome 1). */
export function alaamStats(smokers) {
  return { density: smokers.length, contagion: contagion(smokers), ego: smokers.filter(hasJob).length };
}

export const OBSERVED = contagion(SMOKERS);
export const K = SMOKERS.length;
/** Share of smokers among students with and without a job. */
export const P_JOB = SMOKERS.filter(hasJob).length / JOB.length;
export const P_NOJOB = SMOKERS.filter((id) => !hasJob(id)).length / (N - JOB.length);
export const probOf = (id) => (hasJob(id) ? P_JOB : P_NOJOB);

/** Expected number of smoker-smoker ties under each no-influence model (exact). */
export const EXPECTED = {
  random: EDGES.length * (K * (K - 1)) / (N * (N - 1)),
  job: EDGES.reduce((s, [a, b]) => s + probOf(a) * probOf(b), 0),
};

/**
 * The exact distribution of the number of smoker-smoker ties under each model:
 * dist[c] = probability of exactly c such ties. 'random' enumerates every set of K students,
 * 'job' every one of the 2^N outcome vectors with its probability.
 */
export function distribution(model) {
  const dist = new Array(EDGES.length + 1).fill(0);
  const ids = NODES.map((n) => n.id);
  if (model === 'random') {
    let total = 0;
    const pick = (start, chosen) => {
      if (chosen.length === K) { dist[contagion(chosen)] += 1; total += 1; return; }
      for (let i = start; i <= ids.length - (K - chosen.length); i++) pick(i + 1, [...chosen, ids[i]]);
    };
    pick(0, []);
    return dist.map((x) => x / total);
  }
  for (let mask = 0; mask < 1 << N; mask++) {
    let p = 1;
    const s = [];
    for (let i = 0; i < N; i++) {
      const on = (mask >> i) & 1;
      p *= on ? probOf(ids[i]) : 1 - probOf(ids[i]);
      if (on) s.push(ids[i]);
    }
    if (p > 0) dist[contagion(s)] += p;
  }
  return dist;
}
/** Probability of at least `c` smoker-smoker ties. */
export const atLeast = (dist, c) => dist.slice(c).reduce((s, x) => s + x, 0);

// ---------- seeded draws ----------
/** mulberry32: a small seeded generator, so that every draw can be reproduced. */
export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Draw number `i` of a model: the list of smokers. */
export function draw(model, i) {
  const r = rng((model === 'random' ? 1000 : 5000) + i);
  const ids = NODES.map((n) => n.id);
  if (model === 'random') {
    const pool = [...ids];
    for (let k = pool.length - 1; k > 0; k--) { const j = Math.floor(r() * (k + 1)); [pool[k], pool[j]] = [pool[j], pool[k]]; }
    return pool.slice(0, K).sort((a, b) => a - b);
  }
  return ids.filter((id) => r() < probOf(id));
}

// ---------- exact maximum likelihood (as nwalaam, method(exact)) ----------
/**
 * Exact MLE of the ALAAM with the given effects ('density', 'contagion', 'ego'), by enumerating
 * all 2^N outcome vectors and Newton-Raphson; standard errors from the inverse Fisher information.
 */
export function exactMLE(effects = ['density', 'contagion', 'ego'], smokers = SMOKERS) {
  const ids = NODES.map((n) => n.id);
  const table = new Map();
  for (let mask = 0; mask < 1 << N; mask++) {
    const s = [];
    for (let i = 0; i < N; i++) if ((mask >> i) & 1) s.push(ids[i]);
    const st = alaamStats(s);
    const key = effects.map((e) => st[e]).join(',');
    table.set(key, (table.get(key) ?? 0) + 1);
  }
  const rows = [...table].map(([k, w]) => ({ z: k.split(',').map(Number), w }));
  const obsStats = alaamStats(smokers);
  const obs = effects.map((e) => obsStats[e]);
  const P = effects.length;
  let b = new Array(P).fill(0), cov;
  for (let it = 0; it < 200; it++) {
    const lw = rows.map((r) => Math.log(r.w) + r.z.reduce((s, z, k) => s + z * b[k], 0));
    const mx = Math.max(...lw);
    const pw = lw.map((x) => Math.exp(x - mx));
    const tot = pw.reduce((s, x) => s + x, 0);
    const mean = new Array(P).fill(0);
    rows.forEach((r, i) => r.z.forEach((z, k) => { mean[k] += (pw[i] / tot) * z; }));
    cov = Array.from({ length: P }, () => new Array(P).fill(0));
    rows.forEach((r, i) => { for (let k = 0; k < P; k++) for (let l = 0; l < P; l++) cov[k][l] += (pw[i] / tot) * (r.z[k] - mean[k]) * (r.z[l] - mean[l]); });
    let step = solve(cov, obs.map((o, k) => o - mean[k]));
    const big = Math.max(...step.map(Math.abs));
    if (big > 1) step = step.map((x) => x / big); // damped Newton: at most 1 per step
    b = b.map((v, k) => v + step[k]);
    if (Math.max(...step.map(Math.abs)) < 1e-12) break;
  }
  const inv = invert(cov);
  return Object.fromEntries(effects.map((e, k) => [e, { b: b[k], se: Math.sqrt(inv[k][k]) }]));
}

function solve(A, v) {
  const n = v.length, M = A.map((r, i) => [...r, v[i]]);
  for (let c = 0; c < n; c++) {
    let p = c;
    for (let r = c + 1; r < n; r++) if (Math.abs(M[r][c]) > Math.abs(M[p][c])) p = r;
    [M[c], M[p]] = [M[p], M[c]];
    for (let r = 0; r < n; r++) if (r !== c) {
      const f = M[r][c] / M[c][c];
      for (let k = c; k <= n; k++) M[r][k] -= f * M[c][k];
    }
  }
  return M.map((r, i) => r[n] / r[i]);
}
function invert(A) {
  const n = A.length;
  return Array.from({ length: n }, (_, j) => solve(A, A.map((_, i) => (i === j ? 1 : 0)))).reduce((M, col, j) => { col.forEach((x, i) => { M[i][j] = x; }); return M; }, Array.from({ length: n }, () => new Array(n).fill(0)));
}

// ---------- game state ----------
// stage: 'question' -> 'random' -> 'job' -> 'see' -> 'name' -> 'stata'
export const MIN_DRAWS = 5;

export function initialState() {
  return { stage: 'question', guess: null, draws: { random: [], job: [] }, shown: null };
}

export const setGuess = (s, v) => ({ ...s, guess: v });
export const start = (s) => (s.guess ? { ...s, stage: 'random' } : s);

/** Add `n` draws of the model of the current stage; the last one is shown on the board. */
export function addDraws(s, n = 1) {
  const model = s.stage === 'random' ? 'random' : s.stage === 'job' ? 'job' : null;
  if (!model) return s;
  const have = s.draws[model].length;
  const extra = Array.from({ length: n }, (_, k) => contagion(draw(model, have + k)));
  return { ...s, draws: { ...s.draws, [model]: [...s.draws[model], ...extra] }, shown: { model, i: have + n - 1 } };
}
export const shownSmokers = (s) => (s.shown ? draw(s.shown.model, s.shown.i) : SMOKERS);
export const toJob = (s) => (s.draws.random.length >= MIN_DRAWS ? { ...s, stage: 'job', shown: null } : s);
export const toSee = (s) => (s.draws.job.length >= MIN_DRAWS ? { ...s, stage: 'see', shown: null } : s);
export const mean = (xs) => (xs.length ? xs.reduce((a, b) => a + b, 0) / xs.length : 0);
