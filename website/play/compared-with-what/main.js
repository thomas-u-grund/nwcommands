// Compared with what? A conditional uniform graph (CUG) test, by hand. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table, segmented } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const num = (n) => n.toLocaleString('en-GB');
const pct = (x) => (x > 0 && x < 0.01 ? `${(x * 100).toFixed(1)}%` : `${Math.round(x * 100)}%`);
const OBS = { friends: L.triangles(L.NETS.friends.edges).length, lunch: L.triangles(L.NETS.lunch.edges).length };
const TOP = { friends: L.compare('friends', L.draws('friends', L.DRAWS)).max, lunch: L.compare('lunch', L.draws('lunch', L.DRAWS)).max };

const netOf = (s) => (s.stage === 'friends' || s.stage === 'lunch' ? s.stage : s.pick);
const nodes = L.IDS.map((id) => ({ id, name: L.nameOf(id), ...L.NETS.friends.pos[id] }));

/** The edges the board shows now: the real ones or a random draw. */
function current(s) {
  const net = netOf(s);
  const st = s.nets[net];
  const live = s.stage === net && st.shown != null;
  const edges = live ? L.draws(net, st.shown + 1)[st.shown].edges : L.NETS[net].edges;
  return { net, edges, drawNo: live ? st.shown : null };
}

/** Distance from point p to the segment a-b. */
function segDist(p, a, b) {
  const dx = b.x - a.x, dy = b.y - a.y, len2 = dx * dx + dy * dy;
  const t = Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2));
  return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
}

function view(s) {
  const { net, edges, drawNo } = current(s);
  const pos = L.NETS[net].pos;
  const tris = L.triangles(edges);
  const hot = new Set(tris.flatMap(([a, b, c]) => [edgeKey(a, b), edgeKey(b, c), edgeKey(a, c)]));
  const inTri = new Map();
  for (const t of tris) for (const id of t) inTri.set(id, (inTri.get(id) ?? 0) + 1);
  // A random tie may pass right through a third person: draw such ties as curves around them.
  const straight = [], extra = [];
  for (const [a, b] of edges) {
    const near = L.IDS.some((id) => id !== a && id !== b && segDist(pos[id], pos[a], pos[b]) < 34);
    if (near) extra.push({ a, b, cls: hot.has(edgeKey(a, b)) ? 'edge-hot' : 'cw-plain' });
    else straight.push([a, b]);
  }
  return {
    positions: new Map(L.IDS.map((id) => [id, pos[id]])),
    edges: straight,
    extra,
    edgeClass: new Map([...hot].map((k) => [k, 'edge-hot'])),
    badges: new Map([...inTri].map(([id, k]) => [id, { text: String(k), kind: 'ink' }])),
    description: `${drawNo != null ? `Random network ${drawNo + 1}` : L.NETS[net].title}: ${L.N} students, ${edges.length} ties, ${tris.length} triangles.`,
  };
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  const st = s.nets[s.stage];
  if (L.done(s, s.stage)) return 3;
  if (st.n) return 2;
  return st.guess ? 1 : s.stage === 'lunch' ? 1 : 0;
}

/** A histogram of triangle counts in the random networks, with the real count marked. Own SVG. */
function histogram(net, ds) {
  const obs = OBS[net];
  const top = Math.max(obs, TOP[net]) + 1;
  const counts = new Array(top + 1).fill(0);
  for (const d of ds) counts[d.t] += 1;
  const W = 340, H = 150, x0 = 16, x1 = W - 10, base = 112;
  const max = Math.max(1, ...counts);
  const step = (x1 - x0) / (top + 1);
  const X = (t) => x0 + (t + 0.5) * step;
  const bars = counts.map((c, t) => {
    if (!c) return '';
    const h = Math.max(2, (c / max) * 90);
    return `<rect class="${t >= obs ? 'cw-bar cw-hi' : 'cw-bar'}" x="${X(t) - step / 2 + 1}" y="${base - h}" width="${step - 2}" height="${h}"><title>${t} triangles: ${c} networks</title></rect>`;
  }).join('');
  const every = top > 14 ? 4 : 2;
  const ticks = counts.map((_, t) => (t % every ? '' : `<line x1="${X(t)}" x2="${X(t)}" y1="${base}" y2="${base + 4}" class="cw-axis"/><text x="${X(t)}" y="${base + 17}" class="cw-tick">${t}</text>`)).join('');
  const ox = X(obs) - step / 2;
  const c = L.compare(net, ds);
  const right = obs > top * 0.6;
  return `<figure class="cw-histo"><svg viewBox="0 0 ${W} ${H}" role="img" aria-label="Histogram of triangles in ${ds.length} random networks: ${c.atLeast} have ${obs} or more. The real network is marked.">
      ${bars}<line x1="${x0}" x2="${x1}" y1="${base}" y2="${base}" class="cw-axis"/>${ticks}
      <line x1="${ox}" x2="${ox}" y1="12" y2="${base}" class="cw-obs"/>
      <text x="${ox + (right ? -5 : 5)}" y="22" class="cw-obs-label" text-anchor="${right ? 'end' : 'start'}">real: ${obs}</text>
      <text x="${W / 2}" y="${H - 4}" class="cw-tick">triangles in a random network</text>
    </svg>
    <figcaption class="small muted">${plural(ds.length, 'random network')}. Each bar: how many random networks had that number of triangles. <span class="cw-key" aria-hidden="true"></span> dark bars: ${obs} triangles or more.</figcaption></figure>`;
}

function drawCard(s, net) {
  const st = s.nets[net];
  const m = L.NETS[net].edges.length;
  const ds = L.draws(net, st.n);
  const atMax = st.n >= L.DRAWS;
  const buttons = `<div class="cw-buttons">${button('Draw one', 'draw', { arg: 1, primary: st.n === 0, disabled: atMax })}${button(st.n < 100 ? 'Draw to 100' : '100 more', 'draw', { arg: 100, disabled: atMax })}${st.n >= 100 ? button(`Draw to ${num(L.DRAWS)}`, 'draw', { arg: L.DRAWS, disabled: atMax }) : ''}</div>`;
  let cur = '';
  if (st.shown != null) {
    const d = ds[st.shown];
    cur = `<p class="newly">Random network ${num(st.shown + 1)}: <strong>${plural(d.t, 'triangle')}</strong> (the real one: ${OBS[net]}).</p>${button(`Show the real ${L.NETS[net].what}`, 'real')}`;
  } else if (st.n) cur = `<p class="newly">The board shows the real ${L.NETS[net].what}.</p>`;
  let out = '';
  if (st.n >= 100) {
    const c = L.compare(net, ds);
    const v = L.verdict(net, ds);
    const g = st.guess;
    out = result(`<p><strong>${num(c.atLeast)} of ${num(c.n)} random networks (${pct(c.share)})</strong> have ${OBS[net]} triangles or more. On average they have ${c.mean.toFixed(1)}.</p>
      <p>${v === 'fewer'
        ? `So ${OBS[net]} is a lot for ${L.N} people and ${m} ties: chance alone rarely closes that many triangles. A likely reason: friends of friends tend to become friends.`
        : `So ${OBS[net]} is not a lot for ${L.N} people and ${m} ties: with this many ties, chance alone usually closes more triangles than that.`}</p>
      ${c.atLeast === 0 ? `<p class="small">None so far does not mean never: draw more and a few will reach ${OBS[net]}. It is rare, not impossible.</p>` : ''}
      ${g ? `<p class="pred">You guessed “${L.guessText(g, OBS[net])}”. ${g === v ? 'Right.' : 'Not quite.'}</p>` : ''}`, g ? g === v : null);
  }
  return card(`<h3>Draw random networks</h3>
    <p>Each one has the same ${L.N} students and ${m} ties, but every pair of students is equally likely to get one.</p>
    ${st.n < 100 ? '<p class="muted small"><strong>Draw one</strong> puts a random network on the board: count its amber triangles. Then <strong>Draw to 100</strong> to see the pattern; the answer appears after 100.</p>' : ''}
    ${buttons}${cur}${st.n ? histogram(net, ds) : ''}${out}`);
}

function guessCard(s, net) {
  const st = s.nets[net];
  const m = L.NETS[net].edges.length;
  return card(`<h3>Your guess</h3>
    ${choice({ legend: `Scatter ${m} ties at random among the same ${L.N} students. How many triangles would you usually get?`, name: `g-${net}`, options: L.GUESSES.map(([k]) => [k, L.guessText(k, OBS[net])]), value: st.guess, action: 'guess', disabled: st.n > 0 })}
    ${st.guess ? '' : '<p class="muted small">Choose one to start drawing.</p>'}`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'friends') {
    parts.push(brief({
      title: 'Compared with what?',
      text: `<p>Fourteen students. Lines are the ${L.NETS.friends.edges.length} friendships among them. Thick amber lines make <strong>triangles</strong>: three students who are all friends with each other. The number on a student is how many triangles they are part of.</p>
        <p>There are <strong>${OBS.friends} triangles</strong>: 4 in each of the two foursomes where everybody is friends with everybody.</p>`,
      goal: `Is ${OBS.friends} triangles a lot?`,
    }));
    parts.push(guessCard(s, 'friends'));
    if (s.nets.friends.guess) parts.push(drawCard(s, 'friends'));
    if (L.done(s, 'friends')) parts.push(card(`<h3>Same count, different network</h3><p>The same students also have lunch together, more often and more widely. That network has ${OBS.lunch} triangles too.</p>${button('Next: the lunch network →', 'toLunch', { primary: true })}`, 'explain'));
    return parts.join('');
  }
  if (s.stage === 'lunch') {
    parts.push(brief({
      title: 'Lunch together',
      text: `<p>The same 14 students. Lines are who has lunch together: ${L.NETS.lunch.edges.length} ties, far more than the ${L.NETS.friends.edges.length} friendships. Again there are <strong>${OBS.lunch} triangles</strong>.</p>`,
      goal: `Is ${OBS.lunch} triangles a lot here?`,
    }));
    parts.push(guessCard(s, 'lunch'));
    if (s.nets.lunch.guess) parts.push(drawCard(s, 'lunch'));
    if (L.done(s, 'lunch')) parts.push(card(button('Next: what is going on? →', 'toName', { primary: true }), 'explain'));
    return parts.join('');
  }

  // name + stata
  const cf = L.compare('friends', L.draws('friends', L.DRAWS));
  const cl = L.compare('lunch', L.draws('lunch', L.DRAWS));
  const dens = (net) => L.density(net).toFixed(2);
  parts.push(`<div class="card brief"><h2 tabindex="-1">Compared with what?</h2>
    <p>${OBS.friends} triangles was a lot among ${L.NETS.friends.edges.length} friendships and not a lot among ${L.NETS.lunch.edges.length} lunch ties. A number means little until you compare it with what chance gives.</p></div>`);
  parts.push(card(segmented({ label: 'Board shows', options: [['friends', 'Friends'], ['lunch', 'Lunch']], value: s.pick, action: 'pick' })));
  parts.push(nameIt('What you just saw', `<p>More ties make more triangles by chance alone: random networks with ${L.NETS.friends.edges.length} ties average ${cf.mean.toFixed(1)} triangles, with ${L.NETS.lunch.edges.length} ties ${cl.mean.toFixed(1)}.</p>`, [
    { term: 'Density', text: `The share of possible ties that exist: ${L.NETS.friends.edges.length} of ${L.PAIRS} (${dens('friends')}) for friends, ${L.NETS.lunch.edges.length} of ${L.PAIRS} (${dens('lunch')}) for lunch.` },
    { term: 'Null model', text: 'The random networks you compare with. Here: the same number of people and of ties (so the same density), everything else left to chance.' },
    { term: 'CUG test', text: 'A <em>conditional uniform graph</em> test compares a network statistic with many such random networks. In Stata: <code>nwcug</code>.' },
    { term: 'p-value', text: `The share of random networks with at least as many triangles as the real one: ${pct(cf.share)} for friends (rare, so unusual), ${pct(cl.share)} for lunch (common, so ordinary). A common rule calls a value unusual when this share is below 5%.` },
    { term: 'Transitivity', text: `The same idea as a share: of all pairs of ties that share a person, how many are closed into a triangle. Friends ${L.transitivity(L.NETS.friends.edges).toFixed(2)}, lunch ${L.transitivity(L.NETS.lunch.edges).toFixed(2)}.` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const p1 = (c) => ((1 + c.atLeast) / (c.n + 1)).toFixed(3);
  parts.push(stataCard({
    doFile: 'compared-with-what.do',
    files: [
      { name: 'compared-with-what_friends.csv', desc: `${L.NETS.friends.edges.length} friendships, listed once, by student id` },
      { name: 'compared-with-what_lunch.csv', desc: `${L.NETS.lunch.edges.length} lunch ties, listed once, by student id` },
      { name: 'compared-with-what_nodes.csv', desc: `${L.N} students: id, name` },
      { name: 'compared-with-what.do', desc: 'imports both networks, counts their triangles and runs a CUG test against 1,000 random networks each' },
    ],
    code: `nwfromedge from_id to_id, name(friends) undirected keeporiginal
nwtriads friends
nwcug friends, stat(nwtriads) rname(_300) reps(1000) seed(2026)
nwcug lunch, stat(nwtriads) rname(_300) reps(1000) seed(2026)`,
    log: ui.text('data/compared-with-what_output.log'),
    browser: table(['', 'Ties', 'Triangles', 'Random: mean', 'Share with as many or more', 'With the observed as a draw'],
      [['Friends', L.NETS.friends.edges.length, OBS.friends, cf.mean.toFixed(2), `${cf.atLeast} of ${num(cf.n)}`, p1(cf)],
        ['Lunch', L.NETS.lunch.edges.length, OBS.lunch, cl.mean.toFixed(2), `${cl.atLeast} of ${num(cl.n)}`, p1(cl)]],
      `Computed in the browser. Stata’s <code>P >= obs</code> (r(p_greater)) counts the real network as one more draw, (1 + k) / (draws + 1), as in the last column. Its random networks differ from the browser’s, so expect close, not equal, values. Exact expected triangles: ${L.expectedTriangles(L.NETS.friends.edges.length).toFixed(2)} and ${L.expectedTriangles(L.NETS.lunch.edges.length).toFixed(2)}.`),
    followUp: `<p>Predict first: is the <em>transitivity</em> of the lunch network (${L.transitivity(L.NETS.lunch.edges).toFixed(2)}) unusually low for its density? Write down your guess, then run <code>nwcug lunch, stat(nwtriads) rname(transitivity) reps(1000) seed(2026)</code> and read the column <code>P &lt;= obs</code>.</p>`,
    tutorials: [
      { n: 19, anchor: 'is-a-statistic-unusual-for-this-size-and-density-nwcug', text: 'Tutorial 19: Is a statistic unusual for this size and density?', note: 'nwcug on the Florentine families' },
      { n: 19, anchor: 'holding-the-degrees-fixed', text: 'Tutorial 19: Holding the degrees fixed', note: 'a stricter null model' },
      { n: 13, text: 'Tutorial 13: Triads, dyads and motifs', note: 'nwtriads and the triad census' },
    ],
  }));
  return parts.join('');
}

function inspector(s, id) {
  const { edges } = current(s);
  const nb = edges.filter(([a, b]) => a === id || b === id).map(([a, b]) => (a === id ? b : a)).sort((a, b) => a - b);
  const tris = L.triangles(edges).filter((t) => t.includes(id));
  return `<div class="card inspect"><h3>${esc(L.nameOf(id))}</h3>
    <p><strong>${plural(nb.length, 'tie')}</strong>${nb.length ? `: ${list(nb.map((j) => esc(L.nameOf(j))))}` : ''}</p>
    <p>${tris.length ? `In ${plural(tris.length, 'triangle')}: ${tris.map((t) => t.filter((x) => x !== id).map((x) => esc(L.nameOf(x))).join(' + ')).join('; ')}.` : 'In no triangle.'}</p></div>`;
}

createExercise({
  slug: 'compared-with-what',
  board: { nodes, edges: L.NETS.friends.edges, title: 'Fourteen students' },
  legend: [
    { html: '<svg class="cw-lg" viewBox="0 0 40 12" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge edge-hot"/></svg> Part of a triangle' },
    { html: '<svg class="cw-lg" viewBox="0 0 40 12" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge"/></svg> Other tie' },
    { html: '<span class="lg lg-informed" aria-hidden="true">2</span> Triangles a student is part of' },
  ],
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  actions: {
    guess: (s, { value }) => L.guess(s, s.stage, value),
    draw: (s, { arg }) => {
      const net = s.stage;
      const next = L.draw(s, net, Number(arg));
      const st = next.nets[net];
      const c = L.compare(net, L.draws(net, st.n));
      return { state: next, say: `${num(st.n)} random networks. The last has ${plural(L.draws(net, st.n)[st.shown].t, 'triangle')}. ${c.atLeast} of ${num(st.n)} have ${OBS[net]} or more.` };
    },
    real: (s) => ({ state: L.showReal(s, s.stage), say: 'The real network.', focus: 'draw-1' }),
    toLunch: (s) => ({ state: { ...s, stage: 'lunch' }, say: `The lunch network: ${L.NETS.lunch.edges.length} ties, ${OBS.lunch} triangles.`, focus: 'heading' }),
    toName: (s) => ({ state: { ...s, stage: 'name', pick: 'friends' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
    pick: (s, { arg }) => ({ state: { ...s, pick: arg }, say: `The board shows the ${arg === 'friends' ? 'friendships' : 'lunch ties'}.` }),
  },
});
