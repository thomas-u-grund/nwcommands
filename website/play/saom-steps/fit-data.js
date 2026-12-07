// The larger classes for the Stata fit of "Chose them, or became like them?". Pure; runs in Node only
// (data.mjs writes them to CSV), so the browser never needs them.
//
// Why: a SAOM cannot be estimated reliably from the 16 pupils of the browser (too few club changes to
// identify the influence effect; the fit diverges). The do-file therefore fits the same model to two
// larger classes of 45 pupils, simulated with the same mechanisms (sim.js) but milder values:
//   Class A: selection only (behsim 2.5, avalt 0);  Class B: influence only (behsim 0, avalt 6).
// Both have outdegree/reciprocity terms and enough tie and club changes in each period.
import { simulate, prng } from './sim.js';

import { FIT_N } from './fit-size.js';
export { FIT_N };
export const FIT_SEEDS = { start: 3, a: 13, b: 23 };
export const FIT_PARAMS = {
  a: { outdegree: -2.2, reciprocity: 2, behsim: 2.5, linear: 0, avalt: 0, rateNet: 2, rateBeh: 0.7, range: 2 },
  b: { outdegree: -1.8, reciprocity: 2, behsim: 0, linear: 0, avalt: 6, rateNet: 2, rateBeh: 1.2, range: 2 },
};

/** September of the large class: half in a club, two named friends each, about half of them returned. */
export function fitStart(seed = FIT_SEEDS.start, n = FIT_N) {
  const r = prng(seed);
  const z = Array.from({ length: n }, (_, i) => 1 + (i % 2));
  for (let i = n - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [z[i], z[j]] = [z[j], z[i]]; }
  const ties = Array.from({ length: n }, () => Array(n).fill(0));
  for (let i = 0; i < n; i++) { let k = 0; while (k < 2) { const j = Math.floor(r() * n); if (j !== i && !ties[i][j]) { ties[i][j] = 1; k++; } } }
  for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) if (ties[i][j] && !ties[j][i] && r() < 0.5) ties[j][i] = 1;
  return { ties, z };
}

const st = fitStart();
/** The three waves of each large class: [{ ties: n x n 0/1, z: 1/2 }]. */
export const FIT = {
  a: simulate(st, FIT_PARAMS.a, FIT_SEEDS.a).waves,
  b: simulate(st, FIT_PARAMS.b, FIT_SEEDS.b).waves,
};

/** Counts as nwsaom describe reports them, for one class and period (1 or 2). */
export function fitDescribe(cls, p) {
  const s = FIT[cls][p - 1], e = FIT[cls][p];
  let kept = 0, created = 0, dissolved = 0;
  for (let i = 0; i < FIT_N; i++) for (let j = 0; j < FIT_N; j++) {
    if (s.ties[i][j] && e.ties[i][j]) kept++;
    else if (e.ties[i][j]) created++;
    else if (s.ties[i][j]) dissolved++;
  }
  const up = s.z.filter((v, i) => e.z[i] > v).length, down = s.z.filter((v, i) => e.z[i] < v).length;
  return { kept, created, dissolved, up, down, same: FIT_N - up - down };
}

export function fitAlike(w) {
  let a = 0, t = 0;
  for (let i = 0; i < FIT_N; i++) for (let j = 0; j < FIT_N; j++) if (w.ties[i][j]) { t++; if (w.z[i] === w.z[j]) a++; }
  return { alike: a, total: t };
}
