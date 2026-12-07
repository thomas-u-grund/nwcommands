// Writes steps.js: the September class and the recorded mini-steps of the two classes.
// Run once from the project folder:  node saom-steps/make-steps.mjs
// The test (test/saom-steps.test.mjs) checks that sim.js still reproduces the recording.
import { writeFileSync } from 'node:fs';
import { simulate, prng } from './sim.js';

export const N = 16;
export const SEEDS = { start: 21, a: 2102, b: 52114 };
// Coefficients used to simulate the year (chosen, not estimated). Class A: selection only;
// class B: influence only. Both have the same outdegree/reciprocity logic and random noise
// in the other part (class A pupils sometimes join or leave a club for reasons of their own;
// class B pupils make and drop friends without regard to sport).
export const PARAMS = {
  a: { outdegree: -3.0, reciprocity: 2.6, behsim: 5, linear: 0, avalt: 0, rateNet: 1.5, rateBeh: 0.6, range: 2 },
  b: { outdegree: -2.2, reciprocity: 2.6, behsim: 0, linear: 0, avalt: 9, rateNet: 1.5, rateBeh: 1.5, range: 2 },
};

/** The September class: 16 pupils, half in a sport club (z = 2), about 2-3 friends each. */
export function makeStart(seed = SEEDS.start) {
  const r = prng(seed);
  const z = Array.from({ length: N }, (_, i) => 1 + (i % 2));
  for (let i = N - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [z[i], z[j]] = [z[j], z[i]]; }
  const ties = Array.from({ length: N }, () => Array(N).fill(0));
  for (let i = 0; i < N; i++) { let k = 0; while (k < 2) { const j = Math.floor(r() * N); if (j !== i && !ties[i][j]) { ties[i][j] = 1; k++; } } }
  for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) if (ties[i][j] && !ties[j][i] && r() < 0.5) ties[j][i] = 1;
  return { ties, z };
}

export function record() {
  const start = makeStart();
  return { start, a: simulate(start, PARAMS.a, SEEDS.a), b: simulate(start, PARAMS.b, SEEDS.b) };
}

// ---- layout: put the pupils on 16 places so that no tie of any moment passes close to a third pupil ----
function slots() {
  const out = [];
  for (let k = 0; k < N; k++) {
    const t = -Math.PI / 2 + (2 * Math.PI * k) / N;
    out.push({ x: Math.round(500 + 410 * Math.cos(t)), y: Math.round(318 + 232 * Math.sin(t)) });
  }
  return out;
}
const segDist = (p, a, b) => {
  const dx = b.x - a.x, dy = b.y - a.y, l2 = dx * dx + dy * dy;
  const t = Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2));
  return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
};
function layout(rec) {
  const used = new Map();
  const add = (i, j) => { const k = i < j ? `${i}-${j}` : `${j}-${i}`; used.set(k, (used.get(k) ?? 0) + 1); };
  for (const cls of [rec.a, rec.b]) {
    const x = rec.start.ties.map((r) => [...r]);
    const frame = () => { for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) if (x[i][j]) add(i, j); };
    frame();
    for (const s of cls.steps) { if (s.kind === 'tie') x[s.actor - 1][s.to - 1] = s.add ? 1 : 0; frame(); }
  }
  const S = slots();
  const cost = (perm) => {
    let c = 0;
    for (const [k, w] of used) {
      const [i, j] = k.split('-').map(Number);
      for (let m = 0; m < N; m++) if (m !== i && m !== j) { const d = segDist(S[perm[m]], S[perm[i]], S[perm[j]]); if (d < 40) c += w * (40 - d); }
    }
    return c;
  };
  const r = prng(7);
  let perm = [...Array(N).keys()], best = cost(perm);
  for (let it = 0; it < 20000; it++) {
    const a = Math.floor(r() * N), b = Math.floor(r() * N);
    [perm[a], perm[b]] = [perm[b], perm[a]];
    const c = cost(perm);
    if (c <= best) best = c; else [perm[a], perm[b]] = [perm[b], perm[a]];
  }
  return { positions: perm.map((s) => S[s]), cost: best };
}

if (process.argv[1]?.endsWith('make-steps.mjs')) {
  const rec = record();
  const lay = layout(rec);
  const enc = (steps) => steps.map((s) => (s.kind === 'tie' ? `${s.period}:${s.actor}${s.add ? '+' : '-'}${s.to}` : `${s.period}:${s.actor}=${s.value}`)).join(' ');
  const ties = [];
  rec.start.ties.forEach((r, i) => r.forEach((v, j) => { if (v) ties.push([i + 1, j + 1]); }));
  const src = `// Recorded by make-steps.mjs (seeds ${JSON.stringify(SEEDS)}); do not edit by hand.
// Steps: "period:actor+to" adds a tie, "period:actor-to" drops one, "period:actor=v" sets the sport value.
export const START_TIES = ${JSON.stringify(ties)};
export const START_Z = ${JSON.stringify(rec.start.z)};
export const STEPS_A = '${enc(rec.a.steps)}';
export const STEPS_B = '${enc(rec.b.steps)}';
export const POSITIONS = ${JSON.stringify(lay.positions)};
`;
  writeFileSync(new URL('./steps.js', import.meta.url), src);
  console.log(`steps.js written: ${rec.a.steps.length} + ${rec.b.steps.length} steps, layout cost ${lay.cost.toFixed(1)}`);
}
