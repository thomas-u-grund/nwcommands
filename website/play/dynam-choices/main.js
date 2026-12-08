// Who acts, and whom do they choose? The rate and the choice of a DyNAM. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const pc = (p) => `${L.pctOf(p)}%`;
const READ = 'https://nwcommands.org/nwdynam/tutorial-1-first-dynam/';
const S = L.SENDER, POP = L.POPULAR;
const rateOf = (id) => L.RATE.find((r) => r.id === id);
const choiceOf = (id) => L.CHOICE.find((r) => r.id === id);
const TOPC = L.top(L.CHOICE);
const T = L.THETA;
const n = L.NODES.length;
const received = (id) => L.EVENTS.filter(([, b]) => b === id).length;

function chip(id) {
  return `<span class="chip">${groupIcon(L.GROUPS[L.NODES[id - 1].group])}${nm(id)}</span>`;
}

function view(s) {
  const v = { rings: new Map(), sub: new Map(), badges: new Map(), edgeClass: new Map(), edgeLabel: new Map(),
    description: `${n} colleagues; an arrow from A to B means A has written to B. ${L.EVENTS.length} messages so far.` };
  if (s.stage === 'rate') {
    if (s.rateGuess) v.rings.set(s.rateGuess, 'selected');
    return v;
  }
  if (s.stage === 'rateSeen') {
    for (const r of L.RATE) v.sub.set(r.id, `writes next: ${pc(r.p)}`);
    v.badges.set(S, { text: '1', kind: 'ok' });
    v.rings.set(S, 'mark');
    if (s.rateGuess && s.rateGuess !== S) v.rings.set(s.rateGuess, 'selected');
    if (s.choiceGuess) v.rings.set(s.choiceGuess, 'pick');
    for (const [i, j] of L.tieList()) if (i === S) v.edgeClass.set(`${i}>${j}`, 'edge-pos');
    return v;
  }
  // choice, name, stata: the choices of the explored sender
  const who = s.stage === 'choice' ? s.explore : S;
  const rows = L.choiceTable(who);
  const best = L.top(rows);
  for (const r of rows) v.sub.set(r.id, `chosen: ${pc(r.p)}`);
  v.sub.set(who, 'writes');
  v.rings.set(who, 'mark');
  v.badges.set(best.id, { text: '1', kind: 'ok' });
  if (s.stage === 'choice' && s.choiceGuess && who === S) v.rings.set(s.choiceGuess, 'pick');
  for (const [i, j] of L.tieList()) {
    const k = `${i}>${j}`;
    if (i === who) v.edgeClass.set(k, 'edge-pos');
    else if (j === who) { v.edgeClass.set(k, 'edge-hot'); v.edgeLabel.set(k, 'reply?'); }
    else v.edgeClass.set(k, 'edge-dim');
  }
  return v;
}

function phase(s) {
  return { rate: s.rateGuess ? 1 : 0, rateSeen: 2, choice: 3, name: 4, stata: 5 }[s.stage];
}

function logCard() {
  const row = ([a, b], k) => `<li value="${k + 1}">${nm(a)} → ${nm(b)}</li>`;
  const last = L.EVENTS.slice(-6);
  return card(`<h3>The latest messages</h3>
    <ol class="msglog">${last.map((e, k) => row(e, L.EVENTS.length - 6 + k)).join('')}</ol>
    <details><summary>All ${L.EVENTS.length} messages</summary><ol class="msglog">${L.EVENTS.map(row).join('')}</ol></details>`);
}

function rateTableHtml() {
  return table(['Person', 'Has written to', 'Has heard from', 'Score', 'Writes next'],
    L.RATE.map((r) => [`${groupIcon(L.GROUPS[L.NODES[r.id - 1].group])} ${nm(r.id)}`, r.outdeg, r.indeg, r.score.toFixed(2), `<strong>${pc(r.p)}</strong>`]),
    `Score = ${T.rate.outdeg.toFixed(2)} × has written to + ${T.rate.indeg.toFixed(2)} × has heard from (numbers of different people). Chance = e<sup>score</sup> / the sum over all ${n}.`);
}

function choiceTableHtml(who) {
  const rows = L.choiceTable(who);
  const yes = (x) => (x ? 'yes' : '–');
  return table(['Person', `${esc(L.nameOf(who))} wrote to them`, `They wrote to ${esc(L.nameOf(who))}`, 'People writing to them', 'Score', 'Chosen'],
    rows.map((r) => [`${groupIcon(L.GROUPS[L.NODES[r.id - 1].group])} ${nm(r.id)}`, yes(r.inertia), yes(r.recip), r.indeg, r.score.toFixed(2), `<strong>${pc(r.p)}</strong>`]),
    `Score = ${T.choice.inertia} × wrote to them + ${T.choice.recip} × they wrote to ${esc(L.nameOf(who))} + ${T.choice.indeg} × people writing to them. Chance = e<sup>score</sup> / the sum over the other ${n - 1}.`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'rate') {
    parts.push(brief({
      title: 'The 41st message',
      text: `<p>Ten colleagues in a small company. Over two days they sent ${L.EVENTS.length} messages. An arrow from A to B means A has written to B at least once. Shapes show the teams.</p>
        <p>Almost everyone writes to ${nm(POP)}, the team lead: ${L.indeg(POP)} different people have.</p>
        <p class="small">Hint: hover over or tap a person to see whom they have written to and who has written to them. The messages are listed below.</p>`,
      goal: 'Guess first: who sends the next message? Click a person on the board, then press the button.',
    }));
    parts.push(card(`<h3>Your guess</h3><p class="chips">${s.rateGuess ? chip(s.rateGuess) : '<span class="muted">nobody yet: click a person on the board</span>'}</p>
      ${button('Show who is likely to write →', 'showRate', { primary: true, disabled: !s.rateGuess })}`));
    parts.push(logCard());
    return parts.join('');
  }
  if (s.stage === 'rateSeen') {
    const g = rateOf(s.rateGuess), rank = L.rankOf(L.RATE, s.rateGuess);
    const popR = L.rankOf(L.RATE, POP);
    parts.push(brief({
      title: 'Decision 1: who acts?',
      text: `<p>A model gives every person a chance of writing next. The chances are now under the names on the board; together they make 100%.</p>
        <p>Here the chance grows with the number of different colleagues someone has written to, and only a little with how many have written to them. These weights are example values; step 6 shows what Stata estimates from these messages.</p>`,
    }));
    parts.push(result(`<p>You picked ${nm(s.rateGuess)}: ${pc(g.p)}, number ${rank} of ${n}. ${s.rateGuess === S ? 'Spot on.' : ''}</p>
      <p><strong>Most likely: ${nm(S)}, ${pc(rateOf(S).p)}.</strong> ${nm(S)} has written to ${rateOf(S).outdeg} different people, more than anyone.
      ${nm(POP)} gets mail from ${rateOf(POP).indeg} people but has written to only ${rateOf(POP).outdeg}: ${pc(rateOf(POP).p)}, ${popR === n ? 'the least likely of all' : `number ${popR} of ${n}`}.</p>
      <p>Nobody is a sure thing: even ${nm(S)} has less than one chance in five. The model says who is <em>more likely</em> to write, not who will.</p>`, s.rateGuess === S));
    parts.push(card(`<details><summary>How the chances are computed</summary>${rateTableHtml()}</details>`));
    parts.push(card(`<h3>Decision 2: whom do they choose?</h3>
      <p>Say ${nm(S)} writes the next message. Whom to? Click a person on the board (not ${nm(S)}), then press the button.</p>
      <p class="small">Green arrows: whom ${nm(S)} has written to before. Hover over ${nm(S)} to see who has written to him.</p>
      <p class="chips">${s.choiceGuess ? chip(s.choiceGuess) : '<span class="muted">click a person on the board</span>'}</p>
      ${button(`Show whom ${nm(S)} is likely to choose →`, 'showChoice', { primary: true, disabled: !s.choiceGuess })}`, 'explain'));
    parts.push(logCard());
    return parts.join('');
  }
  if (s.stage === 'choice') {
    const g = choiceOf(s.choiceGuess), rank = L.rankOf(L.CHOICE, s.choiceGuess);
    parts.push(brief({
      title: `Decision 2: whom does ${nm(S)} choose?`,
      text: `<p>Now the reasons are about the person being chosen, seen from ${nm(S)}: has he written to them before, have they written to him, and how many people write to them.</p>`,
    }));
    parts.push(result(`<p>You picked ${nm(s.choiceGuess)}: ${pc(g.p)}, number ${rank} of ${n - 1}. ${s.choiceGuess === TOPC.id ? 'Spot on.' : ''}</p>
      <p><strong>Most likely: ${nm(TOPC.id)}, ${pc(TOPC.p)}.</strong> ${nm(TOPC.id)} wrote to ${nm(S)} (message ${L.EVENTS.findIndex(([a, b]) => a === TOPC.id && b === S) + 1}) and has had no reply. With these example values, replying (${T.choice.recip}) counts for more than writing to someone again (${T.choice.inertia}).
      ${nm(POP)}, the most popular, gets only ${pc(choiceOf(POP).p)}: ${nm(S)} and ${nm(POP)} have never written to each other, and each person writing to ${nm(POP)} adds only ${T.choice.indeg}.</p>`, s.choiceGuess === TOPC.id));
    const who = s.explore;
    parts.push(card(`<h3>${who === S ? `If ${nm(S)} writes` : `If ${nm(who)} writes instead`}</h3>
      ${choiceTableHtml(who)}
      <p class="small">Green arrows: ${nm(who)} has written to them. Amber arrows marked “reply?”: they have written to ${nm(who)}.</p>
      <p>Click anyone on the board to see whom <em>they</em> would choose.${who !== S ? ` ${button(`Back to ${nm(S)}`, 'explore', { arg: S })}` : ''}</p>
      ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
    return parts.join('');
  }
  // name + stata
  const ben = L.sent(S, 2);
  parts.push(`<div class="card brief"><h2 tabindex="-1">Two decisions per event</h2>
    <p>Every message answers two questions: who acts, and whom they choose. The person most often chosen can be the one least likely to act: ${nm(POP)} received ${received(POP)} of the ${L.EVENTS.length} messages and sent ${plural(L.messagesBy(POP), 'message')}.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>${nm(POP)} receives the most and writes the least. ${nm(S)} writes the most, and his most likely choice is the colleague waiting for a reply.</p>`, [
    { term: 'Relational event', text: 'One act from one actor to another at a known moment: here a message. The data are a list of events in time order.' },
    { term: 'Dynamic network actor model (DyNAM)', text: 'Splits each event into two sub-models, given everything that happened before.' },
    { term: 'Rate sub-model', text: `Who acts next. All ${n} are candidates; the effects describe the writer: <code>outdeg</code> (has written to how many people) and <code>indeg</code> (has heard from how many). In Stata: <code>nwdynam office, submodel(rate)</code>.` },
    { term: 'Choice sub-model', text: `Whom the writer picks, among the other ${n - 1}. <code>inertia</code>: has written to them before; <code>recip</code>: they wrote first, so this is a reply; <code>indeg</code>: how many people write to them. In Stata: <code>nwdynam office</code>.` },
    { term: 'Conditional logit', text: 'Each candidate gets a score, the sum of coefficient × statistic; the chance is e<sup>score</sup> divided by the sum over all candidates. Only the order of the events matters, not the time between them.' },
    { term: 'What the model adds', text: `Here the coefficients are example values (the estimates of nwdynam Tutorial 1, on a company’s emails). <code>nwdynam</code> estimates them from all ${L.EVENTS.length} messages, with standard errors, and lets you add effects such as same team. Note that <code>inertia</code> counts whether, not how often: ${nm(S)} wrote to Ben ${plural(ben, 'time')}, but Ben counts the same as Ana (<code>weightedinertia</code> would count).` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const browser = `${table(['Person', 'Written to', 'Heard from', 'Writes next'], L.RATE.map((r) => [nm(r.id), r.outdeg, r.indeg, r.p.toFixed(3)]), 'Rate, with the example values 0.30 (outdeg) and 0.03 (indeg)')}
    ${table(['Person', 'inertia', 'recip', 'indeg', `Chosen by ${nm(S)}`], L.CHOICE.map((r) => [nm(r.id), r.inertia, r.recip, r.indeg, r.p.toFixed(3)]), 'Choice, with the example values 1.76, 2.92 and 0.11')}`;
  parts.push(card(`<h3>Example values and estimates</h3>
    <p>The browser used example values. Fitted to these ${L.EVENTS.length} messages, <code>nwdynam</code> gives different numbers (see the Stata output below):</p>
    <ul><li>Choice: <code>recip</code> 1.40 is clearly positive (replies are likely) and <code>indeg</code> 0.19 just so; <code>inertia</code> 0.30 cannot be told apart from zero (p = 0.49).</li>
    <li>Rate: <code>indeg</code> −0.47 is negative: people who hear from many write less, like ${nm(POP)}. <code>outdeg</code> −0.19 cannot be told apart from zero (p = 0.36).</li></ul>
    <p class="small">${L.EVENTS.length} messages are few. Read the standard error and p-value before calling something an effect.</p>`));
  const readOn = `<h4>Read on</h4><ul>
    <li><a href="${READ}#the-choice-sub-model" target="_blank" rel="noopener">nwdynam Tutorial 1: A first DyNAM</a> <span class="muted small">the choice and the rate sub-model on 631 company emails</span></li>
    <li><a href="https://nwcommands.org/nwdynam/tutorial-2-effects/" target="_blank" rel="noopener">nwdynam Tutorial 2: Effects</a> <span class="muted small">covariates such as same team, closure, recency</span></li>
    <li><a href="https://nwcommands.org/tutorials/20-intro-longitudinal-models/#dynamic-network-actor-models-dynam" target="_blank" rel="noopener">Intro to longitudinal network models</a> <span class="muted small">DyNAM next to SAOM and REM</span></li></ul>`;
  // stataCard links only the core tutorials; the package tutorials go in by hand at the end of the card.
  parts.push(stataCard({
    doFile: 'dynam-choices.do',
    files: [
      { name: 'dynam_messages.csv', desc: `${L.EVENTS.length} messages in time order: sender, receiver, t` },
      { name: 'dynam_people.csv', desc: `${n} colleagues: id, name, team` },
      { name: 'dynam-choices.do', desc: 'declares the events, recomputes the chances above by hand and fits both sub-models' },
    ],
    code: `nwset sender receiver, directed eventtime(t) name(office)
* who writes next, by hand with the example values
generate double rate_score = 0.30 * wrote_to + 0.03 * heard_from
* the two sub-models, estimated from all ${L.EVENTS.length} messages
nwdynam office                    // choice: inertia recip indeg
nwdynam office, submodel(rate)    // rate: indeg outdeg`,
    log: ui.text('data/dynam-choices_output.log'),
    browser,
    followUp: `<p>Predict first: do these colleagues prefer to write within their own team? Write down the sign you expect for <code>same(team)</code>, then run <code>nwdynam office, inertia recip indeg same(team)</code>. Count the messages within and between teams in the log: does the answer make sense?</p>`,
  }).replace('</section>', `${readOn}</section>`));
  return parts.join('');
}

function inspector(s, id) {
  const g = L.GROUPS[L.NODES[id - 1].group];
  const to = L.IDS.filter((j) => L.TIES.has(`${id}>${j}`));
  const from = L.IDS.filter((j) => L.TIES.has(`${j}>${id}`));
  return `<div class="card inspect"><h3>${groupIcon(g)} ${nm(id)} <span class="soc-name">${g.name}</span></h3>
    <p><strong>Sent ${plural(L.messagesBy(id), 'message')}</strong>${to.length ? ` to ${list(to.map((j) => `${nm(j)}${L.sent(id, j) > 1 ? ` (×${L.sent(id, j)})` : ''}`))}` : ''}.</p>
    <p>Heard from ${from.length ? list(from.map(nm)) : 'nobody'}.</p></div>`;
}

createExercise({
  slug: 'dynam-choices',
  board: { nodes: L.NODES, edges: L.tieList(), directed: true, groups: L.GROUPS, title: 'Ten colleagues and their messages' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg" style="background:var(--ok);color:#fff" aria-hidden="true">1</span> Most likely' },
    { html: '<svg class="icon" viewBox="0 0 40 16" aria-hidden="true" style="width:2.2em"><line x1="2" y1="8" x2="38" y2="8" stroke="#1a7f37" stroke-width="5"/></svg> Has written to them' },
    { html: '<svg class="icon" viewBox="0 0 40 16" aria-hidden="true" style="width:2.2em"><line x1="2" y1="8" x2="38" y2="8" stroke="#f2b705" stroke-width="7"/></svg> “reply?” they wrote first' },
  ],
  legendNote: 'An arrow from A to B: A has written to B at least once. Teams do not enter the model here.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    const next = L.pick(s, id);
    if (next === s) return s.stage === 'rateSeen' && id === S ? { state: s, say: `${L.nameOf(S)} is the writer. Choose someone else.` } : s;
    if (s.stage === 'rate') return { state: next, say: next.rateGuess ? `Your guess: ${L.nameOf(id)} writes next.` : 'Guess removed.' };
    if (s.stage === 'rateSeen') return { state: next, say: next.choiceGuess ? `Your guess: ${L.nameOf(S)} writes to ${L.nameOf(id)}.` : 'Guess removed.' };
    const best = L.top(L.choiceTable(id));
    return { state: next, say: `If ${L.nameOf(id)} writes, the most likely choice is ${L.nameOf(best.id)}, ${pc(best.p)}.` };
  },
  actions: {
    showRate: (s) => ({ state: L.showRate(s), say: `Most likely to write: ${L.nameOf(S)}, ${pc(rateOf(S).p)}. ${L.nameOf(POP)}: ${pc(rateOf(POP).p)}.`, focus: 'heading' }),
    showChoice: (s) => ({ state: L.showChoice(s), say: `If ${L.nameOf(S)} writes, the most likely choice is ${L.nameOf(TOPC.id)}, ${pc(TOPC.p)}.`, focus: 'heading' }),
    explore: (s, { arg }) => ({ state: L.pick(s, Number(arg)), say: `Back to ${L.nameOf(S)}.` }),
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
