// How did it grow? Three growth rules and their fingerprints. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { esc, list, plural, brief, card, button, result, nameIt, stepper, stataCard, table, segmented } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const FP = Object.fromEntries(L.RULE_KEYS.map((r) => [r, L.fingerprint(r)]));
const MAXDEG = Math.max(...L.RULE_KEYS.map((r) => FP[r].max));
const LATTICE_PATH = L.avgPath(L.replay('smallworld')[2].edges);
const LATTICE_CLUST = L.clustering(L.replay('smallworld')[2].edges);
const nodes = L.IDS.map((id) => ({ id, name: String(id), ...L.FROZEN.random.spring[id] }));
const ruleOf = (letter) => L.NETS[letter];
const f2 = (x) => x.toFixed(2);

function segDist(p, a, b) {
  const dx = b.x - a.x, dy = b.y - a.y, len2 = dx * dx + dy * dy;
  const t = Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2));
  return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
}

/** The step of the replay shown (only in the reveal stage), or null for the finished network. */
function curStep(s) {
  if (s.stage !== 'reveal') return null;
  const st = s.step[s.net];
  return st == null ? null : L.replay(ruleOf(s.net))[st];
}

function view(s) {
  const rule = ruleOf(s.net);
  const pos = L.positions(rule, s.stage === 'reveal' ? s.layout : 'spring');
  const step = curStep(s);
  const edges = step ? step.edges : L.edgesOf(rule);
  const present = new Set(step ? step.present : L.IDS);
  const added = new Set(step ? step.added.map(([a, b]) => edgeKey(a, b)) : []);
  const v = { positions: pos, hidden: L.IDS.filter((id) => !present.has(id)), description: '' };
  // Ties that would pass right through a third person are drawn as curves around them.
  const straight = [], extra = [];
  for (const [a, b] of edges) {
    const cls = added.has(edgeKey(a, b)) && step.added.length < edges.length ? 'edge-new' : 'gr-plain';
    const near = L.IDS.some((id) => id !== a && id !== b && present.has(id) && segDist(pos.get(id), pos.get(a), pos.get(b)) < 34);
    if (near) extra.push({ a, b, cls });
    else straight.push([a, b]);
  }
  if (step?.dropped) extra.push({ a: step.dropped[0], b: step.dropped[1], cls: 'gr-dropped', curve: false });
  v.edges = straight;
  v.extra = extra;
  v.edgeClass = new Map(straight.filter(([a, b]) => added.has(edgeKey(a, b)) && step.added.length < edges.length).map(([a, b]) => [edgeKey(a, b), 'edge-new']));
  if (s.stage !== 'guess') {
    const deg = L.degreeMap(edges);
    v.scale = new Map(L.IDS.map((id) => [id, 0.8 + 0.06 * deg.get(id)]));
    v.badges = new Map(L.IDS.filter((id) => present.has(id)).map((id) => [id, { text: String(deg.get(id)), kind: 'ink' }]));
  }
  if (step?.newcomer) v.tags = new Map([[step.newcomer, { text: 'NEW', kind: 'new' }]]);
  if (step?.dropped) v.stops = [step.dropped];
  v.description = `Network ${s.net}: ${present.size} people, ${edges.length} ties.${step ? ` ${step.label}` : ''}`;
  return v;
}

function phase(s) {
  return { guess: L.LETTERS.some((l) => s.guesses[l]) ? 1 : 0, prints: 2, reveal: 3, name: 4, stata: 5 }[s.stage];
}

const netSwitch = (s) => segmented({ label: 'Show network', options: L.LETTERS.map((l) => [l, l]), value: s.net, action: 'net' });

function guessRows(s, locked = false) {
  return L.LETTERS.map((l) => `<div class="gr-guess">${locked ? `<span><strong>${l}</strong>: ${s.guesses[l] ? L.RULES[s.guesses[l]].short : '–'}</span>`
    : segmented({ label: `Network ${l}`, options: L.RULE_KEYS.map((r) => [`${l}:${r}`, L.RULES[r].short]), value: s.guesses[l] ? `${l}:${s.guesses[l]}` : '', action: 'assign' })}</div>`).join('');
}

/** A small bar chart of the degree distribution. Own SVG. */
function degreeChart(rule, { small = false } = {}) {
  const counts = FP[rule].counts;
  const W = small ? 110 : 330, H = small ? 70 : 130, x0 = 8, x1 = W - 6, base = H - (small ? 16 : 26);
  const step = (x1 - x0) / (MAXDEG + 1);
  const top = 9; // the most people with one degree is 8: leave room for the count above the bar
  const bars = [];
  for (let k = 0; k <= MAXDEG; k++) {
    const c = counts[k] ?? 0;
    const x = x0 + k * step;
    if (c) bars.push(`<rect class="gr-bar" x="${x + 1}" y="${base - (c / top) * (base - 6)}" width="${step - 2}" height="${(c / top) * (base - 6)}"><title>${plural(c, 'person', 'people')} with ${plural(k, 'tie')}</title></rect>`);
    if (!small && c) bars.push(`<text class="gr-tick" x="${x + step / 2}" y="${base - (c / top) * (base - 6) - 3}">${c}</text>`);
    if (!small || k % 5 === 0) bars.push(`<text class="gr-tick" x="${x + step / 2}" y="${base + (small ? 11 : 14)}">${k}</text>`);
  }
  const caption = `${list(counts.map((c, k) => (c ? `${c} with ${k}` : '')).filter(Boolean))} ties`;
  return `<svg class="gr-chart${small ? ' gr-small' : ''}" viewBox="0 0 ${W} ${H}" role="img" aria-label="Degree distribution: ${caption}.">
    <line class="gr-axis" x1="${x0}" x2="${x1}" y1="${base}" y2="${base}"/>${bars.join('')}
    ${small ? '' : `<text class="gr-tick" x="${W / 2}" y="${H - 2}">number of ties a person has</text>`}</svg>`;
}

function printsTable() {
  return table(['', 'Most ties', 'Friends of friends tied', 'Steps between two people'],
    L.LETTERS.map((l) => {
      const f = FP[ruleOf(l)];
      return [`Network ${l}`, `${f.max}`, f2(f.clustering), f2(f.avgPath)];
    }), 'Fingerprints');
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'guess' || s.stage === 'prints') {
    parts.push(brief({
      title: s.stage === 'guess' ? 'How did it grow?' : 'Fingerprints',
      text: s.stage === 'guess'
        ? `<p>Three networks, A, B and C, each with 16 people and about 30 ties (${list(L.LETTERS.map((l) => `${l}: ${FP[ruleOf(l)].ties}`))}). Each grew by a different rule:</p>
          <dl class="gr-rules">${L.RULE_KEYS.map((r) => `<dt>${L.RULES[r].short}</dt><dd>${L.RULES[r].text}</dd>`).join('')}</dl>`
        : '<p>Three numbers for each network. The number on a person is how many ties they have; bigger people have more. Change your guesses below if you like, then press “Reveal the rules”.</p>',
      goal: s.stage === 'guess' ? 'Which rule made which network?' : 'Do the fingerprints change your mind?',
    }));
    parts.push(card(netSwitch(s)));
    if (s.stage === 'prints') {
      parts.push(card(`<h3>Network ${s.net}: who has how many ties</h3>${degreeChart(ruleOf(s.net))}
        <div class="gr-minis">${L.LETTERS.map((l) => `<figure><figcaption>${l}</figcaption>${degreeChart(ruleOf(l), { small: true })}</figure>`).join('')}</div>
        ${printsTable()}
        <dl class="defs small"><dt>Most ties</dt><dd>The largest number of ties one person has. Is there a hub?</dd>
          <dt>Friends of friends tied</dt><dd>Take a person and two of their contacts: how often are those two tied as well (a closed triangle)? 0 means never, 1 means always.</dd>
          <dt>Steps between two people</dt><dd>On average, the fewest ties you need to get from one person to another.</dd></dl>`));
    }
    parts.push(card(`<h3>${s.stage === 'guess' ? 'Your guess' : 'Your guess (change it if you like)'}</h3>${guessRows(s)}
      ${s.stage === 'guess'
        ? `${L.allGuessed(s) ? '' : '<p class="muted small">Switch between the networks with “Show network” above. Hover over or Tab to a person to see their ties. Then choose one rule per network (each rule once) and press “Check the fingerprints”.</p>'}${button('Check the fingerprints', 'toPrints', { primary: true, disabled: !L.allGuessed(s) })}`
        : button('Reveal the rules', 'reveal', { primary: true, disabled: !L.allGuessed(s) })}`));
    return parts.join('');
  }

  if (s.stage === 'reveal') {
    const n1 = L.right(s.firstGuesses), n2 = L.right(s.guesses);
    parts.push(`<div class="card brief"><h2 tabindex="-1">The rules</h2>
      ${L.LETTERS.map((l) => `<p>${s.guesses[l] === ruleOf(l) ? '<span class="gr-ok" aria-label="right">✓</span>' : '<span class="gr-miss" aria-label="wrong">✗</span>'} <strong>Network ${l}</strong> grew by <strong>${L.RULES[ruleOf(l)].short}</strong>${s.guesses[l] === ruleOf(l) ? '' : ` (you said ${L.RULES[s.guesses[l]].short})`}.</p>`).join('')}</div>`);
    parts.push(result(`<p><strong>${n2} of 3 right</strong>${n1 !== n2 ? ` after the fingerprints (${n1} of 3 before)` : ''}.</p>
      <p>The hub gives away “${L.RULES.pref.short}”: one person has ${FP.pref.max} ties. The ring keeps friends of friends together (${f2(FP.smallworld.clustering)} against ${f2(FP.random.clustering)} by chance). Steps between two people do not settle it here: with only 16 people, all three are about 2 steps across. What shortcuts do is make the ring’s paths shorter; watch network C below.</p>`, n2 === 3 ? true : null));
    const rule = ruleOf(s.net);
    const steps = L.replay(rule);
    const st = s.step[s.net] ?? steps.length - 1;
    parts.push(card(`<h3>Watch network ${s.net} grow: ${L.RULES[rule].short}</h3>${netSwitch(s)}
      ${stepper({ step: st, last: steps.length - 1, label: 'Step', playing: ui.playing })}
      <p class="newly">${esc(steps[st].label)}</p>
      <p class="small muted">${plural(steps[st].present.length, 'person', 'people')}, ${plural(steps[st].edges.length, 'tie')}. ${rule === 'smallworld' && st === 2 ? `The ring alone: friends of friends tied ${f2(LATTICE_CLUST)}, ${f2(LATTICE_PATH)} steps between two people. Watch the steps drop as shortcuts appear.` : ''}${rule === 'smallworld' && st === steps.length - 1 ? `After ${L.FROZEN.smallworld.rewires.length} shortcuts: friends of friends still ${f2(FP.smallworld.clustering)}, but only ${f2(FP.smallworld.avgPath)} steps (the ring alone: ${f2(LATTICE_PATH)}).` : ''}</p>
      ${segmented({ label: 'Arrange', options: [['spring', 'Spread out'], ['circle', rule === 'pref' ? 'Circle, in order of arrival' : rule === 'smallworld' ? 'Circle, as the ring' : 'Circle']], value: s.layout, action: 'layout' })}`));
    parts.push(card(button('Next: name the rules →', 'toName', { primary: true }), 'explain'));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Three generators</h2>
    <p>With 16 people the pictures look alike. The fingerprints tell the rules apart: hubs for “${L.RULES.pref.short}”, closed triangles for “${L.RULES.smallworld.short}”, neither for “${L.RULES.random.short}”.</p></div>`);
  parts.push(card(netSwitch(s)));
  parts.push(nameIt('What you just saw', '', [
    { term: L.RULES.random.name, text: `Every pair has the same chance of a tie. Degrees bunch around the average (here ${FP.random.min} to ${FP.random.max}); few triangles. <code>nwrandom</code>.` },
    { term: L.RULES.smallworld.name, text: `A ring lattice with a few ties rewired at random. Keeps the ring’s triangles but a few shortcuts make paths short: “six degrees of separation”. <code>nwsmall</code>.` },
    { term: L.RULES.pref.name, text: `Newcomers prefer people with many ties, so the rich get richer: early arrivals become hubs (person ${FP.pref.hubs.join(', ')} has ${FP.pref.max} ties) and ${FP.pref.counts[FP.pref.min]} of the 16 keep only ${FP.pref.min}. <code>nwpref</code>.` },
    { term: 'Degree distribution', text: 'How many people have 1, 2, 3, … ties. A long tail means hubs. <code>nwdegree</code>.' },
    { term: 'Clustering coefficient', text: 'The share of pairs with a contact in common who are tied themselves (“friends of friends tied”). <code>nwclustering</code>.' },
    { term: 'Average path length', text: 'The mean number of steps between two people. <code>nwgeodesic</code>.' },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'growing.do',
    files: [
      { name: 'growing_random.csv', desc: `network A, ${L.RULES.random.short}: ${FP.random.ties} ties and the step each was added` },
      { name: 'growing_smallworld.csv', desc: `network C, ${L.RULES.smallworld.short}: ${FP.smallworld.ties} ties` },
      { name: 'growing_pref.csv', desc: `network B, ${L.RULES.pref.short}: ${FP.pref.ties} ties` },
      { name: 'growing.do', desc: 'imports the three networks, compares degrees, clustering and path length, then grows new ones' },
    ],
    code: `nwfromedge from_id to_id, name(pref) undirected keeporiginal
nwdegree pref, generate(degree_pref)
nwclustering pref
nwgeodesic pref
nwrandom 16, density(.25) undirected name(new_random)
nwsmall 16, k(2) prob(.15) undirected name(new_small)
nwpref 16, m0(3) m(2) undirected name(new_pref)`,
    log: ui.text('data/growing_output.log'),
    browser: table(['', 'Ties', 'Most ties', 'Clustering (global)', 'Average path length'],
      L.RULE_KEYS.map((r) => [L.RULES[r].short, FP[r].ties, FP[r].max, FP[r].clustering.toFixed(3), FP[r].avgPath.toFixed(3)]),
      'Computed in the browser for the three frozen networks: nwclustering r(cluster_global) and nwgeodesic r(avgpath). New networks from nwrandom, nwsmall and nwpref are random, so their values differ every run.'),
    followUp: `<p>Predict first: if you grow a “${L.RULES.pref.short}” network of 200 people (<code>nwpref 200, undirected</code>), how many ties will its biggest hub have: about 10, 30 or 100? Then run it and check with <code>nwdegree</code>.</p>`,
    tutorials: [
      { n: 7, text: 'Tutorial 7: Generating networks', note: 'nwrandom, nwsmall, nwpref, nwlattice' },
      { n: 7, anchor: 'random-networks-with-given-degrees', text: 'Tutorial 7: Random networks with given degrees', note: 'keep the degrees, randomize the rest' },
      { n: 19, anchor: 'is-a-statistic-unusual-for-this-size-and-density-nwcug', text: 'Tutorial 19: Is a statistic unusual for its size and density?', note: 'random networks as a baseline' },
    ],
  }));
  return parts.join('');
}

function inspector(s, id) {
  const step = curStep(s);
  const edges = step ? step.edges : L.edgesOf(ruleOf(s.net));
  if (step && !step.present.includes(id)) return '';
  const nb = edges.filter(([a, b]) => a === id || b === id).map(([a, b]) => (a === id ? b : a)).sort((a, b) => a - b);
  return `<div class="card inspect"><h3>Person ${id} <span class="soc-name">network ${s.net}</span></h3>
    <p><strong>${plural(nb.length, 'tie')}</strong>${nb.length ? `: ${list(nb.map(String))}` : ''}</p></div>`;
}

createExercise({
  slug: 'growing',
  board: { nodes, edges: L.edgesOf('random'), title: 'A network of 16 people' },
  legend: [
    { html: '<span class="lg lg-informed" aria-hidden="true">4</span> Number of ties (after your guess)' },
    { html: '<svg class="gr-lg" viewBox="0 0 40 12" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge edge-new"/></svg> New in this step' },
    { html: '<svg class="gr-lg" viewBox="0 0 40 12" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge gr-dropped"/></svg> ✕ Tie moved away' },
    { html: '<span class="lg lg-new" aria-hidden="true">NEW</span> Newcomer' },
  ],
  legendNote: 'Numbers under the people are only labels. Bigger people have more ties.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  actions: {
    net: (s, { arg }) => ({ state: { ...s, net: arg }, say: `Network ${arg}.` }),
    assign: (s, { arg }) => {
      const [l, r] = arg.split(':');
      return { state: L.assign(s, l, r), say: `Network ${l}: ${L.RULES[r].short}.` };
    },
    toPrints: (s) => ({ state: L.toPrints(s), say: 'Fingerprints of the three networks.', focus: 'heading' }),
    reveal: (s) => ({ state: L.reveal(s), say: `${L.right(s.guesses)} of 3 right.`, focus: 'heading' }),
    step: (s, { arg }) => {
      const next = L.stepTo(s, s.net, Number(arg));
      const st = L.replay(ruleOf(s.net))[next.step[s.net]];
      return { state: next, say: `Step ${next.step[s.net]}: ${st.label}` };
    },
    'step-play': (s, _p, ui) => {
      const last = L.replay(ruleOf(s.net)).length - 1;
      const cur = s.step[s.net] ?? last;
      ui.play('step', cur >= last ? 0 : cur, last, 900);
      return undefined;
    },
    layout: (s, { arg }) => ({ state: { ...s, layout: arg }, say: arg === 'circle' ? 'Arranged in a circle.' : 'Spread out.' }),
    toName: (s) => ({ state: { ...s, stage: 'name', step: { A: null, B: null, C: null } }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
