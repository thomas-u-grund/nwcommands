// Canonical fixture for "The Missing Link", case 1.
// This is the single source of truth: the game, the tests and the generated
// downloads (public/data/*.csv, *.do) all read from this file.
// Ties are undirected and unweighted; each is listed once.
// x/y are hand-placed positions in a 1000 x 620 viewBox and never change.

export const SOCIETIES = {
  film: { id: 'film', name: 'Film Society', shape: 'circle' },
  radio: { id: 'radio', name: 'Student Radio', shape: 'square' },
  garden: { id: 'garden', name: 'Community Garden', shape: 'diamond' },
};

export const NODES = [
  { id: 1, name: 'Ava', society: 'film', x: 250, y: 320 },
  { id: 2, name: 'Ben', society: 'film', x: 390, y: 205 },
  { id: 3, name: 'Cleo', society: 'film', x: 120, y: 150 },
  { id: 4, name: 'Dan', society: 'film', x: 80, y: 360 },
  { id: 5, name: 'Eva', society: 'film', x: 180, y: 520 },
  { id: 6, name: 'Nia', society: 'radio', x: 530, y: 135 },
  { id: 7, name: 'Maya', society: 'radio', x: 600, y: 300 },
  { id: 8, name: 'Leo', society: 'radio', x: 730, y: 420 },
  { id: 9, name: 'Imani', society: 'radio', x: 540, y: 500 },
  { id: 10, name: 'Kai', society: 'garden', x: 830, y: 270 },
  { id: 11, name: 'Omar', society: 'garden', x: 920, y: 120 },
  { id: 12, name: 'Pia', society: 'garden', x: 900, y: 440 },
  { id: 13, name: 'Ruth', society: 'garden', x: 875, y: 548 },
];

// [from, to] by stable node id.
export const EDGES = [
  [1, 2], // Ava — Ben
  [1, 3], // Ava — Cleo
  [1, 4], // Ava — Dan
  [1, 5], // Ava — Eva
  [2, 6], // Ben — Nia
  [6, 7], // Nia — Maya
  [7, 8], // Maya — Leo
  [7, 9], // Maya — Imani
  [8, 9], // Leo — Imani
  [8, 10], // Leo — Kai
  [10, 11], // Kai — Omar
  [10, 12], // Kai — Pia
  [12, 13], // Pia — Ruth
];

export const DROPOUT_ID = 6; // Nia
export const DEADLINE_ROUNDS = 2;

export const nodeById = new Map(NODES.map((n) => [n.id, n]));
export const nameOf = (id) => nodeById.get(id)?.name ?? `#${id}`;
