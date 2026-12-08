// Catching it from friends? Contagion or a shared reason (ALAAM). UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import { neighbours, edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const fmt = (x, d = 2) => x.toFixed(d).replace('-', '−');
const in100 = (p) => { const r = Math.round(100 * p); return r === 0 && p > 0 ? 'fewer than 1 in 100' : `${r} in 100`; };
const DIST = { random: L.distribution('random'), job: L.distribution('job') };
const OBS = L.OBSERVED;
const NONJOB_SMOKERS = L.SMOKERS.filter((id) => !L.hasJob(id));
const JOB_SMOKERS = L.SMOKERS.filter(L.hasJob);
const SMOKER_FILL = '#4a4256';
const MODEL = {
  random: { title: 'Smokers placed at random', short: 'At random' },
  job: { title: 'Each smokes for their own reason: the job', short: 'From the job alone' },
};
let mle = null; // exact ALAAM fits, computed when the Stata card is first opened
const revealed = (s) => s.stage !== 'question' && s.stage !== 'random';

function view(s) {
  const smokers = L.shownSmokers(s);
  const set = new Set(smokers);
  const v = { badges: new Map(), fill: new Map(), edgeClass: new Map(), sub: new Map(), tags: new Map(),
    description: `${L.N} students, ${L.EDGES.length} friendships. ${smokers.length} smokers${s.shown ? ' in a drawn class' : ''}; ${L.contagion(smokers)} friendships join two smokers.` };
  for (const id of smokers) { v.badges.set(id, { text: 'S', kind: 'warn' }); v.fill.set(id, SMOKER_FILL); }
  for (const [a, b] of L.smokerTies(smokers)) v.edgeClass.set(edgeKey(a, b), 'edge-hot');
  if (revealed(s)) {
    v.blobs = [{ ids: L.JOB, label: 'Weekend job at the market', tone: 1 }];
    for (const id of L.JOB) v.sub.set(id, 'job');
  }
  if (s.shown) for (const id of L.NODES.map((n) => n.id)) if (set.has(id) !== L.SMOKERS.includes(id)) v.tags.set(id, { text: 'changed', kind: 'note' });
  return v;
}

function phase(s) {
  return { question: s.guess ? 1 : 0, random: 2, job: 2, see: 3, name: 4, stata: 5 }[s.stage];
}

/** A small bar chart of the draws: how many classes had c ties between two smokers. */
function histogram(model, draws) {
  const max = Math.max(12, OBS + 2);
  const counts = Array.from({ length: max + 1 }, (_, c) => draws.filter((x) => (c === max ? x >= max : x === c)).length);
  const top = Math.max(1, ...counts);
  const desc = `${draws.length} drawn classes. ${counts.map((n, c) => (n ? `${n} with ${c}${c === max ? ' or more' : ''}` : '')).filter(Boolean).join(', ')}.`;
  return `<figure class="draws" aria-label="${esc(MODEL[model].short)}: ${esc(desc)}">
    <div class="histo">${counts.map((n, c) => `<span class="${c === OBS ? 'obs' : ''}" style="height:${(100 * n) / top}%" title="${n} classes with ${c}"></span>`).join('')}</div>
    <div class="histo-axis" aria-hidden="true">${counts.map((_, c) => `<span class="${c === OBS ? 'obs' : ''}">${c === max ? `${c}+` : c}</span>`).join('')}</div>
    <figcaption class="small">Ties between two smokers in each drawn class. Red and underlined: the ${OBS} of the real class.</figcaption></figure>`;
}

function drawCard(s, model) {
  const draws = s.draws[model];
  const last = draws.at(-1);
  const enough = draws.length >= L.MIN_DRAWS;
  return card(`<h3>${MODEL[model].title}</h3>
    <p>${button(draws.length ? 'Draw another class' : 'Draw a class', 'draw', { primary: !enough })} ${button('Draw 20 more', 'draw20')}</p>
    ${draws.length ? `<p class="count"><span class="big">${last}</span> ${last === 1 ? 'tie joins' : 'ties join'} two smokers in this class · ${plural(draws.length, 'class', 'classes')} drawn, on average ${fmt(L.mean(draws), 1)}</p>
      ${histogram(model, draws)}` : '<p class="muted">Nothing drawn yet. The board shows the real class.</p>'}
    ${!enough && draws.length ? `<p class="muted small">Draw at least ${L.MIN_DRAWS} classes.</p>` : ''}`);
}

function guessLine(s) {
  const txt = { contagion: 'yes, smoking spreads between friends', chance: 'no, it could easily be chance', cannot: 'not from this picture alone' }[s.guess];
  const why = {
    contagion: 'Not quite: the job alone, with nobody copying anybody, gives as many ties between smokers.',
    chance: `Not quite: with smokers placed at random, ${OBS} or more such ties happen in only ${in100(L.atLeast(DIST.random, OBS))} classes.`,
    cannot: 'Right.',
  }[s.guess];
  return `<p class="pred">You said: ${txt}. ${why}</p>`;
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'question') {
    parts.push(brief({
      title: 'Catching it from friends?',
      text: `<p>Sixteen students in one class. Lines are friendships. ${L.K} of them smoke (dark, marked S).</p>
        <p><strong>${OBS} of the ${L.EDGES.length} friendships join two smokers</strong> (thick amber lines). Smokers seem to stick together.</p>
        <p class="small">“Spreads” means: a student starts smoking <em>because</em> a friend smokes.</p>`,
      goal: 'Does this show that smoking spreads from friend to friend? Choose an answer, then press “Test it”.',
    }));
    parts.push(card(`${choice({ legend: 'Your answer', name: 'g', action: 'guess', value: s.guess, options: [
      ['contagion', 'Yes: so many ties between smokers means smoking spreads between friends.'],
      ['chance', 'No: seven such ties could easily happen by chance.'],
      ['cannot', 'Not from this picture alone.'],
    ] })}
      ${button('Test it →', 'start', { primary: true, disabled: !s.guess })}`));
    return parts.join('');
  }
  if (s.stage === 'random') {
    parts.push(brief({
      title: 'Take friends out of it: chance',
      text: `<p>Keep ${L.K} smokers, but place them at random in the class. Nobody copies anybody.</p>
        <p class="small">Press “Draw a class”: the board shows a new class with ${L.K} smokers in random places and counts the friendships between two of them. Draw at least ${L.MIN_DRAWS} classes, or 20 at once, and watch the bar chart grow.</p>`,
      goal: `How often do ${OBS} or more friendships join two smokers?`,
    }));
    parts.push(drawCard(s, 'random'));
    if (s.draws.random.length >= L.MIN_DRAWS) {
      parts.push(card(result(`<p>At random, on average only <strong>${fmt(L.EXPECTED.random, 1)}</strong> friendships join two smokers. ${OBS} or more happens in ${in100(L.atLeast(DIST.random, OBS))} classes.</p>
        <p>So chance alone does not explain the real class.</p>`, null)
        + `<p>But there is another way to get smokers together without anybody copying anybody.</p>${button('Next: a reason of their own →', 'toJob', { primary: true })}`, 'explain'));
    }
    return parts.join('');
  }
  if (s.stage === 'job') {
    parts.push(brief({
      title: 'Take friends out of it: a reason of their own',
      text: `<p>Something the picture did not show: ${list(L.JOB.map(nm))} have a weekend job at the market (shaded). They became friends at work, and ${JOB_SMOKERS.length} of the ${L.JOB.length} smoke on their breaks. Of the other ${L.N - L.JOB.length}, only ${list(NONJOB_SMOKERS.map(nm))} smokes.</p>
        <p>Now every student decides alone, with the shares of the real class: with a job, a chance of ${JOB_SMOKERS.length} in ${L.JOB.length}; without one, ${NONJOB_SMOKERS.length} in ${L.N - L.JOB.length}. Still nobody copies anybody. The number of smokers now varies from class to class.</p>
        <p class="small">Draw at least ${L.MIN_DRAWS} classes again.</p>`,
      goal: `How often do ${OBS} or more friendships join two smokers now?`,
    }));
    parts.push(drawCard(s, 'job'));
    if (s.draws.job.length >= L.MIN_DRAWS) {
      parts.push(card(result(`<p>From the job alone, on average <strong>${fmt(L.EXPECTED.job, 1)}</strong> friendships join two smokers, and ${OBS} or more happens in ${in100(L.atLeast(DIST.job, OBS))} classes.</p>`, null)
        + button('Compare the two →', 'toSee', { primary: true }), 'explain'));
    }
    return parts.join('');
  }
  if (s.stage === 'see') {
    parts.push(`<div class="card brief"><h2 tabindex="-1">Same picture, two stories</h2>
      <p>The real class had ${OBS} friendships between two smokers.</p></div>`);
    parts.push(card(result(`${guessLine(s)}<p>Chance does not explain it: smokers placed at random rarely share so many friendships. A shared reason does explain it, without any copying. Contagion would also explain it. The picture alone cannot tell these two stories apart: you need to know about the job, and even then the data may not decide.</p>`, s.guess === 'cannot')));
    parts.push(card(table(['Without any friend effect', 'Your draws: average', 'Exact average', `${OBS} or more`],
      ['random', 'job'].map((m) => [MODEL[m].short, `${fmt(L.mean(s.draws[m]), 1)} <span class="muted small">(${s.draws[m].length})</span>`, fmt(L.EXPECTED[m], 1), in100(L.atLeast(DIST[m], OBS))]),
      'Ties between two smokers') + `<h4>${MODEL.random.short}</h4>` + histogram('random', s.draws.random) + `<h4>${MODEL.job.short}</h4>` + histogram('job', s.draws.job)));
    parts.push(card(button('Next: what is going on? →', 'toName', { primary: true })));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Autologistic actor attribute models</h2>
    <p>A person's outcome can depend on their own attributes and on the outcomes of the people they are tied to.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>In the job story, smokers cluster because the market job brought them together <em>and</em> made them smoke. Nobody catches it from anybody, yet the picture looks like contagion.</p>`, [
    { term: 'ALAAM', text: 'An <em>autologistic actor attribute model</em> explains a yes/no outcome of every person (smokes or not) on a fixed network. <em>Logistic</em>: like a logistic regression for a yes/no outcome. <em>Auto</em>: a person’s outcome may depend on the outcomes of others in the same network.' },
    { term: 'density', text: 'The number of people with the outcome: the intercept.' },
    { term: 'contagion', text: 'The number of ties between two people with the outcome: here the thick lines. A positive coefficient says such ties are more common than the other effects explain.' },
    { term: 'ego(job)', text: 'The outcome depends on a person’s own attribute: here, smokers with a job. Leave it out, and the job’s effect shows up as contagion.' },
    { term: 'Influence or not?', text: 'Even a positive contagion effect is a statement about how the outcome lies on the network, not proof that friends influence each other: people may choose friends like themselves, or share a setting (the market). Longitudinal models such as <code>nwsaom</code> separate influence from selection.' },
    { term: 'What the model adds', text: `Here the share of smokers was simply counted. An ALAAM estimates all effects together and tests them. In Stata, contagion on its own is positive (1.31, standard error 0.63, p = 0.04). Once <code>ego(job)</code> is in the model, contagion shrinks to 0.42 (standard error 1.11), no longer different from zero. The job effect (3.05) is large but not clearly different from zero either (standard error 2.33): with only ${L.N} students, and the job crowd being friends with each other, the data cannot say which of the two explains the clustering.` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  mle ??= { m1: L.exactMLE(['density', 'contagion']), m2: L.exactMLE() };
  const cell = (e) => (e ? `${fmt(e.b, 3)} <span class="muted small">(${fmt(e.se, 3)})</span>` : '<span class="muted">–</span>');
  parts.push(stataCard({
    doFile: 'alaam-contagion.do',
    files: [
      { name: 'alaam_contagion_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by student id` },
      { name: 'alaam_contagion_nodes.csv', desc: `${L.N} students: id, name, job (1 = weekend job), smoke (1 = smokes)` },
      { name: 'alaam-contagion.do', desc: 'imports the network and fits two ALAAMs, without and with the job' },
    ],
    code: `nwfromedge from_id to_id, name(friends) undirected keeporiginal
nwalaam smoke friends, effects(density contagion) method(exact)
nwalaam smoke friends, effects(density contagion ego(job)) method(exact)`,
    log: ui.text('data/alaam-contagion_output.log'),
    browser: table(['Effect', 'Without the job', 'With ego(job)'],
      [['density', cell(mle.m1.density), cell(mle.m2.density)], ['contagion', cell(mle.m1.contagion), cell(mle.m2.contagion)], ['ego(job)', cell(null), cell(mle.m2.ego)]],
      `Exact maximum likelihood estimates (standard errors), computed in the browser by going through all ${(2 ** L.N).toLocaleString('en-GB')} ways the ${L.N} students could smoke or not, as <code>method(exact)</code> does. Observed: ${L.K} smokers, ${OBS} ties between smokers, ${JOB_SMOKERS.length} smokers with a job.`),
    followUp: `<p>Before running it, predict: ${nm(NONJOB_SMOKERS[0])} smokes but has no friend who smokes. If ${nm(NONJOB_SMOKERS[0])} did not smoke (set <code>smoke</code> to 0 in her row), would the contagion coefficient of the first model go up or down? Edit the nodes file and rerun.</p>`,
    tutorials: [],
  }).replace('</section>', `<h4>Read on</h4><ul>
      <li><a href="https://nwcommands.org/nwalaam/tutorial-1-first-alaam/#what-an-alaam-does-in-four-sentences" target="_blank" rel="noopener">nwalaam Tutorial 1: A first ALAAM</a> <span class="muted small">contagion and activity on the karate club</span></li>
      <li><a href="https://nwcommands.org/nwalaam/tutorial-2-glasgow/" target="_blank" rel="noopener">nwalaam Tutorial 2: Smoking in Glasgow</a> <span class="muted small">contagion and covariates for smoking</span></li>
      <li><a href="https://nwcommands.org/tutorials/15-homophily-mixing/" target="_blank" rel="noopener">Tutorial 15: Homophily, assortativity and mixing</a> <span class="muted small">like with like</span></li>
    </ul></section>`));
  return parts.join('');
}

function inspector(s, id) {
  const nb = neighbours(L.GRAPH, id);
  const smokers = new Set(L.shownSmokers(s));
  const k = nb.filter((j) => smokers.has(j)).length;
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS.y11)} ${nm(id)}${smokers.has(id) ? ' <span class="soc-name">smokes</span>' : ''}</h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${list(nb.map(nm))}. ${k} of them ${k === 1 ? 'smokes' : 'smoke'}${s.shown ? ' in this drawn class' : ''}.</p>
    ${revealed(s) ? `<p>${L.hasJob(id) ? 'Has a weekend job at the market.' : 'No weekend job.'}</p>` : ''}</div>`;
}

const sayDraw = (s) => {
  const m = s.shown.model;
  return `${MODEL[m].short}: ${s.draws[m].at(-1)} ties join two smokers. Average of ${s.draws[m].length} classes: ${fmt(L.mean(s.draws[m]), 1)}.`;
};

createExercise({
  slug: 'alaam-contagion',
  board: { nodes: L.NODES.map((n) => ({ ...n, group: 'y11' })), edges: L.EDGES, groups: L.GROUPS, title: 'Class of 16 students' },
  legend: [
    { html: `${groupIcon(L.GROUPS.y11)} Student` },
    { html: `${groupIcon({ ...L.GROUPS.y11, color: SMOKER_FILL })}<span class="lg" aria-hidden="true" style="background:var(--stop);color:#fff">S</span> Smokes` },
    { html: '<svg class="icon" viewBox="0 0 40 12" style="width:2.2em" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge edge-hot"/></svg> Two smokers' },
    { html: '<span class="lg lg-new" aria-hidden="true" style="background:#fff;border:1px dashed var(--muted);color:var(--muted)">changed</span> Not as in the real class' },
  ],
  legendNote: 'From the second test on, the shaded area marks the students with a weekend job (“job” under the name).',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  actions: {
    guess: (s, { value }) => ({ state: L.setGuess(s, value), say: 'Answer chosen.' }),
    start: (s) => ({ state: L.start(s), focus: 'heading' }),
    draw: (s) => { const next = L.addDraws(s, 1); return { state: next, say: sayDraw(next), focus: 'draw' }; },
    draw20: (s) => { const next = L.addDraws(s, 20); return { state: next, say: sayDraw(next), focus: 'draw20' }; },
    toJob: (s) => ({ state: L.toJob(s), say: 'Six students have a weekend job at the market.', focus: 'heading' }),
    toSee: (s) => ({ state: L.toSee(s), focus: 'heading' }),
    toName: (s) => ({ state: { ...s, stage: 'name', shown: null }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
