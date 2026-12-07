// Shared clubs: a two-mode network (students and clubs) and its projections. Pure; tested with node --test.
import { edgeKey } from '../src/graph.js';

export const GROUPS = {
  student: { name: 'Student', shape: 'circle', color: '#f47230' },
  club: { name: 'Club', shape: 'square', color: '#257de0' },
};

// Students 1–9, clubs 10–14. Positions keep every line clear of the nodes it does not join.
export const STUDENTS = [
  { id: 1, name: 'Ana', x: 515, y: 440 },
  { id: 2, name: 'Ben', x: 905, y: 255 },
  { id: 3, name: 'Cleo', x: 270, y: 110 },
  { id: 4, name: 'Dara', x: 190, y: 510 },
  { id: 5, name: 'Omar', x: 815, y: 365 },
  { id: 6, name: 'Pia', x: 655, y: 465 },
  { id: 7, name: 'Raj', x: 560, y: 85 },
  { id: 8, name: 'Sam', x: 765, y: 85 },
  { id: 9, name: 'Tess', x: 90, y: 425 },
].map((s) => ({ ...s, group: 'student' }));

export const CLUBS = [
  { id: 10, name: 'Choir', x: 90, y: 290 },
  { id: 11, name: 'Chess', x: 900, y: 85 },
  { id: 12, name: 'Drama', x: 90, y: 155 },
  { id: 13, name: 'Robotics', x: 755, y: 550 },
  { id: 14, name: 'Climbing', x: 540, y: 560 },
].map((c) => ({ ...c, group: 'club' }));

export const NODES = [...STUDENTS, ...CLUBS];
export const STUDENT_IDS = STUDENTS.map((s) => s.id);
export const CLUB_IDS = CLUBS.map((c) => c.id);
export const isClub = (id) => id >= 10;
export const nameOf = (id) => NODES.find((n) => n.id === id).name;

/** Who is in which club (the two-mode network). */
export const MEMBERS = {
  10: [1, 2, 3, 4, 7, 9], // Choir: the big one
  11: [1, 5, 6], // Chess
  12: [3, 5, 6], // Drama
  13: [5, 6, 7, 8], // Robotics
  14: [4, 8, 9], // Climbing
};

/** The two-mode ties [student, club], in club order. */
export const AFFILIATIONS = CLUB_IDS.flatMap((c) => MEMBERS[c].map((s) => [s, c]));
export const clubsOf = (s) => CLUB_IDS.filter((c) => MEMBERS[c].includes(s));

export const STUDENT_PAIRS = (STUDENTS.length * (STUDENTS.length - 1)) / 2; // 36
export const CLUB_PAIRS = (CLUBS.length * (CLUBS.length - 1)) / 2; // 10

/**
 * The projection onto the students from the clubs in `clubs`: two students are tied when they
 * share at least one of these clubs, and the tie value is the number of clubs they share.
 * This is nw2project, project(1) on an unvalued two-mode network (value = shared nodes of the
 * other mode, the default; stat(binary) gives 1 for every tie). Returns Map edgeKey -> value.
 */
export function project(clubs = CLUB_IDS) {
  const ties = new Map();
  for (const c of clubs) {
    const m = MEMBERS[c];
    for (let i = 0; i < m.length; i++) for (let j = i + 1; j < m.length; j++) {
      const k = edgeKey(m[i], m[j]);
      ties.set(k, (ties.get(k) ?? 0) + 1);
    }
  }
  return ties;
}

/** The dual projection onto the clubs: tied when they share a member; value = shared members (nw2project, project(2)). */
export function projectClubs() {
  const ties = new Map();
  for (let i = 0; i < CLUB_IDS.length; i++) for (let j = i + 1; j < CLUB_IDS.length; j++) {
    const a = CLUB_IDS[i], b = CLUB_IDS[j];
    const shared = MEMBERS[a].filter((s) => MEMBERS[b].includes(s)).length;
    if (shared) ties.set(edgeKey(a, b), shared);
  }
  return ties;
}

/** [a, b, value] rows of a tie map, sorted by a then b. */
export const tieList = (ties) => [...ties].map(([k, v]) => [...k.split('-').map(Number), v]).sort((x, y) => x[0] - y[0] || x[1] - y[1]);

/** Number of ties of each student (binary degree) and the sum of the tie values (strength). */
export function degrees(ties, ids = STUDENT_IDS) {
  const deg = new Map(ids.map((id) => [id, 0])), str = new Map(ids.map((id) => [id, 0]));
  for (const [a, b, v] of tieList(ties)) {
    deg.set(a, deg.get(a) + 1); deg.set(b, deg.get(b) + 1);
    str.set(a, str.get(a) + v); str.set(b, str.get(b) + v);
  }
  return { deg, str };
}

export const FULL = project();
export const TIES = FULL.size; // 27 of 36
export const VALUE_SUM = [...FULL.values()].reduce((s, v) => s + v, 0); // 30
export const CHOIR = 10;
export const CHOIR_TIES = project([CHOIR]).size; // 15
export const WITHOUT_CHOIR = project(CLUB_IDS.filter((c) => c !== CHOIR)).size;
export const DUAL = projectClubs();
const { deg: DEG, str: STR } = degrees(FULL);
export { DEG, STR };
export const MOST_TIES = Math.max(...DEG.values());
export const BEST_CONNECTED = STUDENT_IDS.filter((id) => DEG.get(id) === MOST_TIES);
export const STRONGEST = tieList(FULL).filter((t) => t[2] === Math.max(...FULL.values()));

/** Positions for the dual projection: the clubs on a pentagon, students hidden. */
export const DUAL_POSITIONS = new Map(CLUB_IDS.map((id, i) => {
  const a = (-90 + 72 * i) * Math.PI / 180;
  return [id, { x: Math.round(500 + 230 * Math.cos(a)), y: Math.round(330 + 220 * Math.sin(a)) }];
}));

/** Width class of a projected tie by its value. */
export const widthClass = (v) => (v >= 3 ? 'w3' : v === 2 ? 'w2' : 'w1');

// ---------- game state ----------
// stage: 'guess' -> 'try' -> 'name' -> 'stata'
// projected: clubs whose members have been tied; mode: 'valued' | 'binary'; side: 'students' | 'clubs'

export function initialState() {
  return { stage: 'guess', guess: null, pairGuess: null, projected: [], lastClub: null, mode: 'valued', side: 'students', done: false };
}

export function setGuess(state, value) {
  const v = value === '' || value == null ? null : Number(value);
  return { ...state, guess: Number.isFinite(v) ? v : null };
}

export const startTry = (state) => ({ ...state, stage: 'try' });

/** Click a club: project it, or take it out again. `done` stays true once all clubs were in. */
export function toggleClub(state, id) {
  if (state.stage !== 'try' || !isClub(id)) return state;
  const on = state.projected.includes(id);
  const projected = on ? state.projected.filter((c) => c !== id) : [...state.projected, id];
  return { ...state, projected, lastClub: on ? null : id, done: state.done || projected.length === CLUB_IDS.length };
}

/** The ties a club adds when it is projected now: how many new ones, how many get stronger. */
export function addedBy(projectedBefore, club) {
  const before = project(projectedBefore);
  let fresh = 0, stronger = 0;
  for (const k of project([club]).keys()) (before.has(k) ? stronger++ : fresh++);
  return { fresh, stronger, pairs: (MEMBERS[club].length * (MEMBERS[club].length - 1)) / 2 };
}

export const currentTies = (state) => project(state.projected);
