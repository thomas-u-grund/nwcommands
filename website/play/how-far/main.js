// How many handshakes? Distance, one-way ties and ego networks. UI built with the exercise kit.
//
// The board is created directed (with the one-way ARCS) so that part 2 gets the kit's arrowheads.
// Parts 1 and 3 draw the undirected ties themselves: view.edges is empty and the ties go in
// view.extra as straight lines (curve: false), which the kit draws without arrowheads.
import { createExercise } from '../src/kit/app.js';
import { groupIcon } from '../src/kit/board.js';
import { esc, list, plural, brief, card, button, choice, numberGuess, segmented, result, guessLine, nameIt, stataCard, table } from '../src/kit/panel.js';
import * as L from './logic.js';

const nm = (id) => esc(L.nameOf(id));
const node = (id) => L.NODES.find((n) => n.id === id);
const icon = (id) => groupIcon(L.GROUPS[node(id).group]);
const steps = (n) => plural(n, 'step');
const hs = (n) => plural(n, 'handshake');
const { from: A, to: R } = L.START;
const orList = (items) => list(items).replace(/ and ([^,]*)$/, ' or $1');
const named = (s) => s.stage === 'name' || s.stage === 'stata';
const PAIR_HINT = [6, 12]; // Fay and Lou: close on the drawing, 4 steps apart

/** Undirected ties as extra lines; `hot` is a set of edge keys drawn as a path. */
function plainTies(ties, hot = new Set(), hotCls = 'edge-path') {
  return ties.map(([a, b]) => ({ a, b, curve: false, cls: hot.has(`${Math.min(a, b)}-${Math.max(a, b)}`) ? hotCls : 'edge-plain' }));
}
const keysOf = (path) => new Set(path.slice(1).map((v, i) => `${Math.min(v, path[i])}-${Math.max(v, path[i])}`));

function pathView(v, path) {
  path.forEach((id, i) => {
    v.badges.set(id, { text: String(i), kind: i === 0 || i === path.length - 1 ? 'seed' : 'ink' });
    if (i > 0 && i < path.length - 1) v.rings.set(id, 'path');
  });
}

function view(s) {
  const v = { rings: new Map(), badges: new Map(), tags: new Map(), sub: new Map(), status: new Map(), edgeClass: new Map(),
    description: `${L.NODES.length} people in a small town, ${L.EDGES.length} ties.` };
  if (s.stage === 'dist' || named(s)) {
    const [a, b] = named(s) ? [A, R] : s.pair;
    v.edges = [];
    const shown = named(s) || s.revealed;
    const path = shown ? L.shortestPaths(a, b)[0] : [];
    v.extra = plainTies(L.EDGES, keysOf(path));
    if (shown) pathView(v, path);
    v.rings.set(a, 'selected');
    v.rings.set(b, 'selected');
    v.tags.set(a, { text: 'FROM', kind: 'note' });
    v.tags.set(b, { text: 'TO', kind: 'note' });
    v.description += shown ? ` Shortest path: ${path.map(L.nameOf).join(', ')}.` : ` From ${L.nameOf(a)} to ${L.nameOf(b)}.`;
    return v;
  }
  if (s.stage === 'reach') {
    v.description = `The same ${L.NODES.length} people; ${L.ARCS.length} arrows show who writes to whom.`;
    if (!s.answered) {
      const path = L.shortestPaths(A, R, 'out')[0];
      path.slice(1).forEach((x, i) => v.edgeClass.set(`${path[i]}>${x}`, 'edge-path'));
      pathView(v, path);
      v.rings.set(A, 'selected');
      v.rings.set(R, 'selected');
      return v;
    }
    const f = s.focus;
    const d = L.distances(f, s.mode);
    for (const id of L.IDS) {
      if (id === f) continue;
      if (d.has(id)) { v.status.set(id, 'on'); v.sub.set(id, s.mode === 'out' ? `${steps(d.get(id))}` : `${steps(d.get(id))} to ${L.nameOf(f)}`); }
      else { v.status.set(id, 'dim'); v.sub.set(id, s.mode === 'out' ? 'not reached' : `cannot reach ${L.nameOf(f)}`); }
    }
    for (const [x, y] of L.ARCS) {
      const tree = s.mode === 'out' ? d.has(x) && d.get(y) === d.get(x) + 1 : d.has(y) && d.get(x) === d.get(y) + 1;
      v.edgeClass.set(`${x}>${y}`, tree ? 'edge-path' : d.has(x) && d.has(y) ? '' : 'edge-dim');
    }
    v.rings.set(f, 'selected');
    v.badges.set(f, { text: '★', kind: 'seed' });
    v.description += ` ${L.nameOf(f)} ${s.mode === 'out' ? `can reach ${d.size - 1}` : `can be reached by ${d.size - 1}`} of ${L.NODES.length - 1}.`;
    return v;
  }
  // ego
  v.edges = [];
  if (s.ego == null) { v.extra = plainTies(L.EDGES); return v; }
  const e = L.ego(s.ego);
  const keep = new Set([s.ego, ...e.alters]);
  v.hidden = L.IDS.filter((id) => !keep.has(id));
  v.extra = [
    ...e.alters.map((j) => ({ a: s.ego, b: j, curve: false, cls: 'edge-plain' })),
    ...e.ties.map(([a, b]) => ({ a, b, curve: false, cls: 'edge-among' })),
  ];
  v.rings.set(s.ego, 'selected');
  v.tags.set(s.ego, { text: 'EGO', kind: 'new' });
  e.alters.forEach((j) => v.sub.set(j, 'alter'));
  v.description = `Ego network of ${L.nameOf(s.ego)}: ${e.size} alters, ${e.ties.length} ties among them.`;
  return v;
}

function phase(s) {
  if (s.stage === 'stata') return 5;
  if (s.stage === 'name') return 4;
  if (s.stage === 'ego') return 3;
  if (s.stage === 'reach') return s.answered ? 3 : 2;
  if (s.revealed) return 2;
  return s.guess != null && s.guess !== '' ? 1 : 0;
}

function pairCard(s) {
  const [a, b] = s.pair;
  const paths = L.shortestPaths(a, b);
  const d = paths[0].length - 1;
  const isHint = [a, b].sort((x, y) => x - y).join() === PAIR_HINT.join();
  return card(`<h3>${nm(a)} → ${nm(b)}: ${hs(d)}</h3>
    <p>${paths[0].map(nm).join(' → ')}</p>
    ${paths.length > 1 ? `<p class="small">There are ${paths.length} shortest paths of ${steps(d)}; one is drawn.</p>` : ''}
    ${isHint ? `<p class="small">${nm(a)} and ${nm(b)} live close together on the drawing, but ${d} steps apart in the network.</p>` : ''}
    <p class="muted small">Click two more people to check another pair.${isHint ? '' : ` Try ${nm(PAIR_HINT[0])} and ${nm(PAIR_HINT[1])}: they look close.`}</p>`);
}

function panel(s, ui) {
  const parts = [];
  if (s.stage === 'dist') {
    parts.push(brief({
      title: 'How many handshakes?',
      text: `<p>Fourteen people live in a small town. A line means two people know each other.</p>
        <p>${nm(A)} wants to pass a letter to ${nm(R)}, hand to hand, only between people who know each other. Each handover is one handshake.</p>`,
      goal: `At the fewest, how many handshakes from ${nm(A)} to ${nm(R)}?`,
    }));
    if (!s.revealed) {
      parts.push(card(`<p class="small muted">Follow the lines on the board from ${nm(A)} (far left) to ${nm(R)} (far right) and count the lines along the way. Hover over a person to see whom they know. Type your number, then press the button.</p>
        ${numberGuess({ label: 'Your guess: number of handshakes', min: 1, max: 13, value: s.guess, action: 'guess' })}
        ${button('Show the shortest path', 'reveal', { primary: true })}`));
      return parts.join('');
    }
    const d = L.distance(A, R);
    const middle = L.distance(A, 4) + L.distance(4, 7) + L.distance(7, R); // Ava -> Dev -> Gil -> Ruth
    parts.push(card(`${result(`<p><strong>${hs(d)}: ${L.shortestPaths(A, R)[0].map(nm).join(' → ')}.</strong></p>
      <p>Through the middle of town it takes ${middle}, over the top ${L.distance(A, 13) + L.distance(13, R)}. Kit and Lou know each other from work, and that one long tie along the bottom cuts the trip short.</p>
      ${guessLine(s.guess, d)}`, s.guess != null && s.guess !== '' ? Number(s.guess) === d : null)}`));
    if (s.pair.join() !== `${A},${R}`) parts.push(pairCard(s));
    else parts.push(card(`<h3>Other pairs</h3><p>Click two people on the board, one after the other, to see how far apart they are. Try ${nm(PAIR_HINT[0])} and ${nm(PAIR_HINT[1])}: they look close.</p>`));
    parts.push(card(`<h3>Now with one-way ties</h3><p>So far a tie works both ways. What if it does not?</p>${button('Next: one-way messages →', 'toReach', { primary: true })}`, 'explain'));
    return parts.join('');
  }

  if (s.stage === 'reach') {
    parts.push(brief({
      title: 'One-way messages',
      text: `<p>The same people and the same ties, but now each tie has a direction. An arrow from ${nm(A)} to ${nm(3)} means ${nm(A)} writes to ${nm(3)}; ${nm(3)} does not write back. Where two people write to each other there are two arrows.</p>
        <p>${nm(A)}’s message still reaches ${nm(R)} along the arrows, in ${steps(L.distance(A, R, 'out'))}.</p>`,
      goal: `Can ${nm(R)} get a message back to ${nm(A)}?`,
    }));
    if (!s.answered) {
      parts.push(card(`<p class="small muted">Start at ${nm(R)} and follow the arrows in the direction they point. Hover over a person to see whom they write to. Choose an answer, then press Check.</p>
        ${choice({ legend: 'Your guess', name: 'rg', action: 'reachGuess', value: s.reachGuess, options: [
        ['same', `Yes, in ${steps(L.distance(A, R, 'out'))}, the same way back`], ['longer', 'Yes, but by a longer way'], ['no', 'No, not at all']] })}
        ${button('Check', 'answer', { primary: true, disabled: !s.reachGuess })}`));
      return parts.join('');
    }
    const fromRuth = L.reachSet(R);
    const notRuth = L.IDS.filter((id) => id !== R && !fromRuth.includes(id));
    const right = s.reachGuess === L.REACH_ANSWER;
    parts.push(card(result(`<p><strong>No.</strong> ${right ? 'You were right. ' : ''}Nobody can reach ${nm(A)}: all her arrows point away from her.</p>
      <p>${nm(R)} can reach ${fromRuth.length} people, but not ${orList(notRuth.map(nm))}: the way ${nm(A)}’s message came (${nm(3)}, ${nm(11)}, ${nm(12)}) only runs one way.</p>`, right)));
    const f = s.focus;
    const set = s.mode === 'out' ? L.reachSet(f) : L.reachedBySet(f);
    parts.push(card(`<h3>Who reaches whom?</h3>
      <p class="muted small">Click anyone on the board to see whom they can reach along the arrows; switch to see who can reach them.</p>
      ${segmented({ label: 'Show:', value: s.mode, action: 'mode', options: [['out', `Who ${esc(L.nameOf(f))} can reach`], ['in', `Who can reach ${esc(L.nameOf(f))}`]] })}
      <p class="count"><span class="big">${set.length}</span> of ${L.NODES.length - 1} ${s.mode === 'out' ? `can be reached from ${nm(f)}` : `can reach ${nm(f)}`}</p>
      <p class="small">${set.length < L.NODES.length - 1 ? `Not: ${list(L.IDS.filter((id) => id !== f && !set.includes(id)).map(nm))}.` : 'Everyone.'}
      ${nm(f)} can reach ${L.reachSet(f).length}; ${L.reachedBySet(f).length} can reach ${nm(f)}.</p>`));
    parts.push(card(`<p>With ties that work both ways, every one of the ${L.ALL_PAIRS} ordered pairs (who → whom; Ava → Ruth and Ruth → Ava count separately) is connected. With one-way ties only ${L.REACH_PAIRS} are.</p>
      ${button('Next: one person’s own network →', 'toEgo', { primary: true })}`, 'explain'));
    return parts.join('');
  }

  if (s.stage === 'ego') {
    parts.push(brief({
      title: 'One person’s own network',
      text: '<p>Back to ties that work both ways. Click a person: the board then shows only that person, the people they know, and the ties among those people. Click other people to compare.</p>',
      goal: 'Find the person whose contacts all know each other.',
    }));
    if (s.ego != null) {
      const e = L.ego(s.ego);
      const dens = e.density == null ? 'no pairs to compare' : `${e.ties.length} of ${e.possible} possible pairs, density ${e.ties.length} ÷ ${e.possible} = ${e.density.toFixed(2)}`;
      parts.push(card(`<h3>${icon(s.ego)} ${nm(s.ego)}</h3>
        <p>${nm(s.ego)} knows <strong>${e.size}</strong>: ${list(e.alters.map(nm))}.</p>
        <p>Ties among them (thick, green): <strong>${dens}</strong>.</p>
        ${e.density === 1 ? result(`<p><strong>Found it.</strong> Everyone ${nm(s.ego)} knows also knows each other: density 1.</p>`, true)
    : s.egoSeen.length >= 4 && !s.egoSeen.some((id) => L.ego(id).density === 1) ? '<p class="small muted">Hint: with only a few contacts it is easier for all of them to know each other. Try the West End.</p>' : ''}
        ${button('Show everyone again', 'egoClear')}`));
    } else parts.push(card('<p class="muted">Click a person on the board.</p>'));
    parts.push(card(button('Next: what is going on? →', 'toName', { primary: true })));
    return parts.join('');
  }

  // name + stata
  parts.push(`<div class="card brief"><h2 tabindex="-1">Paths, reach and ego networks</h2>
    <p>How far apart two people are depends on the ties, not on where they are drawn. With one-way ties, “there” and “back” are different questions.</p></div>`);
  parts.push(nameIt('What you just did', `<p>Most people count along the busy middle of the drawing and guess ${L.distance(A, 4) + L.distance(4, 7) + L.distance(7, R)}. The shortest path uses the long tie between Kit and Lou.</p>`, [
    { term: 'Geodesic distance', text: `The number of ties on a shortest path between two people: ${nm(A)} to ${nm(R)} is ${L.distance(A, R)}. In Stata: <code>nwgeodesic</code> for all pairs at once, <code>nwpath</code> for one pair (it lists every shortest path).` },
    { term: 'Diameter', text: `The longest geodesic distance in the network: here ${L.DIAMETER}. A person’s own longest distance is their <em>eccentricity</em>.` },
    { term: 'Reachability', text: `Whether any path exists at all, ignoring its length. With directed (one-way) ties it is not symmetric: ${nm(A)} reaches ${nm(R)}, ${nm(R)} cannot reach ${nm(A)}. In Stata: <code>nwreach</code>.` },
    { term: 'Ego network', text: 'One person (ego), the people they are tied to (alters) and the ties among the alters. <em>Size</em> is the number of alters; <em>density</em> is the share of possible alter–alter ties that exist. In Stata: <code>nwego</code>.' },
  ]));
  if (s.stage === 'name') {
    parts.push(card(button('Next: the same in Stata →', 'toStata', { primary: true })));
    return parts.join('');
  }
  parts.push(stataCard({
    doFile: 'how-far.do',
    files: [
      { name: 'how-far_edges.csv', desc: `${L.EDGES.length} ties that work both ways, listed once` },
      { name: 'how-far_arcs.csv', desc: `${L.ARCS.length} one-way ties: from writes to to` },
      { name: 'how-far_nodes.csv', desc: `${L.NODES.length} people: id, name, area` },
      { name: 'how-far.do', desc: 'distances, ego networks, then reachability with one-way ties' },
    ],
    code: `nwfromedge from_name to_name, name(town) undirected keeporiginal
nwpath town, ego(Ava) alter(Ruth)
nwgeodesic town, name(steps) generate(longest)
nwego town, sizevar(egosize) densvar(egodensity)

nwfromedge from_name to_name, name(oneway) directed keeporiginal
nwpath oneway, ego(Ruth) alter(Ava)
nwreach oneway, name(canreach)
nwdegree canreach, generate(reaches reachedby)`,
    log: ui.text('data/how-far_output.log'),
    browser: `<p class="small">${nm(A)} → ${nm(R)}: ${steps(L.distance(A, R))} (both ways and along the arrows); ${nm(R)} → ${nm(A)} along the arrows: no path. Diameter ${L.DIAMETER}. Ordered pairs connected along the arrows: ${L.REACH_PAIRS} of ${L.ALL_PAIRS}.</p>`
      + table(['Name', 'Longest distance', 'Ego size', 'Ego density', 'Reaches', 'Reached by'],
        L.NODES.map((n) => { const e = L.ego(n.id); return [nm(n.id), L.eccentricity(n.id), e.size, e.density == null ? '.' : e.density.toFixed(3), L.reachSet(n.id).length, L.reachedBySet(n.id).length]; }),
        'Computed in the browser. Reaches and Reached by count the others along the arrows (out- and indegree of the nwreach network).'),
    followUp: `<p>Before running it, predict: if ${nm(R)} starts writing to Lou (add the row <code>10,12,Ruth,Lou</code> to how-far_arcs.csv), can ${nm(R)} now reach ${nm(A)}? How many people can reach ${nm(A)}? Then run the do-file again.</p>`,
    tutorials: [
      { n: 10, anchor: 'geodesics', text: 'Tutorial 10: Paths & Ego Networks · Geodesics' },
      { n: 10, anchor: 'reachability', text: 'Tutorial 10 · Reachability' },
      { n: 10, anchor: 'ego-networks', text: 'Tutorial 10 · Ego networks' },
    ],
  }));
  return parts.join('');
}

function inspector(s, id) {
  const n = node(id);
  const directed = s.stage === 'reach';
  const body = directed
    ? `<p>Writes to: ${L.outOf(id).length ? list(L.outOf(id).map(nm)) : 'nobody'}</p><p>Gets letters from: ${L.inOf(id).length ? list(L.inOf(id).map(nm)) : 'nobody'}</p>`
    : `<p><strong>Knows ${L.neighbours(id).length}</strong>: ${list(L.neighbours(id).map(nm))}</p>`;
  return `<div class="card inspect"><h3>${icon(id)} ${esc(n.name)} <span class="soc-name">${L.GROUPS[n.group].name}</span></h3>${body}</div>`;
}

createExercise({
  slug: 'how-far',
  board: { nodes: L.NODES, edges: L.ARCS, directed: true, groups: L.GROUPS, title: 'A town of 14 people' },
  legend: [
    ...Object.values(L.GROUPS).map((g) => ({ html: `${groupIcon(g)} ${g.name}` })),
    { html: '<span class="lg lg-step" aria-hidden="true">2</span> Step on the path' },
    { html: '<span class="lg lg-arrow" aria-hidden="true">→</span> Writes to (one-way part)' },
    { html: '<span class="lg lg-unreached" aria-hidden="true"></span> Not reached (dashed)' },
  ],
  legendNote: 'Areas are shown by colour and shape; they do not change who knows whom.',
  init: L.initialState,
  phase,
  view,
  panel,
  inspector,
  onNode: (s, id) => {
    const next = L.click(s, id);
    if (next === s) return s;
    if (s.stage === 'dist') { const [a, b] = next.pair; return { state: next, say: `${L.nameOf(a)} to ${L.nameOf(b)}: ${L.distance(a, b)} handshakes.` }; }
    if (s.stage === 'reach') {
      const n = next.mode === 'out' ? L.reachSet(id).length : L.reachedBySet(id).length;
      return { state: next, say: next.mode === 'out' ? `${L.nameOf(id)} can reach ${n} of 13.` : `${n} of 13 can reach ${L.nameOf(id)}.` };
    }
    const e = L.ego(id);
    return { state: next, say: `${L.nameOf(id)}: ${e.size} alters, ${e.ties.length} ties among them.` };
  },
  actions: {
    guess: (s, { value }) => ({ ...s, guess: value }),
    reveal: (s) => {
      const p = L.shortestPaths(A, R)[0];
      return { state: L.reveal(s), say: `${p.length - 1} handshakes: ${p.map(L.nameOf).join(', ')}.`, focus: 'toReach' };
    },
    toReach: (s) => ({ state: L.toReach(s), focus: 'heading' }),
    reachGuess: (s, { value }) => ({ ...s, reachGuess: value }),
    answer: (s) => ({ state: L.answerReach(s), say: `No. Nobody can reach ${L.nameOf(A)}. ${L.nameOf(R)} can reach ${L.reachSet(R).length} people.`, focus: 'mode-out' }),
    mode: (s, { arg }) => ({ state: { ...s, mode: arg }, say: arg === 'out' ? `Showing who ${L.nameOf(s.focus)} can reach.` : `Showing who can reach ${L.nameOf(s.focus)}.` }),
    toEgo: (s) => ({ state: L.toEgo(s), focus: 'heading' }),
    egoClear: (s) => ({ ...s, ego: null }),
    toName: (s) => ({ state: { ...s, stage: 'name' }, focus: 'heading' }),
    toStata: (s) => ({ state: { ...s, stage: 'stata' }, focus: '#stata-h' }),
  },
});
