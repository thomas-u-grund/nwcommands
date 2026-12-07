// Who acts, and whom do they choose? The two decisions of a dynamic network actor model (DyNAM).
// Pure: the office, the message log, the statistics and the probabilities. Tested with node --test.
//
// Definitions as in help nwdynam (goldfish), for the default effects and no windows or weights:
//   rate sub-model (who sends next; every actor is a candidate, all n):
//     indeg  = number of different actors who have sent the candidate a message
//     outdeg = number of different actors the candidate has sent a message to
//   choice sub-model (whom the sender picks; every other actor is a candidate, n - 1):
//     inertia = 1 if the sender has written to the candidate before (presence, not count)
//     recip   = 1 if the candidate has written to the sender before
//     indeg   = number of different actors who have written to the candidate
// Each is a conditional logit: P(k) = exp(sum theta * stat_k) / sum over candidates of the same.
// All messages have distinct times, so the order is the whole story (no simultaneous events).
// The coefficients are example values: the estimates of nwdynam Tutorial 1 (company emails), rounded.

export const GROUPS = {
  sales: { name: 'Sales', shape: 'circle', color: '#e07a5f' },
  design: { name: 'Design', shape: 'square', color: '#3f8fb5' },
  lead: { name: 'Team lead', shape: 'diamond', color: '#8e6cc9' },
};

export const NODES = [
  { id: 1, name: 'Ana', group: 'sales', x: 120, y: 247 },
  { id: 2, name: 'Ben', group: 'sales', x: 880, y: 393 },
  { id: 3, name: 'Cleo', group: 'sales', x: 735, y: 510 },
  { id: 4, name: 'Dan', group: 'sales', x: 265, y: 130 },
  { id: 5, name: 'Eva', group: 'sales', x: 500, y: 85 },
  { id: 6, name: 'Finn', group: 'design', x: 500, y: 555 },
  { id: 7, name: 'Gia', group: 'design', x: 880, y: 247 },
  { id: 8, name: 'Hugo', group: 'design', x: 265, y: 510 },
  { id: 9, name: 'Iris', group: 'lead', x: 735, y: 130 },
  { id: 10, name: 'Jay', group: 'design', x: 120, y: 393 },
];
export const nameOf = (id) => NODES[id - 1].name;
export const IDS = NODES.map((n) => n.id);

/** The message log in time order: [sender, receiver]; message k is sent at time k. */
export const EVENTS = [
  [1, 9], [9, 8], [8, 9], [4, 1], [2, 1], [1, 2], [7, 6], [6, 7], [4, 2], [3, 9],
  [10, 9], [4, 3], [5, 3], [3, 5], [7, 9], [4, 6], [2, 9], [10, 7], [7, 10], [5, 9],
  [4, 2], [6, 9], [8, 6], [4, 7], [2, 1], [10, 8], [2, 3], [5, 4], [1, 2], [4, 2],
  [7, 6], [3, 5], [10, 9], [8, 9], [4, 3], [6, 7], [5, 9], [2, 9], [7, 10], [4, 1],
];

/** Example coefficients (nwdynam Tutorial 1, rounded to two decimals). */
export const THETA = {
  rate: { indeg: 0.03, outdeg: 0.30 },
  choice: { inertia: 1.76, recip: 2.92, indeg: 0.11 },
};

/** The ties after the first `upto` messages: a Set of "i>j" (i has written to j). */
export function ties(upto = EVENTS.length) {
  return new Set(EVENTS.slice(0, upto).map(([i, j]) => `${i}>${j}`));
}
export const TIES = ties();
export const tieList = (t = TIES) => [...t].map((k) => k.split('>').map(Number)).sort((p, q) => p[0] - q[0] || p[1] - q[1]);
export const indeg = (id, t = TIES) => IDS.filter((j) => t.has(`${j}>${id}`)).length;
export const outdeg = (id, t = TIES) => IDS.filter((j) => t.has(`${id}>${j}`)).length;
export const sent = (i, j, upto = EVENTS.length) => EVENTS.slice(0, upto).filter(([a, b]) => a === i && b === j).length;
export const messagesBy = (id) => EVENTS.filter(([a]) => a === id).length;

const softmax = (rows) => {
  const total = rows.reduce((s, r) => s + Math.exp(r.score), 0);
  return rows.map((r) => ({ ...r, p: Math.exp(r.score) / total }));
};

/** Rate sub-model: the chance that each actor sends the next message. Sorted by id. */
export function rateTable(t = TIES, th = THETA.rate) {
  return softmax(IDS.map((id) => {
    const s = { id, indeg: indeg(id, t), outdeg: outdeg(id, t) };
    return { ...s, score: th.indeg * s.indeg + th.outdeg * s.outdeg };
  }));
}

/** Choice sub-model: if `sender` writes next, the chance of each other actor. Sorted by id. */
export function choiceTable(sender, t = TIES, th = THETA.choice) {
  return softmax(IDS.filter((id) => id !== sender).map((id) => {
    const s = { id, inertia: t.has(`${sender}>${id}`) ? 1 : 0, recip: t.has(`${id}>${sender}`) ? 1 : 0, indeg: indeg(id, t) };
    return { ...s, score: th.inertia * s.inertia + th.recip * s.recip + th.indeg * s.indeg };
  }));
}

export const top = (rows) => rows.reduce((b, r) => (r.p > b.p ? r : b));
export const pctOf = (p) => Math.round(100 * p);
export const RATE = rateTable();
export const SENDER = top(RATE).id; // the most likely next sender: Dan
export const CHOICE = choiceTable(SENDER);
/** The most popular person: the most different people have written to them. */
export const POPULAR = IDS.reduce((b, id) => (indeg(id) > indeg(b) ? id : b));

// ---------- game state ----------
// stage: 'rate' (guess who writes) -> 'rateSeen' (rates shown; guess whom the sender picks)
//        -> 'choice' (choices shown; any person can be explored) -> 'name' -> 'stata'
export function initialState() {
  return { stage: 'rate', rateGuess: null, choiceGuess: null, explore: SENDER };
}

export function pick(state, id) {
  if (state.stage === 'rate') return { ...state, rateGuess: state.rateGuess === id ? null : id };
  if (state.stage === 'rateSeen') return id === SENDER ? state : { ...state, choiceGuess: state.choiceGuess === id ? null : id };
  if (state.stage === 'choice') return { ...state, explore: id };
  return state;
}
export const showRate = (s) => (s.rateGuess ? { ...s, stage: 'rateSeen' } : s);
export const showChoice = (s) => (s.choiceGuess ? { ...s, stage: 'choice', explore: SENDER } : s);
/** The rank (1 = most likely) of an actor in a table. */
export const rankOf = (rows, id) => 1 + rows.filter((r) => r.p > rows.find((x) => x.id === id).p + 1e-12).length;
