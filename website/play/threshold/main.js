// Where do you draw the line? A valued network cut at a threshold. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, numberGuess, slider, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const [BA, BB, BV] = L.BRIDGES[0];
const BRIDGE = `${nm(BA)}–${nm(BB)}`;
const OTHER_CROSS = L.EDGES.find((e) => L.groupOf(e[0]) === 'a' && L.groupOf(e[1]) === 'b' && !(e[0] === BA && e[1] === BB));

function view(s) {
  const t = s.stage === 'guess' ? L.MIN_T : s.t;
  const r = L.at(t);
  const edgeClass = new Map(), edgeLabel = new Map(), tags = new Map();
  for (const [a, b, v] of L.EDGES) {
    const k = edgeKey(a, b);
    const on = v >= t;
    const bridge = (s.stage === 'name' || s.stage === 'stata') && a === BA && b === BB;
    edgeClass.set(k, bridge ? 'edge-hot' : on ? L.widthClass(v) : 'gone');
    if (on) edgeLabel.set(k, String(v));
  }
  for (const id of r.isolates) tags.set(id, { text: 'NO TIE', kind: 'note' });
  const blobs = r.components > 1 ? r.comps.filter((c) => c.length > 1).map((ids, i) => ({ ids, tone: i, label: `${ids.length} people` })) : [];
  return {
    edges: L.EDGES, edgeClass, edgeLabel, tags, blobs,
    description: `${L.N} people, ${L.EDGES.length} pairs who talked at least once. At least ${t} talks counts as a tie: ${r.ties} ties, ${plural(r.components, 'separate piece')}.`,
  };
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'try') return s.sawBreak ? 3 : 2;
  return s.guess == null ? 0 : 1;
}

/** The live numbers under the slider (also updated while dragging, see the listener below). */
function statsHtml(t) {
  const r = L.at(t);
  const pieces = r.components === 1 ? '<strong>1</strong> · everyone is linked'
    : `<strong>${r.components}</strong> · ${r.comps.map((c) => c.length).join(' + ')} people`;
  return `<dl class="th-stats">
    <dt>Ties that count</dt><dd><strong>${r.ties}</strong> of ${L.EDGES.length}</dd>
    <dt>Share of all ${L.PAIRS} pairs tied</dt><dd><strong>${L.fmtDensity(r.density)}</strong></dd>
    <dt>Separate pieces</dt><dd>${pieces}</dd>
    <dt>Left with no tie</dt><dd>${r.isolates.length ? list(r.isolates.map(nm)) : '<span class="muted">nobody</span>'}</dd>
  </dl>`;
}

function guessResult(s) {
  const j = L.judgeGuess(s.guess);
  const line = s.guess == null ? '' : `<p class="pred">You guessed <strong>${s.guess}</strong>; ${j === 'right' ? 'spot on.' : `it is <strong>${L.BREAK_AT}</strong>.`}</p>`;
  const why = j === 'late' ? `<p>The strong ties are still there at ${L.BREAK_AT}. What went was a weak one.</p>`
    : j === 'early' ? `<p>Up to ${L.BREAK_AT - 1}, only the weakest ties (1 and 2 talks) are dropped, and everyone can still reach everyone through other ties.</p>` : '';
  return result(`<p><strong>At ${L.BREAK_AT} talks the network falls apart.</strong> Up to ${L.BREAK_AT - 1}, all ${L.N} are linked. At ${L.BREAK_AT}, one tie goes, ${BRIDGE} (${BV} talks), and Team A is cut off.</p>${line}${why}`, j == null ? null : j === 'right');
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'guess' || s.stage === 'try') {
    parts.push(brief({
      title: 'Where do you draw the line?',
      text: `<p>Fourteen people work in three teams. A line means two of them talked last month; the number on it says how many times. Lines are drawn thicker for more talks.</p>
        <p>Is talking once enough to count as a tie? You set the minimum number of talks. Lines below it are dropped. At 1, every line counts and everyone is linked to everyone else, directly or through others.</p>`,
      goal: 'Raise the minimum step by step. At which minimum does the network first fall apart into separate pieces?',
    }));
  }
  if (s.stage === 'guess') {
    parts.push(card(`<h3>Your guess</h3>
      ${numberGuess({ label: `The network first splits when a tie needs at least this many talks (${L.MIN_T}–${L.MAX_T}):`, min: L.MIN_T, max: L.MAX_T, value: s.guess, action: 'guess' })}
      <p class="muted small">Look at the numbers on the lines first, type a number, then click the button.</p>
      ${button('Try it: move the line →', 'start', { primary: true })}`));
    return parts.join('');
  }
  if (s.stage === 'try') {
    parts.push(card(`<h3>Draw the line</h3>
      ${slider({ label: 'A tie counts from this many talks:', min: L.MIN_T, max: L.MAX_T, value: s.t, action: 'threshold', key: 'threshold' })}
      <div id="th-live">${statsHtml(s.t)}</div>
      ${s.guess != null ? `<p class="muted small">Your guess: it falls apart at ${s.guess}.</p>` : ''}
      ${s.sawBreak ? '' : '<p class="muted small">Drag the slider to the right (or use the arrow keys) and watch “Separate pieces”. Stop when it shows more than 1.</p>'}`));
    if (s.sawBreak) {
      parts.push(guessResult(s));
      parts.push(card(`<h3>Look again at ${BRIDGE}</h3>
        <p>Just before the break, ${L.STRONGER_THAN_BRIDGE} of the ${L.tiesAt(L.BREAK_AT - 1).length} ties that count are stronger than ${BRIDGE}. The weak tie was the only one holding Team A to the others.</p>
        ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
    }
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Valued networks and thresholds</h2>
    <p>The data said how often people talked. The network you analyse depends on where you draw the line.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>Most people expect a network to fall apart when the strong ties go. This one broke at ${L.BREAK_AT}, while ${L.STRONGER_THAN_BRIDGE} stronger ties were still there, because the tie that held two teams together was weak (amber on the board).</p>`, [
    { term: 'Valued network', text: 'Ties carry a number: how often, how much, how strongly. Here, talks per month.' },
    { term: 'Threshold (dichotomising)', text: `Keep the ties with a value of at least the threshold as 1, set the rest to 0. The valued network becomes a binary one (tie or no tie). In Stata: <code>nwdichotomize talk, threshold(${L.BREAK_AT}) name(talk${L.BREAK_AT})</code>.` },
    { term: 'Density', text: `The share of all possible pairs that are tied: ties / (n(n−1)/2), here ties / ${L.PAIRS}. It falls step by step as the threshold rises.` },
    { term: 'Component', text: 'A separate piece of the network: everyone in it can reach everyone else in it, and nobody outside it. A person with no tie left (an isolate) is a component of one.' },
    { term: 'Bridge', text: `A tie whose loss splits a component in two. ${BRIDGE} is one at threshold ${L.BREAK_AT - 1}; ${nm(OTHER_CROSS[0])}–${nm(OTHER_CROSS[1])} (${OTHER_CROSS[2]} talks) was the other tie between the teams, and it had gone already.` },
    { term: 'The strength of weak ties', text: 'The sociologist Mark Granovetter (1973) noticed that acquaintances you see only now and then are often the ones who link you to circles your close friends do not reach. Close friends know the same people, so their ties overlap; a weak tie is more likely to be a bridge. Cut the weak ties and you can cut the network.' },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const rows = L.TABLE.map((r) => [r.t, r.ties, L.fmtDensity(r.density), r.components, r.isolates.length ? list(r.isolates.map(nm)) : '–']);
  parts.push(stataCard({
    doFile: 'threshold.do',
    files: [
      { name: 'threshold_edges.csv', desc: `${L.EDGES.length} pairs, listed once, with the number of talks` },
      { name: 'threshold_nodes.csv', desc: `${L.N} people: id, name, team` },
      { name: 'threshold.do', desc: `imports the valued network, cuts it at ${L.BREAK_AT - 1} and at ${L.BREAK_AT}, and counts ties and components` },
    ],
    code: `nwfromedge from_id to_id talks, name(talk) undirected keeporiginal
nwdichotomize talk, threshold(${L.BREAK_AT - 1}) name(talk${L.BREAK_AT - 1})
nwdichotomize talk, threshold(${L.BREAK_AT}) name(talk${L.BREAK_AT})
nwsummarize talk${L.BREAK_AT - 1} talk${L.BREAK_AT}
nwcomponents talk${L.BREAK_AT - 1}, generate(comp${L.BREAK_AT - 1})
nwcomponents talk${L.BREAK_AT}, generate(comp${L.BREAK_AT})`,
    log: ui.text('data/threshold_output.log'),
    browser: table(['Threshold', 'Ties', 'Density', 'Components', 'Isolates'], rows,
      `Computed in the browser. A tie counts when talks ≥ threshold; density = ties / ${L.PAIRS}, as nwsummarize reports it.`),
    followUp: `<p>Before running it, predict: if Eva and Gita had talked 6 times instead of 3 (change the row <code>5,7,3,…</code> to <code>5,7,6,…</code>), at which threshold would the network fall apart, and who would be cut off first? Then try thresholds in the do-file.</p>`,
    tutorials: [
      { n: 17, anchor: 'back-to-a-binary-network-nwdichotomize', text: 'Tutorial 17: Valued networks, back to a binary network', note: 'nwdichotomize and the choice of a cutoff' },
      { n: 17, anchor: 'making-a-valued-network', text: 'Tutorial 17: Making a valued network', note: 'nwfromedge with a value variable' },
      { n: 11, anchor: 'components-who-can-reach-whom', text: 'Tutorial 11: Components, who can reach whom?', note: 'nwcomponents' },
    ],
  }));
  return parts.join('');
}

function inspector(s, id) {
  const n = L.NODES.find((x) => x.id === id);
  const t = s.stage === 'guess' ? L.MIN_T : s.t;
  const ties = L.EDGES.filter((e) => e[0] === id || e[1] === id).map((e) => ({ other: e[0] === id ? e[1] : e[0], v: e[2] })).sort((a, b) => b.v - a.v);
  const counted = ties.filter((x) => x.v >= t);
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p>Talked with ${list(ties.map((x) => `${nm(x.other)} (${x.v})`))}.</p>
    <p>${counted.length ? `${plural(counted.length, 'tie')} count at ${t}.` : `No tie counts at ${t}.`}</p></div>`;
}

function sayAt(t) {
  const r = L.at(t);
  return `At least ${t} talks: ${r.ties} ties, ${plural(r.components, 'piece')}${r.isolates.length ? `, ${r.isolates.map(L.nameOf).join(', ')} with no tie` : ''}.`;
}

createExercise({
  slug: 'threshold',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'Fourteen people and how often they talked' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg th-lg-num" aria-hidden="true">5</span> Talks last month' },
    { html: '<svg class="icon th-lg-gone" viewBox="0 0 40 10" aria-hidden="true"><line x1="2" y1="5" x2="38" y2="5"/></svg> Below the line: dropped' },
    { html: '<span class="lg lg-tag" aria-hidden="true">NO TIE</span> No tie left' },
  ],
  legendNote: 'Teams are shown by colour and shape; shaded areas are the separate pieces.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  actions: {
    guess: (s, { value }) => L.setGuess(s, value),
    start: (s) => ({ state: L.startTry(s), say: `Threshold ${L.MIN_T}: every tie counts. Use the slider to raise it.`, focus: 'threshold' }),
    threshold: (s, { value }) => {
      const next = L.setThreshold(s, value);
      const broke = !s.sawBreak && next.sawBreak;
      return { state: next, say: sayAt(next.t) + (broke ? ' The network has fallen apart.' : '') };
    },
    toName: (s) => ({ state: { ...s, stage: 'name', t: L.BREAK_AT - 1 }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});

// While the slider is dragged the kit redraws only the board; keep the numbers under it live too.
document.addEventListener('input', (e) => {
  if (e.target?.dataset?.key !== 'threshold') return;
  const box = document.getElementById('th-live');
  if (box) box.innerHTML = statsHtml(Number(e.target.value));
});
