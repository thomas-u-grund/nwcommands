// Who could replace whom? Structural equivalence. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const PAIRS = L.allPairs();
const TOP_PAIRS = PAIRS.filter((p) => p.jaccard >= 0.6);

function view(s) {
  const v = { rings: new Map(), badges: new Map(), tags: new Map(), edgeClass: new Map(), description: `${L.NODES.length} choir members, ${L.EDGES.length} friendships.` };
  const r = L.roundIndex(s);
  if (r == null) {
    // Name it / Stata: show both equivalent pairs of the rounds.
    for (const [i, R] of L.ROUNDS.entries()) {
      v.badges.set(R.target, { text: '★', kind: 'seed' });
      v.badges.set(R.answer, { text: i === 0 ? '=' : '≈', kind: 'ok' });
    }
    v.tags.set(L.ROUNDS[0].answer, { text: 'same as Kai', kind: 'note' });
    v.tags.set(L.ROUNDS[1].answer, { text: 'nearly Rui', kind: 'note' });
    return v;
  }
  const { target } = L.ROUNDS[r];
  const cur = s.rounds[r];
  v.rings.set(target, 'mark');
  v.badges.set(target, { text: '★', kind: 'seed' });
  for (const f of L.friends(target)) v.edgeClass.set(edgeKey(target, f), 'edge-path');
  if (cur.pick != null) {
    const c = L.compare(target, cur.pick);
    v.rings.set(cur.pick, 'pick');
    for (const f of L.friends(cur.pick)) if (!v.edgeClass.has(edgeKey(cur.pick, f))) v.edgeClass.set(edgeKey(cur.pick, f), 'edge-hot');
    c.both.forEach((id) => v.badges.set(id, { text: '=', kind: 'ok' }));
    c.onlyI.forEach((id) => v.tags.set(id, { text: `only ${L.nameOf(target)}`, kind: 'note' }));
    c.onlyJ.forEach((id) => v.tags.set(id, { text: `only ${L.nameOf(cur.pick)}`, kind: 'note' }));
    v.description += ` Comparing ${L.nameOf(target)} and ${L.nameOf(cur.pick)}: ${c.both.length} shared friends, ${c.onlyI.length + c.onlyJ.length} not shared.`;
  }
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  const cur = s.rounds[L.roundIndex(s)];
  if (cur.revealed) return 3;
  if (cur.guess == null) return s.stage === 'r1' ? 0 : 1;
  return cur.tried.length > 1 ? 2 : 1;
}

/** The two tie profiles side by side: one row per other person. */
function profileTable(target, other) {
  const c = L.compare(target, other);
  const rows = L.IDS.filter((x) => x !== target && x !== other).map((x) => {
    const a = L.tied(target, x), b = L.tied(other, x);
    return [nm(x), a ? '✓ tie' : '–', b ? '✓ tie' : '–', a === b ? (a ? '<strong>same tie</strong>' : 'same (no tie)') : '<strong>differs</strong>'];
  });
  return `${table(['Person', nm(target), nm(other), ''], rows, `Tie profiles of ${nm(target)} and ${nm(other)}`)}
    <p class="small">${c.tied ? `${nm(target)} and ${nm(other)} are friends with each other. That tie is left out: nobody is their own friend, so it cannot be the same in both rows.` : `${nm(target)} and ${nm(other)} are not friends with each other.`}</p>`;
}

function similarityLine(target, other) {
  const c = L.compare(target, other);
  return `<p class="count"><span class="big">${c.both.length} of ${c.union}</span> friends shared · similarity <strong>${L.fmt2(c.jaccard)}</strong></p>
    <p class="small muted">Shared friends divided by everyone who is a friend of either (${list([...c.both, ...c.onlyI, ...c.onlyJ].sort((a, b) => a - b).map(nm))}).</p>`;
}

function roundPanel(s) {
  const r = L.roundIndex(s);
  const { target, answer } = L.ROUNDS[r];
  const cur = s.rounds[r];
  const parts = [];
  if (r === 0) {
    parts.push(brief({
      title: 'Who could replace Kai?',
      text: `<p>A choir of twelve. Lines are friendships. Kai (★, violet ties) is going abroad for a term.</p>
        <p>Who could take Kai's place so that, for everyone else, nothing changes? Everyone who had a tie to Kai would have a tie to the replacement, and nobody else would.</p>`,
      goal: 'Click the person who could replace Kai without anyone noticing.',
    }));
  } else {
    parts.push(brief({
      title: 'Nobody is a perfect copy',
      text: `<p>Now Rui (★, violet ties) leaves. This time nobody has exactly Rui's ties.</p>`,
      goal: 'Click the person whose ties come closest to Rui’s.',
    }));
  }
  if (cur.guess == null) {
    parts.push(card('<p class="muted">Click a person on the board (or Tab to them and press Enter). Your first choice counts as your guess.</p>'));
    return parts.join('');
  }
  const p = cur.pick;
  parts.push(card(`<h3>${nm(target)} and ${nm(p)}</h3>
    <p class="pred">Your guess: <strong>${nm(cur.guess)}</strong>.${cur.tried.length > 1 ? ` Compared so far: ${list(cur.tried.map(nm))}.` : ''}</p>
    ${similarityLine(target, p)}
    <details><summary>The two tie profiles, person by person</summary>${profileTable(target, p)}</details>
    ${!cur.revealed ? `<p class="small muted">On the board: = shared friend; “only …” a friend of just one of them. Click other people to compare them with ${nm(target)}; your guess stays. When you are ready, press <strong>Show the answer</strong>.</p>${button('Show the answer', 'reveal', { primary: true })}` : ''}`));
  if (!cur.revealed) return parts.join('');

  const rank = L.rankFor(target);
  const right = cur.guess === answer;
  const g = L.compare(target, cur.guess);
  const most = [...rank].sort((a, b) => b.both.length - a.both.length || b.jaccard - a.jaccard)[0];
  if (r === 0) {
    parts.push(card(`<h3>${nm(answer)} has exactly Kai’s ties</h3>
      ${result(`<p><strong>${right ? 'Right.' : `Not ${nm(cur.guess)}.`}</strong> ${nm(answer)} is friends with ${list(L.friends(answer).map(nm))}: the same three as Kai. Yet Kai and ${nm(answer)} have never been friends.</p>
        ${!right ? `<p>${g.tied ? `${nm(cur.guess)} is close to Kai, a friend. But close is not the same as alike: ` : ''}${nm(cur.guess)} shares ${g.both.length} of ${g.union} friends with Kai (similarity ${L.fmt2(g.jaccard)}).</p>` : ''}`, right)}
      ${table(['Person', 'Similarity to Kai', 'Friend of Kai?'], rank.slice(0, 6).map((x) => [nm(x.id), L.fmt2(x.jaccard), x.tied ? 'yes' : 'no']), 'Most similar to Kai')}
      <p>Kai's own friends (${list(L.friends(target).map(nm))}) are far from Kai's position: each has other ties that Kai lacks.</p>`));
    parts.push(card(`<h3>All pairs</h3><p>The same comparison for every pair of choir members (the grid under the board). Only one pair has identical ties; these pairs come closest:</p>
      ${table(['Pair', 'Similarity', 'Friends?'], TOP_PAIRS.map((x) => [`${nm(x.pair[0])} & ${nm(x.pair[1])}`, L.fmt2(x.jaccard), x.tied ? 'yes' : 'no']), 'Similarity of 0.6 or more')}
      ${button('Next: someone harder to replace →', 'toR2', { primary: true })}`, 'explain'));
    return parts.join('');
  }
  parts.push(card(`<h3>${nm(answer)} comes closest</h3>
    ${result(`<p><strong>${right ? 'Right.' : `Not ${nm(cur.guess)}.`}</strong> ${nm(answer)} has ${plural(L.compare(target, answer).both.length, 'friend')} in common with Rui and no friend Rui lacks: similarity ${L.fmt2(L.jaccard(target, answer))}.</p>
      ${!right && cur.guess !== most.id ? `<p>${nm(cur.guess)}: ${g.both.length} of ${g.union} friends shared, similarity ${L.fmt2(g.jaccard)}${g.tied ? ', even though they are friends' : ''}.</p>` : ''}`, right)}
    ${most.id !== answer ? `<p>${nm(most.id)} shares even more of Rui's friends (all ${most.both.length}), but also has ${plural(most.onlyJ.length, 'friend')} Rui does not have: similarity ${L.fmt2(most.jaccard)}. Extra ties make a profile different too.</p>` : ''}
    ${table(['Person', 'Shared friends', 'Similarity to Rui', 'Friend of Rui?'], rank.slice(0, 6).map((x) => [nm(x.id), x.both.length, L.fmt2(x.jaccard), x.tied ? 'yes' : 'no']), 'Most similar to Rui')}
    ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
  return parts.join('');
}

function namePanel(s) {
  const parts = [`<div class="card brief"><h2 tabindex="-1">Structural equivalence</h2>
    <p>Kai and Mira occupy the same position without being friends. Being close to someone and being in the same position are different things.</p></div>`];
  parts.push(nameIt('What you just saw', '<p>To replace Kai, you need Kai’s ties, not a tie to Kai. Kai’s friends each have other ties, so they sit somewhere else in the network.</p>', [
    { term: 'Tie profile', text: 'A person’s row of the adjacency matrix (the table of who is tied to whom): a tie or no tie to each other person.' },
    { term: 'Structural equivalence', text: 'Two people are structurally equivalent when their tie profiles are the same: the same ties to the same others. They can be replaced by each other without changing anyone else’s ties. Kai and Mira are.' },
    { term: 'Jaccard similarity', text: 'Friends shared ÷ friends of either. 1 means equivalent, 0 no friend in common. Like <code>nwsimilar, type(jaccard)</code>, it leaves out the two people themselves, so their own tie counts neither for nor against them.' },
    { term: 'Approximate equivalence', text: 'Real networks rarely have exact copies, so analysts look for people who are <em>nearly</em> equivalent (Wen and Rui) and group them into <em>positions</em> or <em>roles</em>, with <code>nwhierarchy</code> or <code>nwconcor</code>.' },
    { term: 'Equivalence is not cohesion', text: 'A cohesive group is people tied to each other (Tutorial 11). A position is people tied in the same way to others; they need not know each other at all.' },
  ]));
  if (s.stage === 'name') parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
  return parts.join('');
}

function stataPanel(s, ui) {
  const kai = L.rankFor(L.ROUNDS[0].target), rui = L.rankFor(L.ROUNDS[1].target);
  return namePanel(s) + stataCard({
    doFile: 'who-could-replace.do',
    files: [
      { name: 'who-could-replace_nodes.csv', desc: `${L.NODES.length} choir members: id, name` },
      { name: 'who-could-replace_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by id` },
      { name: 'who-could-replace.do', desc: 'Jaccard similarity of all pairs; the lists for Kai and Rui' },
    ],
    code: `nwfromedge from_id to_id, name(choir) undirected keeporiginal
nwname choir, newlabsfromvar(name)
nwsimilar choir, type(jaccard) name(sim)
nwtoedge sim, full
list other jaccard if person == "Kai", noobs`,
    log: ui.text('data/who-could-replace_output.log'),
    browser: table(['Person', 'Similarity to Kai', 'Person', 'Similarity to Rui'],
      kai.map((x, i) => [nm(x.id), L.fmt2(x.jaccard), nm(rui[i].id), L.fmt2(rui[i].jaccard)]),
      'Computed in the browser: nwsimilar, type(jaccard), sorted'),
    followUp: `<p>Before running it, predict: if <code>nwhierarchy</code> sorts the twelve into 4 positions, will Kai and Mira end up together? Kai and Lea? Rui and Wen? Then run</p>
      <pre class="code">nwhierarchy choir, type(jaccard) linkage(averagelinkage) groups(4) equivgen(position)</pre>
      <p>(on the node data, before <code>nwtoedge</code>) and <code>list name position</code>. Are the positions groups of friends?</p>`,
    tutorials: [
      { n: 14, anchor: 'similarity-and-dissimilarity-of-tie-profiles', text: 'Tutorial 14: Similarity and dissimilarity of tie profiles', note: 'nwsimilar, nwdissimilar' },
      { n: 14, anchor: 'hierarchical-clustering-nwhierarchy', text: 'Tutorial 14: Hierarchical clustering', note: 'nwhierarchy: from similarities to positions' },
      { n: 11, text: 'Tutorial 11: Cohesion and subgroups', note: 'groups of people tied to each other, for contrast' },
    ],
  });
}

function panel(s, ui) {
  if (s.stage === 'r1' || s.stage === 'r2') return roundPanel(s);
  if (s.stage === 'name') return namePanel(s);
  return stataPanel(s, ui);
}

/** Similarity of all pairs as a grid under the board, once round 1 is revealed. */
function below(s) {
  if (s.stage === 'r1' && !s.rounds[0].revealed) return '';
  const hi = new Set(L.ROUNDS.flatMap((R) => [R.target, R.answer]));
  const head = `<tr><th scope="col"><span class="sr-only">Person</span></th>${L.IDS.map((id) => `<th scope="col" class="${hi.has(id) ? 'hi' : ''}">${nm(id).slice(0, 3)}<span class="sr-only">${nm(id).slice(3)}</span></th>`).join('')}</tr>`;
  const rows = L.IDS.map((i) => `<tr><th scope="row" class="${hi.has(i) ? 'hi' : ''}">${nm(i)}</th>${L.IDS.map((j) => {
    if (i === j) return '<td class="diag" aria-label="same person">·</td>';
    const x = L.jaccard(i, j);
    const t = L.tied(i, j);
    return `<td style="--v:${x.toFixed(3)}" class="${t ? 'tied' : ''}${x === 1 ? ' one' : ''}" title="${nm(i)} & ${nm(j)}: ${L.fmt2(x)}${t ? ', friends' : ''}">${L.fmt2(x)}</td>`;
  }).join('')}</tr>`).join('');
  return `<div class="simgrid card"><h3>Similarity of all pairs</h3>
    <p class="small muted">Jaccard similarity of tie profiles, as <code>nwsimilar, type(jaccard)</code>. Darker = more alike; underlined = the two are friends.</p>
    <div class="simwrap"><table class="sim">${head}${rows}</table></div></div>`;
}

function inspector(s, id) {
  const r = L.roundIndex(s);
  const t = r == null ? null : L.ROUNDS[r].target;
  const nb = L.friends(id);
  const extra = t != null && t !== id ? `<p>Similarity to ${nm(t)}: <strong>${L.fmt2(L.jaccard(t, id))}</strong>${L.tied(t, id) ? ` (friends with ${nm(t)})` : ''}.</p>` : '';
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS.p)} ${nm(id)}</h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${list(nb.map(nm))}</p>${extra}</div>`;
}

createExercise({
  slug: 'who-could-replace',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'Choir of 12' },
  legend: [
    { html: '<span class="lg lg-seed" aria-hidden="true">★</span> The person to replace (violet ties)' },
    { html: '<span class="lg" aria-hidden="true" style="border:2px dashed var(--violet)">&nbsp;</span> Your choice (amber ties)' },
    { html: '<span class="lg lg-informed" aria-hidden="true" style="background:var(--ok)">=</span> Friend of both' },
    { html: '<span class="lg lg-new" aria-hidden="true">only …</span> Friend of one of them' },
  ],
  init: L.initialState,
  phase,
  view,
  panel,
  below,
  inspector,
  onNode: (s, id) => {
    const r = L.roundIndex(s);
    if (r == null) return s;
    const { target } = L.ROUNDS[r];
    if (id === target) return { state: s, say: `That is ${L.nameOf(id)}. Choose someone else.` };
    const first = s.rounds[r].guess == null;
    const next = L.pick(s, id);
    const c = L.compare(target, id);
    return { state: next, say: `${first ? 'Your guess: ' : ''}${L.nameOf(id)}. ${c.both.length} of ${c.union} friends shared with ${L.nameOf(target)}, similarity ${L.fmt2(c.jaccard)}.` };
  },
  actions: {
    reveal: (s) => {
      const next = L.reveal(s);
      const r = L.roundIndex(s);
      return { state: next, say: `The answer: ${L.nameOf(L.ROUNDS[r].answer)}.`, focus: r === 0 ? 'toR2' : 'toName' };
    },
    toR2: (s) => ({ state: L.toRound2(s), say: 'Round 2: Rui leaves.', focus: 'heading' }),
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
