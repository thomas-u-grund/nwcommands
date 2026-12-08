// Who writes next? Relational events. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, numberGuess, segmented, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const msg = (from, to) => `${nm(from)} → ${nm(to)}`;
const pct = (x) => `${(100 * x).toFixed(1)}%`;
const share = (x) => (Math.abs(x - 1 / (L.N - 1)) < 1e-9 ? '1/7' : x === 0 ? '0' : x === 1 ? '1' : x.toFixed(2).replace(/0$/, ''));
const H = L.HISTORY.length;
const LAST = L.HISTORY.at(-1);
const C0 = L.counts(L.HISTORY);
const MODEL_LABEL = { none: 'Nothing', repeat: 'Repeating', reply: 'Replying', both: 'Both' };
const ROWS = Object.fromEntries(Object.keys(L.MODELS).map((m) => [m, L.chances(L.HISTORY, L.MODELS[m])]));
const BOTH = ROWS.both;
const TOP = BOTH[0];
const NEXT_ROW = L.find(BOTH, ...L.NEXT);

/** The history as arcs: each ordered pair once, with how often it was sent. */
const ARC_COUNT = new Map();
for (const [a, b] of L.HISTORY) ARC_COUNT.set(`${a}>${b}`, (ARC_COUNT.get(`${a}>${b}`) ?? 0) + 1);
const ARCS = [...ARC_COUNT.keys()].map((k) => k.split('>').map(Number));

/** The most likely messages to mark on the board: whole groups of equal rates, at most 3 messages. */
function topMessages(rows) {
  const out = [];
  for (const r of rows) {
    const group = rows.filter((x) => x.rate === r.rate);
    if (out.includes(r)) continue;
    if (out.length + group.length > 3) break;
    out.push(...group);
  }
  return out;
}
const line = (cls) => `<svg class="lg-line" viewBox="0 0 40 14" aria-hidden="true"><line class="edge ${cls}" x1="3" y1="7" x2="37" y2="7"/></svg>`;
const above = (rows, r) => rows.filter((x) => x.rate > r.rate + 1e-12).length;

function view(s) {
  const edges = ARCS.map((e) => [...e]);
  const edgeClass = new Map([[`${LAST[0]}>${LAST[1]}`, 'edge-hot']]);
  const edgeLabel = new Map([...ARC_COUNT].filter(([, n]) => n > 1).map(([k, n]) => [k, `×${n}`]));
  edgeLabel.set(`${LAST[0]}>${LAST[1]}`, 'last');
  const rings = new Map(), tags = new Map(), badges = new Map();
  const v = { edges, edgeClass, edgeLabel, rings, tags, badges, description: `Eight colleagues, ${H} messages so far. ${[...ARC_COUNT].map(([k, n]) => { const [a, b] = k.split('>').map(Number); return `${L.nameOf(a)} to ${L.nameOf(b)}${n > 1 ? ` ${n} times` : ''}`; }).join('; ')}. The last message: ${L.nameOf(LAST[0])} to ${L.nameOf(LAST[1])}.` };
  const pick = s.pick ? L.candidate(s.pick) : null;
  const addArc = (a, b, cls) => {
    const k = `${a}>${b}`;
    if (!ARC_COUNT.has(k) && !edges.some(([x, y]) => x === a && y === b)) edges.push([a, b]);
    if (edgeClass.get(k) !== 'edge-mark') edgeClass.set(k, cls);
  };
  if (s.stage === 'try' || s.stage === 'see') {
    const rows = ROWS[s.model];
    const top = topMessages(rows);
    for (const r of top) {
      addArc(r.from, r.to, 'edge-mark');
      const t = tags.get(r.from);
      tags.set(r.from, { text: t ? `${t.text} · #${r.rank}` : `#${r.rank} ${pct(r.chance)}`, kind: 'new' });
    }
    v.description += top.length ? ` Most likely next: ${top.map((r) => `${L.nameOf(r.from)} to ${L.nameOf(r.to)}, ${pct(r.chance)}`).join('; ')}.` : ' With no weights, all 56 possible messages are equally likely.';
  }
  if (pick && s.stage !== 'name' && s.stage !== 'stata') {
    addArc(pick.from, pick.to, 'edge-preview');
    rings.set(pick.from, 'pick');
    rings.set(pick.to, 'pick');
    badges.set(pick.from, { text: '?', kind: 'seed' });
  }
  if (s.revealed && s.stage === 'see') {
    const [a, b] = L.NEXT;
    addArc(a, b, 'edge-pos');
    tags.set(a, { text: `message ${H + 1}`, kind: 'note' });
  }
  if (s.stage === 'name' || s.stage === 'stata') {
    addArc(TOP.from, TOP.to, 'edge-mark');
    tags.set(TOP.from, { text: 'reply owed', kind: 'new' });
    tags.set(1, { text: 'repeats', kind: 'note' });
  }
  return v;
}

function phase(s) {
  return { guess: s.pick ? 1 : 0, try: 2, see: 3, name: 4, stata: 5 }[s.stage];
}

function logList() {
  return `<ol class="msglog" aria-label="The ${H} messages so far, in order">${L.HISTORY.map(([a, b], i) =>
    `<li${i === H - 1 ? ' class="last"' : ''}>${msg(a, b)}${i === H - 1 ? ' <span class="muted small">(last)</span>' : ''}</li>`).join('')}</ol>`;
}

const STORY = `<p>Eight colleagues share a team chat. Every arrow is a message; “×4” means four of them. Here are the first ${H}, in order:</p>`;

function candidateTable(rows, model) {
  const max = rows[0].chance;
  const body = L.CANDIDATES.map((c) => {
    const r = L.find(rows, c.from, c.to);
    return [`${c.key}. ${msg(c.from, c.to)}`, share(r.repeat), share(r.reply), r.rate.toFixed(1),
      `<span class="bar" style="--w:${Math.round((100 * r.chance) / max)}%" aria-hidden="true"></span> ${pct(r.chance)}`];
  });
  return table(['Message', 'Repeat', 'Reply', 'Rate', 'Chance'], body,
    `${MODEL_LABEL[model] === 'Nothing' ? 'No weights: every rate is 1' : `Rate = e<sup>${model === 'reply' ? '' : `${L.MODELS[model].repeat} × repeat`}${model === 'both' ? ' + ' : ''}${model === 'repeat' ? '' : `${L.MODELS[model].reply} × reply`}</sup>`}; chance = rate ÷ the sum of all ${L.PAIRS} rates (${rows.reduce((t, r) => t + r.rate, 0).toFixed(1)})`);
}

function modelCard(s) {
  const rows = ROWS[s.model];
  const top = rows[0];
  const tied = rows.filter((r) => r.rate === top.rate).length;
  const what = {
    none: `<p>If the history did not matter, all ${L.PAIRS} possible messages (8 people × 7 others) would be equally likely: ${pct(1 / L.PAIRS)} each.</p>`,
    repeat: `<p><strong>Repeat</strong> = the share of the sender's messages that went to this person. Ana sent ${C0.out.get(1)} messages, all to Ben: repeat = 1. Cleo sent ${C0.out.get(3)}, one to Dan: ${share(L.statistics(L.HISTORY, 3, 4).repeat)}. Ben has sent nothing yet, so his repeat is 1/7 for each of the 7 others.</p>`,
    reply: `<p><strong>Reply</strong> = the share of the messages the sender <em>received</em> that came from this person. Ben received ${C0.inn.get(2)}, all from Ana: reply = 1. Dan received ${C0.inn.get(4)}, one from Hana: ${share(L.statistics(L.HISTORY, 4, 8).reply)}.</p>`,
    both: `<p>Both count, with weights ${L.WEIGHTS.repeat} for repeat and ${L.WEIGHTS.reply} for reply (example values).</p>`,
  }[s.model];
  return card(`<h3>What makes a message likely?</h3>
    ${segmented({ label: 'Count', options: Object.entries(MODEL_LABEL), value: s.model, action: 'model' })}
    ${what}
    ${candidateTable(rows, s.model)}
    <p>${tied > 3 ? `All ${tied} messages are equally likely.` : `Most likely of all ${L.PAIRS}: <strong>${msg(top.from, top.to)}</strong>, ${pct(top.chance)}${tied > 1 ? ` (with ${tied - 1} more as likely)` : ''}.`}</p>`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'guess') {
    parts.push(brief({ title: 'Who writes next?', text: `${STORY}${logList()}`, goal: 'Which message comes next?' }));
    parts.push(card(`${choice({
      legend: 'Your guess: which of these four is most likely to be message 19?', name: 'pick', action: 'pick', value: s.pick,
      options: L.CANDIDATES.map((c) => [c.key, `<strong>${c.key}.</strong> ${esc(c.text)}`]),
    })}
      ${numberGuess({ label: 'And how likely is it, in per cent? (optional)', min: 0, max: 100, value: s.pct, action: 'pct' })}
      <p class="muted small">You can also choose on the board: click the sender of A, B, C or D.</p>
      ${button('Lock in my guess', 'lock', { primary: true, disabled: !s.pick })}`));
    return parts.join('');
  }
  const pick = L.candidate(s.pick);
  if (s.stage === 'try') {
    parts.push(brief({
      title: 'Give the history a weight',
      text: `<p>Your guess: <strong>${msg(pick.from, pick.to)}</strong>${s.pct != null && s.pct !== '' ? `, ${esc(s.pct)}%` : ''}.</p>
        <p>A model gives <em>every</em> possible next message a rate. The more the history supports a message, the higher its rate. Its chance is its share of all the rates.</p>
        <p class="small">Rate = e (about 2.72) to the power of weight × statistic. With nothing counted every rate is e<sup>0</sup> = 1.</p>`,
      goal: 'Click Nothing, Repeating, Replying and Both in turn. Watch the chance of your guess in the table, and the most likely messages (#1, #2) on the board.',
    }));
    parts.push(modelCard(s));
    parts.push(card(`<p>${s.seen.length < 3 ? 'Try at least Repeating and Replying first. ' : ''}When you are ready, compare with your guess (this uses Both).</p>${button('Compare with my guess →', 'see', { primary: true })}`));
    return parts.join('');
  }
  if (s.stage === 'see') {
    const mine = L.find(BOTH, pick.from, pick.to);
    const a = L.find(BOTH, 1, 2);
    const hit = s.pick === 'B';
    const n = above(BOTH, mine);
    parts.push(brief({ title: 'The chances, with both', text: `<p>Repeat weight ${L.WEIGHTS.repeat}, reply weight ${L.WEIGHTS.reply}.</p>` }));
    parts.push(result(`<p><strong>Most likely: ${msg(TOP.from, TOP.to)}, ${pct(TOP.chance)}.</strong></p>
      <p class="pred">You chose ${msg(pick.from, pick.to)}: ${pct(mine.chance)}, ${n ? `${plural(n, 'message')} ${n === 1 ? 'is' : 'are'} more likely` : 'the most likely of all'}.${s.pct != null && s.pct !== '' ? ` You guessed ${esc(s.pct)}%.` : ''}</p>
      <p>Ana wrote to Ben four times, so repeating makes Ana → Ben likely (${pct(a.chance)}). But all four messages Ben received came from Ana, and a reply weighs more than a repeat. Being the last message counts for nothing: the reply Cleo → Hana is only ${pct(L.find(BOTH, 3, 8).chance)}, because only half of what Cleo received came from Hana (reply = ${share(L.statistics(L.HISTORY, 3, 8).reply)}).</p>
      ${s.pick === 'D' ? '<p>Dan has never written to Ben and never heard from him: nothing in the history supports Dan → Ben, so its rate stays 1.</p>' : ''}
      <p>Even the most likely message has only a ${pct(TOP.chance)} chance: the other ${L.PAIRS - 1} share the rest.</p>`, hit));
    parts.push(modelCard(s));
    if (!s.revealed) parts.push(card(`<p>The data in the Stata files go on: messages ${H + 1} to ${L.TOTAL} were drawn at random from these chances.</p>${button(`Show message ${H + 1}`, 'reveal')}`));
    else {
      parts.push(card(`<h3>Message ${H + 1}: ${msg(...L.NEXT)}</h3>
        <p>Its chance was ${pct(NEXT_ROW.chance)} (${plural(above(BOTH, NEXT_ROW), 'message')} were more likely). Femi had heard from Dan, so it is a reply, but not the likeliest one. A model of events gives chances, not certainties: it is judged on many events, not one.</p>`, 'explain'));
    }
    parts.push(card(button('Next: what is going on? →', 'toName', { primary: true })));
    return parts.join('');
  }

  parts.push(`<div class="card brief"><h2 tabindex="-1">Relational events</h2>
    <p>You looked at what each message would continue. That is how a relational event model thinks.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>The intuitive guess follows the busiest pair, ${msg(1, 2)}. The model asks of every possible message how much the history supports it, and here a reply owed beats a repeat.</p>`, [
    { term: 'Relational event', text: 'One act from a sender to a receiver at a moment: a message, a call, an e-mail.' },
    { term: 'Risk set', text: `All the events that could have come next: here ${L.PAIRS}, every person to every other.` },
    { term: 'Statistics', text: `Numbers computed from the history for every possible event. Repeat is <em>inertia</em> (nwrem: <code>frpsndsnd</code>), reply is <em>reciprocity of receipt</em> (<code>frrecsnd</code>). Both are shares. For someone with no messages yet the share is 1/7 for everyone, so Ben's repeat is 1/7.` },
    { term: 'Rate and chance', text: 'Rate = e<sup>weight × statistic + …</sup>. The chance of an event is its rate divided by the sum over the risk set. Only the order of the events matters for this chance (nwrem\'s default, ordinal likelihood).' },
    { term: 'Weights', text: `Here ${L.WEIGHTS.repeat} and ${L.WEIGHTS.reply} were given. <code>nwrem</code> <em>estimates</em> them from a long sequence of events, with standard errors, so you can ask whether people really reply more than they repeat. It also has many more effects: how active someone is (<code>nodsnd</code>, <code>nidrec</code>), how recent (<code>rsndsnd</code>), covariates.` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'rem-next-event.do',
    files: [
      { name: 'rem-next-event_messages.csv', desc: `${L.TOTAL} messages in order: t, sender, receiver. The first ${H} are the chat above; the rest were drawn from the chances with the weights ${L.WEIGHTS.repeat} and ${L.WEIGHTS.reply}` },
      { name: 'rem-next-event.do', desc: 'declares the messages as events and fits a relational event model with the two effects' },
    ],
    code: `nwset sender receiver, directed eventtime(t) name(chat)
nwrem chat, frpsndsnd frrecsnd condition(${H})`,
    log: ui.text('data/rem-next-event_output.log'),
    browser: table(['Message after message 18', 'Repeat', 'Reply', 'Rate', 'Chance'],
      L.CANDIDATES.map((c) => { const r = L.find(BOTH, c.from, c.to); return [msg(c.from, c.to), share(r.repeat), share(r.reply), r.rate.toFixed(2), pct(r.chance)]; }),
      `Computed in the browser with the example weights ${L.WEIGHTS.repeat} (repeat) and ${L.WEIGHTS.reply} (reply). nwrem should estimate weights near these from the ${L.TOTAL - H} messages after message ${H} (<code>condition(${H})</code>: the first ${H} were written by hand and only build the history). It finds 1.79 (repeat) and 3.25 (reply), each within about one standard error of ${L.WEIGHTS.repeat} and ${L.WEIGHTS.reply}. With these estimates Ben → Ana is 5.5 times as likely as Ana → Ben (log, section 4); with the example weights it is ${(L.find(BOTH, 2, 1).rate / L.find(BOTH, 1, 2).rate).toFixed(1)} times.`),
    followUp: `<p>Before running it, predict: if you fit only <code>frpsndsnd</code> (repeat), will its weight come out larger or smaller than in the model with both? Many repeats are also replies, so one effect can take credit for the other. Then run <code>nwrem chat, frpsndsnd condition(${H})</code> and see.</p>
      <h4>Read on</h4><ul>
        <li><a href="https://nwcommands.org/nwrem/tutorial-1-first-rem/#what-a-rem-does-in-four-sentences" target="_blank" rel="noopener">nwrem Tutorial 1: A first relational event model</a> <span class="muted small">what a REM does, in four sentences</span></li>
        <li><a href="https://nwcommands.org/nwrem/tutorial-1-first-rem/#model-2-history-of-the-pair" target="_blank" rel="noopener">Tutorial 1, Model 2: history of the pair</a> <span class="muted small">frpsndsnd and frrecsnd on real e-mails</span></li>
        <li><a href="https://nwcommands.org/nwrem/tutorial-2-effects/#recency-instead-of-frequency" target="_blank" rel="noopener">nwrem Tutorial 2: recency instead of frequency</a> <span class="muted small">rsndsnd and rrecsnd</span></li>
      </ul>`,
  }));
  return parts.join('');
}

function inspector(s, id) {
  const n = L.NODES[id - 1];
  const sent = L.IDS.filter((k) => C0.sent.get(id).get(k)).map((k) => `${C0.sent.get(id).get(k)} to ${nm(k)}`);
  const got = L.IDS.filter((k) => C0.sent.get(k).get(id)).map((k) => `${C0.sent.get(k).get(id)} from ${nm(k)}`);
  let extra = '';
  if (s.stage === 'try' || s.stage === 'see' || s.stage === 'name' || s.stage === 'stata') {
    const rows = ROWS[s.stage === 'try' || s.stage === 'see' ? s.model : 'both'];
    const best = rows.find((r) => r.from === id);
    extra = `<p>${nm(id)}'s most likely message: ${msg(best.from, best.to)}, ${pct(best.chance)}.</p>`;
  }
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p><strong>Sent ${C0.out.get(id)}</strong>${sent.length ? `: ${list(sent)}` : ' (nothing yet)'}.</p>
    <p><strong>Received ${C0.inn.get(id)}</strong>${got.length ? `: ${list(got)}` : ' (nothing yet)'}.</p>${extra}</div>`;
}

createExercise({
  slug: 'rem-next-event',
  board: { nodes: L.NODES, edges: ARCS, directed: true, groups: L.GROUPS, title: 'A team chat of eight colleagues' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg-count" aria-hidden="true">×4</span> Messages so far' },
    { html: `${line('edge-hot')} The latest message` },
    { html: `${line('edge-preview')} <span class="lg lg-seed" aria-hidden="true">?</span> Your guess` },
    { html: `${line('edge-mark')} Most likely next (#1, #2)` },
    { html: `${line('edge-pos')} Message ${H + 1}, once shown` },
  ],
  legendNote: 'Teams are shown by colour and shape; they play no part in the chances here.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    if (s.stage !== 'guess') return s;
    const c = L.CANDIDATES.find((x) => x.from === id);
    if (!c) return { state: s, say: `${L.nameOf(id)} sends none of the four messages. Choose Ana, Ben, Cleo or Dan.` };
    return { state: L.choose(s, c.key), say: `Your guess: ${c.key}, ${c.text}.` };
  },
  actions: {
    pick: (s, { value }) => ({ state: L.choose(s, value), say: `Your guess: ${value}, ${L.candidate(value).text}.` }),
    pct: (s, { value }) => ({ ...s, pct: value }),
    lock: (s) => ({ state: L.lockIn(s), say: 'Guess locked in. Now choose what counts.', focus: 'heading' }),
    model: (s, { arg }) => {
      const next = L.setModel(s, arg);
      const top = ROWS[arg][0];
      const tied = ROWS[arg].filter((r) => r.rate === top.rate).length;
      return { state: next, say: tied > 3 ? `${MODEL_LABEL[arg]}: all messages equally likely.` : `${MODEL_LABEL[arg]}: most likely ${L.nameOf(top.from)} to ${L.nameOf(top.to)}, ${pct(top.chance)}.` };
    },
    see: (s) => ({ state: L.toSee(s), say: `With both: most likely ${L.nameOf(TOP.from)} to ${L.nameOf(TOP.to)}, ${pct(TOP.chance)}.`, focus: 'heading' }),
    reveal: (s) => ({ state: { ...s, revealed: true }, say: `Message ${H + 1}: ${L.nameOf(L.NEXT[0])} to ${L.nameOf(L.NEXT[1])}.`, focus: 'toName' }),
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
