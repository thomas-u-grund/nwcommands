// The mini-step simulation behind "Chose them, or became like them?". Pure; no DOM.
//
// This is a stochastic actor-oriented model as RSiena and nwsaom define it (see help nwsaom,
// "Behavior co-evolution effects"), simulated forward with chosen coefficients:
//   - time runs from 0 to 1 in each period; every actor gets opportunities to change at the
//     network rate and, separately, at the behaviour rate;
//   - network mini-step: the actor toggles at most one outgoing tie, choosing among
//     "no change" and every possible toggle with probability proportional to exp(f), where
//     f = outdegree * #out-ties + reciprocity * #reciprocated out-ties
//         + behsim * sum over out-ties of (sim_ij - simMean),
//     sim_ij = 1 - |z_i - z_j| / range (RSiena's simX on the behaviour);
//   - behaviour mini-step: the actor moves its value by -1, 0 or +1 (within the range) with
//     probability proportional to exp(f), where, with zc = z - mean(z at the start),
//     f = linear * zc_i + avalt * zc_i * (average zc_j of the actor's out-ties; 0 without ties).
// The browser does not run this: the recorded steps are in steps.js (written by make-steps.mjs),
// so every browser replays exactly the same year. test/saom-steps.test.mjs checks that this
// simulation reproduces the recording.

/** A small seeded PRNG (mulberry32). Returns a function giving numbers in [0, 1). */
export function prng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Draw an index with probability proportional to weights. */
function draw(rand, weights) {
  const total = weights.reduce((s, w) => s + w, 0);
  let u = rand() * total;
  for (let k = 0; k < weights.length; k++) { u -= weights[k]; if (u < 0) return k; }
  return weights.length - 1;
}

/**
 * Simulate `periods` periods from the start (ties: n x n 0/1 array, z: values 1..range).
 * p = { outdegree, reciprocity, behsim, linear, avalt, rateNet, rateBeh, range }.
 * Returns { steps: [{ period, actor, kind: 'tie'|'beh', to?, add?, from?, value? }], waves }.
 * Only the mini-steps that change something are recorded (an actor may also keep things as they are).
 */
export function simulate(start, p, seed, periods = 2) {
  const n = start.z.length;
  const x = start.ties.map((r) => [...r]);
  const z = [...start.z];
  const zMean = start.z.reduce((s, v) => s + v, 0) / n;
  const range = p.range - 1;
  // RSiena centres the similarity by its mean over all ordered pairs (of the observed data); here
  // the start wave is used: a constant, so it changes the level of the outdegree term only.
  let simSum = 0;
  for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) if (i !== j) simSum += 1 - Math.abs(start.z[i] - start.z[j]) / range;
  const simMean = simSum / (n * (n - 1));
  const rand = prng(seed);
  const steps = [];
  const waves = [{ ties: x.map((r) => [...r]), z: [...z] }];

  const netF = (i) => {
    let f = 0;
    for (let j = 0; j < n; j++) {
      if (!x[i][j]) continue;
      f += p.outdegree + p.reciprocity * x[j][i] + p.behsim * (1 - Math.abs(z[i] - z[j]) / range - simMean);
    }
    return f;
  };
  const behF = (i, v) => {
    const zc = v - zMean;
    let s = 0, k = 0;
    for (let j = 0; j < n; j++) if (x[i][j]) { s += z[j] - zMean; k += 1; }
    return p.linear * zc + p.avalt * zc * (k ? s / k : 0);
  };

  for (let period = 1; period <= periods; period++) {
    let t = 0;
    const total = n * (p.rateNet + p.rateBeh);
    for (;;) {
      t += -Math.log(1 - rand()) / total;
      if (t > 1) break;
      const i = Math.floor(rand() * n);
      if (rand() < p.rateNet / (p.rateNet + p.rateBeh)) {
        const base = netF(i);
        const w = [1]; // option 0: no change
        for (let j = 0; j < n; j++) {
          if (j === i) { w.push(0); continue; }
          x[i][j] = 1 - x[i][j];
          w.push(Math.exp(netF(i) - base));
          x[i][j] = 1 - x[i][j];
        }
        const k = draw(rand, w);
        if (k > 0) {
          const j = k - 1;
          x[i][j] = 1 - x[i][j];
          steps.push({ period, actor: i + 1, kind: 'tie', to: j + 1, add: x[i][j] === 1 });
        }
      } else {
        const opts = [z[i] - 1, z[i], z[i] + 1].filter((v) => v >= 1 && v <= p.range);
        const base = behF(i, z[i]);
        const k = draw(rand, opts.map((v) => Math.exp(behF(i, v) - base)));
        if (opts[k] !== z[i]) {
          steps.push({ period, actor: i + 1, kind: 'beh', from: z[i], value: opts[k] });
          z[i] = opts[k];
        }
      }
    }
    waves.push({ ties: x.map((r) => [...r]), z: [...z] });
  }
  return { steps, waves };
}
