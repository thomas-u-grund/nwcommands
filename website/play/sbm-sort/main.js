// Sort the matrix: blocks in an adjacency matrix. UI built with the exercise kit.
// The matrix is this exercise's own HTML (under the board); every control is a button.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, result, nameIt, stataCard, table, tutorialLink } from '../src/kit/panel.js';
import { edgeKey } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const icon = (id) => groupIcon(L.GROUPS[L.teamOf(id)]);
const READ = 'https://nwcommands.org/nwsbm/tutorial-1-first-sbm/';
const GUESS_TEXT = Object.fromEntries(L.GUESSES);
const SPLITS = 2 ** (L.N - 1) - 1; // ways to split 12 people into two non-empty blocks
const late = (s) => s.stage === 'name' || s.stage === 'stata';

function view(s) {
  const v = { rings: new Map(), badges: new Map(), description: `${L.N} people in two teams; ${L.EDGES.length} pairs work together.` };
  if (s.sel != null) v.rings.set(s.sel, 'selected');
  if (s.stage === 'guess') return v;
  if (late(s)) {
    for (const id of L.IDS) v.badges.set(id, L.CORE.includes(id) ? { text: 'C', kind: 'seed' } : { text: 'P', kind: 'ink' });
    v.edgeClass = new Map(L.EDGES.filter(([a, b]) => L.CORE.includes(a) && L.CORE.includes(b)).map(([a, b]) => [edgeKey(a, b), 'edge-pos']));
    return v;
  }
  const top = new Set(L.topOf(s.order, s.line));
  for (const id of L.IDS) v.badges.set(id, top.has(id) ? { text: 'A', kind: 'seed' } : { text: 'B', kind: 'ink' });
  return v;
}

/** Keep focus on the button used, unless it is now disabled (row at the top or bottom). */
function atEdge(s, id, dir) {
  const i = s.order.indexOf(id);
  if ((dir === 'up' || dir === 'top') && i === 0) return 'down';
  if ((dir === 'down' || dir === 'bottom') && i === L.N - 1) return 'up';
  return dir;
}

function phase(s) {
  return { guess: s.guess ? 1 : 0, try: 2, see: 3, name: 4, stata: 5 }[s.stage];
}

/** The 2 x 2 block table for a split (undirected: the two off-diagonal rectangles are the same pairs). */
function blockTable(sp, names = ['A (above the line)', 'B (below the line)']) {
  const cell = (r) => `<strong>${L.pct(r.density)}</strong> <span class="muted small">${r.ties}/${r.pairs}</span>`;
  return table(['', esc(names[0]), esc(names[1])], [
    [esc(names[0]), cell(sp.tt), cell(sp.tb)],
    [esc(names[1]), cell(sp.tb), cell(sp.bb)],
  ], 'Share of pairs that work together, in each rectangle');
}

function splitCard(s) {
  const top = L.topOf(s.order, s.line);
  const sp = L.split(top);
  return card(`<h3>Your two blocks</h3>
    <p class="small">The line after row ${s.line} splits the people into block A (${top.length}) and block B (${L.N - top.length}).</p>
    ${blockTable(sp)}
    <p class="count"><span class="big">${sp.fits}</span> of ${L.N_PAIRS} pairs fit their rectangle</p>
    <p class="small muted">A pair fits when it follows its rectangle: a tie in a mostly full one, no tie in a mostly empty one.</p>`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'guess' || s.stage === 'try') {
    parts.push(brief({
      title: 'Sort the matrix',
      text: `<p>Twelve people work in an office, in two teams. A dark square in the matrix under the network means that two people work closely together. Right now the rows are in a scrambled order.</p>
        <p>Sort the rows (each column moves with its row) and move the thick line until the matrix splits into rectangles that are either nearly full or nearly empty. The line cuts the people into two blocks: A above it, B below.</p>`,
      goal: 'When a pattern appears, what kind of groups will it show?',
    }));
  }
  if (s.stage === 'guess') {
    parts.push(card(`${choice({ legend: 'Your guess, before you sort', name: 'g', action: 'guess', value: s.guess, options: L.GUESSES })}
      ${button('Start sorting →', 'toTry', { primary: true, disabled: !s.guess })}`));
    return parts.join('');
  }
  if (s.stage === 'try') {
    parts.push(card(`<p class="small">Click a name in the matrix (or a person on the board), then move that row with the ▲ and ▼ buttons above the matrix. Move the line with “Line up” and “Line down”. Or try a quick sort:</p>
      <p class="sbm-row">${button('By team', 'sort', { arg: 'team' })} ${button('By number of ties', 'sort', { arg: 'ties' })} ${button('Scramble again', 'sort', { arg: 'scramble' })}</p>
      <p class="small muted">You guessed: <em>${esc(GUESS_TEXT[s.guess])}</em>.</p>`));
    parts.push(splitCard(s));
    parts.push(card(`<p class="small">Aim for as many pairs that fit as you can. Try both quick sorts and move the line up and down. When you cannot do better, check.</p>
      ${button('Check my blocks', 'check', { primary: true, disabled: s.moves < 1 })}${s.moves < 1 ? '<p class="small muted">Sort something first.</p>' : ''}`));
    return parts.join('');
  }
  if (s.stage === 'see') {
    const top = L.topOf(s.order, s.line);
    const sp = L.split(top);
    const found = L.samePartition(top, L.CORE);
    parts.push(`<div class="card brief"><h2 tabindex="-1">What the matrix shows</h2>
      <p>${found ? 'You found it: ' : 'The best split of all is '}the four busy people (${list(L.CORE.map(nm))}) against the other eight. It is not the two teams.</p></div>`);
    const why = { core: 'Right.', teams: 'Not quite: the teams are the obvious guess, but they do not split the matrix.', none: 'Not quite: sorted well, the matrix shows full and empty rectangles, far from random.' }[s.guess];
    parts.push(result(`<p class="pred">You guessed: <strong>${esc(GUESS_TEXT[s.guess])}</strong>. ${why}</p>
      <p>The busy four all work with each other (${L.pct(L.CORE_SPLIT.tt.density)}) and with most of the others (${L.pct(L.CORE_SPLIT.tb.density)}). The other eight hardly work with each other (${L.pct(L.CORE_SPLIT.bb.density)}).</p>
      <p>Sorted by team, every rectangle is about half full (${L.pct(L.TEAM_SPLIT.tt.density)}, ${L.pct(L.TEAM_SPLIT.tb.density)}, ${L.pct(L.TEAM_SPLIT.bb.density)}): the teams hardly matter for who works with whom.</p>`, s.guess === L.ANSWER));
    parts.push(table(['Split', 'Rectangles', 'Pairs that fit'], [
      ['No split', L.pct(L.ONE_BLOCK.density), `${L.ONE_BLOCK.fits} of ${L.N_PAIRS}`],
      ['The two teams', [L.TEAM_SPLIT.tt, L.TEAM_SPLIT.tb, L.TEAM_SPLIT.bb].map((r) => L.pct(r.density)).join(' · '), `${L.TEAM_SPLIT.fits}`],
      ['Your split', [sp.tt, sp.tb, sp.bb].map((r) => L.pct(r.density)).join(' · '), `${sp.fits}`],
      ['Busy four and the rest', [L.CORE_SPLIT.tt, L.CORE_SPLIT.tb, L.CORE_SPLIT.bb].map((r) => L.pct(r.density)).join(' · '), `${L.CORE_SPLIT.fits} (the best of all ${SPLITS.toLocaleString('en-GB')} splits)`],
    ], 'Rectangles: inside the first block · between the blocks · inside the second block'));
    parts.push(card(`${button('Keep sorting', 'back')} ${button('Next: what is going on? →', 'toName', { primary: true })}`));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">A stochastic block model</h2>
    <p>You sorted a matrix until it fell into rectangles. A stochastic block model does this for you, and it looks for any pattern of rectangles, not only full squares on the diagonal.</p></div>`);
  parts.push(nameIt('What you just saw', `<p>The busy four form one block and the other eight another. That is a <strong>core and a periphery</strong>, not two groups of friends: the periphery is a block because its members tie in the same way to everyone, not because they tie to each other.</p>`, [
    { term: 'Block', text: 'A set of people who are tied to every block in the same way. They need not be tied to each other.' },
    { term: 'Connectivity matrix', text: `The chance of a tie for each pair of blocks: here ${L.pct(L.CORE_SPLIT.tt.density)} inside the core, ${L.pct(L.CORE_SPLIT.tb.density)} between core and periphery and ${L.pct(L.CORE_SPLIT.bb.density)} inside the periphery. In Stata: <code>e(pi)</code>, which gives nearly the same (0.99, 0.74 and 0.08: it treats each person’s block as uncertain, so its values differ slightly).` },
    { term: 'Stochastic', text: 'Within a rectangle, ties are random with that chance. A rectangle need not be all full or all empty, only the same throughout.' },
    { term: 'Other patterns', text: 'Dense groups (communities), a core and a periphery, or two sides that tie only across (like buyers and sellers) are all block patterns.' },
    { term: 'How many blocks?', text: '<code>nwsbm</code> fits one, two, three … blocks and picks the number by the ICL, which rewards fit and penalises extra blocks. Here it picks two.' },
  ]));
  parts.push(blockTable(L.CORE_SPLIT, ['Core (busy four)', 'Periphery (other eight)']));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'sbm-sort.do',
    files: [
      { name: 'sbm-sort_edges.csv', desc: `${L.EDGES.length} pairs who work together, listed once, by id` },
      { name: 'sbm-sort_nodes.csv', desc: `${L.N} people: id, name, team` },
      { name: 'sbm-sort.do', desc: 'imports the network, fits block models with one to four blocks, then two blocks, and compares the blocks with the teams' },
    ],
    code: `nwfromedge from_id to_id, name(office) undirected keeporiginal
nwsbm office, maxblocks(4) seed(20261207)
nwsbm office, blocks(2) orderblocks seed(20261207) generate(block)
matrix list e(pi)
tabulate block team
nwsbmplot, type(matrix) shade blocklabels(periphery core)`,
    log: ui.text('data/sbm-sort_output.log'),
    browser: blockTable(L.CORE_SPLIT, ['Core (busy four)', 'Periphery (other eight)'])
      + `<p class="small">The best split of all ${SPLITS.toLocaleString('en-GB')}: ${list(L.BEST.top.map(nm))} against the rest. Computed in the browser; with <code>orderblocks</code> Stata calls the periphery block 1 and the core block 2.</p>`,
    followUp: `<p>Before running it, predict: if Ana and Bo stopped working with each other and each worked with two more people in the periphery, would the core still be a block? Change the edge list, then run the do-file again and look at <code>e(pi)</code> and <code>tabulate block team</code>.</p>
      <h4>Read on</h4><ul>
      <li><a href="${READ}" target="_blank" rel="noopener">nwsbm Tutorial 1: Blocks in the karate club</a> <span class="muted small">fitting, the ICL, the blocked matrix</span></li>
      <li><a href="${READ}#blocks-are-not-factions" target="_blank" rel="noopener">Tutorial 1: Blocks are not factions</a> <span class="muted small">the same lesson in the karate club</span></li>
      <li>${tutorialLink(14, '', 'Tutorial 14: Positions and equivalence')} <span class="muted small">blocks without a model: structural equivalence</span></li></ul>`,
  }));
  return parts.join('');
}

function inspector(s, id) {
  const nb = L.neighbours(id);
  return `<div class="card inspect"><h3>${icon(id)} ${nm(id)} <span class="soc-name">${L.GROUPS[L.teamOf(id)].name}</span></h3>
    <p><strong>${plural(nb.length, 'tie')}</strong>: ${list(nb.map(nm))}</p>
    <p class="small">Row ${s.order.indexOf(id) + 1} of the matrix.</p></div>`;
}

/** The adjacency matrix in the current order, with the line and the shaded rectangles. */
function below(s) {
  const order = s.order, line = s.line;
  const sp = L.split(L.topOf(order, line));
  const dens = (i, j) => (i < line && j < line ? sp.tt : i >= line && j >= line ? sp.bb : sp.tb).density;
  const canMove = s.stage === 'try' || s.stage === 'see';
  const head = `<tr><td class="sbm-corner"></td>${order.map((id, j) => `<th scope="col" class="${j === line ? 'cut-l' : ''}"><span aria-hidden="true">${nm(id).slice(0, 4)}</span><span class="sr-only">${nm(id)}</span></th>`).join('')}</tr>`;
  const rows = order.map((a, i) => `<tr class="${i === line ? 'cut-t' : ''}${a === s.sel ? ' sel' : ''}"><th scope="row">${canMove
    ? `<button class="sbm-name" data-action="select" data-arg="${a}" data-key="row-${a}" aria-pressed="${a === s.sel}">${icon(a)}${nm(a)}</button>`
    : `<span class="sbm-name">${icon(a)}${nm(a)}</span>`}</th>${order.map((b, j) => {
    if (a === b) return `<td class="diag${j === line ? ' cut-l' : ''}"><span class="sr-only">same person</span></td>`;
    const t = L.tied(a, b);
    return `<td class="${t ? 'on' : ''}${j === line ? ' cut-l' : ''}" style="--d:${dens(i, j).toFixed(2)}"><span class="sr-only">${t ? 'tie' : 'no tie'}</span></td>`;
  }).join('')}</tr>`).join('');
  const sel = s.sel != null ? s.order.indexOf(s.sel) : -1;
  const tools = canMove ? `<div class="sbm-tools" role="group" aria-label="Move a row">
      <span>${s.sel != null ? `<strong>${nm(s.sel)}</strong>, row ${sel + 1}:` : 'Choose a name first.'}</span>
      ${button('▲ Up', 'move', { arg: 'up', disabled: sel <= 0 })}${button('▼ Down', 'move', { arg: 'down', disabled: sel < 0 || sel === L.N - 1 })}${button('To top', 'move', { arg: 'top', disabled: sel <= 0 })}${button('To bottom', 'move', { arg: 'bottom', disabled: sel < 0 || sel === L.N - 1 })}
    </div>
    <div class="sbm-tools" role="group" aria-label="Move the line">
      <span>The line, after row <strong>${line}</strong>:</span>
      ${button('▲ Line up', 'line', { arg: line - 1, key: 'line-up', disabled: line <= 1 })}${button('▼ Line down', 'line', { arg: line + 1, key: 'line-down', disabled: line >= L.N - 1 })}
    </div>` : '<p class="small muted">Sorted by number of ties; the line separates the core (C) from the periphery (P).</p>';
  return `<div class="sbm-wrap card"><h3 id="matrix-h">The matrix</h3>
    ${tools}
    <div class="sbm-scroll"><table class="sbm-matrix" aria-labelledby="matrix-h">${head}${rows}</table></div>
    <p class="small muted">Dark square: the two work together. Shading: how full each rectangle is. Thick lines: the line between block A (above) and block B (below).</p></div>`;
}

createExercise({
  slug: 'sbm-sort',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'An office: 12 people in two teams', viewBox: L.VIEWBOX },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lg-seed" aria-hidden="true">A</span> / <span class="lg lg-informed" aria-hidden="true">B</span> Block above / below your line' },
    { html: '<span class="lg lg-seed" aria-hidden="true">C</span> / <span class="lg lg-informed" aria-hidden="true">P</span> Core / periphery (after the check)' },
  ],
  legendNote: 'Teams are shown by colour and shape. Click a person to choose their row in the matrix.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  below,
  onNode: (s, id) => {
    if (s.stage !== 'try' && s.stage !== 'see') return s;
    const next = L.select(s, id);
    return { state: next, say: next.sel != null ? `${L.nameOf(id)} chosen, row ${s.order.indexOf(id) + 1}.` : 'No row chosen.' };
  },
  actions: {
    guess: (s, { value }) => ({ ...s, guess: value }),
    toTry: (s) => ({ state: L.toTry(s), say: 'Sort the matrix.', focus: 'heading' }),
    select: (s, { arg }) => {
      const next = L.select(s, Number(arg));
      return { state: next, say: next.sel != null ? `${L.nameOf(next.sel)} chosen, row ${s.order.indexOf(next.sel) + 1}. Use the Up and Down buttons above the matrix.` : 'No row chosen.' };
    },
    move: (s, { arg }) => {
      const next = L.move(s, arg);
      if (next === s) return s;
      const sp = L.split(L.topOf(next.order, next.line));
      return { state: next, say: `${L.nameOf(s.sel)} now in row ${next.order.indexOf(s.sel) + 1}. ${sp.fits} of ${L.N_PAIRS} pairs fit.`, focus: `move-${atEdge(next, s.sel, arg)}` };
    },
    line: (s, { arg }) => {
      const next = L.setLine(s, Number(arg));
      const sp = L.split(L.topOf(next.order, next.line));
      return { state: { ...next, moves: next.moves + 1 }, say: `Line after row ${next.line}. Block A ${L.pct(sp.tt.density)} full, between ${L.pct(sp.tb.density)}, block B ${L.pct(sp.bb.density)}. ${sp.fits} of ${L.N_PAIRS} pairs fit.` };
    },
    sort: (s, { arg }) => {
      const next = L.sortBy(s, arg);
      const sp = L.split(L.topOf(next.order, next.line));
      return { state: next, say: `${arg === 'team' ? 'Sorted by team' : arg === 'ties' ? 'Sorted by number of ties' : 'Scrambled'}. Line after row ${next.line}. ${sp.fits} of ${L.N_PAIRS} pairs fit.` };
    },
    check: (s) => ({ state: L.check(s), say: 'The best split: the busy four against the other eight.', focus: 'heading' }),
    back: (s) => ({ state: { ...s, stage: 'try' }, focus: 'heading' }),
    toName: (s) => ({ state: { ...s, stage: 'name', sel: null, order: [...L.CORE, ...L.IDS.filter((id) => !L.CORE.includes(id))], line: L.CORE.length }, say: 'The matrix is now sorted: core first.', focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
