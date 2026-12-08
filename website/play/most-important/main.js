// Who is most important? Four centrality measures disagree. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, segmented, result, nameIt, stataCard, table, tutorialLink } from '../src/kit/panel.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const node = (id) => L.NODES.find((n) => n.id === id);
const icon = (id) => groupIcon(L.GROUPS[node(id).group]);
const M = Object.fromEntries(L.MEASURES.map((m) => [m.key, m]));
// Plain words before the "Name it" step; the names of the measures come after.
const PLAIN = {
  degree: { label: 'Most ties', tag: 'MOST TIES', q: 'Who works with the most people directly?' },
  closeness: { label: 'Closest to all', tag: 'CLOSEST', q: 'Who is the fewest steps away from everyone else?' },
  betweenness: { label: 'Most in between', tag: 'IN BETWEEN', q: 'Who sits on the shortest routes between the others most often?' },
  eigenvector: { label: 'Best-connected friends', tag: 'BEST FRIENDS', q: 'Whose colleagues are themselves the best connected?' },
};
const named = (s) => s.stage === 'name' || s.stage === 'stata';
const label = (s, key) => (named(s) ? M[key].name : PLAIN[key].label);
const val = (key, id) => M[key].fmt(L.SCORES[key].get(id));
const ordinal = (n) => `${n}${n === 1 ? 'st' : n === 2 ? 'nd' : n === 3 ? 'rd' : 'th'}`;

function revealed(s) {
  if (s.stage === 'pick') return [];
  return L.MEASURES.slice(0, s.stage === 'reveal' ? s.shown : 4).map((m) => m.key);
}

function view(s) {
  const v = { rings: new Map(), tags: new Map(), badges: new Map(), sub: new Map(), scale: new Map(),
    description: `${L.NODES.length} people at a small firm, ${L.EDGES.length} working ties.` };
  if (s.pick != null) v.rings.set(s.pick, 'pick');
  const shown = revealed(s);
  for (const key of shown) v.tags.set(L.WINNERS[key], { text: named(s) ? M[key].name.toUpperCase() : PLAIN[key].tag, kind: key === s.measure ? 'new' : 'note' });
  if (s.measure) {
    const sc = L.SCORES[s.measure];
    const max = Math.max(...sc.values()), min = Math.min(...sc.values());
    for (const n of L.NODES) {
      v.sub.set(n.id, val(s.measure, n.id));
      v.scale.set(n.id, 0.75 + 0.4 * ((sc.get(n.id) - min) / (max - min || 1)));
    }
    v.badges.set(L.WINNERS[s.measure], { text: '1', kind: 'ok' });
    v.description += ` Showing ${label(s, s.measure)}: ${L.nameOf(L.WINNERS[s.measure])} is first.`;
  }
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'reveal') return s.shown === L.MEASURES.length ? 3 : 2;
  return s.pick != null ? 1 : 0;
}

function rankTable(s, caption) {
  const shown = revealed(s);
  return table(['Measure', '1st', '2nd', '3rd', s.pick != null ? `${nm(s.pick)} (your pick)` : 'Your pick'],
    shown.map((key) => {
      const r = L.ranking(key);
      const cell = (i) => `${nm(r[i].id)} ${esc(M[key].fmt(r[i].value))}`;
      const mine = s.pick != null ? `${ordinal(L.rankOf(key, s.pick))} · ${esc(val(key, s.pick))}` : '–';
      return [label(s, key), `<strong>${cell(0)}</strong>`, cell(1), cell(2), mine];
    }), caption);
}

function measureSwitch(s) {
  const shown = revealed(s);
  if (shown.length < 2) return '';
  return segmented({ label: 'Show on the board:', value: s.measure, action: 'show', options: shown.map((k) => [k, label(s, k)]) });
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'pick' || s.stage === 'reveal') {
    parts.push(brief({
      title: 'Who is most important?',
      text: `<p>Fourteen people work for a small firm: the office, three new starters and the depot. A line means two people work together often.</p>
        <p>The boss wants to know who matters most, so that this person hears about changes first.</p>`,
      goal: 'Click the one person on the board you think is the most important.',
    }));
  }
  if (s.stage === 'pick') {
    parts.push(card(`<h3>Your pick</h3>
      <p class="chips">${s.pick != null ? `<span class="chip">${icon(s.pick)}${nm(s.pick)}</span>` : '<span class="muted">nobody yet: click a person on the board</span>'}</p>
      ${s.pick == null ? '<p class="small muted">There is no trick: go with your first impression. Hover over or Tab to a person to see who they work with. Click again to change your pick.</p>' : ''}
      ${s.pick != null ? `<p>${nm(s.pick)} works with ${plural(L.neighbours(s.pick).length, 'person', 'people')}. Now four ways of measuring “important”.</p>` : ''}
      ${button('Show me the measures', 'reveal', { primary: true, disabled: s.pick == null })}`));
    return parts.join('');
  }
  if (s.stage === 'reveal') {
    const key = s.measure;
    const w = L.WINNERS[key];
    const rk = L.rankOf(key, s.pick);
    const i = L.MEASURES.findIndex((m) => m.key === key) + 1;
    parts.push(card(`<h3>Measure ${i} of ${L.MEASURES.length}: ${PLAIN[key].label}</h3>
      <p>${PLAIN[key].q}</p>
      <p class="count"><span class="big">${nm(w)}</span> ${esc(val(key, w))}</p>
      ${result(w === s.pick ? `<p><strong>Your pick ${nm(s.pick)} is first on this one.</strong></p>`
        : `<p>Your pick ${nm(s.pick)} is ${ordinal(rk)} here (${esc(val(key, s.pick))}).</p>`, w === s.pick ? true : null)}
      ${explainMeasure(key)}
      ${s.shown < L.MEASURES.length ? button(`Next measure (${s.shown + 1} of ${L.MEASURES.length})`, 'next', { primary: true }) : ''}`));
    if (s.shown === L.MEASURES.length) {
      const n = L.topCount(s.pick);
      const winners = new Set(Object.values(L.WINNERS));
      parts.push(card(`<h3>Four measures, ${winners.size === 4 ? 'four' : winners.size} different people at the top</h3>
        <p>${list(L.MEASURES.map((m) => `${nm(L.WINNERS[m.key])} (${PLAIN[m.key].label.toLowerCase()})`))}.
        Your pick ${nm(s.pick)} is first on ${n === 0 ? 'none of them' : n === 1 ? 'one of them' : `${n} of them`}.</p>
        <p>So who is “most important”? That depends on what the person is important <em>for</em>.</p>
        ${button('Next: important for what? →', 'toName', { primary: true })}`, 'explain'));
    }
    parts.push(card(measureSwitch(s) + rankTable(s, 'Top three on each measure')));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Centrality: important for what?</h2>
    <p>Each measure answers a different question. None of them is “the” importance.</p></div>`);
  const bilalNew = L.neighbours(L.WINNERS.degree).filter((j) => node(j).group === 'new');
  parts.push(nameIt('Four measures, four questions', `<p>Most people point at ${nm(L.WINNERS.degree)}, because the most lines meet there. That is one kind of importance. All four measures are called <strong>centrality</strong>; choose the one that matches what you want to know.</p>`, [
    { term: 'Degree centrality', text: `The number of ties. Right when direct contact is what counts: who can pass something on by themselves, who is popular. ${nm(L.WINNERS.degree)} has the most (${val('degree', L.WINNERS.degree)}), but ${bilalNew.length} of them are new starters who know hardly anyone else.` },
    { term: 'Closeness centrality', text: `How near someone is to everyone: the number of others divided by the sum of the steps to all of them. Right when one person should reach the whole group quickly. ${nm(L.WINNERS.closeness)} needs ${L.FARNESS.get(L.WINNERS.closeness)} steps in total to reach all ${L.NODES.length - 1} others, the fewest of anyone.` },
    { term: 'Betweenness centrality', text: `How often someone lies on the shortest routes between two others. Right for control and brokerage: who can pass on, hold back or filter. Every route from the rest of the depot to the office runs through ${nm(L.WINNERS.betweenness)}.` },
    { term: 'Eigenvector centrality', text: `Ties to people who are themselves central count more. Right for status and influence “by association”. All ${L.neighbours(L.WINNERS.eigenvector).length} of ${nm(L.WINNERS.eigenvector)}’s colleagues are in the busy office core.` },
  ]));
  parts.push(card(`<h3>Important for what?</h3><ul>
    <li>Tell everyone about a change by word of mouth, starting from one person: <strong>closeness</strong> (${nm(L.WINNERS.closeness)}).</li>
    <li>Find who could block news between the depot and the office: <strong>betweenness</strong> (${nm(L.WINNERS.betweenness)}).</li>
    <li>Ask the person who can help the most people directly: <strong>degree</strong> (${nm(L.WINNERS.degree)}).</li>
    <li>Win over the person the well-connected people listen to: <strong>eigenvector</strong> (${nm(L.WINNERS.eigenvector)}).</li></ul>
    ${measureSwitch(s)}`));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'most-important.do',
    files: [
      { name: 'most-important_edges.csv', desc: `${L.EDGES.length} working ties, listed once, by person id` },
      { name: 'most-important_nodes.csv', desc: `${L.NODES.length} people: id, name, team` },
      { name: 'most-important.do', desc: 'imports the network and computes the four measures' },
    ],
    code: `nwfromedge from_id to_id, name(firm) undirected keeporiginal
nwdegree firm, generate(degree)
nwcloseness firm, generate(closeness farness nearness)
nwbetween firm, generate(between)
nwevcent firm, generate(eigen)
list name degree closeness between eigen, noobs`,
    log: ui.text('data/most-important_output.log'),
    browser: table(['Name', 'Degree', 'Closeness', 'Betweenness', 'Eigenvector'],
      L.NODES.map((n) => [nm(n.id), ...L.MEASURES.map((m) => (L.WINNERS[m.key] === n.id ? `<strong>${esc(val(m.key, n.id))}</strong>` : esc(val(m.key, n.id))))]),
      'Computed in the browser; the top value of each measure in bold. Same definitions as nwdegree, nwcloseness, nwbetween (not standardised) and nwevcent.'),
    followUp: `<p>Before running it, predict: if Femi and Ines start working together (add the row <code>6,9,Femi,Ines</code> to the edge list), does ${nm(L.WINNERS.betweenness)} stay first on betweenness? Who gains? Write your answer down, then run the do-file again.</p>`,
    tutorials: [
      { n: 9, anchor: 'degree', text: 'Tutorial 9: Centrality · Degree' },
      { n: 9, anchor: 'closeness', text: 'Tutorial 9 · Closeness' },
      { n: 9, anchor: 'betweenness', text: 'Tutorial 9 · Betweenness' },
      { n: 9, anchor: 'eigenvector', text: 'Tutorial 9 · Eigenvector' },
      { n: 9, anchor: 'the-measures-dont-always-agree', text: 'Tutorial 9 · The measures don’t always agree', note: 'the Florentine families, where one family tops every measure' },
    ],
  }));
  return parts.join('');
}

function explainMeasure(key) {
  const w = L.WINNERS[key];
  if (key === 'degree') return `<p class="small">Count the lines: ${nm(w)} has ${val(key, w)}.</p>`;
  if (key === 'closeness') return `<p class="small">Add up the steps from ${nm(w)} to each of the ${L.NODES.length - 1} others: ${L.FARNESS.get(w)}, fewer than anyone else. The score is ${L.NODES.length - 1} ÷ ${L.FARNESS.get(w)} = ${val(key, w)}; higher means closer.</p>`;
  if (key === 'betweenness') return `<p class="small">${nm(w)} is the depot’s only link to the rest: every shortest route from Ines, Jonas or Noah to anyone outside the depot passes ${nm(w)}. The score ${val(key, w)} counts the pairs of people whose shortest route runs through ${nm(w)} (a pair with several equally short routes counts in part).</p>`;
  return `<p class="small">${nm(w)}’s colleagues are well connected themselves; the new starters around ${nm(L.WINNERS.degree)} are not. The score has no simple unit: only the order matters.</p>`;
}

function inspector(s, id) {
  const n = node(id);
  const nb = L.neighbours(id);
  const shown = revealed(s);
  return `<div class="card inspect"><h3>${icon(id)} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p><strong>${plural(nb.length, 'tie')}</strong>: ${list(nb.map(nm))}</p>
    ${shown.length ? `<p class="small">${shown.map((k) => `${label(s, k)}: <strong>${esc(val(k, id))}</strong> (${ordinal(L.rankOf(k, id))})`).join(' · ')}</p>` : ''}</div>`;
}

createExercise({
  slug: 'most-important',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'A firm of 14 people' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lg-pick" aria-hidden="true"></span> Your pick (dashed ring)' },
    { html: '<span class="lg lg-top" aria-hidden="true">1</span> First on the measure shown' },
    { html: '<span class="lg lg-new" aria-hidden="true">TAG</span> First on a measure' },
  ],
  legendNote: 'Once a measure is shown, node size and the number under each name show its value.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    const next = L.pick(s, id);
    if (next === s) return s;
    return { state: next, say: next.pick != null ? `${L.nameOf(id)} picked.` : 'Pick removed.' };
  },
  actions: {
    reveal: (s) => {
      const next = L.startReveal(s);
      const w = L.WINNERS[next.measure];
      return { state: next, say: `Most ties: ${L.nameOf(w)}, ${val(next.measure, w)}.`, focus: 'next' };
    },
    next: (s) => {
      const next = L.revealNext(s);
      const w = L.WINNERS[next.measure];
      return { state: next, say: `${PLAIN[next.measure].label}: ${L.nameOf(w)}, ${val(next.measure, w)}.`, focus: next.shown < 4 ? 'next' : 'toName' };
    },
    show: (s, { arg }) => {
      const next = L.showMeasure(s, arg);
      return { state: next, say: `Showing ${label(next, arg)} on the board. ${L.nameOf(L.WINNERS[arg])} is first.` };
    },
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
