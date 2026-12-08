// Shared clubs: a two-mode network and its projections. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, numberGuess, segmented, result, nameIt, stataCard, table } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const [SA, SB, SV] = L.STRONGEST[0]; // Omar–Pia, 3 shared clubs
const PAIR = `${nm(SA)} and ${nm(SB)}`;
const PAIR_GUESS = { no: 'No: they have never met', weak: 'Yes, but no more strongly than other pairs', strong: 'Yes: the strongest tie of all' };
const BEN = 2;

function studentsView(s) {
  const projected = new Set(s.projected);
  const ties = L.currentTies(s);
  const after = s.stage !== 'guess' && s.stage !== 'try' ? true : s.done;
  const edges = [], edgeClass = new Map(), edgeLabel = new Map();
  for (const [st, c] of L.AFFILIATIONS) {
    edges.push([st, c]);
    edgeClass.set(edgeKey(st, c), projected.has(c) ? 'aff aff-done' : 'aff');
  }
  for (const [a, b, v] of L.tieList(ties)) {
    edges.push([a, b, v]);
    const k = edgeKey(a, b);
    edgeClass.set(k, `proj ${s.mode === 'binary' ? 'w1' : L.widthClass(v)}`);
    if (s.mode === 'valued' && v >= 2) edgeLabel.set(k, String(v));
  }
  const badges = new Map(), rings = new Map(), sub = new Map();
  for (const c of L.CLUB_IDS) {
    sub.set(c, plural(L.MEMBERS[c].length, 'member'));
    if (projected.has(c)) badges.set(c, { text: '✓', kind: 'ok' });
  }
  if (s.lastClub != null && s.stage === 'try') {
    rings.set(s.lastClub, 'mark');
    for (const m of L.MEMBERS[s.lastClub]) rings.set(m, 'pick');
  }
  if (after) {
    const { deg } = L.degrees(ties);
    for (const id of L.STUDENT_IDS) sub.set(id, plural(deg.get(id), 'tie'));
  }
  return {
    edges, edgeClass, edgeLabel, badges, rings, sub,
    description: `${L.STUDENTS.length} students and ${L.CLUBS.length} clubs, ${L.AFFILIATIONS.length} memberships. ${ties.size} ties between students so far.`,
  };
}

function clubsView() {
  const edges = [], edgeClass = new Map(), edgeLabel = new Map(), sub = new Map();
  for (const [a, b, v] of L.tieList(L.DUAL)) {
    edges.push([a, b, v]);
    edgeClass.set(edgeKey(a, b), `proj ${L.widthClass(v)}`);
    edgeLabel.set(edgeKey(a, b), String(v));
  }
  for (const c of L.CLUB_IDS) sub.set(c, plural(L.MEMBERS[c].length, 'member'));
  return {
    edges, edgeClass, edgeLabel, sub, hidden: L.STUDENT_IDS, positions: L.DUAL_POSITIONS,
    description: `The clubs, tied when they share members: ${L.DUAL.size} of ${L.CLUB_PAIRS} pairs of clubs.`,
  };
}

const view = (s) => ((s.stage === 'name' || s.stage === 'stata') && s.side === 'clubs' ? clubsView() : studentsView(s));

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'try') return s.done ? 3 : 2;
  return s.guess == null && s.pairGuess == null ? 0 : 1;
}

function clubButtons(s) {
  return `<div class="club-buttons" role="group" aria-label="Clubs">${L.CLUBS.map((c) => {
    const on = s.projected.includes(c.id);
    return button(`${on ? '✓ ' : ''}${esc(c.name)} <span class="muted small">(${L.MEMBERS[c.id].length})</span>`, 'club', { arg: c.id, key: `club-${c.id}`, pressed: on });
  }).join('')}</div>`;
}

function lastLine(s) {
  if (s.lastClub == null) return s.projected.length ? '' : '<p class="muted">Click a club: a button above or a square on the board. Its members light up and get tied to each other.</p>';
  const before = s.projected.filter((c) => c !== s.lastClub);
  const a = L.addedBy(before, s.lastClub);
  return `<p class="newly"><strong>${nm(s.lastClub)}</strong>: ${plural(L.MEMBERS[s.lastClub].length, 'member')}, so ${plural(a.pairs, 'pair')} of members. ${plural(a.fresh, 'new tie')}${a.stronger ? `, ${a.stronger} ${a.stronger === 1 ? 'tie gets' : 'ties get'} stronger` : ''}.</p>`;
}

function seeCards(s) {
  const out = [];
  const g = s.guess;
  out.push(result(`<p><strong>${L.TIES} of the ${L.STUDENT_PAIRS} pairs of students are tied.</strong> The ${L.CLUBS.length} clubs have only ${L.AFFILIATIONS.length} memberships between them, but a club ties every pair of its members: the Choir alone, with 6 members, ties 6 × 5 / 2 = ${L.CHOIR_TIES} pairs.</p>
    ${g != null ? `<p class="pred">You guessed <strong>${g}</strong>; ${g === L.TIES ? 'spot on.' : `it is <strong>${L.TIES}</strong>.`}</p>` : ''}`, g == null ? null : Math.abs(g - L.TIES) <= 2));
  const pairWhy = `${PAIR} never met, yet they share ${SV} clubs, more than any other pair: theirs is the strongest tie of all (${SV}). A projection only asks who shares a club, not who knows whom.`;
  out.push(card(`<p>${pairWhy}</p>${s.pairGuess ? `<p class="pred">You guessed “${PAIR_GUESS[s.pairGuess]}”. ${s.pairGuess === 'strong' ? 'Right.' : 'Not quite.'}</p>` : ''}`));
  const { deg, str } = L.degrees(L.FULL);
  const rows = L.STUDENT_IDS.slice().sort((a, b) => deg.get(b) - deg.get(a) || str.get(b) - str.get(a) || a - b)
    .map((id) => [nm(id), L.clubsOf(id).map(nm).join(', '), deg.get(id), str.get(id)]);
  out.push(card(`<h3>Count the ties, or weigh them?</h3>
    ${segmented({ label: 'Lines show', options: [['valued', 'shared clubs'], ['binary', 'just a tie']], value: s.mode, action: 'mode' })}
    <p class="muted small">Switch between the two views and watch the lines on the board.</p>
    <p>${s.mode === 'binary' ? `Every tie looks the same now. ${nm(BEN)} (Choir only) has as many ties as ${nm(SB)}, who is in three clubs: ${L.DEG.get(BEN)} each.` : `With the values, the tie ${PAIR} (${SV}) stands out. ${nm(SB)} and ${nm(BEN)} both have ${L.DEG.get(BEN)} ties, but ${nm(SB)}'s tie values add up to ${L.STR.get(SB)}, ${nm(BEN)}'s to ${L.STR.get(BEN)}.`}</p>
    ${table(['Student', 'Clubs', 'Ties', 'Sum of values'], rows, 'In the student network')}
    <p class="muted small">Try it: click the Choir again to take it out. Only ${L.WITHOUT_CHOIR} ties are left. Click it once more to put it back.</p>
    ${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
  return out.join('');
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'guess' || s.stage === 'try') {
    parts.push(brief({
      title: 'Shared clubs',
      text: `<p>Nine students, five clubs. A line joins a student (circle) to a club (square) they belong to. Nobody has drawn who knows whom.</p>
        <p>${PAIR} have never met. But they are both in Chess, Drama and Robotics.</p>`,
      goal: 'Turn the clubs into ties between students: two students are tied if they share a club. What will that network look like?',
    }));
  }
  if (s.stage === 'guess') {
    parts.push(card(`<h3>Your guesses</h3>
      <p class="muted small">Type a number and pick an answer. There is no penalty for a wrong guess.</p>
      ${numberGuess({ label: `${L.STUDENTS.length} students make ${L.STUDENT_PAIRS} possible pairs. How many pairs will be tied?`, min: 0, max: L.STUDENT_PAIRS, value: s.guess, action: 'guess' })}
      ${choice({ legend: `${PAIR} never met. Will they be tied?`, name: 'pg', action: 'pairGuess', value: s.pairGuess, options: Object.entries(PAIR_GUESS) })}
      ${button('Try it: turn the clubs into ties →', 'start', { primary: true })}`));
    return parts.join('');
  }
  if (s.stage === 'try') {
    const ties = L.currentTies(s);
    parts.push(card(`<h3>Project the clubs, one by one</h3>
      <p>Click the clubs one at a time. Each club ties all its members to each other. A pair that shares a second club gets a stronger tie (the number on the line). This is called <em>projecting</em> the club onto the students.</p>
      ${clubButtons(s)}
      <p class="count"><span class="big">${ties.size}</span> of ${L.STUDENT_PAIRS} pairs tied · ${plural(s.projected.length, 'club')} of ${L.CLUBS.length}</p>
      ${lastLine(s)}
      ${s.done ? '' : `<p class="muted small">Add all ${L.CLUBS.length} clubs to see the result.</p>`}`));
    if (s.done) parts.push(seeCards(s));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Two-mode networks and projections</h2>
    <p>You started with students and clubs, and turned them into a network of students.</p>
    ${segmented({ label: 'Board shows', options: [['students', 'students'], ['clubs', 'clubs']], value: s.side, action: 'side' })}</div>`);
  parts.push(nameIt('What you just saw', `<p>${L.AFFILIATIONS.length} memberships became ${L.TIES} ties. Most people guess far fewer, but a club of n members ties n(n−1)/2 pairs: the Choir's 6 members make ${L.CHOIR_TIES}. A tie in the projection means a shared club, a chance to meet, not that two people know each other: ${PAIR} never met.</p>`, [
    { term: 'Two-mode network', text: 'Two kinds of nodes, and ties only between the kinds: students and clubs, people and events, directors and companies. Also called an affiliation or bipartite network.' },
    { term: 'Projection', text: 'A one-mode network made from a two-mode one: two students are tied when they share a club. In Stata: <code>nw2project clubs, project(1)</code>.' },
    { term: 'Valued projection', text: `The tie value is the number of shared clubs (${PAIR}: ${SV}). This is what <code>nw2project</code> gives by default for a network like this one.` },
    { term: 'Binary projection', text: 'Every tie counts as 1, whatever is shared. Big clubs then make everyone look connected: one club of 6 gives each member 5 ties.' },
    { term: 'Dual projection', text: `The other way round: two clubs are tied when they share members (switch the board to “clubs”). ${L.DUAL.size} of the ${L.CLUB_PAIRS} pairs of clubs are tied. In Stata: <code>project(2)</code>.` },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  const rows = L.tieList(L.FULL).filter((t) => t[2] >= 2).map(([a, b, v]) => [`${nm(a)} – ${nm(b)}`, v]);
  const dual = L.tieList(L.DUAL).map(([a, b, v]) => [`${nm(a)} – ${nm(b)}`, v]);
  parts.push(stataCard({
    doFile: 'clubs.do',
    files: [
      { name: 'clubs_members.csv', desc: `${L.AFFILIATIONS.length} memberships: one row per student and club` },
      { name: 'clubs.do', desc: 'imports the memberships as a two-mode network and projects it onto the students and onto the clubs' },
    ],
    code: `import delimited using clubs_members.csv, clear varnames(1) stringcols(_all)
nw2fromedge student club, name(clubs)
nw2project clubs, project(1) name(students)
nw2project clubs, project(1) name(students01) stat(binary)
nw2project clubs, project(2) name(clubnet)
nwsummarize students students01 clubnet
nwtoedge students, compress`,
    log: ui.text('data/clubs_output.log'),
    browser: `${table(['Students', 'Shared clubs'], rows, `Computed in the browser: ${L.TIES} ties (density ${L.TIES}/${L.STUDENT_PAIRS} = ${(L.TIES / L.STUDENT_PAIRS).toFixed(3).replace(/^0/, '')}), values adding up to ${L.VALUE_SUM}; the ${L.TIES - rows.length} ties not listed have the value 1.`)}
      ${table(['Clubs', 'Shared members'], dual, `The clubs: ${L.DUAL.size} ties of ${L.CLUB_PAIRS} pairs.`)}`,
    followUp: `<p>Before running it, predict: if the Choir were split into two choirs of three (Ana, Ben, Cleo and Dara, Raj, Tess), how many ties would the student network lose? Who would lose most? Edit the club names in <code>clubs_members.csv</code> and run the do-file again.</p>`,
    tutorials: [
      { n: 16, anchor: 'projecting-onto-one-mode', text: 'Tutorial 16: Projecting onto one mode', note: 'nw2project and the tie values' },
      { n: 16, anchor: 'southern-women-18-women-14-events', text: 'Tutorial 16: Southern women', note: 'a classic two-mode network' },
    ],
  }));
  return parts.join('');
}

function inspector(s, id) {
  const n = L.NODES.find((x) => x.id === id);
  if (L.isClub(id)) {
    return `<div class="card inspect"><h3>${groupIcon(L.GROUPS.club)} ${esc(n.name)} <span class="soc-name">Club</span></h3>
      <p><strong>${plural(L.MEMBERS[id].length, 'member')}</strong>: ${list(L.MEMBERS[id].map(nm))}</p>
      <p>${s.projected.includes(id) ? 'Projected: its members are tied.' : `Projecting it ties ${(L.MEMBERS[id].length * (L.MEMBERS[id].length - 1)) / 2} pairs.`}</p></div>`;
  }
  const ties = L.tieList(L.currentTies(s)).filter(([a, b]) => a === id || b === id).map(([a, b, v]) => ({ o: a === id ? b : a, v }));
  return `<div class="card inspect"><h3>${groupIcon(L.GROUPS.student)} ${esc(n.name)} <span class="soc-name">Student</span></h3>
    <p>In ${list(L.clubsOf(id).map(nm))}.</p>
    <p>${ties.length ? `<strong>${plural(ties.length, 'tie')}</strong>: ${list(ties.map((t) => `${nm(t.o)}${t.v > 1 ? ` (${t.v})` : ''}`))}` : 'No ties yet.'}</p></div>`;
}

function clubAction(s, id) {
  if (s.stage !== 'try') return s;
  const on = s.projected.includes(id);
  const next = L.toggleClub(s, id);
  const ties = L.currentTies(next).size;
  let say;
  if (on) say = `${L.nameOf(id)} taken out. ${ties} ties left.`;
  else {
    const a = L.addedBy(s.projected, id);
    say = `${L.nameOf(id)} projected: ${a.fresh} new ties, ${a.stronger} stronger. ${ties} of ${L.STUDENT_PAIRS} pairs tied.`;
  }
  return { state: next, say };
}

createExercise({
  slug: 'clubs',
  board: { nodes: L.NODES, edges: L.AFFILIATIONS, groups: L.GROUPS, title: 'Students and their clubs' },
  legend: [
    { html: `${groupIcon(L.GROUPS.student)} Student` },
    { html: `${groupIcon(L.GROUPS.club)} Club` },
    { html: '<svg class="icon cl-lg" viewBox="0 0 40 10" aria-hidden="true"><line class="cl-aff" x1="2" y1="5" x2="38" y2="5"/></svg> Member of' },
    { html: '<svg class="icon cl-lg" viewBox="0 0 40 10" aria-hidden="true"><line class="cl-proj" x1="2" y1="5" x2="38" y2="5"/></svg> Students share a club' },
    { html: '<span class="lg cl-lg-num" aria-hidden="true">2</span> Shared clubs (1 if no number)' },
    { html: '<span class="lg cl-lg-ok" aria-hidden="true">✓</span> Projected' },
  ],
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => (L.isClub(id) ? clubAction(s, id) : s),
  actions: {
    guess: (s, { value }) => L.setGuess(s, value),
    pairGuess: (s, { value }) => ({ ...s, pairGuess: value }),
    start: (s) => ({ state: L.startTry(s), say: 'Project the clubs: click a club on the board or a club button.', focus: `club-${L.CHOIR}` }),
    club: (s, { arg }) => {
      const r = clubAction(s, Number(arg));
      return r.state ? { ...r, focus: `club-${arg}` } : r;
    },
    mode: (s, { arg }) => ({ state: { ...s, mode: arg }, say: arg === 'binary' ? 'Every tie counts as one.' : 'Ties show the number of shared clubs.' }),
    side: (s, { arg }) => ({ state: { ...s, side: arg }, say: arg === 'clubs' ? `The board shows the clubs, tied when they share members: ${L.DUAL.size} ties.` : 'The board shows the students again.' }),
    toName: (s) => ({ state: { ...s, stage: 'name', lastClub: null, projected: [...L.CLUB_IDS], mode: 'valued' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
