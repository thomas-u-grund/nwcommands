// Chose them, or became like them? Selection and influence in mini-steps. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stepper, stataCard, table, segmented } from '../src/kit/panel.js';
import * as L from './logic.js';
import { FIT_N } from './fit-size.js';

const nm = (id) => esc(L.nameOf(id));
const READ = 'https://nwcommands.org/nwsaom/tutorial-4-selection-influence/';
const SEPT = L.alike(L.FRAMES.a[0]);
const JUNE = { a: L.alike(L.FRAMES.a.at(-1)), b: L.alike(L.FRAMES.b.at(-1)) };
const YEAR = { a: L.yearSummary('a'), b: L.yearSummary('b') };
const frac = (x) => `${x.alike} of ${x.total}`;

// The board draws a node's shape from its group, and the group of a pupil changes when they join or
// leave a club. The kit has no per-render group, so the board gets its own node objects and view()
// sets their group before every render (a local workaround; see the report).
const BOARD_NODES = L.NODES.map((n) => ({ ...n }));

function frameOf(s) {
  if (s.stage === 'question') return L.FRAMES.a[0];
  if (s.stage === 'guess') return L.FRAMES.a.at(-1);
  return L.FRAMES[s.cls][s.step];
}

function view(s) {
  const m = frameOf(s);
  BOARD_NODES.forEach((n) => { n.group = L.inClub(m, n.id) ? 'club' : 'out'; });
  const v = {
    edges: L.tieList(m),
    rings: new Map(), tags: new Map(), edgeClass: new Map(), extra: [],
    description: `${s.stage === 'question' ? 'September' : s.stage === 'guess' ? 'Class A in June' : `${L.CLASSES[s.cls].name}, mini-step ${s.step}`}: ${frac(L.alike(m))} friendships join pupils who are alike. Clubs: ${m.z.join('')}.`,
  };
  const replaying = s.stage === 'replay' && s.step > 0;
  if (replaying) {
    const st = L.STEPS[s.cls][s.step - 1];
    v.rings.set(st.actor, 'selected');
    if (st.kind === 'tie') {
      if (st.add) { v.edgeClass.set(`${st.actor}>${st.to}`, 'edge-new'); v.tags.set(st.actor, { text: 'NEW FRIEND', kind: 'new' }); }
      else { v.extra.push({ a: st.actor, b: st.to, cls: 'edge-stop', curve: false }); v.tags.set(st.actor, { text: 'DROPS', kind: 'new' }); }
    } else v.tags.set(st.actor, { text: st.value === 2 ? 'JOINS CLUB' : 'LEAVES CLUB', kind: 'new' });
  }
  if (s.stage === 'see' || s.stage === 'name' || s.stage === 'stata') {
    // June, with what changed since September: new friendships, and the pupils who changed club.
    const sept = L.FRAMES[s.cls][0];
    for (const [i, j] of L.tieList(m)) if (!sept.ties.has(`${i}>${j}`)) v.edgeClass.set(`${i}>${j}`, 'edge-new');
    for (const n of L.NODES) if (sept.z[n.id - 1] !== m.z[n.id - 1]) v.tags.set(n.id, { text: L.inClub(m, n.id) ? 'JOINED' : 'LEFT', kind: 'note' });
  }
  return v;
}

function phase(s) {
  return { question: 0, guess: 1, replay: L.bothSeen(s) ? 3 : 2, see: 3, name: 4, stata: 5 }[s.stage];
}

function meter(m, label) {
  const a = L.alike(m);
  return `<p class="count"><span class="big">${a.alike}</span> of ${a.total} friendships join pupils who are alike <span class="muted">(${L.pct(a)}%, ${esc(label)})</span></p>`;
}

function classSwitch(s) {
  return segmented({ label: 'Class', value: s.cls, action: 'cls', options: Object.values(L.CLASSES).map((c) => [c.key, `${c.name}${s.seen.includes(c.key) ? ' ✓' : ''}`]) });
}

function waveButtons(s) {
  const at = L.WAVE_AT[s.cls];
  return `<p class="waves">Jump to: ${L.WAVES.map((w, k) => button(w, 'step', { arg: at[k], key: `wave-${k}`, pressed: s.step === at[k] })).join(' ')}</p>`;
}

function replayCard(s, ui) {
  const c = L.CLASSES[s.cls];
  const last = L.STEPS[s.cls].length;
  const m = L.FRAMES[s.cls][s.step];
  const w = L.waveOf(s.cls, s.step);
  const where = w != null ? L.WAVES[w] : `Between ${L.WAVES[L.periodOf(s.cls, s.step) - 1]} and ${L.WAVES[L.periodOf(s.cls, s.step)]}`;
  const what = s.step === 0 ? 'September: the same start for both classes. Press Play, or Next ▶ to go one mini-step at a time.' : L.describeStep(s.cls, s.step);
  return card(`<h3>${c.name}: pupils ${c.how}</h3>
    ${classSwitch(s)}
    ${stepper({ step: s.step, last, label: 'Mini-step', playing: ui.playing })}
    ${waveButtons(s)}
    <p class="newly"><strong>${where}.</strong> ${esc(what)}</p>
    ${meter(m, w != null ? where : `after mini-step ${s.step}`)}
    ${s.step === last ? result(`<p><strong>June in ${c.name}: ${frac(L.alike(m))} friendships alike.</strong> In September it was ${frac(SEPT)}.</p>${s.seen.length < 2 ? `<p>Now click <strong>${L.CLASSES[s.cls === 'a' ? 'b' : 'a'].name}</strong> above and play its year.</p>` : ''}`, null) : ''}`);
}

function guessCard(s) {
  return card(`${choice({ legend: 'Why are friends in this class alike?', name: 'g', action: 'guess', value: s.guess, options: L.GUESS_OPTIONS })}
    ${button('Replay the year →', 'replay', { primary: true, disabled: !s.guess })}`);
}

function compareTable() {
  const row = (label, f) => [label, f(YEAR.a, 'a'), f(YEAR.b, 'b')];
  return table(['', 'Class A', 'Class B'], [
    row('Friendships alike: September → June', (_y, c) => `${frac(SEPT)} → ${frac(JUNE[c])}`),
    row('New friendships between pupils who were alike', (y) => `${y.newAlike} of ${y.created}`),
    row('Ended friendships between pupils who were not alike', (y) => `${y.lostUnlike} of ${y.dissolved}`),
    row('Club changes that matched most of their friends', (y) => `${y.toward} of ${y.changers}`),
  ], 'September → February → June, counted between the waves (what a survey sees)');
}

function seeCard(s) {
  const verdict = L.judgeGuess(s.guess);
  const said = Object.fromEntries(L.GUESS_OPTIONS)[s.guess];
  const line = verdict === 'right' ? 'Right: the June picture alone cannot tell you.'
    : verdict === 'lucky' ? 'Class A did choose, so you were right about this class. But the June picture alone could not have told you: Class B looks the same.'
      : 'Not in Class A. Its pupils chose friends like themselves; Class B became alike, and ends with the same picture. So the June picture alone could not have told you.';
  return `${result(`<p>You said: <strong>${esc(said)}</strong>. ${line}</p>
      <p><strong>Both classes:</strong> ${frac(SEPT)} friendships alike in September, ${frac(JUNE.a)} in June.</p>`, verdict === 'wrong' ? false : verdict === 'right' ? true : null)}
    ${card(`<h3>What tells them apart: the changes between the waves</h3>${compareTable()}
      <p>In Class A every new friendship joined pupils who were already alike (${YEAR.a.newAlike} of ${YEAR.a.created}), and only ${YEAR.a.toward} of the ${YEAR.a.changers} club changes matched friends. In Class B new friendships were a mixed bag (${YEAR.b.newAlike} of ${YEAR.b.created} alike), but ${YEAR.b.toward} of ${YEAR.b.changers} club changes followed the friends.</p>
      ${classSwitch(s)}
      <p class="small muted">The board shows ${L.CLASSES[s.cls].name} in June: thick violet lines are friendships made during the year, “JOINED” and “LEFT” mark club changes.</p>
      ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain')}`;
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'question') {
    parts.push(brief({
      title: 'Friends end up alike',
      text: `<p>Sixteen pupils start a school year. An arrow means “names as a friend”. Squares are in a sport club, circles are not.</p>
        <p>In September only ${frac(SEPT)} friendships (${L.pct(SEPT)}%) join two pupils who are alike: both in a club, or both not.</p>`,
      goal: 'Friends end up alike. Did they choose each other, or did they become alike?',
    }));
    parts.push(card(`${meter(L.FRAMES.a[0], 'September')}${button('Show the class in June →', 'toGuess', { primary: true })}`));
    return parts.join('');
  }
  if (s.stage === 'guess') {
    parts.push(brief({
      title: 'Class A in June',
      text: `<p>By June, ${frac(JUNE.a)} friendships (${L.pct(JUNE.a)}%) join pupils who are alike. Some friendships ended, new ones began, and some pupils joined or left a club.</p>
        <p class="small">You only have this June picture, not the changes that led to it. Choose one answer, then press “Replay the year”.</p>`,
      goal: 'Guess first: why are friends in this class alike now?',
    }));
    parts.push(guessCard(s));
    return parts.join('');
  }
  if (s.stage === 'replay') {
    parts.push(brief({
      title: 'Replay the year, one mini-step at a time',
      text: `<p>In each mini-step <strong>one</strong> pupil makes <strong>one</strong> small change: names a new friend, drops one, or joins or leaves a club. Nobody changes everything at once.</p>
        <p>The surveys only see three moments (the <em>waves</em>): ${list(L.WAVES)}.</p>
        <p class="small">What to look for: does a pupil name a new friend who is <em>already</em> alike (choosing), or does a pupil join or leave a club to match their friends (becoming alike)?</p>`,
      goal: L.bothSeen(s) ? 'You have seen both classes.' : 'Watch Class A to June, then switch to Class B (the Class buttons below) and watch it to June. Both start from the same September.',
    }));
    parts.push(replayCard(s, ui));
    if (L.bothSeen(s)) parts.push(card(`<p>Two classes, two different years, and the same June: ${frac(JUNE.a)} and ${frac(JUNE.b)}.</p>${button('Next: compare the two years →', 'toSee', { primary: true })}`, 'explain'));
    return parts.join('');
  }
  if (s.stage === 'see') {
    parts.push(`<div class="card brief"><h2 tabindex="-1">Same June, different years</h2>
      <p>Class A pupils <strong>chose</strong> friends who were like them. Class B pupils <strong>became</strong> like their friends.</p></div>`);
    parts.push(seeCard(s));
    return parts.join('');
  }
  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Selection and influence</h2>
    <p>One snapshot cannot separate them. The order of the changes can.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>Friends who are alike can come from two processes, and both end in the same picture. To tell them apart you need several waves of the <em>same</em> people, with their friendships <em>and</em> their behaviour, and a model of how each change happens.</p>`, [
    { term: 'Selection', text: `Choosing friends who are like you (Class A). In <code>nwsaom</code>: the network effect <code>behsim</code>, a preference for friends with a similar behaviour.` },
    { term: 'Influence', text: `Becoming like your friends (Class B). In <code>nwsaom</code>: the behaviour effect <code>avalt</code>, a pull towards the friends’ average (or <code>avsim</code>).` },
    { term: 'Mini-step', text: 'One actor makes one small change: one tie, or one step in the behaviour. A stochastic actor-oriented model (SAOM) imagines the time between two waves as a long chain of such steps.' },
    { term: 'Rate', text: 'How often, on average, each pupil gets a chance to change a friendship (network rate) or their club (behaviour rate) between two waves. Stata reports one rate per period.' },
    { term: 'Evaluation function', text: 'The score a pupil gives each possible change, including no change; higher scores are more likely to be chosen. Its parts are the effects: <code>outdegree</code> (the cost of naming a friend), <code>reciprocity</code> (naming someone who names you), <code>behsim</code>, <code>avalt</code> and so on. Their weights are what the model estimates.' },
    { term: 'Co-evolution', text: 'The network and the behaviour change together, each shaping the other. Here a pupil’s club changed what friendships they chose (A), or the friends changed the club (B).' },
    { term: 'What the model adds', text: `Here the two years were simulated with strengths we chose, so we know the answer. With real data the mini-steps are never seen. The SAOM simulates many possible years between the observed waves and finds the strengths of selection and influence (and how often people get to change) that reproduce the waves, with standard errors.` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const browser = table(['', 'Class A', 'Class B'], [
    ['Friendships (Sept / Feb / June)', ...['a', 'b'].map((c) => L.WAVE_AT[c].map((k) => L.alike(L.FRAMES[c][k]).total).join(' / '))],
    ['…of them alike', ...['a', 'b'].map((c) => L.WAVE_AT[c].map((k) => L.alike(L.FRAMES[c][k]).alike).join(' / '))],
    ['Kept / created / dissolved, Sept → Feb', ...['a', 'b'].map((c) => { const p = YEAR[c].periods[0]; return `${p.kept} / ${p.created} / ${p.dissolved}`; })],
    ['Kept / created / dissolved, Feb → June', ...['a', 'b'].map((c) => { const p = YEAR[c].periods[1]; return `${p.kept} / ${p.created} / ${p.dissolved}`; })],
    ['Club up / down / same, Sept → Feb', ...['a', 'b'].map((c) => { const p = YEAR[c].periods[0]; return `${p.up} / ${p.down} / ${p.stay}`; })],
    ['Club up / down / same, Feb → June', ...['a', 'b'].map((c) => { const p = YEAR[c].periods[1]; return `${p.up} / ${p.down} / ${p.stay}`; })],
  ], 'Computed in the browser. nwsaom describe reports the same counts (r(waves), r(periods), r(behchange)).');
  const readOn = `<h4>Read on</h4><ul>
    <li><a href="${READ}#a-model-with-selection-and-influence" target="_blank" rel="noopener">nwsaom Tutorial 4: Selection and influence</a> <span class="muted small">the same model on the Glasgow pupils and their drinking</span></li>
    <li><a href="https://nwcommands.org/nwsaom/tutorial-1-first-saom/#what-a-saom-does-in-three-sentences" target="_blank" rel="noopener">nwsaom Tutorial 1: A first SAOM</a> <span class="muted small">mini-steps, rates and the first model</span></li>
    <li><a href="https://nwcommands.org/tutorials/20-intro-longitudinal-models/#stochastic-actor-oriented-models-saom" target="_blank" rel="noopener">Intro to longitudinal network models</a> <span class="muted small">SAOM next to REM and DyNAM</span></li></ul>`;
  // stataCard links only the core tutorials; the package tutorials go in by hand at the end of the card.
  parts.push(stataCard({
    doFile: 'saom-steps.do',
    files: [
      { name: 'saom_pupils.csv', desc: `${L.NODES.length} pupils: id, name, and the sport club (1 = in a club) in each wave of Class A and Class B` },
      { name: 'saom_ties.csv', desc: 'the friendships: class, wave, who names whom' },
      { name: 'saom_fit_pupils.csv', desc: `two larger simulated classes of ${FIT_N} pupils (A: selection, B: influence) for the fit: the club in each wave` },
      { name: 'saom_fit_ties.csv', desc: 'their friendships: class, wave, who names whom' },
      { name: 'saom-steps.do', desc: 'builds the networks, describes the changes of the 16-pupil classes and fits the same SAOM to the two larger classes' },
    ],
    code: `nwset, mat(a1) directed name(class_a1)      // and a2 a3 b1 b2 b3
nwsaom describe, waves(class_a1 class_a2 class_a3) behavior(club_a1 club_a2 club_a3)
* the fit: 16 pupils are too few, so two larger classes of ${FIT_N}, simulated the same way
nwsaom, waves(big_a1 big_a2 big_a3) outdegree reciprocity behsim ///
    behavior(club_a1 club_a2 club_a3) linear avalt seed(1)
nwsaom, waves(big_b1 big_b2 big_b3) outdegree reciprocity behsim ///
    behavior(club_b1 club_b2 club_b3) linear avalt seed(1)`,
    log: ui.text('data/saom-steps_output.log'),
    browser,
    followUp: `<p>Predict first: in which class will <code>behsim</code> (selection) be positive, and in which <code>avalt</code> (influence)? Then look at the standard errors. In the run above the signs come out as the classes were made (<code>behsim</code> 3.1 in Class A, <code>avalt</code> 2.6 in Class B), but neither is significant at 5%: 45 pupils and two periods with a dozen club changes each are little data for telling selection from influence. The other two, <code>avalt</code> −4.0 in Class A and <code>behsim</code> −0.26 in Class B, are far from significant: read them as “no evidence”, not as effects in the other direction. How many more changes would you want? Then fit Class A again <em>without</em> <code>behsim</code>. Does <code>avalt</code> take over some of the work that selection did?</p>`,
  }).replace('</section>', `${readOn}</section>`));
  return parts.join('');
}


function inspector(s, id) {
  const m = frameOf(s);
  const out = L.friendsOf(m, id);
  const inn = L.tieList(m).filter(([, j]) => j === id).map(([i]) => i);
  const g = L.GROUPS[L.inClub(m, id) ? 'club' : 'out'];
  const alikeOut = out.filter((j) => m.z[j - 1] === m.z[id - 1]).length;
  return `<div class="card inspect"><h3>${groupIcon(g)} ${nm(id)} <span class="soc-name">${g.name}</span></h3>
    <p><strong>Names ${plural(out.length, 'friend')}</strong>${out.length ? `: ${list(out.map(nm))} (${alikeOut} alike)` : ''}.</p>
    <p>Named by ${inn.length ? list(inn.map(nm)) : 'nobody'}.</p></div>`;
}

const PLAY_MS = 520;

createExercise({
  slug: 'saom-steps',
  board: { nodes: BOARD_NODES, edges: L.tieList(L.FRAMES.a[0]), directed: true, groups: L.GROUPS, title: 'A class of 16 pupils' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lg-new" aria-hidden="true">NEW</span> The pupil who acts in this mini-step' },
    { html: '<svg class="icon" viewBox="0 0 40 16" aria-hidden="true" style="width:2.2em"><line x1="2" y1="8" x2="38" y2="8" stroke="#6a2fd0" stroke-width="5"/></svg> New friendship' },
    { html: '<svg class="icon" viewBox="0 0 40 16" aria-hidden="true" style="width:2.2em"><line x1="2" y1="8" x2="38" y2="8" stroke="#c0392b" stroke-width="4" stroke-dasharray="4 6"/></svg> Dropped friendship' },
  ],
  legendNote: 'An arrow from A to B: A names B as a friend. Two arrows: both name each other.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s) => s,
  actions: {
    toGuess: (s) => ({ state: L.toGuess(s), say: `Class A in June: ${frac(JUNE.a)} friendships join pupils who are alike.`, focus: 'heading' }),
    guess: (s, { value }) => L.setGuess(s, value),
    replay: (s, _p, ui) => {
      const next = L.startReplay(s);
      if (next === s) return s;
      if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) setTimeout(() => ui.play('step', 0, L.STEPS.a.length, PLAY_MS), 50);
      return { state: next, say: 'Class A in September. The year plays one mini-step at a time.', focus: 'heading' };
    },
    step: (s, { arg }) => {
      const next = L.stepTo(s, Number(arg));
      const m = L.FRAMES[next.cls][next.step];
      const w = L.waveOf(next.cls, next.step);
      const what = next.step === 0 ? 'September.' : L.describeStep(next.cls, next.step);
      return { state: next, say: `${w != null ? `${L.WAVES[w]}. ` : ''}${what} ${frac(L.alike(m))} friendships alike.` };
    },
    'step-play': (s, _p, ui) => { ui.play('step', s.step, L.STEPS[s.cls].length, PLAY_MS); return undefined; },
    cls: (s, { arg }) => {
      const next = L.switchClass(s, arg);
      return { state: next, say: `${L.CLASSES[arg].name}: pupils ${L.CLASSES[arg].how}. ${next.step === 0 ? 'September.' : 'June.'}` };
    },
    toSee: (s) => ({ state: { ...s, stage: 'see', cls: 'a', step: L.STEPS.a.length }, focus: 'heading' }),
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
