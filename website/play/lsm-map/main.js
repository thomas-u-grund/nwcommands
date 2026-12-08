// Draw the map: a latent space model as a map on which friends sit close. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table, segmented, tutorialLink } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const pairName = ([a, b]) => `${nm(a)}–${nm(b)}`;
const node = (id) => L.NODES[id - 1];
const READ = 'https://nwcommands.org/nwlsm/tutorial-1-first-lsm/';
const BEST = L.BEST_FIT.correct;
const [LONG_A, LONG_B] = L.BEST_FIT.tooFar[0];

function marks(pos) {
  const f = L.fit(pos);
  return {
    f,
    edgeClass: new Map(f.tooFar.map(([a, b]) => [edgeKey(a, b), 'edge-neg'])),
    extra: f.tooClose.map(([a, b]) => ({ a, b, cls: 'edge-close', curve: false })),
  };
}

function view(s) {
  const pos = L.shownPos(s);
  const v = {
    positions: new Map(L.IDS.map((id) => [id, pos[id]])),
    description: `${L.NODES.length} climbers and ${L.EDGES.length} friendships, drawn on a map.`,
  };
  if (s.stage === 'guess') return v;
  const m = marks(pos);
  v.edgeClass = m.edgeClass;
  v.extra = m.extra;
  if (s.stage === 'try') v.draggable = true;
  if (s.stage !== 'try') {
    // After the check: Sam's six friends, none of them friends with another.
    v.rings = new Map(L.COACH_FRIENDS.map((id) => [id, 'mark']));
    v.tags = new Map([[L.COACH, { text: '6 friends', kind: 'note' }]]);
  }
  v.description += ` ${m.f.correct} of ${m.f.total} pairs are right on this map.`;
  return v;
}

function phase(s) {
  return { guess: s.guess ? 1 : 0, try: 2, see: 3, name: 4, stata: 5 }[s.stage];
}

function scoreCard(f, label = 'Your map') {
  const far = f.tooFar.length, close = f.tooClose.length;
  const show = (arr) => list(arr.slice(0, 4).map(pairName)) + (arr.length > 4 ? ` and ${arr.length - 4} more` : '');
  return card(`<h3>${label}</h3>
    <p class="count"><span class="big">${f.correct}</span> of ${f.total} pairs right</p>
    ${f.cut === 0 ? `<p class="small">On this map no cut-off helps: it does no better than saying “not friends” for every pair (${f.total - L.EDGES.length} right).</p>` : ''}
    ${far ? `<p><strong>${plural(far, 'friendship')} too long</strong> (red dashes): ${show(f.tooFar)}.</p>` : '<p>No friendship is too long.</p>'}
    ${close ? `<p><strong>${plural(close, 'pair')} of non-friends too close</strong> (amber dots): ${show(f.tooClose)}.</p>` : '<p>No two non-friends are too close.</p>'}`);
}

const GUESS_TEXT = Object.fromEntries(L.GUESSES);

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'guess' || s.stage === 'try') {
    parts.push(brief({
      title: 'Draw the map',
      text: `<p>A climbing club: Sam the coach and three crews of four. Lines are friendships. In each crew everyone is friends, except the two newest members, who have not got to know each other yet. Sam is friends with all six newcomers.</p>
        <p>Your job: move people on the map so that <strong>friends sit close and non-friends sit far apart</strong>. With ${L.NODES.length} people there are ${L.N_PAIRS} pairs. A pair is right if friends are closer than a cut-off distance and non-friends further away. The cut-off is chosen for you, as well as it can be; the bar under the board shows it.</p>
        <p class="small">Saying “not friends” for every pair already gets the ${L.N_PAIRS - L.EDGES.length} non-friend pairs right. The ${L.EDGES.length} friendships are the hard part.</p>`,
      goal: 'How many of the 78 pairs can a map get right?',
    }));
  }
  if (s.stage === 'guess') {
    parts.push(card(`${choice({ legend: 'Your guess, before you start', name: 'g', action: 'guess', value: s.guess, options: L.GUESSES })}
      ${button('Start placing →', 'toTry', { primary: true, disabled: !s.guess })}`));
    return parts.join('');
  }
  if (s.stage === 'try') {
    const f = L.fit(s.pos);
    parts.push(card(`<p class="small">Drag a person, or press <kbd>Tab</kbd> to a person and use the arrow keys (<kbd>Shift</kbd> for bigger steps). The score updates after every move. Get as many pairs right as you can, then press “Check my map”. You guessed: <em>${esc(GUESS_TEXT[s.guess])}</em>.</p>`));
    parts.push(scoreCard(f));
    if (s.moves >= 8 && f.correct < 70) parts.push(card('<p><strong>Hint.</strong> Put each crew together first, then find a place for Sam.</p>', 'hint'));
    parts.push(card(`<p class="small muted">Best so far: ${s.bestSeen} of ${L.N_PAIRS}.</p>
      ${button('Check my map', 'check', { primary: true, disabled: s.moves < 3 })}
      ${s.moves < 3 ? '<p class="small muted">Move a few people first.</p>' : ''}`));
    return parts.join('');
  }
  if (s.stage === 'see') {
    const mine = L.fit(s.pos);
    parts.push(`<div class="card brief"><h2 tabindex="-1">How good can a map be?</h2>
      <p>Your map gets <strong>${mine.correct} of ${L.N_PAIRS}</strong> pairs right. The best possible map gets <strong>${BEST}</strong>. No map can get all ${L.N_PAIRS}.</p></div>`);
    const why = { all: `Not quite: ${BEST} is the best any map can do.`, half: `Not quite: a good map does far better, ${BEST} of ${L.N_PAIRS}.`, almost: 'Right.' }[s.guess];
    parts.push(result(`<p class="pred">You guessed: <strong>${esc(GUESS_TEXT[s.guess])}</strong>. ${why}</p>
      <p><strong>Why never all ${L.N_PAIRS}?</strong> Sam's six friends (ringed) must all sit within the cut-off of Sam, so they sit around him. Six people around one spot cannot all keep their distance: two of them are at most 60° apart, seen from Sam, and then they are no further from each other than the further one is from Sam. So they are within the cut-off too, and the map reads them as friends. But none of the six are friends.</p>
      <p>So at least one pair must be wrong. In the best map it is the friendship ${nm(LONG_A)}–${nm(LONG_B)}: too long (red dashes).</p>`, s.guess === L.ANSWER));
    parts.push(card(`${segmented({ label: 'Show', options: [['mine', 'My map'], ['best', 'The best map']], value: s.showing, action: 'show' })}
      ${s.showing === 'best' ? '<p class="small">In the best map each crew sits together, and friends of friends sit close.</p>' : ''}
      ${button('Keep trying', 'back')} <span class="small muted">to go back to your map and improve it.</span>`));
    parts.push(card(button('Next: what is going on? →', 'toName', { primary: true })));
    return parts.join('');
  }

  // name + stata
  const ex = L.examplePairs(L.BEST);
  parts.push(`<div class="card brief"><h2 tabindex="-1">A latent space model</h2>
    <p>You drew a hidden map of the club. A latent space model does the same: it gives every person a position, and ties are likely between people who sit close.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>A map explains a lot with very little: ${L.NODES.length} positions account for ${BEST} of ${L.N_PAIRS} pairs. It fails for one kind of person: someone with many friends who do not know one another.</p>`, [
    { term: 'Latent space', text: 'A hidden map (here two dimensions). Each person has a position. Only distances matter: the map can be turned or flipped.' },
    { term: 'Distance and ties', text: 'In <code>nwlsm</code> the log odds of a tie are an intercept minus the distance. Your cut-off is where a tie becomes more likely than not; the model replaces it by a smooth chance.' },
    { term: 'Friends of friends', text: 'If A is close to B and B to C, then A is not far from C. So the map expects friends of friends to be friends: clustering comes for free. That is exactly what goes wrong around Sam.' },
    { term: 'Sociality', text: 'An extra term for each person that makes some people have more ties wherever they sit. <code>nwlsm, sociality</code> lets Sam have six friends without his friends having to sit together.' },
  ]));
  parts.push(table(['Pair (best map)', 'Distance', 'Friends?', 'Chance of a tie'],
    ex.map((p) => [`${nm(p.a)}–${nm(p.b)}`, Math.round(p.d), p.y ? 'yes' : 'no', L.pct(p.chance)]),
    `How the model reads a map. Example values, not estimates: one unit = 100 on the board, intercept = the cut-off (${Math.round(L.BEST_FIT.cut)}).`));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'lsm-map.do',
    files: [
      { name: 'lsm-map_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by id` },
      { name: 'lsm-map_nodes.csv', desc: `${L.NODES.length} climbers: id, name, crew` },
      { name: 'lsm-map.do', desc: 'imports the network, fits a two-dimensional latent space model, draws the map, then adds sociality' },
    ],
    code: `nwfromedge from_id to_id, name(club) undirected keeporiginal
nwlsm club, dim(2) nsample(2000) burnin(5000) interval(10) chains(2) seed(20261207)
estat mcmcdiag
estat positions
nwlsmplot, title("The climbing club in the latent space")
nwlsm club, dim(2) sociality nsample(2000) burnin(5000) interval(10) chains(2) seed(20261207)`,
    log: ui.text('data/lsm-map_output.log'),
    browser: table(['Value', 'Browser'], [
      ['People / pairs / friendships', `${L.NODES.length} / ${L.N_PAIRS} / ${L.EDGES.length}`],
      ['Sam\'s friends (none are friends with each other)', `${L.COACH_FRIENDS.length}`],
      ['Best map: pairs right', `${BEST} of ${L.N_PAIRS}`],
      ['Best map: the one wrong pair', `${nm(LONG_A)}–${nm(LONG_B)} (a friendship, too long)`],
    ], 'Computed in the browser. Stata estimates positions and chances; it does not count pairs.'),
    followUp: `<p>Before running it, predict: in the first fit, which tie gets the lowest chance, and in the second fit (with <code>sociality</code>), whose sociality is largest? Then compare <code>e(P)</code> of both fits for Sam and his six friends, and the two maps from <code>nwlsmplot</code>.</p>
      <p class="small">In the output, people are numbered in the order of the nodes file: n1 is Sam, n2 to n5 the Monday crew, n6 to n9 Wednesday, n10 to n13 Friday. The estimates are posterior means with a standard deviation: a value small compared with its standard deviation is not pinned down by ${L.NODES.length} people.</p>
      <h4>Read on</h4><ul>
      <li><a href="${READ}" target="_blank" rel="noopener">nwlsm Tutorial 1: A latent space for the karate club</a> <span class="muted small">the model, the chains, the positions</span></li>
      <li><a href="${READ}#goodness-of-fit" target="_blank" rel="noopener">Tutorial 1: Goodness of fit</a> <span class="muted small">why hubs do not fit, and the sociality effect</span></li>
      <li>${tutorialLink(11, '', 'Tutorial 11: Cohesion and subgroups')} <span class="muted small">clustering and groups without a model</span></li></ul>`,
  }));
  return parts.join('');
}

function inspector(s, id) {
  const n = node(id);
  const nb = L.neighbours(id);
  let extra = '';
  if (s.stage !== 'guess') {
    const pos = L.shownPos(s);
    const f = L.fit(pos);
    const far = f.tooFar.filter((p) => p.includes(id)).map((p) => (p[0] === id ? p[1] : p[0]));
    const close = f.tooClose.filter((p) => p.includes(id)).map((p) => (p[0] === id ? p[1] : p[0]));
    extra = `${far.length ? `<p>Friends too far away: ${list(far.map(nm))}.</p>` : ''}${close.length ? `<p>Non-friends too close: ${list(close.map(nm))}.</p>` : ''}${!far.length && !close.length ? '<p>All pairs with this person are right.</p>' : ''}`;
  }
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${list(nb.map(nm))}</p>${extra}</div>`;
}

function below(s) {
  if (s.stage === 'guess') return '';
  const f = L.fit(L.shownPos(s));
  const w = Math.max(0, Math.min(100, f.cut / 10));
  return `<div class="lsm-scale" aria-hidden="true"><span class="lsm-bar" style="width:${w.toFixed(1)}%"></span></div>
    <p class="lsm-scale-cap">The cut-off (${Math.round(f.cut)} on a board 1000 wide): friends should be closer than this bar, non-friends further.</p>`;
}

createExercise({
  slug: 'lsm-map',
  board: { nodes: L.NODES.map((n) => ({ ...n, ...L.START[n.id] })), edges: L.EDGES, groups: L.GROUPS, title: 'A climbing club: 13 people' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lsm-lg-far" aria-hidden="true"></span> Friendship too long (red dashes)' },
    { html: '<span class="lg lsm-lg-close" aria-hidden="true"></span> Not friends, but too close (amber dots)' },
  ],
  legendNote: 'Crews are shown by colour and shape. They play no part in the score: only the ties do.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  below,
  onDrag: (s, id, x, y, done) => {
    const next = L.move(s, id, x, y, done);
    if (next === s || !done) return next;
    const f = L.fit(next.pos);
    return { state: next, say: `${L.nameOf(id)} moved. ${f.correct} of ${f.total} pairs right.` };
  },
  actions: {
    guess: (s, { value }) => ({ ...s, guess: value }),
    toTry: (s) => ({ state: L.toTry(s), say: 'Move people so that friends sit close.', focus: 'heading' }),
    check: (s) => {
      const next = L.check(s);
      return { state: next, say: `Your map gets ${L.fit(s.pos).correct} of ${L.N_PAIRS}. The best gets ${BEST}.`, focus: 'heading' };
    },
    back: (s) => ({ state: L.backToTry(s), say: 'Back to your map.', focus: 'heading' }),
    show: (s, { arg }) => ({ state: L.show(s, arg), say: arg === 'best' ? `The best map: ${BEST} of ${L.N_PAIRS} pairs right.` : 'Your map.' }),
    toName: (s) => ({ state: { ...s, stage: 'name', showing: 'best' }, say: 'The best map is shown.', focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
