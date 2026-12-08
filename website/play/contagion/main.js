// Two friends needed: simple and complex contagion. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, numberGuess, result, nameIt, stepper, stataCard, table, tutorialLink } from '../src/kit/panel.js';
import { adjacency, neighbours } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const pair = (seeds) => seeds.map(nm).join(' + ');
const ADJ = adjacency(L.GRAPH);
const BEST_CLUB = L.allPairs(L.GRAPH, 2)[0].count;
const NEWS_PAIRS = L.allPairs(L.GRAPH, 1);
const FASTEST_NEWS = Math.min(...NEWS_PAIRS.map((p) => p.rounds));

function runView(run) {
  const cur = run.history[run.step];
  const status = new Map(), badges = new Map(), tags = new Map();
  for (const id of L.GRAPH.nodes) {
    if (run.seeds.includes(id)) { status.set(id, 'seed'); badges.set(id, { text: '★', kind: 'seed' }); }
    else if (run.step > 0 && cur.newly.includes(id)) { status.set(id, 'new'); tags.set(id, { text: run.threshold === 1 ? 'HEARD' : 'JOINS', kind: 'new' }); }
    else if (cur.adopted.includes(id)) { status.set(id, 'informed'); badges.set(id, { text: '✓', kind: 'ink' }); }
    else status.set(id, 'unreached');
  }
  const arrows = [];
  if (run.step > 0) {
    const before = new Set(run.history[run.step - 1].adopted);
    for (const to of cur.newly) for (const from of ADJ.get(to)) if (before.has(from)) arrows.push([from, to]);
  }
  // At the end of a club run, mark everyone who has exactly one adopting friend: one short.
  const atEnd = run.step === run.history.length - 1;
  if (atEnd && run.threshold === 2) {
    const done = new Set(cur.adopted);
    for (const id of L.GRAPH.nodes) {
      if (done.has(id)) continue;
      const k = [...ADJ.get(id)].filter((j) => done.has(j)).length;
      if (k === 1) tags.set(id, { text: '1 friend goes', kind: 'note' });
    }
  }
  return { status, badges, tags, arrows };
}

function view(s) {
  const v = { rings: new Map(), description: `${L.NODES.length} students on three floors, ${L.EDGES.length} friendships.` };
  if (s.run) Object.assign(v, runView(s.run));
  else s.selection.forEach((id) => v.rings.set(id, 'selected'));
  if (s.stage === 'name' || s.stage === 'stata') {
    // Show the bridges: the wide one (3 ties), the narrow one, the long shortcut.
    v.edgeClass = new Map([['4-6', 'edge-pos'], ['5-6', 'edge-pos'], ['5-7', 'edge-pos'], ['10-11', 'edge-neg'], ['1-14', 'edge-hot']]);
    v.edgeLabel = new Map([['5-6', 'wide'], ['10-11', 'narrow'], ['1-14', 'long']]);
  }
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.run) return s.run.step === s.run.history.length - 1 ? 3 : 2;
  if (s.selection.length === 2) return 1;
  return s.tries.length ? 2 : 0;
}

function runCard(s, ui) {
  const run = s.run;
  const cur = run.history[run.step];
  const last = run.history.length - 1;
  const verb = run.threshold === 1 ? 'heard' : 'go running';
  const newly = run.step === 0 ? `Round 0: only ${list(run.seeds.map(nm))}.` : `New in round ${run.step}: ${list(cur.newly.map(nm))}.`;
  let out = '';
  if (run.step === last) {
    const total = L.NODES.length;
    const n = cur.count;
    if (run.threshold === 1) {
      out = result(`<p><strong>All ${total} heard after ${plural(last, 'round')}.</strong> ${last === FASTEST_NEWS ? 'That is as fast as it gets.' : `The fastest pairs need ${FASTEST_NEWS}: try starters further apart.`}</p>
        <p>Each round the news moves one step along every friendship, so it takes as many rounds as the student furthest from both starters is steps away.</p>
        ${s.guess != null && s.guess !== '' ? `<p class="pred">You guessed <strong>${esc(s.guess)}</strong> ${Number(s.guess) === 1 ? 'round' : 'rounds'}; ${Number(s.guess) === last ? 'spot on.' : `it took <strong>${last}</strong>.`}</p>` : ''}`, true);
    } else {
      const stuck = L.GRAPH.nodes.filter((id) => !cur.adopted.includes(id) && [...ADJ.get(id)].some((j) => cur.adopted.includes(j)));
      out = result(`<p><strong>${n} of ${total} go running${last ? ` after ${plural(last, 'round')}` : ''}.</strong> ${n === 2 ? 'Nobody joined the two starters.' : ''}</p>
        ${stuck.length ? `<p>${list(stuck.map(nm))} ${stuck.length === 1 ? 'has' : 'have'} only one friend who goes, and one is not enough (marked “1 friend goes”).</p>` : ''}`, n >= L.CLUB_GOAL);
    }
  }
  return card(`<h3>${pair(run.seeds)} · ${run.threshold === 1 ? 'the party news' : 'the running club'}</h3>
    ${stepper({ step: run.step, last, label: 'Round', playing: ui.playing })}
    <p class="count"><span class="big">${cur.count}</span> of ${L.NODES.length} ${verb} · round ${run.step}</p>
    <p class="newly">${newly}</p>${out}
    ${button('Choose other starters', 'edit')}`);
}

function pickCard(s, what) {
  const chips = s.selection.length ? s.selection.map((id) => `<span class="chip">${groupIcon(L.GROUPS[L.NODES[id - 1].group])}${nm(id)}<button class="x" data-action="toggle" data-arg="${id}" data-key="desel-${id}" aria-label="Remove ${nm(id)}">×</button></span>`).join('') : '<span class="muted">none yet</span>';
  return card(`<h3>Your two starters</h3><p class="chips">${chips}</p>
    ${s.selection.length < 2 ? `<p class="muted">Click ${2 - s.selection.length} more ${s.selection.length ? 'student' : 'students'} on the board. Click again to remove one.</p>` : what}
    ${button(s.stage === 'news' ? 'Spread the news' : 'Start the club', 'start', { primary: true, disabled: s.selection.length !== 2 })}`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'news') {
    parts.push(brief({
      title: 'Two friends needed',
      text: `<p>Fourteen students live on three floors of a hall. Lines are friendships. Two things will spread through the hall this week, and you choose who hears about them first.</p>
        <p><strong>First: the party news.</strong> Anyone who hears it tells all their friends in the next round.</p>`,
      goal: 'Pick two starters on the board, then click “Spread the news”. How many rounds until everyone has heard?',
    }));
    if (!s.run) parts.push(pickCard(s, numberGuess({ label: 'Your guess (optional): rounds until all 14 have heard', min: 1, max: 10, value: s.guess, action: 'guess' })));
    else {
      parts.push(runCard(s, ui));
      if (s.run.step === s.run.history.length - 1) {
        parts.push(card(`<h3>Now something harder to spread</h3>
          <p>Next week a running club starts. Hearing about it is not enough: a student joins only when <strong>two</strong> of their friends already go.</p>
          ${button('Next: the running club →', 'toClub', { primary: true })}`, 'explain'));
      }
    }
    return parts.join('');
  }

  if (s.stage === 'club') {
    const tries = L.clubTries(s);
    parts.push(brief({
      title: 'The running club',
      text: `<p>A student joins once at least <strong>two</strong> of their friends go running. The two starters go from the beginning. ${s.selection.length === 2 && !L.clubTries(s).length ? 'Your news starters are already chosen: keep them for a first try, or click students to change them.' : ''}</p>`,
      goal: `Get at least ${L.CLUB_GOAL} of the 14 running.`,
    }));
    if (!s.run) {
      const first = tries.length === 0;
      parts.push(pickCard(s, first ? choice({
        legend: `With ${s.selection.length === 2 ? pair(s.selection) : 'these starters'}, how far will it go? (optional)`, name: 'cg', action: 'clubGuess', value: s.clubGuess,
        options: [['same', 'About as far as the news'], ['less', 'Less far than the news'], ['none', 'Nobody joins them']],
      }) : ''));
    } else {
      parts.push(runCard(s, ui));
      const r = s.run;
      if (r.step === r.history.length - 1 && tries.length === 1 && s.clubGuess) {
        const n = r.history.at(-1).count;
        const actual = n === 2 ? 'none' : n >= 13 ? 'same' : 'less';
        parts.push(card(`<p class="pred">You guessed: ${{ same: 'about as far as the news', less: 'less far than the news', none: 'nobody joins them' }[s.clubGuess]}. ${s.clubGuess === actual ? 'Right.' : 'Not quite.'}</p>`));
      }
    }
    if (tries.length && !L.clubWon(s)) {
      parts.push(s.hint ? card(`<p><strong>Hint.</strong> A student needs two friends who go. Choose two starters close together, for example two friends who share a friend, so that a third person has two of them at once.</p>`, 'hint')
        : tries.length >= 2 ? card(button('Show a hint', 'hint', { cls: 'link' })) : '');
    }
    if (L.clubWon(s)) {
      parts.push(card(`<h3>${L.clubBest(s)} running. Why did that work?</h3>
        <p>Your starters were close together, so somebody had both of them as friends and joined, and the club grew from there. Nobody can get all 14: the best pair reaches ${BEST_CLUB}.</p>
        ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
    }
    if (tries.length) {
      parts.push(table(['Starters', 'News: rounds to reach all', 'Club: runners'],
        uniqPairs(s).map((p) => [pair(p), roundsFor(s, p, 1), countFor(s, p, 2)]), 'Your tries'));
    }
    return parts.join('');
  }

  // name + stata
  const tries = L.clubTries(s);
  const spread = tries.find((t) => !L.closeTogether(L.GRAPH, ...t.seeds));
  parts.push(`<div class="card brief"><h2 tabindex="-1">Simple and complex contagion</h2>
    <p>The news needed one friend; the club needed two. That one difference changed which starters work.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>${spread ? `${pair(spread.seeds)} are far apart: good for news, but nobody near them had two runners as friends, so the club reached ${spread.count}. ` : ''}Starters who share friends feed the same people twice.</p>`, [
    { term: 'Simple contagion', text: 'One contact is enough, as with news or an infection. Starters far apart and long ties spread it fastest.' },
    { term: 'Complex contagion', text: 'Several contacts are needed, as with costly or risky behaviour. It spreads through clusters and needs <em>wide bridges</em>: several ties between groups (green).' },
    { term: 'Threshold', text: 'How many adopting friends a person needs. Here 1 for the news and 2 for the club. In Stata: <code>nwdiffuse simulate, model(threshold) threshold(2)</code>.' },
    { term: 'Long ties', text: 'The long tie Abel–Noor (amber) speeds up the news but cannot carry the club on its own: Noor needs a second friend who runs. The single tie Jon–Kemal (red) is a narrow bridge.' },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'contagion.do',
    files: [
      { name: 'contagion_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by student id` },
      { name: 'contagion_nodes.csv', desc: `${L.NODES.length} students: id, name, floor` },
      { name: 'contagion.do', desc: 'imports the network, simulates the news (threshold 1) and the club (threshold 2) from two starters you name' },
    ],
    code: `nwfromedge from_id to_id, name(hall) undirected keeporiginal
generate seed = inlist(name, "Abel", "Jon")
nwdiffuse simulate hall, model(threshold) threshold(1) seedvar(seed) generate(t_news)
nwdiffuse simulate hall, model(threshold) threshold(2) seedvar(seed) generate(t_club)`,
    log: ui.text('data/contagion_output.log'),
    browser: table(['Starters', 'News: all reached by round', 'Club: runners'],
      [[1, 10], [7, 8], [2, 14]].map((p) => [pair(p), L.simulate(L.GRAPH, p, 1).length - 1, L.simulate(L.GRAPH, p, 2).at(-1).count]),
      'Computed in the browser. In Stata, round r is period r + 1 (the starters adopt in period 1).'),
    followUp: `<p>Before running it, predict: if the friendship Jon–Kemal is joined by a second tie, Ines–Kemal (add the row <code>9,11</code> to the edge list), can the club now reach Floor 3? Which starters would you choose? Then edit the names in the do-file and run it.</p>`,
    tutorials: [
      { n: 23, text: 'Tutorial 23: Diffusion and contagion', note: 'nwdiffuse: simulation, adoption curves, exposure, thresholds' },
      { n: 13, text: 'Tutorial 13: Triads, dyads and motifs', note: 'why closed triangles matter' },
      { n: 12, text: 'Tutorial 12: Brokerage and structural holes', note: 'bridges' },
    ],
  }));
  return parts.join('');
}

function uniqPairs(s) {
  const seen = new Map();
  for (const t of s.tries) seen.set(t.seeds.join('-'), t.seeds);
  return [...seen.values()];
}
const roundsFor = (s, p, th) => s.tries.find((t) => t.threshold === th && t.seeds.join() === p.join())?.rounds ?? '<span class="muted">–</span>';
const countFor = (s, p, th) => s.tries.find((t) => t.threshold === th && t.seeds.join() === p.join())?.count ?? '<span class="muted">–</span>';

function inspector(s, id) {
  const n = L.NODES[id - 1];
  const nb = neighbours(L.GRAPH, id);
  let extra = '';
  if (s.run) {
    const done = new Set(s.run.history[s.run.step].adopted);
    const k = nb.filter((j) => done.has(j)).length;
    extra = `<p>${k} of ${nb.length} friends ${s.run.threshold === 1 ? 'have heard' : 'go running'} at round ${s.run.step}.</p>`;
  }
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${list(nb.map(nm))}</p>${extra}</div>`;
}

createExercise({
  slug: 'contagion',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'Hall of 14 students' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lg-seed" aria-hidden="true">★</span> Starter' },
    { html: '<span class="lg lg-new" aria-hidden="true">HEARD</span> / <span class="lg lg-new" aria-hidden="true">JOINS</span> New this round' },
    { html: '<span class="lg lg-informed" aria-hidden="true">✓</span> Earlier' },
  ],
  legendNote: 'Floors are shown by colour and shape; they do not change who passes things on.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    const next = L.toggle(s, id);
    if (next === s) return s;
    return { state: next, say: `${L.nameOf(id)} ${next.selection.includes(id) ? 'chosen' : 'removed'}. ${next.selection.length} of 2 starters.` };
  },
  actions: {
    toggle: (s, { arg }) => L.toggle(s, Number(arg)),
    guess: (s, { value }) => ({ ...s, guess: value }),
    clubGuess: (s, { value }) => ({ ...s, clubGuess: value }),
    start: (s, _p, ui) => {
      const next = L.start(s);
      if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) setTimeout(() => ui.play('step', 0, next.run.history.length - 1), 50);
      return { state: next, say: `Round 0: ${next.run.seeds.map(L.nameOf).join(' and ')}.`, focus: 'step-play' };
    },
    step: (s, { arg }) => {
      const next = L.stepTo(s, Number(arg));
      const r = next.run, cur = r.history[r.step];
      return { state: next, say: `Round ${r.step}: ${r.step ? cur.newly.map(L.nameOf).join(', ') : 'the starters'}. ${cur.count} of 14.` };
    },
    'step-play': (s, _p, ui) => { ui.play('step', s.run.step, s.run.history.length - 1); return undefined; },
    edit: (s) => ({ ...s, run: null }),
    toClub: (s) => ({ state: L.toClub(s), say: 'The running club. A student joins when two friends go.', focus: 'heading' }),
    hint: (s) => ({ ...s, hint: true }),
    toName: (s) => ({ state: { ...s, stage: 'name', run: null }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
