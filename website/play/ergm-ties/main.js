// What makes a tie likely? Change statistics of an ERGM. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import { neighbours, edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const pairName = (c) => `${nm(c.a)}–${nm(c.b)}`;
const course = (id) => L.GROUPS[L.groupOf(id)].name;
const fmt = (x, d = 2) => (Math.abs(x) < 5e-13 ? '0' : x.toFixed(d)).replace('-', '−');
const signed = (x, d = 2) => (x > 0 ? `+${fmt(x, d)}` : fmt(x, d));
const friendsOf = (a, b) => (L.degreeOf(a) === L.degreeOf(b) ? `${L.degreeOf(a)} friends each` : `${L.degreeOf(a)} and ${L.degreeOf(b)} friends`);
const pct = (p) => `${Math.round(100 * p)} in 100`;
const CHANGE = new Map(L.CANDIDATES.map((c) => [c.key, L.changeStats(L.GRAPH, c.a, c.b)]));
const FULL = L.rankCandidates();
const BEST = FULL[0];
const WORST = FULL.at(-1);
const T = L.EXAMPLE_THETA;
const MAXDEG = Math.max(...L.NODES.map((n) => L.degreeOf(n.id)));
// Why the guess was right or wrong, for each pair.
const WHY = {
  A: 'Ben and Hugo are popular, but this model has no part for popularity. They are in different courses and have no friend in common, so their tie adds nothing but a tie.',
  B: 'Jack and Lena have one friend in common (Milo), so they would close a triangle. But they are in different courses, and that costs them the same-course points.',
  C: 'Kai and Nora have few friends, but they are in the same course and have two friends in common (Lena and Milo). Both count.',
  D: 'A close second: Ada and Eva are in the same course and share one friend (Ben). Kai and Nora share two, so they close more triangles.',
};
const MODEL_LABEL = { edges: 'Ties only', match: '+ same course', closure: '+ triangles', full: 'All three' };

function candidateLine(c) {
  return `<strong>${c.key}</strong>: ${pairName(c)} <span class="muted small">(${course(c.a)}${course(c.a) === course(c.b) ? ' both' : ` and ${course(c.b)}`}; ${friendsOf(c.a, c.b)})</span>`;
}

function view(s) {
  const v = { rings: new Map(), edgeClass: new Map(), tags: new Map(), badges: new Map(), sub: new Map(),
    description: `${L.NODES.length} students in three courses, ${L.EDGES.length} friendships. Dashed lines A to D: four pairs who are not friends yet.` };
  for (const n of L.NODES) v.sub.set(n.id, plural(L.degreeOf(n.id), 'friend'));
  const rank = s.stage === 'see' || s.stage === 'name' || s.stage === 'stata' ? L.rankCandidates(T, L.MODELS[s.model]) : null;
  v.extra = L.CANDIDATES.map((c) => {
    const r = rank?.find((x) => x.key === c.key);
    return { a: c.a, b: c.b, cls: s.current === c.key || (rank && r.key === rank[0].key && s.stage !== 'see') ? 'edge-hot' : 'edge-preview',
      label: r ? `${c.key}: ${Math.round(100 * r.p)}%` : c.key };
  });
  const cur = s.current && L.candidate(s.current);
  if (cur && (s.stage === 'try' || s.stage === 'see')) {
    v.rings.set(cur.a, 'selected');
    v.rings.set(cur.b, 'selected');
    for (const k of CHANGE.get(cur.key).shared) {
      v.rings.set(k, 'path');
      v.badges.set(k, { text: '△', kind: 'ok' });
      v.edgeClass.set(edgeKey(k, cur.a), 'edge-pos');
      v.edgeClass.set(edgeKey(k, cur.b), 'edge-pos');
    }
  }
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'see') return 3;
  if (s.stage === 'try') return 2;
  return s.guess ? 1 : 0;
}

/** The "what would it add" card for one candidate tie. */
function addCard(c, terms = L.MODELS.full) {
  const ch = CHANGE.get(c.key);
  const lo = L.logOdds(ch, T, terms);
  const same = ch.nodematch === 1;
  const rows = [
    ['One more tie', '+1', fmt(T.edges, 1), signed(T.edges * ch.edges)],
    [`Closes ${plural(ch.shared.length, 'triangle')}${ch.shared.length ? ` (with ${list(ch.shared.map(nm))})` : ''}`, signed(ch.gwesp), signed(T.gwesp, 1), signed(T.gwesp * ch.gwesp)],
    [same ? `Same course (${course(c.a)})` : 'Same course? No', same ? '+1' : '0', signed(T.nodematch, 1), signed(T.nodematch * ch.nodematch)],
  ].filter((_, i) => terms.includes(['edges', 'gwesp', 'nodematch'][i]));
  return `<h3>Tie ${c.key}: ${pairName(c)}</h3>
    ${table(['What the tie would add', 'Change', 'Weight', 'Points'], rows)}
    <p class="count"><span class="big">${signed(lo)}</span> points · a chance of about <strong>${pct(L.prob(lo))}</strong></p>
    <p class="small muted">${ch.shared.length ? `The triangle number is not just a count: the first shared friend adds most, and the ties to the shared friends gain too.` : 'No shared friend, so no triangle is closed.'} ${nm(c.a)} and ${nm(c.b)} have ${friendsOf(c.a, c.b)}; that does not appear in the table.</p>`;
}

function chooser(s) {
  return `<div class="seg" role="group" aria-label="Pairs to look at"><span>Look at</span>${L.CANDIDATES.map((c) =>
    `<button data-action="look" data-arg="${c.key}" data-key="look-${c.key}" aria-pressed="${s.current === c.key}">${c.key}${s.tried.includes(c.key) && s.current !== c.key ? ' ✓' : ''}</button>`).join('')}</div>`;
}

function panel(s) {
  const parts = [];
  if (s.stage === 'question') {
    parts.push(brief({
      title: 'What makes a tie likely?',
      text: `<p>Fifteen first-year students share a hall. They study Maths, History or Biology (colour and shape). Lines are friendships; under each name is how many friends that student has.</p>
        <p>Four pairs, A to D (dashed), are not friends yet.</p>`,
      goal: 'Which of the four pairs is most likely to become friends?',
    }));
    parts.push(card('<p class="small">Go with your instinct: popular students? the same course? a friend in common? Pick A, B, C or D below, then press “Look at the four ties”.</p>'));
    parts.push(card(`${choice({ legend: 'Your guess', name: 'g', action: 'guess', value: s.guess, options: L.CANDIDATES.map((c) => [c.key, candidateLine(c)]) })}
      ${button('Look at the four ties →', 'start', { primary: true, disabled: !s.guess })}`));
    return parts.join('');
  }
  if (s.stage === 'try') {
    parts.push(brief({
      title: 'What would each tie add?',
      text: `<p>A model of this network gives every possible tie points for what it would <em>add</em> to the network: one more tie (a cost: most pairs are not friends), the triangles it would close, and whether it stays inside a course. More points, more likely.</p>
        <p class="small">In the table, <strong>Change</strong> is what the tie adds, <strong>Weight</strong> is how much the model cares about it, and <strong>Points</strong> = Change × Weight. The points add up to a chance: 0 points is 50 in 100; above 0 is more likely than not, below 0 less likely.</p>
        <p class="small muted">The weights are example values. In Stata they are estimated from the network.</p>`,
      goal: 'Look at all four ties: click a letter (A to D) below, or one of the two students on the board. A ✓ marks the ones you have seen.',
    }));
    parts.push(card(chooser(s) + (s.current ? addCard(L.candidate(s.current)) : '<p class="muted">Choose a tie to look at.</p>')));
    const left = L.CANDIDATES.filter((c) => !s.tried.includes(c.key)).map((c) => c.key);
    parts.push(card(left.length ? `<p class="muted">Still to look at: ${list(left)}.</p>`
      : `<p>You have seen all four.</p>${button('Compare the four →', 'see', { primary: true })}`));
    return parts.join('');
  }
  if (s.stage === 'see') {
    const terms = L.MODELS[s.model];
    const rank = L.rankCandidates(T, terms);
    const right = s.guess === BEST.key;
    const guessed = L.candidate(s.guess);
    parts.push(`<div class="card brief"><h2 tabindex="-1">The four ties compared</h2>
      <p>Points and chance of each tie, given all the other ties of the network.</p></div>`);
    parts.push(card(result(`<p class="pred">You guessed <strong>${s.guess}: ${pairName(guessed)}</strong>. ${right ? 'Right.' : 'Not quite.'}</p>
      <p><strong>Most likely: ${BEST.key}, ${pairName(BEST)}</strong> (${pct(BEST.p)}): same course and ${plural(BEST.change.shared.length, 'shared friend')}, although they have only ${friendsOf(BEST.a, BEST.b)}.
      <strong>Least likely: ${WORST.key}, ${pairName(WORST)}</strong> (${pct(WORST.p)}), the most popular students of ${course(WORST.a)} and ${course(WORST.b)}: their tie would add one tie and nothing else.</p>
      <p>${WHY[s.guess]}</p>`, right)));
    parts.push(card(`<div class="seg" role="radiogroup" aria-label="Which parts count"><span>Count</span>${Object.keys(L.MODELS).map((m) =>
      `<button role="radio" aria-checked="${s.model === m}" data-action="model" data-arg="${m}" data-key="model-${m}">${MODEL_LABEL[m]}</button>`).join('')}</div>
      ${table(['Tie', 'Same course', 'Shared friends', 'Points', 'Chance'], rank.map((r) => [`${r.key}: ${pairName(r)}`, r.change.nodematch ? 'yes' : 'no', r.change.shared.length, signed(r.lo), pct(r.p)]),
        `Counting: ${MODEL_LABEL[s.model].replace('+ ', 'ties + ').toLowerCase()} (example weights)`)}
      <p>${modelNote(s.model, rank)}</p>`));
    parts.push(card(`<p>Click the four switches above (“Ties only” to “All three”) and watch the ranking change. With “Ties only” all four pairs are equally likely. This model has no part for popularity, so how many friends a student has never counts.</p>
      ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Exponential random graph models</h2>
    <p>The chance of a tie depends on what the tie would add to the network.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>${pairName(BEST)} are the quietest pair but would close ${BEST.change.shared.length} triangles inside one course. ${pairName(WORST)} have the most friends of their courses, but this model has no part for popularity: their tie only adds a tie.</p>`, [
    { term: 'ERGM', text: 'An <em>exponential random graph model</em> gives the whole network a probability from a few counts (statistics): ties, triangles, ties inside groups. Each count has a weight, the <em>coefficient</em>.' },
    { term: 'Change statistic', text: 'What one tie would add to each count: always +1 tie; a closure count for the triangles it closes; +1 for a tie inside a course. The table showed these.' },
    { term: 'Conditional log-odds', text: 'The “points”: the sum of coefficient × change statistic. It gives the chance of a tie <em>given all other ties</em>, like a logit.' },
    { term: 'Terms in nwergm', text: '<code>edges</code> (ties), <code>gwesp(.5)</code> (closure: geometrically weighted shared partners; each further shared friend adds less), <code>nodematch(course)</code> (same course). A term for popularity would be <code>gwdegree()</code>.' },
    { term: 'What the model adds', text: 'Here the weights were given. An ERGM <em>estimates</em> them so that the observed network is typical of the model. Because one tie changes what other ties would add, nwergm simulates networks (MCMC) to do this.' },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const m1 = L.mple(L.GRAPH, L.MODELS.match);
  parts.push(card(`<h3>Reading the Stata output</h3>
    <p>Stata estimates the weights instead of using the example ones: edges −3.38, same course 2.86, closure (gwesp) 0.59. The order of the four pairs is the same: C (77 in 100), D (63), B (7), A (3).</p>
    <p>But look at the closure line: its p-value is 0.15 and its 95% interval runs from below 0 to above 1. With only 15 students, the data cannot tell for sure whether closing triangles matters beyond being in the same course. The same-course weight is clearly positive (p &lt; 0.001).</p>`, 'explain'));
  parts.push(stataCard({
    doFile: 'ergm-ties.do',
    files: [
      { name: 'ergm_ties_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by student id` },
      { name: 'ergm_ties_nodes.csv', desc: `${L.NODES.length} students: id, name, course` },
      { name: 'ergm-ties.do', desc: 'imports the network, fits the ERGM and gives the chance of the four ties' },
    ],
    code: `nwfromedge from_id to_id, name(hall) undirected keeporiginal
nwergm hall, edges nodematch(course)
nwergm hall, edges gwesp(.5) nodematch(course) seed(2026)
predict, matrix(P)
display P[11,14]    // tie C: Kai-Nora`,
    log: ui.text('data/ergm-ties_output.log'),
    browser: table(['Tie', 'Ties', 'Closure: gwesp(.5)', 'Same course', 'Points (example weights)'],
      FULL.map((r) => [`${r.key}: ${pairName(r)}`, '+1', fmt(r.change.gwesp, 3), r.change.nodematch, signed(r.lo)]),
      `Change statistics computed in the browser; Stata's predict gives the points with the estimated weights. Without triangles (edges and nodematch only) the model is a logit, and the browser gets edges ${fmt(m1.edges, 3)} and nodematch ${fmt(m1.nodematch, 3)}.`),
    followUp: `<p>Before running it, predict: if Jack and Lena became friends (add the row <code>10,12,Jack,Lena</code> to the edge list), would a tie Hugo–Lena become more or less likely? Count the triangles it would close, then rerun and compare <code>P[8,12]</code>.</p>`,
    tutorials: [],
  }).replace('</section>', `<h4>Read on</h4><ul>
      <li><a href="https://nwcommands.org/nwergm/tutorial-1-first-ergm/#triadic-closure-and-mcmc-estimation" target="_blank" rel="noopener">nwergm Tutorial 1: A first ERGM</a> <span class="muted small">gwesp and MCMC estimation</span></li>
      <li><a href="https://nwcommands.org/nwergm/tutorial-2-terms/" target="_blank" rel="noopener">nwergm Tutorial 2: Terms</a> <span class="muted small">nodematch, gwdegree and more</span></li>
      <li><a href="https://nwcommands.org/tutorials/13-triads-motifs/" target="_blank" rel="noopener">Tutorial 13: Triads, dyads and motifs</a> <span class="muted small">counting triangles</span></li>
    </ul></section>`));
  return parts.join('');
}

function modelNote(model, rank) {
  if (model === 'edges') return `Every tie adds just one tie, so all four have the same chance, ${pct(rank[0].p)}.`;
  if (model === 'match') return `Only the course counts: ${list(rank.filter((r) => r.change.nodematch).map((r) => r.key))} share a course and tie for first place.`;
  if (model === 'closure') return `Only triangles count: ${rank[0].key} closes the most.`;
  return `Course and triangles together: ${rank[0].key} has both, ${rank.at(-1).key} has neither.`;
}

function inspector(s, id) {
  const n = L.NODES.find((x) => x.id === id);
  const nb = neighbours(L.GRAPH, id);
  const cands = L.CANDIDATES.filter((c) => c.a === id || c.b === id);
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>${L.degreeOf(id) === MAXDEG ? ' (the most in the hall)' : ''}: ${list(nb.map(nm))}</p>
    ${cands.length ? `<p>In ${cands.length === 1 ? 'pair' : 'pairs'} ${list(cands.map((c) => c.key))}.</p>` : ''}</div>`;
}

let ui;
createExercise({
  slug: 'ergm-ties',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'Hall of 15 students' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<svg class="icon" viewBox="0 0 40 12" style="width:2.2em" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge edge-preview"/></svg> Not friends yet (A–D)' },
    { html: '<span class="lg badge-tri" aria-hidden="true" style="background:var(--ok);color:#fff">△</span> Shared friend: a triangle would close' },
  ],
  legendNote: 'The number under a name is how many friends that student has.',
  init: L.initialState,
  phase,
  view,
  panel: (s, u) => { ui = u; return panel(s); },
  inspector,
  onNode: (s, id) => {
    if (s.stage !== 'try' && s.stage !== 'see') return s;
    const key = L.candidateOfNode(s, id);
    if (!key) return { state: s, say: `${L.nameOf(id)} is not in one of the four pairs.` };
    return { state: L.tryCandidate(s, key), say: sayCandidate(key) };
  },
  actions: {
    guess: (s, { value }) => ({ state: L.setGuess(s, value), say: `You guessed ${value}.` }),
    start: (s) => ({ state: L.startTry(s), focus: 'heading' }),
    look: (s, { arg }) => ({ state: L.tryCandidate(s, arg), say: sayCandidate(arg) }),
    see: (s) => ({ state: L.toSee(s), say: `Most likely: ${BEST.key}. Least likely: ${WORST.key}.`, focus: 'heading' }),
    model: (s, { arg }) => {
      const r = L.rankCandidates(T, L.MODELS[arg]);
      return { state: L.setModel(s, arg), say: `${MODEL_LABEL[arg]}. ${r.map((x) => `${x.key} ${Math.round(100 * x.p)} percent`).join(', ')}.` };
    },
    toName: (s) => ({ state: { ...s, stage: 'name', current: null, model: 'full' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});

function sayCandidate(key) {
  const c = L.candidate(key), ch = CHANGE.get(key);
  const lo = L.logOdds(ch);
  return `Tie ${key}, ${L.nameOf(c.a)} and ${L.nameOf(c.b)}: ${ch.nodematch ? 'same course' : 'different courses'}, ${ch.shared.length} shared friends. ${fmt(lo)} points, about ${Math.round(100 * L.prob(lo))} in 100.`;
}
