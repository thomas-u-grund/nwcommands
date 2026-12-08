// Like with like: homophily, the E-I index and the label shuffle. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table, segmented } from '../src/kit/panel.js';
import { edgeKey, neighbours } from '../src/graph.js';
import * as L from './logic.js';

const M = L.EDGES.length;
const fmt = (x) => (x > 0 ? '+' : x < 0 ? '−' : '') + Math.abs(x).toFixed(2);
const pct = (x) => `${Math.round(x * 100)}%`;
const num = (n) => n.toLocaleString('en-GB');
const PC = L.pairCounts('course');
const REAL = { course: L.mixing(L.realLabels('course')), seminar: L.mixing(L.realLabels('seminar')) };

// The board draws a node's shape and colour from node.group. The group changes with the attribute
// shown and with a shuffle, so the board gets its own copies of the nodes and view() sets .group.
const boardNodes = L.NODES.map((n) => ({ id: n.id, name: n.name, x: n.x, y: n.y, group: n.course }));

/** Which attribute the board shows, and with which labels (real or a shuffle). */
function shown(s) {
  const attr = s.stage === 'course' ? 'course' : s.stage === 'seminar' ? 'seminar' : (s.pick ?? 'seminar');
  const a = s.att[attr];
  const shuffleNo = s.stage === attr && a.shown != null ? a.shown : null;
  const labels = shuffleNo != null ? L.firstShuffles(attr, shuffleNo + 1)[shuffleNo].labels : L.realLabels(attr);
  return { attr, labels, shuffleNo, counted: a.counted || s.stage === 'name' || s.stage === 'stata' };
}

function view(s) {
  const { attr, labels, shuffleNo, counted } = shown(s);
  for (const n of boardNodes) n.group = labels.get(n.id);
  const v = { labelsKey: [...labels.values()].join(','), description: '' };
  const m = L.mixing(labels);
  if (counted) {
    v.edgeClass = new Map([...m.within.map(([a, b]) => [edgeKey(a, b), 'edge-pos']), ...m.between.map(([a, b]) => [edgeKey(a, b), 'edge-neg'])]);
  }
  if (shuffleNo != null) v.tags = new Map(L.NODES.filter((n) => n[attr] !== labels.get(n.id)).map((n) => [n.id, { text: 'SHUFFLED', kind: 'note' }]));
  v.description = `${L.NODES.length} students, ${M} friendships, by ${ATTR_LABEL[attr]}${shuffleNo != null ? ` (shuffle ${shuffleNo + 1})` : ''}. ${counted ? `${m.I} inside a group, ${m.E} between groups.` : ''}`;
  return v;
}
const ATTR_LABEL = { course: 'course', seminar: 'seminar group' };

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  const a = s.att[s.stage];
  if (L.done(s, s.stage)) return 3;
  if (s.stage === 'seminar') return a.share ? 2 : 1;
  if (a.counted) return 2;
  return a.share || a.beat ? 1 : 0;
}

const groupName = (k) => `${groupIcon(L.GROUPS[k])} ${L.GROUPS[k].name}`;

function countCard(attr) {
  const m = REAL[attr];
  const pc = L.pairCounts(attr);
  const keys = L.ATTRS[attr].keys;
  const rows = [];
  for (let i = 0; i < keys.length; i++) for (let j = i; j < keys.length; j++) {
    const k = `${keys[i]}|${keys[j]}`;
    rows.push([i === j ? `${groupName(keys[i])} with ${L.GROUPS[keys[i]].name}` : `${L.GROUPS[keys[i]].name} with ${L.GROUPS[keys[j]].name}`, i === j ? `${pc[k]} <span class="lw-in">inside</span>` : `${pc[k]} <span class="lw-out">between</span>`]);
  }
  return `<p class="count"><span class="big">${m.I}</span> of ${M} friendships stay inside a ${ATTR_LABEL[attr]} (${pct(m.share)}); ${m.E} cross between ${attr === 'course' ? 'courses' : 'groups'}.</p>
    ${table(['Friendship between', 'Ties'], rows, 'Each friendship counted once')}
    <p><strong>E-I index</strong> = (between − inside) / all = (${m.E} − ${m.I}) / ${M} = <strong>${fmt(m.ei)}</strong>. It is −1 when every friendship stays inside a group and +1 when every one crosses.</p>`;
}

/** A histogram of the shuffled E-I values, with the real value marked. Own SVG (the kit has no axis). */
function histogram(attr, draws) {
  const obs = REAL[attr].ei;
  const counts = new Array(M + 1).fill(0); // by number of ties inside: E-I = (M - 2I) / M
  for (const d of draws) counts[d.I] += 1;
  const W = 340, H = 150, x0 = 14, x1 = W - 14, base = 112;
  const max = Math.max(1, ...counts);
  const X = (ei) => x0 + ((ei + 1) / 2) * (x1 - x0);
  const bw = (x1 - x0) / (M + 1) - 1.5;
  const bars = counts.map((c, I) => {
    if (!c) return '';
    const ei = (M - 2 * I) / M, h = Math.max(2, (c / max) * 92);
    return `<rect class="${ei <= obs + 1e-12 ? 'lw-bar lw-low' : 'lw-bar'}" x="${X(ei) - bw / 2}" y="${base - h}" width="${bw}" height="${h}"><title>E-I ${fmt(ei)}: ${c} shuffles</title></rect>`;
  }).join('');
  const ox = X(obs);
  const ticks = [-1, -0.5, 0, 0.5, 1].map((t) => `<line x1="${X(t)}" x2="${X(t)}" y1="${base}" y2="${base + 5}" class="lw-axis"/><text x="${X(t)}" y="${base + 19}" class="lw-tick">${t === 0 ? '0' : fmt(t).replace('.00', '').replace('0.50', '0.5')}</text>`).join('');
  const c = L.compare(attr, draws);
  return `<figure class="lw-histo"><svg viewBox="0 0 ${W} ${H}" role="img" aria-label="Histogram of ${draws.length} shuffles: ${c.asLow} have an E-I index of ${fmt(obs)} or lower. The real value is marked.">
      ${bars}<line x1="${x0}" x2="${x1}" y1="${base}" y2="${base}" class="lw-axis"/>${ticks}
      <line x1="${ox}" x2="${ox}" y1="14" y2="${base}" class="lw-obs"/>
      <text x="${ox + (obs > 0.4 ? -6 : 6)}" y="24" class="lw-obs-label" text-anchor="${obs > 0.4 ? 'end' : 'start'}">real: ${fmt(obs)}</text>
      <text x="${W / 2}" y="${H - 4}" class="lw-tick">E-I index (← more inside · more between →)</text>
    </svg>
    <figcaption class="small muted">${plural(draws.length, 'shuffle')}. <span class="lw-key lw-key-low" aria-hidden="true"></span> dark bars: as low as the real value or lower.</figcaption></figure>`;
}

function shuffleCard(s, attr) {
  const a = s.att[attr];
  const draws = L.firstShuffles(attr, a.n);
  const atMax = a.n >= L.SHUFFLES;
  const buttons = `<div class="lw-buttons">${button('Shuffle once', 'shuffle', { arg: 1, primary: a.n === 0, disabled: atMax })}${button(a.n < 100 ? 'Shuffle to 100' : 'Shuffle 100 more', 'shuffle', { arg: 100, disabled: atMax })}${a.n >= 100 ? button(`Shuffle to ${num(L.SHUFFLES)}`, 'shuffle', { arg: L.SHUFFLES, disabled: atMax }) : ''}</div>`;
  let cur = '';
  if (a.shown != null) {
    const d = draws[a.shown];
    cur = `<p class="newly">Shuffle ${num(a.shown + 1)}: <strong>${d.I}</strong> of ${M} inside, E-I index <strong>${fmt(d.ei)}</strong>. Students whose label changed are tagged “SHUFFLED”.</p>${button(`Show the real ${attr === 'course' ? 'courses' : 'groups'}`, 'real')}`;
  } else if (a.n) cur = `<p class="newly">The board shows the real ${attr === 'course' ? 'courses' : 'groups'}.</p>`;
  let out = '';
  if (a.n >= 100) {
    const c = L.compare(attr, draws);
    const actual = c.share < 0.05 ? 'more' : 'same';
    const g = attr === 'course' ? a.beat : a.share;
    const guessed = attr === 'course'
      ? (g ? `<p class="pred">You guessed: ${{ more: 'clearly more than chance', same: 'about what chance gives', less: 'less than chance' }[g]}. ${g === actual ? 'Right.' : 'Not quite.'}</p>` : '')
      : (g ? `<p class="pred">You guessed: ${{ course: 'course', seminar: 'seminar group', same: 'both the same' }[g]}. ${g === 'seminar' ? 'Right.' : 'Not quite: the seminars are the surprise.'}</p>` : '');
    out = result(`<p><strong>${num(c.asLow)} of ${num(c.n)} shuffles (${c.share < 0.01 && c.asLow > 0 ? 'under 1%' : pct(c.share)})</strong> keep as many friendships inside as the real ${ATTR_LABEL[attr]}s, or more.</p>
      <p>${attr === 'course'
        ? `With random courses, on average ${pct(c.meanShare)} of friendships stay inside a course anyway (E-I ${fmt(c.mean)}). The real ${pct(REAL.course.share)} is nothing special: 10 of the 14 study Economics, so more than half of all pairs of students (${sameCoursePairs()} of 91) are in the same course anyway.`
        : `With random seminar groups, only ${pct(c.meanShare)} stay inside on average (E-I ${fmt(c.mean)}). The real ${pct(REAL.seminar.share)} is far above that: seminar groups are small, and still friendships cluster in them.`}</p>${guessed}`, attr === 'course' ? null : true);
  }
  return card(`<h3>Shuffle the ${attr === 'course' ? 'course' : 'seminar'} labels</h3>
    <p>${attr === 'course'
      ? 'What if friendships ignored course? Keep the 22 friendships and the 10 economists and 4 sociologists, but deal out who studies what at random. Then count again.'
      : 'Deal out the seminar labels at random (still 5, 5 and 4) and count again.'}</p>
    ${a.n < 100 ? '<p class="small muted">Shuffle at least 100 times (<strong>Shuffle to 100</strong>). Then the result and the Next button appear.</p>' : ''}
    ${buttons}${cur}${a.n ? histogram(attr, draws) : ''}${out}`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'course') {
    const a = s.att.course;
    parts.push(brief({
      title: 'Like with like',
      text: `<p>Fourteen students share a methods module. Ten study ${groupName('eco')}, four study ${groupName('soc')}. Lines are the ${M} friendships among them.</p>`,
      goal: 'Do friendships mostly stay inside a course?',
    }));
    parts.push(card(`<h3>Your guess</h3>
      ${choice({ legend: `What share of the ${M} friendships join two students of the same course?`, name: 'share', options: L.SHARE_BINS, value: a.share, action: 'guessShare', disabled: a.counted })}
      ${choice({ legend: 'Is that more than you would expect if friendships ignored course?', name: 'beat', options: [['more', 'Clearly more'], ['same', 'About the same'], ['less', 'Less']], value: a.beat, action: 'guessBeat', disabled: a.counted })}
      ${a.counted ? '' : `${a.share && a.beat ? '' : '<p class="muted small">Answer both to go on.</p>'}${button('Count the friendships', 'count', { primary: true, disabled: !(a.share && a.beat) })}`}`));
    if (a.counted) {
      const bin = L.binOf(REAL.course.share);
      parts.push(card(`<h3>Counted</h3>${countCard('course')}
        <p class="pred">You guessed ${L.SHARE_BINS.find(([k]) => k === a.share)[1].toLowerCase()}; ${a.share === bin ? 'spot on.' : `it is ${L.SHARE_BINS.find(([k]) => k === bin)[1].toLowerCase()}.`} Most friendships do stay inside a course. But is that more than chance?</p>`));
      parts.push(shuffleCard(s, 'course'));
      if (L.done(s, 'course')) parts.push(card(`<h3>Now the seminar groups</h3><p>The same students also sit in three seminar groups. Same friendships, different groups.</p>${button('Next: seminar groups →', 'toSeminar', { primary: true })}`, 'explain'));
    }
    return parts.join('');
  }

  if (s.stage === 'seminar') {
    const a = s.att.seminar;
    parts.push(brief({
      title: 'Seminar groups',
      text: `<p>The same 14 students and ${M} friendships, now grouped by seminar: ${list(L.ATTRS.seminar.keys.map((k, i) => `${groupName(k)} (${L.sizes('seminar')[i]})`))}.</p>`,
      goal: 'Which grouping do friends really follow?',
    }));
    parts.push(card(`<h3>Counted</h3>${countCard('seminar')}`));
    parts.push(card(`<h3>Your guess</h3>
      <p>Course: ${REAL.course.I} of ${M} inside (E-I ${fmt(REAL.course.ei)}). Seminar: ${REAL.seminar.I} of ${M} inside (E-I ${fmt(REAL.seminar.ei)}).</p>
      ${choice({ legend: 'Which grouping holds friendships together more than chance would?', name: 'semguess', options: [['course', 'Course'], ['seminar', 'Seminar group'], ['same', 'Both the same']], value: a.share, action: 'guessSem', disabled: a.n > 0 })}`));
    if (a.share) parts.push(shuffleCard(s, 'seminar'));
    if (L.done(s, 'seminar')) parts.push(card(button('Next: what is going on? →', 'toName', { primary: true }), 'explain'));
    return parts.join('');
  }

  // name + stata
  const cc = L.compare('course', L.firstShuffles('course', L.SHUFFLES));
  const cs = L.compare('seminar', L.firstShuffles('seminar', L.SHUFFLES));
  parts.push(`<div class="card brief"><h2 tabindex="-1">Homophily needs a baseline</h2>
    <p>More friendships stayed inside a course (${pct(REAL.course.share)}) than inside a seminar group (${pct(REAL.seminar.share)}). Yet only the seminar groups beat chance.</p></div>`);
  parts.push(card(segmented({ label: 'Board shows', options: [['course', 'Course'], ['seminar', 'Seminar group']], value: s.pick ?? 'seminar', action: 'pick' })));
  parts.push(nameIt('What you just saw', `<p>Of the 91 pairs of students, ${sameCoursePairs()} are two students of the same course, but only ${sameSeminarPairs()} share a seminar group. Big groups make inside ties likely by chance alone; small groups make them rare.</p>`, [
    { term: 'Homophily', text: 'Ties join similar people more often than chance would. “Birds of a feather flock together.”' },
    { term: 'Mixing table', text: `Counts the ties by the groups at both ends. Stata’s <code>nwmixing</code> counts each friendship from both ends: a tie inside a group counts twice in its cell (Economics with Economics: ${2 * PC['eco|eco']}, not ${PC['eco|eco']}), and a tie between groups appears once in each of two cells (${PC['eco|soc']} and ${PC['eco|soc']}).` },
    { term: 'E-I index', text: '(external − internal) / all ties, from −1 (all inside) to +1 (all between) (Krackhardt and Stern 1988). On its own it ignores group sizes.' },
    { term: 'Permutation test', text: `Shuffle the labels many times and count how often chance does as well as the real network. That share is the <em>p-value</em>: about ${pct(cc.share)} for course, about ${cs.share < 0.01 ? `${(cs.share * 100).toFixed(1)}%` : pct(cs.share)} for seminar group. <code>nwmixing</code> does this with <code>permutations()</code>; it shuffles the network instead of the labels, which is the same thing (QAP).` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const ec = L.exact('course'), es = L.exact('seminar');
  parts.push(stataCard({
    doFile: 'like-with-like.do',
    files: [
      { name: 'like-with-like_edges.csv', desc: `${M} friendships, listed once, by student id` },
      { name: 'like-with-like_nodes.csv', desc: `${L.NODES.length} students: id, name, course, seminar group` },
      { name: 'like-with-like.do', desc: 'imports the network, then the mixing table, the E-I index and its permutation test for course and for seminar group' },
    ],
    code: `nwfromedge from_id to_id, name(friends) undirected keeporiginal
set seed 2026
nwmixing friends, attribute(course) permutations(1000)
nwmixing friends, attribute(seminar) permutations(1000)`,
    log: ui.text('data/like-with-like_output.log'),
    browser: table(['', 'Inside', 'E-I index', 'Shuffles as low (of 1,000)', 'Exactly, all labellings'],
      [['Course', REAL.course.I, REAL.course.ei.toFixed(3), cc.asLow, `${num(ec.asLow)} of ${num(ec.total)}`],
        ['Seminar group', REAL.seminar.I, REAL.seminar.ei.toFixed(3), cs.asLow, `${num(es.asLow)} of ${num(es.total)}`]],
      'Computed in the browser. Stata’s E-I index is the same. Its p-value is two-sided (twice the smaller tail, counting the real network as one more draw), so expect about twice the browser’s share: near .5 for course, under .01 for seminar group. Its draws differ from the browser’s.'),
    followUp: `<p>Predict first: if the friendship Eva–Ines (both Sociology, row <code>5,9</code>) were deleted from the edge list, would the E-I index for course go up or down? Would the p-value for course change much? Then delete the row and run the do-file again.</p>`,
    tutorials: [
      { n: 15, anchor: 'a-category-across-ties-mixing-tables-and-the-e-i-index', text: 'Tutorial 15: Mixing tables and the E-I index', note: 'nwmixing on the Glasgow data, the same trap with sport' },
      { n: 19, text: 'Tutorial 19: Testing hypotheses about networks', note: 'permutation tests (QAP) and other baselines' },
    ],
  }));
  return parts.join('');
}

function samePairs(attr) {
  return L.sizes(attr).reduce((t, k) => t + (k * (k - 1)) / 2, 0);
}
const sameCoursePairs = () => samePairs('course');
const sameSeminarPairs = () => samePairs('seminar');

function inspector(s, id) {
  const n = L.NODES[id - 1];
  const { attr, labels } = shown(s);
  const nb = neighbours(L.GRAPH, id);
  const same = nb.filter((j) => labels.get(j) === labels.get(id));
  return `<div class="card inspect"><h3>${esc(n.name)} <span class="soc-name">${groupName(n.course)} · ${groupName(n.seminar)}</span></h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${list(nb.map((j) => esc(L.nameOf(j))))}</p>
    <p>${same.length} of them ${same.length === 1 ? 'is' : 'are'} in the same ${ATTR_LABEL[attr]} on the board${labels.get(id) !== n[attr] ? ' (shuffled labels)' : ''}.</p></div>`;
}

createExercise({
  slug: 'like-with-like',
  board: { nodes: boardNodes, edges: L.EDGES, groups: L.GROUPS, title: 'Fourteen students and their friendships' },
  legend: [
    ...['eco', 'soc'].map((k) => ({ html: groupName(k) })),
    ...['s1', 's2', 's3'].map((k) => ({ html: groupName(k) })),
    { html: '<svg class="lw-lg" viewBox="0 0 40 12" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge edge-pos"/></svg> Inside a group' },
    { html: '<svg class="lw-lg" viewBox="0 0 40 12" aria-hidden="true"><line x1="2" y1="6" x2="38" y2="6" class="edge edge-neg"/></svg> Between groups' },
  ],
  legendNote: 'The board shows one grouping at a time: course (circle, square) or seminar group (diamond, triangle, square).',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  actions: {
    guessShare: (s, { value }) => L.guess(s, 'course', 'share', value),
    guessBeat: (s, { value }) => L.guess(s, 'course', 'beat', value),
    guessSem: (s, { value }) => L.guess(s, 'seminar', 'share', value),
    count: (s) => ({ state: L.count(s, 'course'), say: `${REAL.course.I} of ${M} friendships stay inside a course. E-I index ${fmt(REAL.course.ei)}.`, focus: 'shuffle-1' }),
    shuffle: (s, { arg }) => {
      const attr = s.stage;
      const next = L.shuffle(s, attr, Number(arg));
      const a = next.att[attr];
      const d = L.firstShuffles(attr, a.n)[a.shown];
      const c = L.compare(attr, L.firstShuffles(attr, a.n));
      return { state: next, say: `${num(a.n)} shuffles. The last one: ${d.I} of ${M} inside, E-I ${fmt(d.ei)}. ${c.asLow} of ${num(a.n)} as low as the real value.` };
    },
    real: (s) => ({ state: L.showReal(s, s.stage), say: 'The real labels.', focus: 'shuffle-1' }),
    toSeminar: (s) => ({ state: { ...s, stage: 'seminar', att: { ...s.att, seminar: { ...s.att.seminar, counted: true } } }, say: `Seminar groups: ${REAL.seminar.I} of ${M} friendships inside.`, focus: 'heading' }),
    toName: (s) => ({ state: { ...s, stage: 'name', pick: 'seminar' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
    pick: (s, { arg }) => ({ state: { ...s, pick: arg }, say: `The board shows ${ATTR_LABEL[arg]}.` }),
  },
});
