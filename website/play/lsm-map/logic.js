// Draw the map: a latent space as a map on which friends sit close. Pure; tested with node --test.
//
// The browser does not estimate anything. It scores a map the way a latent space model reads one:
// nwlsm (help nwlsm, "Model") has  logit P(tie ij) = b0 - |z_i - z_j|  with |.| the Euclidean
// distance, so a tie is more likely than not exactly when the distance is below the intercept b0.
// The score below picks that cut-off (the best one for the map) and counts the pairs the map gets
// right: friends closer than the cut-off, non-friends further away. Only distances count, so a
// map can be turned, flipped or moved without changing the score, as in nwlsm.
import { makeGraph, adjacency, edgeKey } from '../src/graph.js';

export const GROUPS = {
  coach: { name: 'Coach', shape: 'triangle', color: '#f2a600' },
  mon: { name: 'Monday crew', shape: 'circle', color: '#f47230' },
  wed: { name: 'Wednesday crew', shape: 'square', color: '#257de0' },
  fri: { name: 'Friday crew', shape: 'diamond', color: '#00b894' },
};

// In each crew of four, everyone is friends except the two newest members (the first and third
// of each crew); those two are both friends of Sam, the coach.
export const NODES = [
  { id: 1, name: 'Sam', group: 'coach' },
  { id: 2, name: 'Ada', group: 'mon' }, { id: 3, name: 'Ben', group: 'mon' },
  { id: 4, name: 'Cleo', group: 'mon' }, { id: 5, name: 'Dev', group: 'mon' },
  { id: 6, name: 'Eva', group: 'wed' }, { id: 7, name: 'Finn', group: 'wed' },
  { id: 8, name: 'Gia', group: 'wed' }, { id: 9, name: 'Hugo', group: 'wed' },
  { id: 10, name: 'Ines', group: 'fri' }, { id: 11, name: 'Jon', group: 'fri' },
  { id: 12, name: 'Kim', group: 'fri' }, { id: 13, name: 'Leo', group: 'fri' },
];

export const CREWS = [[2, 3, 4, 5], [6, 7, 8, 9], [10, 11, 12, 13]];
export const COACH = 1;
export const EDGES = CREWS.flatMap(([a, b, c, d]) => [
  [COACH, a], [COACH, c], // Sam and the two newcomers
  [a, b], [a, d], [b, c], [c, d], [b, d], // the crew: all friends except a and c
]);

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const IDS = GRAPH.nodes;
const ADJ = adjacency(GRAPH);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const neighbours = (id) => [...ADJ.get(id)].sort((a, b) => a - b);
export const tied = (a, b) => ADJ.get(a).has(b);
export const PAIRS = IDS.flatMap((a) => IDS.filter((b) => b > a).map((b) => [a, b]));
export const N_PAIRS = PAIRS.length; // 78
export const COACH_FRIENDS = neighbours(COACH); // six people, none of them friends with another

const P = (o) => Object.fromEntries(Object.entries(o).map(([id, [x, y]]) => [id, { x, y }]));

/** Where everyone starts: a circle in a scrambled order (no tie passes through a person). */
const START_ORDER = [10, 7, 12, 2, 4, 8, 11, 13, 5, 6, 9, 3, 1];
export const START = Object.fromEntries(START_ORDER.map((id, k) => {
  const a = -Math.PI / 2 + (2 * Math.PI * k) / START_ORDER.length;
  return [id, { x: Math.round(500 + 300 * Math.cos(a)), y: Math.round(320 + 235 * Math.sin(a)) }];
}));

/** A best map, found by a search and checked in the tests: 77 of 78 pairs right. */
export const BEST = P({ 1: [403, 349], 2: [617, 366], 3: [676, 555], 4: [462, 555], 5: [606, 485], 6: [231, 473], 7: [144, 278],
  8: [240, 227], 9: [135, 384], 10: [754, 163], 11: [687, 87], 12: [489, 157], 13: [556, 85] });

export const dist = (pos, a, b) => Math.hypot(pos[a].x - pos[b].x, pos[a].y - pos[b].y);

/**
 * Score a map. Every pair at distance <= cut is read as "friends", every pair further away as
 * "not friends"; the cut-off is the one that gets the most pairs right (the smallest such, put
 * half-way to the next distance). Returns { correct, total, cut, tooFar, tooClose } where tooFar
 * are friendships longer than the cut-off and tooClose non-friends within it.
 */
export function fit(pos) {
  const pr = PAIRS.map(([a, b]) => ({ a, b, d: dist(pos, a, b), y: tied(a, b) })).sort((p, q) => p.d - q.d);
  let c = pr.filter((p) => !p.y).length;
  let best = c, at = -1;
  for (let k = 0; k < pr.length; k++) {
    c += pr[k].y ? 1 : -1;
    const last = k === pr.length - 1 || pr[k + 1].d > pr[k].d;
    if (last && c > best) { best = c; at = k; }
  }
  const cut = at < 0 ? 0 : at === pr.length - 1 ? pr[at].d : (pr[at].d + pr[at + 1].d) / 2;
  const tooFar = pr.filter((p) => p.y && p.d > cut).map((p) => [p.a, p.b]);
  const tooClose = pr.filter((p) => !p.y && p.d <= cut).map((p) => [p.a, p.b]);
  return { correct: best, total: pr.length, cut, tooFar, tooClose };
}

export const BEST_FIT = fit(BEST);
export const START_FIT = fit(START);

/**
 * Why no map gets all 78 right: put Sam anywhere and his six friends around him, each closer
 * than the cut-off. Two of six directions around a point are at most 60 degrees apart, and two
 * points at most 60 degrees apart (seen from Sam) are no further from each other than the
 * further of the two is from Sam (the side opposite an angle of 60 degrees or less is never the
 * longest side of the triangle). So two of Sam's friends are within the cut-off of each other,
 * yet no two of them are friends. This helper returns such a pair for any map in which all six
 * are within `cut` of Sam (the tests check it on many random maps).
 */
export function closeFriendsOfCoach(pos, cut) {
  const fr = COACH_FRIENDS;
  for (let i = 0; i < fr.length; i++) for (let j = i + 1; j < fr.length; j++) {
    if (dist(pos, fr[i], fr[j]) <= cut) return [fr[i], fr[j]];
  }
  return null;
}

/**
 * How nwlsm reads a map, with example values (not estimates): one map unit = 100 board units
 * and the intercept b0 = cut / 100, so that the chance of a tie is 50% at the cut-off.
 * P(tie) = 1 / (1 + exp(-(b0 - d/100))).
 */
export function tieChance(d, cut) {
  return 1 / (1 + Math.exp(-(cut - d) / 100));
}

/** Pairs to show in the "Name it" step for a map: the closest pair, the longest tie, the furthest pair. */
export function examplePairs(pos) {
  const f = fit(pos);
  const all = PAIRS.map(([a, b]) => ({ a, b, d: dist(pos, a, b), y: tied(a, b) }));
  const closest = all.reduce((m, p) => (p.d < m.d ? p : m));
  const longestTie = all.filter((p) => p.y).reduce((m, p) => (p.d > m.d ? p : m));
  const furthest = all.reduce((m, p) => (p.d > m.d ? p : m));
  return [closest, longestTie, furthest].map((p) => ({ ...p, chance: tieChance(p.d, f.cut) }));
}

export const pct = (x) => `${Math.round(100 * x)}%`;

// ---------- game state ----------
// stage: 'guess' -> 'try' -> 'see' -> 'name' -> 'stata'

export function initialState() {
  return { stage: 'guess', guess: null, pos: START, moves: 0, bestSeen: START_FIT.correct, showing: 'mine' };
}

export const toTry = (s) => (s.guess ? { ...s, stage: 'try' } : s);

export function move(s, id, x, y, done = true) {
  if (s.stage !== 'try') return s;
  const nx = Math.round(Math.max(70, Math.min(930, x))), ny = Math.round(Math.max(70, Math.min(570, y)));
  const pos = { ...s.pos, [id]: { x: nx, y: ny } };
  const f = fit(pos);
  return { ...s, pos, moves: s.moves + (done ? 1 : 0), bestSeen: Math.max(s.bestSeen, f.correct) };
}

export const check = (s) => ({ ...s, stage: 'see', showing: 'mine' });
export const backToTry = (s) => ({ ...s, stage: 'try', showing: 'mine' });
export const show = (s, which) => ({ ...s, showing: which === 'best' ? 'best' : 'mine' });
export const shownPos = (s) => (s.showing === 'best' ? BEST : s.pos);

/** "all": all 78 right; "almost": 74 to 77; "half": fewer. The answer is "almost" (77 at best). */
export const GUESSES = [['all', 'All 78 pairs, with some care'], ['almost', 'Nearly all, but never all 78'], ['half', 'Only about half of them']];
export const ANSWER = BEST_FIT.correct === N_PAIRS ? 'all' : BEST_FIT.correct >= N_PAIRS - 4 ? 'almost' : 'half';
