// Who writes next? Relational events: the chance of every possible next message depends on the
// history of messages. Pure; tested with node --test.
//
// The two history effects are those of nwrem (nwrem.sthlp, "Inertia effects"), with relevent's
// convention for actors without a past:
//   repeat  = frpsndsnd ("inertia"): for the message j -> k, the share of j's earlier messages that
//             went to k; 1/(n-1) for every k while j has sent nothing.
//   reply   = frrecsnd ("reciprocity of receipt"): the share of j's earlier received messages that
//             came from k; 1/(n-1) for every k while j has received nothing.
// The rate of j -> k is exp(b_repeat * repeat + b_reply * reply). nwrem's default (ordinal) likelihood
// asks which of the n(n-1) ordered pairs came next, so the chance of j -> k is its rate divided by
// the sum of the rates of all n(n-1) pairs.

export const GROUPS = {
  sales: { name: 'Sales team', shape: 'circle', color: '#f47230' },
  design: { name: 'Design team', shape: 'square', color: '#257de0' },
};

export const NODES = [
  { id: 1, name: 'Ana', group: 'sales', x: 150, y: 170 },
  { id: 2, name: 'Ben', group: 'sales', x: 150, y: 470 },
  { id: 3, name: 'Cleo', group: 'sales', x: 450, y: 130 },
  { id: 4, name: 'Dan', group: 'sales', x: 420, y: 420 },
  { id: 5, name: 'Eva', group: 'design', x: 650, y: 540 },
  { id: 6, name: 'Femi', group: 'design', x: 880, y: 420 },
  { id: 7, name: 'Gil', group: 'design', x: 870, y: 170 },
  { id: 8, name: 'Hana', group: 'design', x: 660, y: 95 },
];
export const IDS = NODES.map((n) => n.id);
export const N = NODES.length;
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const idOf = (name) => NODES.find((n) => n.name === name).id;

/** The first 18 messages of the team chat, in order: [sender, receiver]. */
export const HISTORY = [
  [1, 2], [3, 4], [5, 6], [4, 1], [1, 2], [7, 8], [6, 7], [3, 5], [4, 5],
  [1, 2], [7, 3], [6, 8], [5, 7], [1, 2], [3, 1], [4, 6], [8, 4], [8, 3],
];

/**
 * Weights (coefficients, log scale). Example values chosen for this exercise: the Stata data are drawn
 * with them, and nwrem estimates them back from those data. (nwrem Tutorial 1 finds 3.2 and 3.5 on
 * company e-mails among 144 people; with only 8 people such strong weights lock every pair into one
 * long back-and-forth.)
 */
export const WEIGHTS = { repeat: 2, reply: 3 };
export const MODELS = {
  none: { repeat: 0, reply: 0 },
  repeat: { repeat: WEIGHTS.repeat, reply: 0 },
  reply: { repeat: 0, reply: WEIGHTS.reply },
  both: { repeat: WEIGHTS.repeat, reply: WEIGHTS.reply },
};

/** The four messages students choose between. */
export const CANDIDATES = [
  { key: 'A', from: 1, to: 2, text: 'Ana writes to Ben again' },
  { key: 'B', from: 2, to: 1, text: 'Ben writes back to Ana' },
  { key: 'C', from: 3, to: 8, text: 'Cleo replies to Hana, who wrote the last message' },
  { key: 'D', from: 4, to: 2, text: 'Dan writes to Ben' },
];
export const candidate = (key) => CANDIDATES.find((c) => c.key === key);

/** Counts from a history: sent[j][k], and the totals sent and received by each actor. */
export function counts(history) {
  const sent = new Map(IDS.map((j) => [j, new Map(IDS.map((k) => [k, 0]))]));
  const out = new Map(IDS.map((j) => [j, 0])), inn = new Map(IDS.map((j) => [j, 0]));
  for (const [a, b] of history) {
    sent.get(a).set(b, sent.get(a).get(b) + 1);
    out.set(a, out.get(a) + 1);
    inn.set(b, inn.get(b) + 1);
  }
  return { sent, out, inn };
}

/** The two statistics of the message j -> k after `history` (nwrem frpsndsnd and frrecsnd). */
export function statistics(history, j, k, c = counts(history)) {
  const repeat = c.out.get(j) ? c.sent.get(j).get(k) / c.out.get(j) : 1 / (N - 1);
  const reply = c.inn.get(j) ? c.sent.get(k).get(j) / c.inn.get(j) : 1 / (N - 1);
  return { repeat, reply };
}

/**
 * Rate and chance of every possible next message (all n(n-1) ordered pairs), most likely first
 * (ties by sender, then receiver). weights: { repeat, reply }.
 */
export function chances(history, weights) {
  const c = counts(history);
  const rows = [];
  for (const j of IDS) for (const k of IDS) {
    if (j === k) continue;
    const s = statistics(history, j, k, c);
    rows.push({ from: j, to: k, ...s, rate: Math.exp(weights.repeat * s.repeat + weights.reply * s.reply) });
  }
  const total = rows.reduce((t, r) => t + r.rate, 0);
  rows.forEach((r) => { r.chance = r.rate / total; });
  rows.sort((a, b) => b.rate - a.rate || a.from - b.from || a.to - b.to);
  rows.forEach((r, i) => { r.rank = 1 + rows.findIndex((x) => x.rate === r.rate); r.pos = i; });
  return rows;
}

export const find = (rows, from, to) => rows.find((r) => r.from === from && r.to === to);
export const PAIRS = N * (N - 1);

/** A small seeded random number generator (mulberry32). */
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

/** Continue a history by drawing each next message from the chances under `weights`. */
export function simulate(history, weights, total, seed) {
  const r = rng(seed);
  const h = history.map((e) => [...e]);
  while (h.length < total) {
    const rows = chances(h, weights);
    let u = r(), pick = rows.at(-1);
    for (const row of rows) { u -= row.chance; if (u < 0) { pick = row; break; } }
    h.push([pick.from, pick.to]);
  }
  return h;
}

/**
 * The data set for Stata: the 18 messages and 382 more, each drawn from the chances with the example
 * weights. The do-file fits with condition(18): the 18 messages of the exercise were written by hand,
 * so they only build the history and do not enter the likelihood.
 */
export const TOTAL = 400;
export const SEED = 2026;
export const EVENTS = simulate(HISTORY, MODELS.both, TOTAL, SEED);
export const NEXT = EVENTS[HISTORY.length];

// ---------- game state ----------
// stage: 'guess' -> 'try' -> 'see' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'guess', pick: null, pct: null, model: 'none', seen: ['none'], revealed: false };
}

export const choose = (s, key) => (s.stage === 'guess' && candidate(key) ? { ...s, pick: key } : s);
export const lockIn = (s) => (s.pick ? { ...s, stage: 'try', model: 'none', seen: ['none'] } : s);
export function setModel(s, model) {
  if (!MODELS[model] || (s.stage !== 'try' && s.stage !== 'see')) return s;
  return { ...s, model, seen: s.seen.includes(model) ? s.seen : [...s.seen, model] };
}
export const toSee = (s) => (s.stage === 'try' ? { ...s, stage: 'see', model: 'both', seen: s.seen.includes('both') ? s.seen : [...s.seen, 'both'] } : s);
