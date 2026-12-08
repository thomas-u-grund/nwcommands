// Chose them, or became like them? Selection and influence, one mini-step at a time.
// Pure: the class, the replay of the recorded mini-steps, the counts. Tested with node --test.
//
// Two classes start the school year (September, wave 1) with the same 16 pupils, the same
// friendships and the same sport clubs. Then they live through the year in mini-steps: one pupil
// at a time changes one friendship or their own sport club (sim.js; recorded in steps.js).
//   Class A: pupils choose friends like themselves (selection; nwsaom effect behsim).
//   Class B: pupils become like their friends (influence; nwsaom effect avalt).
// The waves are the moments a survey sees: September (1), February (2), June (3).
import { START_TIES, START_Z, STEPS_A, STEPS_B, POSITIONS } from './steps.js';

export const GROUPS = {
  out: { name: 'Not in a sport club', shape: 'circle', color: '#f2a600' },
  club: { name: 'In a sport club', shape: 'square', color: '#257de0' },
};

const NAMES = ['Ada', 'Ben', 'Cara', 'Dev', 'Ella', 'Femi', 'Gil', 'Hana', 'Ivo', 'Jade', 'Kit', 'Leo', 'Maya', 'Nico', 'Omar', 'Pia'];
export const NODES = NAMES.map((name, i) => ({ id: i + 1, name, x: POSITIONS[i].x, y: POSITIONS[i].y, group: START_Z[i] === 2 ? 'club' : 'out' }));
export const nameOf = (id) => NAMES[id - 1];
export const WAVES = ['September', 'February', 'June'];
export const CLASSES = {
  a: { key: 'a', name: 'Class A', how: 'choose friends who are like them', mechanism: 'selection' },
  b: { key: 'b', name: 'Class B', how: 'become like their friends', mechanism: 'influence' },
};

/** Parse the recorded steps. */
export function parseSteps(code) {
  return code.split(' ').map((t) => {
    const m = t.match(/^(\d):(\d+)([+\-=])(\d+)$/);
    const period = Number(m[1]), actor = Number(m[2]), v = Number(m[4]);
    return m[3] === '=' ? { period, actor, kind: 'beh', value: v } : { period, actor, kind: 'tie', to: v, add: m[3] === '+' };
  });
}
export const STEPS = { a: parseSteps(STEPS_A), b: parseSteps(STEPS_B) };

// A moment of a class: ties as a Set of "i>j" and z (1 = not in a club, 2 = in a club) by id - 1.
const startMoment = () => ({ ties: new Set(START_TIES.map(([i, j]) => `${i}>${j}`)), z: [...START_Z] });

/** Every moment of a class: frames[0] is September, frames[k] after k mini-steps. */
export function replay(cls) {
  let cur = startMoment();
  const frames = [cur];
  for (const s of STEPS[cls]) {
    const next = { ties: new Set(cur.ties), z: [...cur.z] };
    if (s.kind === 'tie') { if (s.add) next.ties.add(`${s.actor}>${s.to}`); else next.ties.delete(`${s.actor}>${s.to}`); }
    else next.z[s.actor - 1] = s.value;
    frames.push(next);
    cur = next;
  }
  return frames;
}
export const FRAMES = { a: replay('a'), b: replay('b') };

/** The frame index of each wave: September = 0, February = after the last step of period 1, June = the end. */
export function waveFrames(cls) {
  const st = STEPS[cls];
  return [0, st.filter((s) => s.period === 1).length, st.length];
}
export const WAVE_AT = { a: waveFrames('a'), b: waveFrames('b') };

export const tieList = (m) => [...m.ties].map((k) => k.split('>').map(Number)).sort((p, q) => p[0] - q[0] || p[1] - q[1]);
export const inClub = (m, id) => m.z[id - 1] === 2;
export const friendsOf = (m, id) => tieList(m).filter(([i]) => i === id).map(([, j]) => j);

/** Friendships (named ties) between two pupils who are alike: both in a club or both not. */
export function alike(m) {
  const t = tieList(m);
  return { alike: t.filter(([i, j]) => m.z[i - 1] === m.z[j - 1]).length, total: t.length };
}
export const pct = ({ alike: a, total }) => Math.round((100 * a) / total);

/**
 * What changed between two waves, as nwsaom describe reports it (kept, created, dissolved ties;
 * pupils whose club goes up, down or stays), plus the signatures of the two mechanisms:
 *   newAlike:   created ties that join pupils who were alike at the start of the period
 *   lostUnlike: dissolved ties that had joined pupils who were not alike
 *   toward:     pupils who changed club and now match the majority of their start-of-period friends
 */
export function compareWaves(cls, w) {
  const f = FRAMES[cls], at = WAVE_AT[cls];
  const s = f[at[w - 1]], e = f[at[w]];
  const created = [...e.ties].filter((k) => !s.ties.has(k)).map((k) => k.split('>').map(Number));
  const dissolved = [...s.ties].filter((k) => !e.ties.has(k)).map((k) => k.split('>').map(Number));
  const kept = [...s.ties].filter((k) => e.ties.has(k)).length;
  const same = ([i, j]) => s.z[i - 1] === s.z[j - 1];
  const changers = NODES.map((n) => n.id).filter((id) => s.z[id - 1] !== e.z[id - 1]);
  const toward = changers.filter((id) => {
    const fr = friendsOf(s, id);
    const match = fr.filter((j) => s.z[j - 1] === e.z[id - 1]).length;
    return fr.length > 0 && match > fr.length / 2;
  });
  return {
    kept, created: created.length, dissolved: dissolved.length,
    newAlike: created.filter(same).length, lostUnlike: dissolved.filter((t) => !same(t)).length,
    up: changers.filter((id) => e.z[id - 1] > s.z[id - 1]).length,
    down: changers.filter((id) => e.z[id - 1] < s.z[id - 1]).length,
    stay: NODES.length - changers.length,
    changers: changers.length, toward: toward.length,
  };
}

/** The whole year (September to June) of a class, period by period and summed. */
export function yearSummary(cls) {
  const p = [compareWaves(cls, 1), compareWaves(cls, 2)];
  const sum = (k) => p[0][k] + p[1][k];
  return {
    periods: p,
    created: sum('created'), newAlike: sum('newAlike'), dissolved: sum('dissolved'), lostUnlike: sum('lostUnlike'),
    changers: sum('changers'), toward: sum('toward'),
    tieSteps: STEPS[cls].filter((s) => s.kind === 'tie').length,
    behSteps: STEPS[cls].filter((s) => s.kind === 'beh').length,
  };
}

/** One sentence about a mini-step, with the reason it fits the class's mechanism. */
export function describeStep(cls, k) {
  const s = STEPS[cls][k - 1];
  const before = FRAMES[cls][k - 1];
  const who = nameOf(s.actor);
  const clubWord = (m, id) => (inClub(m, id) ? 'in a club' : 'not in a club');
  if (s.kind === 'tie') {
    const other = nameOf(s.to);
    const same = before.z[s.actor - 1] === before.z[s.to - 1];
    const why = same ? (inClub(before, s.actor) ? 'Both are in a club.' : 'Neither is in a club.')
      : `${who} is ${clubWord(before, s.actor)}, ${other} is ${clubWord(before, s.to)}.`;
    return `${who} ${s.add ? 'names' : 'drops'} ${other} as ${s.add ? 'a new' : 'a'} friend. ${why}`;
  }
  const fr = friendsOf(before, s.actor);
  const inC = fr.filter((j) => inClub(before, j)).length;
  const act = s.value === 2 ? 'joins a sport club' : 'leaves the sport club';
  const friends = fr.length === 0 ? `${who} names no friends right now.`
    : fr.length === 1 ? `${who}’s only friend is ${inC ? 'in a club' : 'not in a club'}.`
      : `${inC} of ${who}’s ${fr.length} friends ${inC === 1 ? 'is' : 'are'} in a club.`;
  return `${who} ${act}. ${friends}`;
}

// ---------- game state ----------
// stage: 'question' -> 'guess' -> 'replay' -> 'see' -> 'name' -> 'stata'
// cls: the class on the board; step: the mini-step shown (frame index); seen: classes replayed to June.

export function initialState() {
  return { stage: 'question', cls: 'a', step: WAVE_AT.a[2], guess: null, seen: [] };
}

export const GUESS_OPTIONS = [
  ['influence', 'They became like their friends'],
  ['selection', 'They chose friends who were like them'],
  ['cannot', 'You cannot tell from this picture'],
];
/** Class A was selection. From June alone nobody can tell, so "cannot" is the right answer. */
export function judgeGuess(g) {
  if (g === 'cannot') return 'right';
  if (g === 'selection') return 'lucky';
  return g ? 'wrong' : null;
}

export const toGuess = (s) => ({ ...s, stage: 'guess' });
export const setGuess = (s, g) => (s.stage === 'guess' ? { ...s, guess: g } : s);
export function startReplay(s) {
  if (!s.guess) return s;
  return { ...s, stage: 'replay', cls: 'a', step: 0 };
}
export function stepTo(s, step) {
  const last = STEPS[s.cls].length;
  const k = Math.max(0, Math.min(last, step));
  const seen = k === last && !s.seen.includes(s.cls) ? [...s.seen, s.cls] : s.seen;
  return { ...s, step: k, seen };
}
export function switchClass(s, cls) {
  if (!CLASSES[cls] || cls === s.cls) return s;
  const done = s.seen.includes(cls);
  return { ...s, cls, step: done ? STEPS[cls].length : 0 };
}
export const bothSeen = (s) => s.seen.includes('a') && s.seen.includes('b');
export const waveOf = (cls, step) => (step === WAVE_AT[cls][2] ? 2 : step === WAVE_AT[cls][1] ? 1 : step === 0 ? 0 : null);
/** The period (1 or 2) a frame index belongs to; 0 for September. */
export const periodOf = (cls, step) => (step === 0 ? 0 : step <= WAVE_AT[cls][1] ? 1 : 2);
