// Close the triangle: triadic closure and structural balance. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import { neighbours, edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const pn = (p) => esc(L.pairName(p));
const TABLE = L.candidateTable();
const NEXT_I = L.CANDIDATES.findIndex((p) => L.pairKey(p) === L.pairKey(L.NEXT));
const MIN = L.minimumFlips();
const BEST_FLIPS = MIN.solutions[0];
const START = L.balance(L.signsAfter([]));
const PART1_IDS = L.NODES.map((n) => n.id);
const ALL_NODES = [...L.NODES, ...L.SIGNED_NODES];
const SIGN = { 1: '+', '-1': '−' };
// Keep the list of ties open across re-renders once the student opens it.
let listOpen = false;
document.addEventListener('toggle', (e) => { if (e.target.matches?.('details.ties-d')) listOpen = e.target.open; }, true);
const tieName = (k) => k.split('-').map(Number).map(nm).join('–');
const triName = (t) => t.map(nm).join(', ');

function closureView(s) {
  const v = { hidden: L.SIGNED_IDS, rings: new Map(), edgeClass: new Map(), edgeLabel: new Map(), tags: new Map(), badges: new Map(),
    description: `${L.NODES.length} students, ${L.EDGES.length} friendships. Dashed lines: ${L.CANDIDATES.length} pairs who are not friends yet.` };
  if (!s.revealed) {
    v.extra = L.CANDIDATES.map((p, i) => ({ a: p[0], b: p[1], cls: s.look === i ? 'edge-hot' : 'edge-preview',
      label: s.looked.includes(i) ? `${TABLE[i].common.length} shared` : '?' }));
    if (s.look != null) {
      const c = TABLE[s.look];
      c.pair.forEach((id) => v.rings.set(id, 'pick'));
      c.common.forEach((id) => { v.rings.set(id, 'path'); v.badges.set(id, { text: '△', kind: 'ok' }); });
      for (const w of c.common) for (const x of c.pair) v.edgeClass.set(edgeKey(w, x), 'edge-path');
    }
  } else {
    v.edges = L.GRAPH_AFTER.edges;
    const k = L.pairKey(L.NEXT);
    v.edgeClass.set(k, 'edge-new');
    v.edgeLabel.set(k, 'new');
    L.NEXT.forEach((id) => v.rings.set(id, 'pick'));
    TABLE[NEXT_I].common.forEach((id) => { v.badges.set(id, { text: '△', kind: 'ok' }); for (const x of L.NEXT) v.edgeClass.set(edgeKey(id, x), 'edge-pos'); });
    v.description = `${L.pairName(L.NEXT)} became friends. That closed ${TABLE[NEXT_I].common.length} triangles, with ${list(TABLE[NEXT_I].common.map(L.nameOf))}.`;
  }
  return v;
}

function balanceView(s, flips, showCamps) {
  const signs = L.signsAfter(flips);
  const edgeClass = new Map(), edgeLabel = new Map();
  for (const [k, sg] of signs) {
    edgeClass.set(k, sg > 0 ? 'edge-pos' : 'edge-neg');
    edgeLabel.set(k, `${SIGN[sg]}${flips.includes(k) ? ' ↺' : ''}`);
  }
  const bad = L.balance(signs).unbalanced;
  const v = { hidden: PART1_IDS, edges: L.SIGNED_EDGES.map(([a, b]) => [a, b]), edgeClass, edgeLabel, rings: new Map(), tags: new Map(),
    badges: new Map(),
    description: `${L.SIGNED_NODES.length} flatmates, ${L.SIGNED_EDGES.length} ties marked + (friends) or − (enemies). ${plural(bad.length, 'triangle')} unbalanced.` };
  if (s.pick != null) v.rings.set(s.pick, 'selected');
  // A red badge on each person: in how many uneasy triangles they sit.
  for (const id of L.SIGNED_IDS) {
    const n = bad.filter((t) => t.includes(id)).length;
    if (n) v.badges.set(id, { text: String(n), kind: 'warn' });
  }
  if (showCamps) {
    const cp = L.camps(signs);
    if (cp) v.blobs = cp.map((ids, i) => ({ ids, label: `Camp ${i + 1}`, tone: i === 0 ? 2 : 1 }));
  }
  return v;
}

function view(s) {
  if (s.stage === 'closure') return closureView(s);
  if (s.stage === 'balance') return balanceView(s, s.flips, false);
  return balanceView(s, BEST_FLIPS, true);
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'closure') return s.revealed ? 3 : s.guess == null ? 0 : s.looked.length ? 2 : 1;
  if (L.solved(s) || s.showMin) return 3;
  return s.moves ? 2 : 1;
}

function closurePanel(s) {
  const parts = [brief({
    title: 'Who becomes friends next?',
    text: `<p>Thirteen students, on two courses, met a month ago. Lines are friendships. The four dashed lines marked ? are pairs who are <strong>not</strong> friends yet.</p>
      <p class="small muted">Hover over a student to see their friends.</p>`,
    goal: 'Which of the four pairs is most likely to become friends next?',
  })];
  parts.push(card(choice({
    legend: 'Your guess', name: 'cand', action: 'guess', value: s.guess, disabled: s.revealed,
    options: L.CANDIDATES.map((p, i) => [i, pn(p)]),
  })));
  if (s.guess == null) return parts.join('');
  if (!s.revealed) {
    parts.push(card(`<h3>Look closer</h3><p>Choose a pair (or click one of them on the board) to see the friends they already share. You can still change your guess until you press <strong>Show what happened</strong>.</p>
      <div class="seg" role="group" aria-label="Pairs">${L.CANDIDATES.map((p, i) => button(pn(p), 'look', { arg: i, pressed: s.look === i })).join('')}</div>
      ${s.look != null ? `<p class="newly"><strong>${pn(TABLE[s.look].pair)}</strong>: ${TABLE[s.look].common.length ? `${plural(TABLE[s.look].common.length, 'friend')} in common (${list(TABLE[s.look].common.map(nm))}).` : 'no friends in common.'}</p>` : ''}
      ${button('Show what happened', 'reveal', { primary: true })}`));
    return parts.join('');
  }
  const right = s.guess === NEXT_I;
  const guessed = TABLE[s.guess];
  const hub = TABLE.find((c) => c.common.length === Math.min(...TABLE.map((t) => t.common.length)) && c.after.clustering < L.BEFORE.clustering);
  parts.push(card(`<h3>${pn(L.NEXT)} became friends</h3>
    ${result(`<p><strong>${right ? 'You were right.' : `Not ${pn(guessed.pair)}.`}</strong> ${pn(L.NEXT)} already shared ${plural(TABLE[NEXT_I].common.length, 'friend')}: ${list(TABLE[NEXT_I].common.map(nm))}. No other pair in the class shares as many.</p>`, right)}
    ${table(['Pair', 'Friends in common', 'Triangles in the class if they meet'],
      [...TABLE].sort((a, b) => b.common.length - a.common.length).map((c) => [pn(c.pair), c.common.length, c.after.closed]), 'The four pairs')}
    <p>Each friend in common is a triangle waiting to close: ${nm(L.NEXT[0])} and ${nm(L.NEXT[1])} both know ${nm(TABLE[NEXT_I].common[0])}, so a party at ${nm(TABLE[NEXT_I].common[0])}'s brings them together.</p>`));
  parts.push(card(`<h3>Open and closed triads</h3>
    <p>A <em>triad</em> is any three people. It is <em>open</em> when two of the three are tied (two friends of one person who do not know each other) and <em>closed</em> when all three are: a triangle.</p>
    ${table(['', 'Before', `After ${pn(L.NEXT)}`],
      [['Closed triads (triangles)', L.BEFORE.closed, L.AFTER.closed],
        ['Open triads (two ties of three)', L.BEFORE.open, L.AFTER.open],
        ['Share of closed triples (clustering)', L.fmt3(L.BEFORE.clustering), L.fmt3(L.AFTER.clustering)]])}
    <p class="small">For every person, take each pair of their friends and ask: are those two also friends with each other? The share of yeses is 3 × triangles ÷ (3 × triangles + open triads).</p>
    ${hub ? `<p>Had the two popular ones, ${pn(hub.pair)}, met instead, the share would have <em>dropped</em> to ${L.fmt3(hub.after.clustering)}: their tie closes only ${plural(hub.common.length, 'triangle')} but opens many new two-step paths.</p>` : ''}
    ${button('Next: friends and enemies →', 'toBalance', { primary: true })}`, 'explain'));
  return parts.join('');
}

function balancePanel(s) {
  const flips = s.flips;
  const bad = L.unbalancedNow(s);
  const parts = [brief({
    title: 'Friends and enemies',
    text: `<p>A new network: seven flatmates. Each tie is either <strong>+</strong> (friends, solid green) or <strong>−</strong> (enemies, dashed red). A triangle is <em>uneasy</em> when, for example, you are friends with two people who hate each other.</p>
      <p>A triangle is fine with three friends, or with two people who share an enemy. It is uneasy with exactly one enemy pair, or with three.</p>`,
    goal: 'Change as few ties as possible (friend ↔ enemy) until no triangle is uneasy.',
  })];
  parts.push(card(choice({
    legend: `Guess first: at least how many ties must change? (${plural(START.unbalanced.length, 'triangle')} are uneasy now)`, name: 'fg', action: 'flipGuess', value: s.flipGuess,
    options: [[1, '1'], [2, '2'], [3, '3'], [4, '4'], [5, '5 or more']],
  })));
  if (s.flipGuess == null) return parts.join('');
  const done = bad.length === 0;
  parts.push(card(`<h3>Change ties</h3>
    <p class="small muted">Click two people who are tied (or use the list) to switch their tie between + and −.${s.pick != null ? ` <strong>${nm(s.pick)}</strong> chosen: now click the other person.` : ''}</p>
    <p class="count" aria-live="off"><span class="big">${bad.length}</span> of ${START.closed} triangles uneasy · ${plural(flips.length, 'tie')} changed</p>
    ${bad.length ? `<p class="newly">Uneasy: ${bad.map((t) => triName(t)).join('; ')}.</p>` : ''}
    ${done ? result(`<p><strong>Every triangle is fine now, with ${plural(flips.length, 'change')}.</strong> ${flips.length === MIN.min ? 'Nobody can do it with fewer.' : `It can be done with ${MIN.min}. Can you find how? (Undo all changes to start over, or press Show the minimum.)`}</p>`, flips.length === MIN.min) : ''}
    <details class="ties-d"${listOpen ? ' open' : ''}><summary>All ties as a list</summary><ul class="ties">${L.SIGNED_EDGES.map(([a, b]) => {
      const k = edgeKey(a, b);
      const sg = L.signsAfter(flips).get(k);
      return `<li>${button(`${nm(a)}–${nm(b)}: ${sg > 0 ? '+ friends' : '− enemies'}${flips.includes(k) ? ' (changed)' : ''}`, 'flip', { arg: k, pressed: flips.includes(k) })}</li>`;
    }).join('')}</ul></details>
    ${button('Undo all changes', 'resetFlips', { disabled: !flips.length })}
    ${!s.showMin ? button('Show the minimum', 'showMin', { cls: 'link', disabled: !s.moves }) : ''}
    ${!s.moves ? '<p class="small muted">Make at least one change before you can ask for the minimum.</p>' : ''}`));
  if (s.showMin || (done && flips.length === MIN.min)) {
    const g = Number(s.flipGuess);
    parts.push(card(`<h3>The minimum is ${MIN.min}</h3>
      ${result(`<p>You guessed ${g === 5 ? '5 or more' : g}; ${g === MIN.min ? 'spot on.' : `the minimum is <strong>${MIN.min}</strong>.`}${s.best != null ? ` Your best: ${s.best}.` : ''}</p>`, g === MIN.min)}
      <p>Change ${list(BEST_FLIPS.map(tieName))} from + to −. Each of these ties sits in two uneasy triangles, so one change fixes two. It is the only way with ${MIN.min}.</p>
      <p>Making every enemy a friend also works, but takes ${L.SIGNED_EDGES.filter(([, , sg]) => sg < 0).length} changes. Here peace comes from ${nm(L.HUB)} taking sides, not from everyone making up.</p>
      ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
  }
  return parts.join('');
}

function namePanel(s) {
  const cp = L.camps(L.signsAfter(BEST_FLIPS));
  const parts = [`<div class="card brief"><h2 tabindex="-1">Triadic closure and structural balance</h2>
    <p>Two ideas about triangles: friends of friends become friends, and triangles of friends and enemies settle into a stable pattern.</p></div>`];
  parts.push(nameIt('What you just saw', `<p>${pn(L.NEXT)} had the most friends in common, so their triangle closed first. The two most popular students (${pn(L.CANDIDATES[0])}) were not the likeliest pair: they share only ${plural(TABLE[0].common.length, 'friend')}. In the flat, ${MIN.min} changes balanced all ${START.closed} triangles, and the flat split into two camps: ${list(cp[0].map(nm))} against ${list(cp[1].map(nm))} (shown on the board).</p>`, [
    { term: 'Open and closed triad', text: 'Three people with two ties among them form an <em>open</em> triad; with all three ties, a <em>closed</em> triad or triangle. In <code>nwtriads</code> (undirected) these are the types 201 and 300.' },
    { term: 'Triadic closure', text: 'Open triads tend to close: the more friends two people share, the more likely they meet. It is why friendship networks have so many triangles.' },
    { term: 'Clustering coefficient', text: `The share of connected triples (a person and two of their friends) that are closed: 3 × triangles ÷ connected triples. Here ${L.fmt3(L.BEFORE.clustering)} before and ${L.fmt3(L.AFTER.clustering)} after. <code>nwclustering</code> reports it as the global clustering coefficient.` },
    { term: 'Structural balance', text: 'A triangle is <em>balanced</em> when the product of its three signs is positive (0 or 2 negative ties): “the friend of my friend is my friend”, “the enemy of my enemy is my friend”. In this exercise, “fine” meant balanced and “uneasy” unbalanced. <code>nwbalance</code> counts balanced and unbalanced closed triads.' },
    { term: 'Two camps', text: 'When every cycle is balanced, the people split into two camps: friends inside each camp, enemies between them (Cartwright and Harary). Here that happens as soon as every triangle is balanced.' },
  ]));
  if (s.stage === 'name') parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
  return parts.join('');
}

function stataPanel(s, ui) {
  const signedNow = L.balance(L.signsAfter([])), signedAfter = L.balance(L.signsAfter(BEST_FLIPS));
  const lc = (g, id) => { const x = L.localClustering(g, id); return x == null ? '.' : L.fmt3(x); };
  return namePanel(s) + stataCard({
    doFile: 'triangles.do',
    files: [
      { name: 'triangles_nodes.csv', desc: `${L.NODES.length} students: id, name, course` },
      { name: 'triangles_edges.csv', desc: `${L.EDGES.length + 1} friendships; wave 1 = now, wave 2 = ${pn(L.NEXT)}, the tie that forms next` },
      { name: 'triangles_signed_nodes.csv', desc: `${L.SIGNED_NODES.length} flatmates: id, name` },
      { name: 'triangles_signed_edges.csv', desc: `${L.SIGNED_EDGES.length} ties with a sign (1 friends, −1 enemies) now and after the ${MIN.min} changes` },
      { name: 'triangles.do', desc: 'open and closed triads before and after the new tie; balance of the flat before and after' },
    ],
    code: `nwfromedge from_id to_id if wave == 1, name(now) undirected keeporiginal
nwtriads now
nwclustering now, generate(clustering)
nwfromedge from_id to_id sign, name(signed) undirected keeporiginal
nwbalance signed`,
    log: ui.text('data/triangles_output.log'),
    browser: table(['', 'Browser', 'Stata'], [
      ['Triangles now / after', `${L.BEFORE.closed} / ${L.AFTER.closed}`, '<code>r(_300)</code> of <code>nwtriads</code>'],
      ['Open triads now / after', `${L.BEFORE.open} / ${L.AFTER.open}`, '<code>r(_201)</code>'],
      ['Global clustering now / after', `${L.fmt3(L.BEFORE.clustering)} / ${L.fmt3(L.AFTER.clustering)}`, '<code>r(cluster_global)</code>'],
      [`Clustering of ${nm(L.NEXT[0])}, ${nm(L.NEXT[1])} now`, `${lc(L.GRAPH, L.NEXT[0])}, ${lc(L.GRAPH, L.NEXT[1])}`, '<code>clustering</code>'],
      ['Flat: closed / balanced / unbalanced triads', `${signedNow.closed} / ${signedNow.balanced} / ${signedNow.unbalanced.length}`, '<code>nwbalance signed</code>'],
      [`After the ${MIN.min} changes`, `${signedAfter.closed} / ${signedAfter.balanced} / ${signedAfter.unbalanced.length}`, '<code>nwbalance rebalanced</code>'],
    ], 'Computed in the browser'),
    followUp: `<p>Before running it, predict: if ${pn(L.CANDIDATES[0])} became friends instead (replace the last row of the edge list by <code>${L.CANDIDATES[0].join(',')},${L.CANDIDATES[0].map(L.nameOf).join(',')},2</code>), does the global clustering coefficient go up or down? Then check with <code>nwclustering later</code>.</p>
      <p>And in the flat: if only Uma and Vik made up (sign 1 instead of −1), how many triangles would stay unbalanced? Change the <code>sign</code> column and run <code>nwbalance signed</code> again.</p>`,
    tutorials: [
      { n: 13, anchor: 'triads-the-triad-census', text: 'Tutorial 13: Triads: the triad census', note: 'open and closed triads, the clustering coefficients' },
      { n: 13, anchor: 'signed-networks-and-structural-balance', text: 'Tutorial 13: Signed networks and structural balance', note: 'nwbalance' },
      { n: 19, text: 'Tutorial 19: Testing hypotheses about networks', note: 'is this a lot of triangles? Compared with what?' },
    ],
  });
}

function panel(s, ui) {
  if (s.stage === 'closure') return closurePanel(s);
  if (s.stage === 'balance') return balancePanel(s);
  if (s.stage === 'name') return namePanel(s);
  return stataPanel(s, ui);
}

function inspector(s, id) {
  const n = ALL_NODES.find((x) => x.id === id);
  if (L.SIGNED_IDS.includes(id)) {
    const flips = s.stage === 'balance' ? s.flips : BEST_FLIPS;
    const signs = L.signsAfter(flips);
    const ties = L.SIGNED_EDGES.filter(([a, b]) => a === id || b === id).map(([a, b]) => {
      const o = a === id ? b : a;
      return `${nm(o)} ${signs.get(edgeKey(a, b)) > 0 ? '+' : '−'}`;
    });
    const tri = L.TRIANGLES.filter((t) => t.includes(id));
    const bad = L.balance(signs).unbalanced.filter((t) => t.includes(id));
    return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)}</h3>
      <p><strong>Ties</strong>: ${ties.join(', ')}</p><p>In ${plural(tri.length, 'triangle')}, ${bad.length} uneasy.</p></div>`;
  }
  const g = s.revealed && s.stage === 'closure' ? L.GRAPH_AFTER : L.GRAPH;
  const nb = neighbours(g, id);
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS[n.group])} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${list(nb.map(nm))}</p></div>`;
}

function sayFlip(next, key) {
  const k = edgeKey(...key.split('-').map(Number));
  const sg = L.signsAfter(next.flips).get(k);
  const bad = L.unbalancedNow(next).length;
  return `${tieName(k)} now ${sg > 0 ? 'friends' : 'enemies'}. ${plural(bad, 'triangle')} uneasy, ${plural(next.flips.length, 'change')}.`;
}

createExercise({
  slug: 'triangles',
  board: { nodes: ALL_NODES, edges: [...L.EDGES, ...L.SIGNED_EDGES.map(([a, b]) => [a, b])], groups: L.GROUPS, title: 'Friendship networks' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg" aria-hidden="true">- - -</span> Not friends yet / enemy (−)' },
    { html: '<span class="lg" aria-hidden="true">+</span> Friends' },
    { html: '<span class="lg" aria-hidden="true">↺</span> Tie you changed' },
    { html: '<span class="lg lg-informed" aria-hidden="true" style="background:var(--ok)">△</span> Friend in common' },
  ],
  legendNote: 'Courses are shown by colour and shape; they do not decide who meets. In the flat, a red number on a person counts the uneasy triangles they are in.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    if (s.stage === 'closure') {
      if (s.guess == null || s.revealed) return s;
      const i = L.CANDIDATES.findIndex((p) => p.includes(id));
      if (i < 0) return s;
      const i2 = s.look != null && L.CANDIDATES[s.look].includes(id) ? L.CANDIDATES.findIndex((p, j) => j > s.look && p.includes(id)) : i;
      const pick = i2 < 0 ? i : i2;
      return { state: L.look(s, pick), say: `${L.pairName(L.CANDIDATES[pick])}: ${TABLE[pick].common.length} friends in common.` };
    }
    if (s.stage !== 'balance') return s;
    if (s.flipGuess == null) return { state: s, say: 'Make your guess first.' };
    const r = L.pickNode(s, id);
    if (r.flipped) return { state: r.state, say: sayFlip(r.state, r.flipped) };
    if (r.noTie) return { state: r.state, say: `${L.nameOf(r.noTie[0])} and ${L.nameOf(r.noTie[1])} have no tie. ${L.nameOf(id)} chosen instead.` };
    return { state: r.state, say: r.state.pick != null ? `${L.nameOf(id)} chosen. Now choose a person tied to ${L.nameOf(id)}.` : 'Choice cleared.' };
  },
  actions: {
    guess: (s, { value }) => ({ ...s, guess: Number(value) }),
    look: (s, { arg }) => {
      const next = L.look(s, Number(arg));
      return { state: next, say: `${L.pairName(L.CANDIDATES[next.look])}: ${TABLE[next.look].common.length} friends in common.` };
    },
    reveal: (s) => ({ state: L.reveal(s), say: `${L.pairName(L.NEXT)} became friends.`, focus: 'toBalance' }),
    toBalance: (s) => ({ state: L.toBalance(s), say: 'Part 2: friends and enemies.', focus: 'heading' }),
    flipGuess: (s, { value }) => ({ ...s, flipGuess: Number(value) }),
    flip: (s, { arg }, ui) => {
      const next = L.flip(s, arg);
      return { state: next, say: sayFlip(next, arg) };
    },
    resetFlips: (s) => ({ state: L.resetFlips(s), say: `All changes undone. ${plural(START.unbalanced.length, 'triangle')} uneasy.` }),
    showMin: (s) => ({ state: { ...s, showMin: true }, say: `The minimum is ${MIN.min} changes.`, focus: 'toName' }),
    toName: (s) => ({ state: { ...s, stage: 'name', pick: null }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
