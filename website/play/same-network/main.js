// Same network? Two drawings of one network, then drag the people around. UI built with the exercise kit.
import { createExercise, reducedMotion } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, segmented, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const node = (id) => L.NODES.find((n) => n.id === id);
const icon = (id) => groupIcon(L.GROUPS[node(id).group]);
const ties = (id) => plural(L.DEGREE.get(id), 'tie');
const revealed = (s) => (s.stage === 'reveal' && s.morph === L.MORPH_STEPS) || ['drag', 'name', 'stata'].includes(s.stage);
const HUB = L.HUB;
const C1 = L.CENTRE_OF[1], C2 = L.CENTRE_OF[2];

/** Pairs of ties that cross in the current drawing, as edge keys. */
function crossingKeys(pos) {
  const keys = new Set();
  for (const e of L.EDGES) for (const f of L.EDGES) {
    if (e === f) continue;
    if (L.crossings(pos, [e, f]) === 1) keys.add(`${Math.min(...e)}-${Math.max(...e)}`);
  }
  return keys;
}

function view(s) {
  const v = { positions: new Map(Object.entries(s.pos).map(([id, p]) => [Number(id), p])), rings: new Map(), tags: new Map(), sub: new Map(), edgeClass: new Map(),
    description: `${L.NODES.length} people in a school show, ${L.EDGES.length} friendships. ${s.showing ? `Drawing ${s.showing}.` : ''}` };
  if (s.stage === 'look1' && s.pick1 != null) v.rings.set(s.pick1, 'pick');
  if (s.stage === 'look2' && s.pick2 != null) v.rings.set(s.pick2, 'pick');
  if (revealed(s)) {
    for (const id of L.IDS) v.sub.set(id, ties(id));
    v.tags.set(HUB, { text: 'MOST TIES', kind: 'new' });
  }
  if (s.stage === 'reveal' && revealed(s)) {
    if (s.pick1 != null) v.rings.set(s.pick1, 'pick');
    if (s.pick2 != null && s.pick2 !== s.pick1) v.rings.set(s.pick2, 'mark');
  }
  if (s.stage === 'drag') {
    v.draggable = true;
    for (const k of crossingKeys(s.pos)) v.edgeClass.set(k, 'edge-neg');
  }
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'drag' || revealed(s)) return 3;
  if (s.stage === 'reveal') return 2;
  return s.pick1 == null ? 0 : 1;
}

const SAME = { same: 'The same network, drawn twice', different: 'Two different networks', cant: 'You cannot tell from a drawing' };

function degreeTable(caption) {
  const ids = [...L.IDS].sort((a, b) => L.DEGREE.get(b) - L.DEGREE.get(a) || a - b);
  return table(['Name', 'Ties (degree)'], ids.map((id) => [`${icon(id)} ${nm(id)}`, L.DEGREE.get(id)]), caption);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'look1' || s.stage === 'look2') {
    parts.push(brief({
      title: 'Same network?',
      text: `<p>Twelve students are putting on a school show: the choir, the band and the stage crew. A line means two of them are friends.</p>
        <p>You will see two drawings, one after the other.</p>`,
      goal: s.stage === 'look1' ? 'Drawing 1: who looks the most central? Click that person on the board.' : 'Drawing 2: who looks the most central here? Click that person on the board.',
    }));
    if (s.stage === 'look1') {
      parts.push(card(`<h3>Drawing 1</h3><p class="chips">${s.pick1 != null ? `<span class="chip">${icon(s.pick1)}${nm(s.pick1)}</span>` : '<span class="muted">nobody yet</span>'}</p>
        <p class="small muted">Go with your first impression. Click again to change your pick, then press Next.</p>
        ${button('Next: drawing 2 →', 'look2', { primary: true, disabled: s.pick1 == null })}`));
    } else {
      parts.push(card(`<h3>Drawing 2</h3><p>In drawing 1 you chose ${nm(s.pick1)}.</p>
        <p class="chips">${s.pick2 != null ? `<span class="chip">${icon(s.pick2)}${nm(s.pick2)}</span>` : '<span class="muted">nobody yet</span>'}</p>
        <p class="small muted">Click a person, answer the question below, then press Check. Tip: hover over or Tab to a person to see their friends.</p>
        ${choice({ legend: 'And what are the two drawings?', name: 'same', action: 'same', value: s.same, options: Object.entries(SAME) })}
        ${button('Check', 'check', { primary: true, disabled: s.pick2 == null || !s.same })}`));
    }
    return parts.join('');
  }

  if (s.stage === 'reveal') {
    parts.push(brief({ title: 'Same network?', text: `<p>You picked ${nm(s.pick1)} in drawing 1 and ${nm(s.pick2)} in drawing 2.</p>` }));
    if (!revealed(s)) {
      parts.push(card(`<h3>Watch drawing 2 turn into drawing 1</h3><p class="muted">Nobody gains or loses a tie on the way.</p>
        ${ui.playing ? '' : button('Show it again', 'replay')}`));
      return parts.join('');
    }
  }
  if (s.stage === 'reveal') {
    const right = s.same === 'same';
    parts.push(card(`${result(`<p><strong>The same network.</strong> Drawing 2 turned into drawing 1 without adding or removing a single tie: the same ${L.NODES.length} people and the same ${L.EDGES.length} friendships.</p>
      <p>You said: ${esc(SAME[s.same].toLowerCase())}. ${right ? 'Right.' : s.same === 'cant' ? 'You can tell: compare who is tied to whom, not where they sit. Every person has the same friends in both drawings.' : 'Not quite: every person has the same friends in both drawings; only the positions changed.'}</p>`, right)}
      <p>In drawing 1, ${nm(C1)} sits in the middle; in drawing 2, ${nm(C2)} does. Both have ${ties(C1)}. ${nm(HUB)} has the most, ${L.DEGREE.get(HUB)}, and sits at the edge in both drawings.</p>
      <p class="small">Your picks: ${nm(s.pick1)} (${ties(s.pick1)}) in drawing 1, ${nm(s.pick2)} (${ties(s.pick2)}) in drawing 2.</p>
      ${segmented({ label: 'Show:', value: s.showing, action: 'show', options: [[1, 'Drawing 1'], [2, 'Drawing 2']] })}`));
    parts.push(card(`<h3>Now you draw</h3><p>Drag people around (or Tab to a person and use the arrow keys). Try to make someone with few ties look central.</p>
      ${button('Start dragging →', 'toDrag', { primary: true })}`, 'explain'));
    return parts.join('');
  }
  if (s.stage === 'drag') {
    parts.push(brief({ title: 'Make someone look central', text: '<p>Same people, same ties. Only the positions are yours.</p>' }));
    const c = L.crossings(s.pos);
    const mid = L.middleOf(s.pos);
    parts.push(card(`<h3>Drag the people</h3>
      <p>Drag with the mouse, or Tab to a person and use the arrow keys (Shift for bigger steps).</p>
      <p class="count"><span class="big">${c}</span> crossing ${c === 1 ? 'tie pair' : 'tie pairs'} (red dashes) · ${plural(s.moves, 'move')}</p>
      <p>Nearest the middle now: <strong>${nm(mid)}</strong>, with ${ties(mid)}.</p>
      ${result(`<p><strong>The ties have not changed.</strong> ${nm(HUB)} still has ${L.DEGREE.get(HUB)}, everyone else 2 or 3, wherever you put them.</p>`, null)}
      <p><strong>Extra:</strong> untangle it. Can you get the crossings down to 0?</p>
      ${c === 0 ? result('<p><strong>No crossings.</strong> Same network, tidier picture.</p>', true) : ''}
      <p>${button('Back to drawing 1', 'reset', { arg: 1 })} ${button('Show a drawing without crossings', 'reset', { arg: 3 })}</p>
      <p class="small muted">There is no score to reach. When you have seen enough, press Next below the table.</p>`));
    parts.push(card(degreeTable('Degree, updated after every move') + button('Next: what is going on? →', 'toName', { primary: true })));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">A drawing is not the network</h2>
    <p>The network is the list of who is tied to whom. A drawing is one of endless ways to place that list on paper.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>The eye reads the middle of a picture as “central”. That is why ${nm(C1)} and ${nm(C2)} looked important: the layout put them there. ${nm(HUB)} has the most ties but was drawn at the edge.</p>`, [
    { term: 'Layout', text: 'The rule that places the nodes on the page: a circle, a grid, or a force-directed layout that pulls tied nodes together. Layouts change positions, never ties. In Stata: <code>nwplot, layout(circle)</code>, <code>layout(kk)</code>, …' },
    { term: 'Degree', text: 'The number of ties a person has. It is read from the list of ties, so it is the same in every drawing. In Stata: <code>nwdegree</code>.' },
    { term: 'Crossings', text: 'Ties that cross each other only belong to the picture. Fewer crossings make a drawing easier to read, not the network different.' },
    { term: 'Fixed coordinates', text: 'To compare drawings, keep the positions: <code>nwplot, generate(x y)</code> saves them, <code>nwplot, nodexy(x y)</code> draws with them.' },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'same-network.do',
    files: [
      { name: 'same-network_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by student id` },
      { name: 'same-network_nodes.csv', desc: `${L.NODES.length} students: id, name, group, and the positions in drawing 1 (x1, y1) and drawing 2 (x2, y2)` },
      { name: 'same-network.do', desc: 'draws the network four ways and shows that degree does not change' },
    ],
    code: `nwfromedge from_id to_id, name(show) undirected keeporiginal
nwdegree show, generate(degree)
nwplot show, nodexy(x1 y1) label(name) size(degree) title("Drawing 1")
nwplot show, nodexy(x2 y2) label(name) size(degree) title("Drawing 2")
nwplot show, layout(circle) label(name) size(degree)
nwplot show, layout(kk) label(name) size(degree)`,
    log: ui.text('data/same-network_output.log'),
    browser: degreeTable('Computed in the browser (the same in every drawing)'),
    followUp: `<p>Before running it, predict: in the circle layout, who will look the most central? And in the Kamada–Kawai layout (<code>layout(kk)</code>)? Write down your guesses, run the do-file, then compare with the <code>degree</code> column.</p>`,
    tutorials: [
      { n: 6, anchor: 'layouts', text: 'Tutorial 6: Visualization · Layouts', note: 'circle, kk and other layouts' },
      { n: 6, anchor: 'a-basic-plot', text: 'Tutorial 6 · A basic plot' },
      { n: 9, anchor: 'degree', text: 'Tutorial 9: Centrality · Degree' },
    ],
  }));
  return parts.join('');
}

function inspector(s, id) {
  const n = node(id);
  return `<div class="card inspect"><h3>${icon(id)} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p>${revealed(s) || s.stage === 'look1' || s.stage === 'look2' ? `<strong>${ties(id)}</strong>: ${list(L.neighbours(id).map(nm))}` : ''}</p></div>`;
}

function below(s) {
  const what = s.stage === 'look1' ? 'Drawing 1' : s.stage === 'look2' ? 'Drawing 2'
    : s.showing ? `Drawing ${s.showing === 3 ? 'without crossings' : s.showing}` : s.stage === 'drag' ? 'Your drawing' : 'Drawing 2 → drawing 1';
  return `<p class="drawing-cap" aria-live="off"><strong>${what}</strong></p>`;
}

function startMorph(ui) {
  if (reducedMotion()) return;
  setTimeout(() => ui.play('morph', 0, L.MORPH_STEPS, 220), 400);
}

createExercise({
  slug: 'same-network',
  board: { nodes: L.NODES.map((n) => ({ ...n, ...L.LAYOUTS[1][n.id] })), edges: L.EDGES, groups: L.GROUPS, title: 'A school show: 12 students' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lg-pick" aria-hidden="true"></span> Your pick (dashed ring)' },
    { html: '<span class="lg lg-cross" aria-hidden="true"></span> Crossing ties (red dashes, while dragging)' },
  ],
  legendNote: 'Groups are shown by colour and shape. They do not change who is tied to whom.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  below,
  onNode: (s, id) => {
    const next = L.pick(s, id);
    if (next === s) return s;
    const p = s.stage === 'look1' ? next.pick1 : next.pick2;
    return { state: next, say: p != null ? `${L.nameOf(id)} picked for drawing ${s.stage === 'look1' ? 1 : 2}.` : 'Pick removed.' };
  },
  onDrag: (s, id, x, y, done) => {
    if (s.stage !== 'drag') return s;
    const next = L.move(s, id, x, y, done);
    if (!done) return next;
    return { state: next, say: `${L.nameOf(id)} moved. Still ${ties(id)}. ${L.crossings(next.pos)} crossings.` };
  },
  actions: {
    look2: (s) => ({ state: L.toLook2(s), say: 'Drawing 2.', focus: 'heading' }),
    same: (s, { value }) => ({ ...s, same: value }),
    check: (s, _p, ui) => {
      const next = L.check(s);
      if (next === s) return s;
      if (reducedMotion()) return { state: L.morphTo(next, L.MORPH_STEPS), say: 'The same network: drawing 2 and drawing 1 have the same ties.', focus: 'show-1' };
      startMorph(ui);
      return { state: next, say: 'Watch drawing 2 turn into drawing 1.' };
    },
    morph: (s, { arg }) => {
      const next = L.morphTo(s, Number(arg));
      return next.morph === L.MORPH_STEPS ? { state: next, say: 'The same network: the same 12 people and the same 16 ties.', focus: 'show-1' } : next;
    },
    replay: (s, _p, ui) => {
      if (reducedMotion()) return { state: L.morphTo(s, L.MORPH_STEPS), say: 'Reduced motion is on: the drawing goes straight to the end.' };
      ui.play('morph', 0, L.MORPH_STEPS, 220); return undefined;
    },
    show: (s, { arg }) => ({ state: L.show(s, Number(arg)), say: `Drawing ${arg}. ${L.nameOf(L.CENTRE_OF[arg])} is in the middle and has ${ties(L.CENTRE_OF[arg])}.` }),
    toDrag: (s) => ({ state: L.toDrag(s), say: 'Drag people, or use the arrow keys on a focused person.', focus: 'heading' }),
    reset: (s, { arg }) => ({ state: { ...L.show(s, Number(arg)) }, say: arg === '3' ? 'A drawing without crossings. The ties are the same.' : 'Back to drawing 1.' }),
    toName: (s) => ({ state: { ...s, stage: 'name', pos: L.LAYOUTS[1], showing: 1 }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
