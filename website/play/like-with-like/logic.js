// Like with like: the network, the E-I index and the label shuffle. Pure; tested with node --test.
//
// E-I index as in nwmixing (Krackhardt and Stern 1988): (E - I) / (E + I), with E the ties between
// two groups (external) and I the ties inside a group (internal). -1: every tie stays inside a group;
// +1: every tie crosses. nwmixing counts an undirected tie from both ends, which doubles E and I and
// leaves the index unchanged. Its test permutes the network with the attribute held fixed (QAP),
// which is the same as shuffling the labels over the nodes with the group sizes kept.
import { makeGraph } from '../src/graph.js';

export const GROUPS = {
  eco: { name: 'Economics', shape: 'circle', color: '#e07a5f' },
  soc: { name: 'Sociology', shape: 'square', color: '#3f8fb5' },
  s1: { name: 'Seminar 1', shape: 'diamond', color: '#6a9a4c' },
  s2: { name: 'Seminar 2', shape: 'triangle', color: '#d9a21b' },
  s3: { name: 'Seminar 3', shape: 'square', color: '#9a7bc4' },
};

/** The two ways of grouping the same students. */
export const ATTRS = {
  course: { label: 'course', title: 'Course', keys: ['eco', 'soc'], seed: 1515 },
  seminar: { label: 'seminar group', title: 'Seminar group', keys: ['s1', 's2', 's3'], seed: 1919 },
};

export const NODES = [
  { id: 1, name: 'Ada', course: 'eco', seminar: 's1', x: 110, y: 330 },
  { id: 2, name: 'Ben', course: 'eco', seminar: 's1', x: 110, y: 110 },
  { id: 3, name: 'Cleo', course: 'eco', seminar: 's1', x: 280, y: 210 },
  { id: 4, name: 'Dan', course: 'eco', seminar: 's1', x: 330, y: 430 },
  { id: 5, name: 'Eva', course: 'soc', seminar: 's1', x: 480, y: 330 },
  { id: 6, name: 'Finn', course: 'eco', seminar: 's2', x: 640, y: 500 },
  { id: 7, name: 'Gia', course: 'eco', seminar: 's2', x: 470, y: 540 },
  { id: 8, name: 'Hugo', course: 'eco', seminar: 's2', x: 880, y: 510 },
  { id: 9, name: 'Ines', course: 'soc', seminar: 's2', x: 780, y: 220 },
  { id: 10, name: 'Jo', course: 'soc', seminar: 's2', x: 880, y: 90 },
  { id: 11, name: 'Kai', course: 'eco', seminar: 's3', x: 650, y: 330 },
  { id: 12, name: 'Lea', course: 'eco', seminar: 's3', x: 600, y: 200 },
  { id: 13, name: 'Max', course: 'eco', seminar: 's3', x: 480, y: 100 },
  { id: 14, name: 'Nora', course: 'soc', seminar: 's3', x: 910, y: 360 },
];

export const EDGES = [
  [1, 2], [1, 3], [2, 3], [3, 4], [3, 13], [4, 5], [4, 6], [5, 7], [5, 9], [5, 11],
  [6, 7], [6, 8], [6, 14], [8, 9], [8, 11], [9, 10], [9, 12], [10, 13], [10, 14],
  [11, 12], [11, 14], [12, 13],
];

export const GRAPH = makeGraph(NODES.map((n) => n.id), EDGES);
export const nameOf = (id) => NODES.find((n) => n.id === id).name;
export const SHUFFLES = 1000;

/** The real labels of an attribute: Map id -> group key. */
export const realLabels = (attr) => new Map(NODES.map((n) => [n.id, n[attr]]));

/** Within (I) and between (E) ties under a labelling, and the E-I index. */
export function mixing(labels, edges = EDGES) {
  const within = edges.filter(([a, b]) => labels.get(a) === labels.get(b));
  const between = edges.filter(([a, b]) => labels.get(a) !== labels.get(b));
  const I = within.length, E = between.length;
  return { I, E, ei: (E - I) / (E + I), share: I / (E + I), within, between };
}

/** Ties by pair of groups, each tie counted once: { 'eco|soc': n, … } with keys in ATTRS order. */
export function pairCounts(attr, labels = realLabels(attr)) {
  const keys = ATTRS[attr].keys;
  const out = {};
  for (let i = 0; i < keys.length; i++) for (let j = i; j < keys.length; j++) out[`${keys[i]}|${keys[j]}`] = 0;
  for (const [a, b] of EDGES) {
    const [x, y] = [labels.get(a), labels.get(b)].sort((p, q) => keys.indexOf(p) - keys.indexOf(q));
    out[`${x}|${y}`] += 1;
  }
  return out;
}

/** The mixing table as nwmixing prints it for an undirected network: every tie from both ends. */
export function stataTable(attr) {
  const keys = ATTRS[attr].keys;
  const labels = realLabels(attr);
  const t = keys.map(() => keys.map(() => 0));
  for (const [a, b] of EDGES) {
    const i = keys.indexOf(labels.get(a)), j = keys.indexOf(labels.get(b));
    t[i][j] += 1; t[j][i] += 1;
  }
  return t;
}

/** Group sizes of an attribute. */
export const sizes = (attr) => ATTRS[attr].keys.map((k) => NODES.filter((n) => n[attr] === k).length);

// ---------- the shuffle ----------

/** A small seeded random number generator (mulberry32), so every run shows the same shuffles. */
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
 * Shuffle the labels of an attribute over the nodes `count` times (Fisher-Yates on the list of
 * labels, so the group sizes stay the same). Returns [{ labels: Map, I, ei }].
 */
export function shuffles(attr, count = SHUFFLES, seed = ATTRS[attr].seed) {
  const r = rng(seed);
  const ids = NODES.map((n) => n.id);
  const base = NODES.map((n) => n[attr]);
  const out = [];
  for (let k = 0; k < count; k++) {
    const lab = [...base];
    for (let i = lab.length - 1; i > 0; i--) {
      const j = Math.floor(r() * (i + 1));
      [lab[i], lab[j]] = [lab[j], lab[i]];
    }
    const labels = new Map(ids.map((id, i) => [id, lab[i]]));
    const m = mixing(labels);
    out.push({ labels, I: m.I, ei: m.ei });
  }
  return out;
}

const cache = {};
/** The first n shuffles of an attribute (computed once). */
export function firstShuffles(attr, n) {
  cache[attr] ??= shuffles(attr);
  return cache[attr].slice(0, n);
}

/** Summary of shuffles against the real value: how many are at least as homophilous (E-I as low or lower). */
export function compare(attr, draws) {
  const obs = mixing(realLabels(attr)).ei;
  const asLow = draws.filter((d) => d.ei <= obs + 1e-12).length;
  const mean = draws.length ? draws.reduce((s, d) => s + d.ei, 0) / draws.length : null;
  const meanShare = draws.length ? draws.reduce((s, d) => s + d.I, 0) / draws.length / EDGES.length : null;
  return { obs, n: draws.length, asLow, share: draws.length ? asLow / draws.length : null, mean, meanShare };
}

/**
 * Every possible labelling with the same group sizes, counted exactly (1,001 for the course,
 * 252,252 for the seminars). Returns { total, asLow, meanEi }: the exact one-sided p-value is asLow / total.
 */
export function exact(attr) {
  const keys = ATTRS[attr].keys;
  const n = NODES.length;
  const need = sizes(attr);
  const obs = mixing(realLabels(attr)).I;
  const lab = new Array(n);
  let total = 0, asLow = 0, sumI = 0;
  const left = [...need];
  const adjLower = NODES.map((_, i) => EDGES.filter(([a, b]) => Math.max(a, b) - 1 === i).map(([a, b]) => Math.min(a, b) - 1));
  (function rec(i, I) {
    if (i === n) { total += 1; sumI += I; if (I >= obs) asLow += 1; return; }
    for (let g = 0; g < keys.length; g++) {
      if (!left[g]) continue;
      left[g] -= 1; lab[i] = g;
      rec(i + 1, I + adjLower[i].filter((j) => lab[j] === g).length);
      left[g] += 1;
    }
  })(0, 0);
  const m = EDGES.length;
  return { total, asLow, meanEi: (m - 2 * sumI / total) / m };
}

// ---------- game state ----------
// stage: 'course' -> 'seminar' -> 'name' -> 'stata'
// per attribute: share (guessed bin), beat (guess: more than chance?), counted, n (shuffles done), shown (index of the shuffle on the board, or null)

export const SHARE_BINS = [['third', 'Under a third'], ['half', 'About half'], ['twothirds', 'About two thirds'], ['all', 'Nearly all']];
/** The bin a share falls in. */
export const binOf = (share) => (share < 0.4 ? 'third' : share < 0.58 ? 'half' : share < 0.83 ? 'twothirds' : 'all');

export function initialState() {
  const att = () => ({ share: null, beat: null, counted: false, n: 0, shown: null });
  return { stage: 'course', att: { course: att(), seminar: att() }, pick: null };
}

const setAtt = (s, attr, patch) => ({ ...s, att: { ...s.att, [attr]: { ...s.att[attr], ...patch } } });
export const guess = (s, attr, field, value) => setAtt(s, attr, { [field]: value });
export const count = (s, attr) => setAtt(s, attr, { counted: true });
/** One more shuffle, or (k > 1) shuffle on to the next multiple of k (at most SHUFFLES); the last one is shown. */
export function shuffle(s, attr, k) {
  const cur = s.att[attr].n;
  const n = Math.min(SHUFFLES, k === 1 ? cur + 1 : (Math.floor(cur / k) + 1) * k);
  return setAtt(s, attr, { counted: true, n, shown: n - 1 });
}
export const showReal = (s, attr) => setAtt(s, attr, { shown: null });
export const done = (s, attr) => s.att[attr].n >= 100;
