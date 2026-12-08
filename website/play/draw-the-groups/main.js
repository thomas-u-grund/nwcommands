// Draw the groups: components, k-cores and communities. UI built with the exercise kit.
import { createExercise } from '../src/kit/app.js';
import { esc, list, plural, brief, card, button, segmented, result, nameIt, stepper, stataCard, table } from '../src/kit/panel.js';
import { neighbours } from '../src/graph.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const names = (ids) => list(ids.map(nm));
// Group colours for the student's labels; every label also has its letter on the node (badge) and a shaded area.
const COLOURS = { A: '#257de0', B: '#f47230', C: '#00b894', D: '#f2a600' };
const TONE = { A: 0, B: 1, C: 2, D: 3 };
const LENSES = [['yours', 'Your groups'], ['components', 'Components'], ['kcore', 'k-cores'], ['communities', 'Communities']];
const BEST_MAP = L.fromGroups(L.BEST);

function studentMarks(s, v) {
  const a = L.assignMap(s);
  for (const [id, g] of a) {
    v.fill.set(id, COLOURS[g]);
    v.badges.set(id, { text: g, kind: 'ink' });
  }
}

function studentBlobs(s) {
  const a = L.assignMap(s);
  return L.LABELS.filter((g) => [...a.values()].includes(g)).map((g) => ({ ids: [...a].filter(([, x]) => x === g).map(([id]) => id), label: `Group ${g}`, tone: TONE[g] }));
}

function view(s) {
  const v = { fill: new Map(), badges: new Map(), tags: new Map(), sub: new Map(), rings: new Map(),
    description: `${L.NODES.length} students, ${L.EDGES.length} friendships.` };
  studentMarks(s, v);
  const lens = s.stage === 'compare' ? s.lens : s.stage === 'draw' ? 'yours' : 'communities';
  if (lens === 'yours') {
    v.blobs = studentBlobs(s);
    return v;
  }
  if (lens === 'components') {
    v.blobs = L.COMPONENTS.map((c, i) => ({ ids: c, label: `Component ${i + 1}: ${c.length}`, tone: 4 + i }));
    v.description += ` ${L.COMPONENTS.length} components.`;
  } else if (lens === 'kcore') {
    const rounds = L.peel(s.k);
    const r = Math.min(s.round, rounds.length - 1);
    const gone = rounds.slice(1, r + 1).flatMap((x) => x.removed);
    v.ghost = gone;
    for (const [i, x] of rounds.slice(1, r + 1).entries()) x.removed.forEach((id) => v.tags.set(id, { text: `out ${i + 1}`, kind: 'note' }));
    const left = rounds[r].left;
    if (r === rounds.length - 1 && left.length) v.blobs = [{ ids: left, label: `${s.k}-core: ${left.length}`, tone: 5 }];
    for (const id of L.IDS) v.sub.set(id, `${neighbours({ nodes: rounds[r].left, edges: L.EDGES.filter(([a, b]) => rounds[r].left.includes(a) && rounds[r].left.includes(b)) }, id).length} ties`);
    gone.forEach((id) => v.sub.delete(id));
    v.description += ` Peeling for k = ${s.k}, round ${r}: ${left.length} left.`;
  } else {
    // The kit puts a blob label above the group's centre, which can land on another group here;
    // label each community with a tag on its topmost member instead.
    v.blobs = L.BEST.map((g, i) => ({ ids: g, tone: 4 + (i % 2) }));
    L.BEST.forEach((g, i) => {
      const top = g.reduce((m, id) => (L.NODES[id - 1].y < L.NODES[m - 1].y ? id : m), g[0]);
      v.tags.set(top, { text: `Community ${i + 1}`, kind: 'note' });
    });
    v.description += ` ${L.BEST.length} communities.`;
  }
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'draw') return Object.keys(s.assign).length ? 1 : 0;
  return s.seen.includes('communities') ? 3 : 2;
}

function brushBar(s) {
  return segmented({ label: 'Paint with', action: 'brush', value: s.brush,
    options: [...L.LABELS.map((g) => [g, `<span class="swatch" style="background:${COLOURS[g]}" aria-hidden="true"></span> ${g}`]), ['', 'No group']] });
}

function yourScore(s) {
  const q = L.modularity(L.assignMap(s));
  const none = L.IDS.filter((id) => !s.assign[id]);
  return { q, none };
}

function drawPanel(s) {
  const parts = [brief({
    title: 'Draw the groups',
    text: `<p>${L.NODES.length} students, ${L.EDGES.length} friendships. Which groups of friends do you see?</p>
      <p>Choose a letter below, then click the students who belong to that group (or Tab to a student and press Enter). Click a student again to take them out. Hover over a student to see their friends.</p>
      <p>There is no wrong answer yet: draw what you see, then press <strong>These are my groups</strong>.</p>`,
    goal: 'Put everyone into the groups you see: up to four, A to D.',
  })];
  const used = L.usedLabels(s);
  const none = L.IDS.filter((id) => !s.assign[id]);
  parts.push(card(`${brushBar(s)}
    <ul class="grouplist">${used.map((g) => `<li><span class="swatch" style="background:${COLOURS[g]}" aria-hidden="true"></span> <strong>${g}</strong>: ${names(L.IDS.filter((id) => s.assign[id] === g))}</li>`).join('') || '<li class="muted">No groups yet.</li>'}</ul>
    ${none.length && used.length ? `<p class="small muted">Not in a group yet: ${names(none)}. Anyone left out counts as a group of their own.</p>` : ''}
    ${button('These are my groups', 'commit', { primary: true, disabled: used.length < 2 })}
    ${used.length < 2 ? '<p class="small muted">Use at least two letters.</p>' : ''}`));
  return parts.join('');
}

function comparePanel(s, ui) {
  const parts = [brief({
    title: 'Three ways to find groups',
    text: '<p>Your letters stay on the students. Use the <strong>Show</strong> buttons to switch between three methods a network analyst would use. The shaded areas show the groups each method finds.</p><p>Look at all three. Once you have looked at <strong>Communities</strong>, a Next button appears at the bottom.</p>',
  })];
  parts.push(card(segmented({ label: 'Show', options: LENSES, value: s.lens, action: 'lens' })));
  const lens = s.lens;
  if (lens === 'yours') {
    const { q, none } = yourScore(s);
    parts.push(card(`<h3>Your groups</h3>${brushBar(s)}
      <ul class="grouplist">${L.usedLabels(s).map((g) => `<li><span class="swatch" style="background:${COLOURS[g]}" aria-hidden="true"></span> <strong>${g}</strong>: ${names(L.IDS.filter((id) => s.assign[id] === g))}</li>`).join('')}</ul>
      ${none.length ? `<p class="small muted">On their own: ${names(none)}.</p>` : ''}
      ${s.seen.includes('communities') ? `<p class="count"><span class="big">${L.fmt3(q)}</span> your modularity · best found ${L.fmt3(L.BEST_Q)}</p>${moveHint(s)}` : '<p class="small muted">Click students to change your groups. Look at the communities to see how your groups score.</p>'}`));
  } else if (lens === 'components') {
    parts.push(card(`<h3>Components</h3>
      <p>Who can reach whom through friendships? There are ${plural(L.COMPONENTS.length, 'component')}: ${L.COMPONENTS.map((c) => `${plural(c.length, 'student')}`).join(' and ')}.</p>
      <p>${names(L.COMPONENTS[1])} know only each other. Everyone else is connected, so components say “one big group”: they cannot see groups inside it.</p>`));
  } else if (lens === 'kcore') {
    const rounds = L.peel(s.k);
    const r = Math.min(s.round, rounds.length - 1);
    const last = rounds.length - 1;
    const left = rounds[r].left;
    parts.push(card(`<h3>Peel away the outside</h3>
      <p>Remove everyone with fewer than <strong>k</strong> friends among those still there. Repeat until nobody else drops out. What is left is the <strong>k-core</strong>.</p>
      <p class="small muted">Choose k, then press <strong>Next ▶</strong> (or Play) to peel one round at a time. Students who are out fade.</p>
      ${segmented({ label: 'k =', options: Array.from({ length: L.MAXCORE + 1 }, (_, i) => [i + 1, String(i + 1)]), value: s.k, action: 'k' })}
      ${last ? stepper({ step: r, last, label: 'Round', playing: ui.playing }) : ''}
      <p class="count"><span class="big">${left.length}</span> of ${L.NODES.length} left${last ? ` · round ${r} of ${last}` : ''}</p>
      <p class="newly">${r === 0 ? (last ? 'Round 0: everybody.' : `Everybody has at least ${plural(s.k, 'friend')}: nobody drops out.`) : `Out in round ${r}: ${names(rounds[r].removed)}${r > 1 ? ` (they lost friends in round ${r - 1})` : ''}.`}</p>
      ${r === last && left.length ? result(`<p>The ${s.k}-core: ${names(left)}.${s.k === L.MAXCORE ? ` It takes in students from ${coreSpan(left)} communities: a dense core, not a group of its own.` : ''}</p>`) : ''}
      ${r === last && !left.length ? result(`<p>Nobody is left: there is no ${s.k}-core. The highest core is k = ${L.MAXCORE}.</p>`) : ''}`));
  } else {
    const { q } = yourScore(s);
    const same = L.samePartition(L.assignMap(s), BEST_MAP);
    parts.push(card(`<h3>Communities</h3>
      <p>A community has many ties inside and few to the outside. <em>Modularity</em> scores a grouping: the share of ties inside groups minus the share expected by chance. Higher is better; 0 is no better than chance. A computer search (Louvain) looks for the grouping with the highest score.</p>
      ${table(['Grouping', 'Groups', 'Modularity'], [
        ['Yours', L.groupsOf(L.assignMap(s)).length, L.fmt3(q)],
        ['Best found (Louvain)', L.BEST.length, L.fmt3(L.BEST_Q)],
        ['Components', L.COMPONENTS.length, L.fmt3(L.modularity(L.fromGroups(L.COMPONENTS)))],
      ])}
      ${result(same ? '<p><strong>Your groups are the best grouping found.</strong></p>' : `<p>${q > L.BEST_Q - 1e-9 ? '<strong>Your groups score as high as the best found.</strong>' : `Your groups score ${L.fmt3(q)}, the best found ${L.fmt3(L.BEST_Q)}.`}</p>${moveHint(s)}`, same || q > L.BEST_Q - 1e-9)}
      <p>${L.BEST.map((g, i) => `Community ${i + 1}: ${names(g)}`).join('. ')}.</p>
      ${button('Edit my groups and try to beat it', 'edit')}`));
  }
  if (s.seen.includes('communities')) {
    parts.push(card(`<p>${s.seen.length < 3 ? `Also look at ${list(LENSES.slice(1).filter(([k]) => !s.seen.includes(k)).map(([, t]) => `<strong>${t}</strong>`))}. ` : ''}</p>${button('Next: what is going on? →', 'toName', { primary: true })}`, 'explain'));
  }
  return parts.join('');
}

const coreSpan = (ids) => new Set(ids.map((id) => BEST_MAP.get(id))).size;

function moveHint(s) {
  const m = L.bestMove(L.assignMap(s));
  if (!m) return '<p class="small">No single move of one student raises your score.</p>';
  // m.to is a letter, or 'solo-<id>': a group of one (a student left out, or a new group of their own)
  const soloId = m.to.startsWith('solo-') ? Number(m.to.slice(5)) : null;
  const target = soloId === m.id ? 'a group of their own' : soloId != null ? `a group with ${nm(soloId)}` : `group ${m.to}`;
  return `<p class="small"><strong>Tip:</strong> moving ${nm(m.id)} to ${target} would raise your score to ${L.fmt3(m.q)}.</p>`;
}

function namePanel(s) {
  const plausibleQ = L.modularity(L.fromGroups(L.PLAUSIBLE));
  const core = L.peel(L.MAXCORE).at(-1).left;
  const parts = [`<div class="card brief"><h2 tabindex="-1">Components, cores and communities</h2>
    <p>“Group” can mean three different things in a network, and each method finds one of them.</p></div>`];
  parts.push(nameIt('What you just saw', `<p>Components found ${L.COMPONENTS.length} groups, the ${L.MAXCORE}-core one dense centre (${names(core)}) that spans ${coreSpan(core)} communities, and the community search ${L.BEST.length} groups. A grouping by eye can look right and still score lower: putting Cy, drawn next to Fay, into Fay's group gives ${L.fmt3(plausibleQ)} instead of ${L.fmt3(L.BEST_Q)}. Cy has three friends in the left group and two in Fay's.</p>`, [
    { term: 'Component', text: 'A set of people who can all reach each other through ties. It answers “who is cut off?”, not “who belongs together?”. <code>nwcomponents</code>.' },
    { term: 'k-core', text: 'What is left after repeatedly removing everyone with fewer than k ties among those left. A node’s <em>coreness</em> is the largest k it survives. It finds the dense centre and the periphery. <code>nwkcore</code>.' },
    { term: 'Community', text: 'A group with many ties inside and few to the rest. <code>nwcommunity</code> finds communities with the Louvain method by default.' },
    { term: 'Modularity (Q)', text: 'Share of ties inside groups minus the share expected if ties fell at random among the same degrees. 0 = no better than chance; one big group always gives 0. <code>nwmodularity</code> scores any grouping, <code>nwcommunity</code> searches for a high one.' },
  ]));
  if (s.stage === 'name') parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
  return parts.join('');
}

function stataPanel(s, ui) {
  const mine = L.groupsOf(L.assignMap(s));
  const mineCode = `generate mine = .\n${mine.map((g, i) => `replace mine = ${i + 1} if inlist(id, ${g.join(', ')})`).join('\n')}\nnwmodularity friends, group(mine)`;
  return namePanel(s) + stataCard({
    doFile: 'draw-the-groups.do',
    files: [
      { name: 'draw-the-groups_nodes.csv', desc: `${L.NODES.length} students: id, name, and by_eye (the grouping with Cy in Fay's group)` },
      { name: 'draw-the-groups_edges.csv', desc: `${L.EDGES.length} friendships, listed once, by id` },
      { name: 'draw-the-groups.do', desc: 'components, k-cores, communities and the modularity of fixed groupings' },
    ],
    code: `nwcomponents friends, generate(component)
nwkcore friends, generate(core)
nwcommunity friends, generate(community)
nwmodularity friends, group(by_eye)`,
    log: ui.text('data/draw-the-groups_output.log'),
    browser: table(['', 'Browser', 'Stata'], [
      ['Components', L.COMPONENTS.length, '<code>component</code>'],
      ['Coreness (Ana … Pat)', L.IDS.map((id) => L.CORENESS.get(id)).join(' '), '<code>core</code>'],
      [`Communities, modularity`, `${L.BEST.length}, ${L.fmt3(L.BEST_Q)}`, '<code>community</code>, <code>r(modularity)</code>'],
      ['Modularity of by_eye', L.fmt3(L.modularity(L.fromGroups(L.PLAUSIBLE))), '<code>nwmodularity …, group(by_eye)</code>'],
      ['Modularity of the components', L.fmt3(L.modularity(L.fromGroups(L.COMPONENTS))), '<code>nwmodularity …, group(component)</code>'],
      ['Modularity of your groups', L.fmt3(L.modularity(L.assignMap(s))), 'the lines below'],
    ], 'Computed in the browser'),
    followUp: `<p>Score your own groups in Stata: add these lines at the end of the do-file (students you left out are groups of their own).</p><pre class="code">${esc(mineCode)}</pre>
      <p>Then, before running it, predict: if Ed made friends with Ola, would the number of components change? The coreness of Ed? The communities? Add the row <code>5,15,Ed,Ola</code> to the edge list and check.</p>`,
    tutorials: [
      { n: 11, anchor: 'components-who-can-reach-whom', text: 'Tutorial 11: Components', note: 'nwcomponents' },
      { n: 11, anchor: 'dense-cores-k-cores-cliques-and-k-plexes', text: 'Tutorial 11: Dense cores', note: 'nwkcore, nwclique, nwkplex' },
      { n: 11, anchor: 'communities', text: 'Tutorial 11: Communities', note: 'nwcommunity, nwmodularity' },
    ],
  });
}

function panel(s, ui) {
  if (s.stage === 'draw') return drawPanel(s);
  if (s.stage === 'compare') return comparePanel(s, ui);
  if (s.stage === 'name') return namePanel(s);
  return stataPanel(s, ui);
}

function inspector(s, id) {
  const nb = neighbours(L.GRAPH, id);
  const g = s.assign[id];
  return `<div class="card inspect"><h3>${nm(id)}${g ? ` <span class="soc-name">group ${g}</span>` : ''}</h3>
    <p><strong>${plural(nb.length, 'friend')}</strong>: ${names(nb)}</p>
    ${s.stage !== 'draw' ? `<p>Coreness ${L.CORENESS.get(id)} · community ${L.BEST.findIndex((c) => c.includes(id)) + 1}</p>` : ''}</div>`;
}

createExercise({
  slug: 'draw-the-groups',
  board: { nodes: L.NODES, edges: L.EDGES, groups: L.GROUPS, title: 'Sixteen students' },
  legend: [
    ...L.LABELS.map((g) => ({ html: `<span class="lg lg-informed" aria-hidden="true" style="background:${COLOURS[g]}">${g}</span> Your group ${g}` })),
    { html: '<span class="lg lg-unreached" aria-hidden="true"></span> Peeled away (k-core)' },
  ],
  legendNote: 'Shaded areas show the groups of the method you are looking at; letters on the students are always your own groups.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    const next = L.paint(s, id);
    if (next === s) return s;
    const g = next.assign[id];
    return { state: next, say: `${L.nameOf(id)} ${g ? `in group ${g}` : 'in no group'}.` };
  },
  actions: {
    brush: (s, { arg }) => ({ state: { ...s, brush: arg }, say: arg ? `Painting with ${arg}.` : 'Taking students out of groups.' }),
    commit: (s) => ({ state: L.commit(s), say: 'Your groups are saved. Showing components.', focus: 'lens-components' }),
    lens: (s, { arg }) => {
      const next = L.setLens(s, arg);
      return { state: next, say: `Showing ${LENSES.find(([k]) => k === arg)[1]}.` };
    },
    k: (s, { arg }) => {
      const k = Number(arg);
      const last = L.peel(k).length - 1;
      return { state: { ...s, k, round: 0 }, say: `k = ${k}: ${last ? `${plural(last, 'round')} of peeling` : 'nobody drops out'}.` };
    },
    step: (s, { arg }) => {
      const rounds = L.peel(s.k);
      const r = Math.max(0, Math.min(Number(arg), rounds.length - 1));
      return { state: { ...s, round: r }, say: r ? `Round ${r}: ${rounds[r].removed.map(L.nameOf).join(', ')} out. ${rounds[r].left.length} left.` : 'Round 0: everybody.' };
    },
    'step-play': (s, _p, ui) => { ui.play('step', s.round, L.peel(s.k).length - 1); return undefined; },
    edit: (s) => ({ state: L.setLens(s, 'yours'), say: 'Editing your groups. Choose a letter and click students.', focus: 'brush-A' }),
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
