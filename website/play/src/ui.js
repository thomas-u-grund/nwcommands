// Rendering and input. Reads game state, draws the SVG board and the side panel.
import { NODES, EDGES, SOCIETIES, DROPOUT_ID, DEADLINE_ROUNDS, nodeById, nameOf } from './network.js';
import {
  adjacency, edgeKey, degrees, betweenness, normalisedBetweenness, components, articulationPoints,
  simulateSpread, outreachSummary, pairCoverage, winningPairs, shortestPath, distancesFrom, neighbours,
} from './graph.js';
import * as G from './game.js';

const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
const svg = document.getElementById('graph');
const panel = document.getElementById('panel');
const live = document.getElementById('live');
const progress = document.getElementById('progress');

let state = G.initialState();
const ui = { inspect: null, pathPick: [], showBefore: false, timer: null, hint: false, best: false, stataLog: undefined };

// ---------- helpers ----------
const ORIGINAL = G.originalGraph();
const ORIG_DEG = degrees(ORIGINAL);
const ORIG_BTW = betweenness(ORIGINAL);
const ORIG_BTW_REL = normalisedBetweenness(ORIGINAL);
const ORIG_ART = articulationPoints(ORIGINAL);
const WIN_PAIRS = winningPairs(ORIGINAL, DEADLINE_ROUNDS);
const BEST_ONE_ROUND = (() => {
  let best = 0, pairs = [];
  for (let i = 0; i < NODES.length; i++) for (let j = i + 1; j < NODES.length; j++) {
    const p = [NODES[i].id, NODES[j].id];
    const c = simulateSpread(ORIGINAL, p, 1)[1].count;
    if (c > best) { best = c; pairs = [p]; } else if (c === best) pairs.push(p);
  }
  return { best, pairs };
})();

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const nm = (id) => esc(nameOf(id));
const list = (ids) => {
  const n = ids.map(nm);
  if (n.length <= 1) return n.join('');
  return `${n.slice(0, -1).join(', ')} and ${n.at(-1)}`;
};
const plural = (n, one, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;
const pairLabel = (p) => p.map(nm).join(' + ');
const societyName = (id) => SOCIETIES[nodeById.get(id).society].name;
const groupName = (i) => `Group ${'ABCDEFG'[i]}`;

function shapeSvg(shape, r = 26, cls = 'shape') {
  if (shape === 'square') { const s = r * 0.9; return `<rect class="${cls}" x="${-s}" y="${-s}" width="${2 * s}" height="${2 * s}" rx="7"/>`; }
  if (shape === 'diamond') { const s = r * 1.18; return `<path class="${cls}" d="M0,${-s} L${s},0 L0,${s} L${-s},0Z"/>`; }
  return `<circle class="${cls}" r="${r}"/>`;
}
export const shapeIcon = (society) =>
  `<svg class="icon soc-${society}" viewBox="-32 -32 64 64" aria-hidden="true">${shapeSvg(SOCIETIES[society].shape)}</svg>`;

// ---------- view model for the board ----------

function runView(run, graph) {
  const step = run.step;
  const h = run.history;
  const cur = h[step];
  const status = new Map();
  for (const id of graph.nodes) {
    if (run.seeds.includes(id)) status.set(id, 'seed');
    else if (cur.newly.includes(id)) status.set(id, 'new');
    else if (cur.informed.includes(id)) status.set(id, 'informed');
    else status.set(id, 'unreached');
  }
  const carrying = [];
  if (step > 0) {
    const adj = adjacency(graph);
    const senders = h[step - 1].newly;
    for (const to of cur.newly) for (const from of senders) if (adj.get(from).has(to)) carrying.push([from, to]);
  }
  const atEnd = step === h.length - 1;
  const stop = atEnd ? outreachSummary(graph, h).stopEdges : [];
  return { status, carrying, stop };
}

function boardView() {
  const s = state;
  const v = {
    graph: G.currentGraph(s), ghost: [], ghostEdges: [], status: new Map(), carrying: [], stop: [],
    rings: new Map(), blobs: null, newTie: null, preview: null, path: null, tags: new Map(),
  };
  if (s.stage === 1) {
    if (s.run) Object.assign(v, runView(s.run, v.graph));
    else s.selection.forEach((id) => v.rings.set(id, 'selected'));
  } else if (s.stage === 2) {
    if (!s.s2Revealed) v.tags.set(DROPOUT_ID, 'Dropping out');
    else {
      v.ghost = [DROPOUT_ID];
      v.ghostEdges = EDGES.filter(([a, b]) => a === DROPOUT_ID || b === DROPOUT_ID);
      v.blobs = components(v.graph);
      ui.pathPick.forEach((id) => v.rings.set(id, 'path'));
      if (ui.pathPick.length === 2) v.path = shortestPath(v.graph, ...ui.pathPick);
    }
  } else if (s.stage === 3) {
    v.ghost = [DROPOUT_ID];
    v.ghostEdges = EDGES.filter(([a, b]) => a === DROPOUT_ID || b === DROPOUT_ID);
    const before = ui.showBefore && s.tie;
    if (before) v.graph = G.droppedGraph();
    v.blobs = components(v.graph);
    if (s.tie && !before) v.newTie = s.tie;
    const prev = G.previewTie(s);
    if (prev) v.preview = prev;
    s.pick.forEach((id) => v.rings.set(id, 'pick'));
    if (s.reconnected && !before) {
      if (s.replay) Object.assign(v, runView(s.replay, v.graph));
      else s.replaySeeds.forEach((id) => v.rings.set(id, 'selected'));
    }
  } else {
    v.metrics = true;
  }
  return v;
}

// ---------- SVG board ----------

const pos = (id) => nodeById.get(id);
const STATUS_TEXT = { seed: 'starting student', new: 'just heard the message', informed: 'already informed', unreached: 'not reached yet' };

function blobsSvg(blobs, graph) {
  if (!blobs) return '';
  return blobs.map((comp, i) => {
    const inComp = new Set(comp);
    const bands = graph.edges.filter(([a, b]) => inComp.has(a) && inComp.has(b))
      .map(([a, b]) => `<line x1="${pos(a).x}" y1="${pos(a).y}" x2="${pos(b).x}" y2="${pos(b).y}" stroke-width="96" stroke-linecap="round"/>`).join('');
    const cls = blobs.length === 1 ? 'blob blob-one' : `blob blob-${i}`;
    const circles = comp.map((id) => `<circle cx="${pos(id).x}" cy="${pos(id).y}" r="58"/>`).join('') + bands;
    const top = comp.reduce((m, id) => (pos(id).y < pos(m).y ? id : m), comp[0]);
    const cx = comp.reduce((a, id) => a + pos(id).x, 0) / comp.length;
    const label = blobs.length === 1 ? `One group · ${comp.length} students` : `${groupName(i)} · ${comp.length} students`;
    const lx = Math.max(110, Math.min(890, cx));
    const ly = Math.max(26, pos(top).y - 74);
    return `<g class="${cls}" aria-hidden="true">${circles}</g>
      <g class="blob-label" aria-hidden="true"><rect x="${lx - 100}" y="${ly - 17}" width="200" height="30" rx="15"/><text x="${lx}" y="${ly + 4}">${label}</text></g>`;
  }).join('');
}

function line(a, b, cls, shorten = 0, extra = '') {
  const p = pos(a), q = pos(b);
  const dx = q.x - p.x, dy = q.y - p.y, len = Math.hypot(dx, dy) || 1;
  const ux = dx / len, uy = dy / len;
  return `<line class="${cls}" x1="${p.x + ux * shorten}" y1="${p.y + uy * shorten}" x2="${q.x - ux * shorten}" y2="${q.y - uy * shorten}" ${extra}/>`;
}

/**
 * A curved path for an introduced (or previewed) tie that keeps clear of other
 * students, so a long new tie never looks as if it passes through someone.
 * Returns { d, mid } with the SVG path and the point halfway along the curve.
 */
function tieCurve(a, b) {
  const p = pos(a), q = pos(b);
  const dx = q.x - p.x, dy = q.y - p.y, len = Math.hypot(dx, dy) || 1;
  const nx = -dy / len, ny = dx / len;
  const others = NODES.filter((n) => n.id !== a && n.id !== b);
  let best = null;
  for (const k of [0, 0.12, -0.12, 0.22, -0.22, 0.32, -0.32, 0.42, -0.42]) {
    const cx = (p.x + q.x) / 2 + nx * k * len, cy = (p.y + q.y) / 2 + ny * k * len;
    let clear = Infinity;
    for (let t = 0.08; t <= 0.92; t += 0.04) {
      const x = (1 - t) ** 2 * p.x + 2 * (1 - t) * t * cx + t * t * q.x;
      const y = (1 - t) ** 2 * p.y + 2 * (1 - t) * t * cy + t * t * q.y;
      for (const o of others) clear = Math.min(clear, Math.hypot(o.x - x, o.y - y));
    }
    // Take the gentlest bend that keeps 60 units from everyone; otherwise the clearest one.
    if (!best || clear > best.clear) best = { cx, cy, clear };
    if (clear >= 60) break;
  }
  const { cx, cy } = best;
  const mid = { x: 0.25 * p.x + 0.5 * cx + 0.25 * q.x, y: 0.25 * p.y + 0.5 * cy + 0.25 * q.y };
  return { d: `M${p.x},${p.y} Q${cx},${cy} ${q.x},${q.y}`, mid };
}

let lastBoardSig = '';
function renderBoard() {
  const v = boardView();
  const sig = JSON.stringify([state.stage, state.selection, state.run?.step, state.run?.seeds, state.run?.deadline, state.s2Revealed,
    state.tie, state.pick, state.reconnected, state.replaySeeds, state.replay?.step, ui.pathPick, ui.showBefore]);
  if (sig === lastBoardSig) { applyInspect(); return; }
  lastBoardSig = sig;

  const pathKeys = new Set();
  if (v.path) for (let i = 1; i < v.path.length; i++) pathKeys.add(edgeKey(v.path[i - 1], v.path[i]));
  const stopKeys = new Set(v.stop.map(([a, b]) => edgeKey(a, b)));

  const edges = v.graph.edges.map(([a, b]) => {
    const k = edgeKey(a, b);
    const isNew = v.newTie && edgeKey(...v.newTie) === k;
    let cls = 'edge';
    if (isNew) cls += ' edge-new';
    if (pathKeys.has(k)) cls += ' edge-path';
    if (stopKeys.has(k)) cls += ' edge-stop';
    if (isNew) return `<path class="${cls}" d="${tieCurve(a, b).d}" fill="none" data-a="${a}" data-b="${b}"/>`;
    return line(a, b, cls, 0, `data-a="${a}" data-b="${b}"`);
  }).join('');
  const ghostEdges = v.ghostEdges.map(([a, b]) => line(a, b, 'edge edge-ghost')).join('');
  const preview = v.preview ? `<path class="edge edge-preview" fill="none" d="${tieCurve(...v.preview).d}"/>` : '';
  const newTieLabel = v.newTie ? (() => {
    const { mid } = tieCurve(...v.newTie);
    return `<g class="tie-tag" aria-hidden="true"><rect x="${mid.x - 60}" y="${mid.y - 15}" width="120" height="26" rx="6"/><text x="${mid.x}" y="${mid.y + 4}">new introduction</text></g>`;
  })() : '';
  const carrying = v.carrying.map(([a, b]) => line(a, b, 'carry', 34, 'marker-end="url(#arrow)"')).join('');
  const stops = v.stop.map(([a, b]) => {
    const p = pos(a), q = pos(b);
    return `<g class="stop-mark" aria-hidden="true" transform="translate(${(p.x + q.x) / 2},${(p.y + q.y) / 2})"><circle r="13"/><path d="M-5,-5 L5,5 M5,-5 L-5,5"/></g>`;
  }).join('');

  const nodes = NODES.map((n) => {
    const ghost = v.ghost.includes(n.id);
    const st = v.status.get(n.id);
    const ring = v.rings.get(n.id);
    const shape = SOCIETIES[n.society].shape;
    const cls = ['node', `soc-${n.society}`, ghost && 'ghost', st && `st-${st}`, ring && `ring-${ring}`].filter(Boolean).join(' ');
    const parts = [];
    parts.push(`<circle class="hit" r="44"/>`);
    parts.push(`<circle class="focus-ring" r="42"/>`);
    if (ring) parts.push(`<circle class="ring" r="37"/>`);
    if (st === 'new') parts.push(`<circle class="new-ring" r="37"/>`);
    parts.push(shapeSvg(shape, 26, 'under'));
    parts.push(shapeSvg(shape));
    if (st === 'seed' || ring === 'selected') parts.push(`<g class="badge badge-seed" transform="translate(22,-24)"><circle r="12"/><text y="5">★</text></g>`);
    if (st === 'informed') parts.push(`<g class="badge badge-informed" transform="translate(22,-24)"><circle r="11"/><path d="M-5,0 L-1.5,4 L5.5,-4"/></g>`);
    if (st === 'new') parts.push(`<g class="tag tag-new" transform="translate(0,-48)"><rect x="-27" y="-13" width="54" height="22" rx="5"/><text y="4">NEW</text></g>`);
    const tag = v.tags.get(n.id) || (ghost ? 'Dropped out' : null);
    if (tag) parts.push(`<g class="tag tag-note" transform="translate(0,-48)"><rect x="-58" y="-13" width="116" height="22" rx="5"/><text y="4">${tag}</text></g>`);
    parts.push(`<text class="label" y="52">${esc(n.name)}</text>`);
    if (v.metrics) parts.push(`<text class="metric" y="74">degree ${ORIG_DEG.get(n.id)} · betw. ${ORIG_BTW.get(n.id)}</text>`);
    const desc = [n.name, SOCIETIES[n.society].name, v.metrics ? `degree ${ORIG_DEG.get(n.id)}, betweenness ${ORIG_BTW.get(n.id)}` : null, ghost ? 'dropped out' : null, st ? STATUS_TEXT[st] : null,
      ring === 'selected' ? 'selected' : null, ring === 'pick' ? 'chosen for introduction' : null, ring === 'path' ? 'chosen for path check' : null].filter(Boolean).join(', ');
    const pressed = ring || st === 'seed' ? 'true' : 'false';
    return `<g class="${cls}" data-id="${n.id}" data-key="node-${n.id}" transform="translate(${n.x},${n.y})" tabindex="0" role="button" aria-pressed="${pressed}" aria-label="${esc(desc)}">${parts.join('')}</g>`;
  }).join('');

  const desc = boardDescription(v);
  svg.innerHTML = `<title>Festival network of 13 students</title><desc>${esc(desc)}</desc>
    <defs><marker id="arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" class="arrowhead"/></marker></defs>
    <g class="blobs">${blobsSvg(v.blobs, v.graph)}</g>
    <g class="edges">${ghostEdges}${edges}${preview}${carrying}</g>
    ${newTieLabel}${stops}
    <g class="nodes">${nodes}</g>`;
  applyInspect();
  restoreFocus();
}

/** Highlight the inspected student and their ties without rebuilding the SVG. */
function applyInspect() {
  const id = ui.inspect;
  svg.querySelectorAll('.node').forEach((g) => g.classList.toggle('inspected', Number(g.dataset.id) === id));
  svg.querySelectorAll('.edge[data-a]').forEach((l) =>
    l.classList.toggle('edge-inspect', id != null && (Number(l.dataset.a) === id || Number(l.dataset.b) === id)));
}

function boardDescription(v) {
  const comps = components(v.graph);
  return `${v.graph.nodes.length} students and ${v.graph.edges.length} ties, in ${plural(comps.length, 'connected group')}.`;
}

// ---------- panel ----------

function inspector() {
  const id = ui.inspect;
  if (id == null) {
    return `<div class="card inspect muted"><p>Click, tap or <kbd>Tab</kbd> to a student to see their society and contacts.</p></div>`;
  }
  const n = nodeById.get(id);
  const g = G.currentGraph(state);
  const gone = !g.nodes.includes(id) || ((state.stage === 3 || (state.stage === 2 && state.s2Revealed)) && id === DROPOUT_ID);
  const contacts = gone ? [] : neighbours(g, id);
  let extra = '';
  if (gone) extra = `<p>Nia has dropped out. Her two ties (to Ben and Maya) are gone for now.</p>`;
  else if (state.stage >= 2 && (state.s2Revealed || state.stage === 3)) {
    const comps = components(g);
    const i = comps.findIndex((c) => c.includes(id));
    extra = comps.length > 1 ? `<p>In ${groupName(i)} (${comps[i].length} students). Can reach ${comps[i].length - 1} others.</p>` : `<p>Can reach all ${comps[0].length - 1} other students.</p>`;
  }
  return `<div class="card inspect">
    <h3>${shapeIcon(n.society)} ${esc(n.name)} <span class="soc-name">${societyName(id)}</span></h3>
    ${gone ? '' : `<p><strong>${plural(contacts.length, 'contact')}</strong>${contacts.length ? `: ${list(contacts)}` : ''}</p>`}
    ${extra}
  </div>`;
}

function roundStepper(run, which) {
  const h = run.history;
  const cur = h[run.step];
  const total = G.currentGraph(state).nodes.length;
  const dots = h.map((r, i) => `<button class="dot ${i === run.step ? 'on' : ''}" data-action="step" data-which="${which}" data-arg="${i}" data-key="${which}-dot-${i}" aria-label="Round ${i}" aria-current="${i === run.step ? 'step' : 'false'}">${i}</button>`).join('');
  const newly = run.step === 0 ? `Round 0: only ${list(run.seeds)} know.` : cur.newly.length ? `New this round: ${list(cur.newly)}.` : 'Nobody new this round.';
  return `<div class="stepper">
    <div class="stepper-row">
      <button data-action="prev" data-which="${which}" data-key="${which}-prev" ${run.step === 0 ? 'disabled' : ''}>◀ Back</button>
      <div class="dots" role="group" aria-label="Rounds">${dots}</div>
      <button data-action="next" data-which="${which}" data-key="${which}-next" ${run.step === h.length - 1 ? 'disabled' : ''}>Next ▶</button>
      <button data-action="play" data-which="${which}" data-key="${which}-play">${ui.timer ? 'Pause' : run.step === h.length - 1 ? 'Replay' : 'Play'}</button>
    </div>
    <p class="count"><span class="big">${cur.count}</span> of ${total} have heard · round ${run.step} of ${run.deadline}</p>
    <p class="newly">${newly}</p>
  </div>`;
}

function runResult(run, graph) {
  if (run.step !== run.history.length - 1) return '';
  const sum = outreachSummary(graph, run.history);
  const pred = run.prediction != null ? `<p class="pred">You predicted <strong>${run.prediction}</strong>; ${run.prediction === sum.count ? 'spot on.' : `the actual number was <strong>${sum.count}</strong>.`}</p>` : '';
  if (sum.reachedAll) {
    return `<div class="result ok"><p><strong>Everyone heard by round ${run.deadline}.</strong> ${pairLabel(run.seeds)} reached all ${sum.total}.</p>${pred}</div>`;
  }
  const senders = [...new Set(sum.stopEdges.map(([a, b]) => (run.history.at(-1).informed.includes(a) ? a : b)))];
  const dist = distancesFrom(graph, run.seeds);
  const far = sum.missed.filter((id) => dist.has(id));
  const maxD = far.length ? Math.max(...far.map((id) => dist.get(id))) : 0;
  return `<div class="result miss">
    <p><strong>${sum.count} of ${sum.total} heard by round ${run.deadline}.</strong> Missed: ${list(sum.missed)}.</p>
    <p>The message stopped at ${list(senders)} (marked ✕ on the graph). ${list(senders)} heard it in the last round, so there was no round left to pass it on.
    ${maxD ? `The furthest missed student is ${plural(maxD, 'step')} from the nearest starter. In ${plural(run.deadline, 'round')} the message travels at most ${plural(run.deadline, 'tie')}.` : ''}</p>
    ${pred}
  </div>`;
}

function stage1() {
  const s = state;
  const attempts2 = s.attempts.filter((a) => a.deadline === DEADLINE_ROUNDS);
  const parts = [];
  parts.push(`<div class="card brief"><h2 tabindex="-1"><span class="num">1</span> Get the word out</h2>
    <p>The campus festival is on Friday. You can brief <strong>two students</strong> directly. Everyone who hears the message passes it to their contacts in the next round.</p>
    <p class="small muted">A line means two students know each other. Click two students on the board, then press <em>Send the message</em>.</p>
    <p class="goal">Can you reach all 13 students in ${s.deadline === 1 ? '<mark>one round</mark>' : 'two rounds'}?</p></div>`);

  if (s.attempts.length > 0) {
    parts.push(`<div class="card"><div class="seg" role="radiogroup" aria-label="Deadline">
      <span>Deadline</span>
      <button role="radio" aria-checked="${s.deadline === DEADLINE_ROUNDS}" data-action="deadline" data-arg="2" data-key="dl-2">2 rounds</button>
      <button role="radio" aria-checked="${s.deadline === 1}" data-action="deadline" data-arg="1" data-key="dl-1">1 round</button>
    </div></div>`);
  }

  const sel = s.selection;
  const selText = sel.length ? sel.map((id) => `<span class="chip">${shapeIcon(nodeById.get(id).society)}${nm(id)}<button class="x" data-action="deselect" data-arg="${id}" data-key="desel-${id}" aria-label="Remove ${nm(id)}">×</button></span>`).join('') : '<span class="muted">none yet</span>';
  if (!s.run) {
    parts.push(`<div class="card"><h3>Your two students</h3><p class="chips">${selText}</p>
      ${sel.length < 2 ? `<p class="muted">Select ${2 - sel.length} more on the board.</p>` : `
        <label class="predict">Quick guess (optional): how many will have heard after ${plural(s.deadline, 'round')}?
          <input type="number" min="2" max="13" inputmode="numeric" data-action="predict" data-key="predict" value="${s.prediction ?? ''}" placeholder="2–13"></label>`}
      <button class="primary" data-action="run" data-key="run" ${sel.length === 2 ? '' : 'disabled'}>Send the message</button></div>`);
  } else {
    parts.push(`<div class="card"><h3>${pairLabel(s.run.seeds)} · ${plural(s.run.deadline, 'round')}</h3>
      ${roundStepper(s.run, 'run')}${runResult(s.run, ORIGINAL)}
      <button data-action="edit" data-key="edit">Change students</button></div>`);
  }

  // One-round comparison and degree debrief, once there is an outcome to explain.
  if (s.run && s.run.step === s.run.history.length - 1) {
    if (s.run.deadline === DEADLINE_ROUNDS && !s.oneRoundTried) {
      parts.push(`<div class="card"><h3>What if the deadline were tomorrow?</h3>
        <p>Replay ${pairLabel(s.run.seeds)} with only <strong>one round</strong>. Predict first: who would hear?</p>
        <button data-action="oneRound" data-key="oneRound">Replay with one round</button></div>`);
    }
    if (s.run.deadline === 1) {
      const [a, b] = s.run.seeds;
      const c = pairCoverage(ORIGINAL, a, b);
      const shared = c.overlap.filter((x) => x !== a && x !== b);
      const adjacent = c.overlap.includes(a) && c.overlap.includes(b);
      parts.push(`<div class="card explain"><h3>Direct contacts: degree</h3>
        <p>In one round, a starter reaches only their direct contacts. The number of direct contacts is a student’s <dfn>degree</dfn>. ${nm(a)} has degree ${c.degreeA}; ${nm(b)} has degree ${c.degreeB}.</p>
        <p>${adjacent ? `${nm(a)} and ${nm(b)} know each other, so each spends a contact on someone who already has the message. ` : ''}${shared.length ? `They share ${plural(shared.length, 'contact')} (${list(shared)}), who ${shared.length === 1 ? 'counts' : 'count'} only once. ` : ''}${!adjacent && !shared.length ? 'Their neighbourhoods do not overlap, so no contact is wasted. ' : ''}Together they reach <strong>${c.reachOne}</strong> in one round: ${c.degreeA} + ${c.degreeB} contacts + 2 starters${c.reachOne < c.degreeA + c.degreeB + 2 ? ` − ${c.degreeA + c.degreeB + 2 - c.reachOne} counted twice` : ''}.</p>
        <p>Try other pairs with the one-round deadline: high degree helps, and so does picking two students whose contacts don’t overlap.</p>
        ${ui.best ? `<p class="aside">The best any pair can do in one round is <strong>${BEST_ONE_ROUND.best}</strong> (${BEST_ONE_ROUND.pairs.map(pairLabel).join('; ')}). Nobody can reach all 13 in one round.</p>`
          : `<button class="link" data-action="best" data-key="best">What’s the best possible in one round?</button>`}
      </div>`);
    }
  }

  // Hints after failed two-round attempts
  const hint = G.hintFor(s);
  if (hint && !s.stage1Won) {
    parts.push(ui.hint ? `<div class="card hint"><p><strong>Hint.</strong> ${hint}</p></div>`
      : `<div class="card"><button class="link" data-action="hint" data-key="hint">Show a hint</button></div>`);
  }

  if (s.stage1Won) {
    parts.push(`<div class="card explain"><h3>Why the winning pairs work</h3>
      <p>In two rounds the message travels at most two ties from each starter. A winning pair needs everyone within two steps of one of them, so the starters have to sit in <em>different parts</em> of the network. ${WIN_PAIRS.length <= 4 ? `Exactly ${plural(WIN_PAIRS.length, 'pair')} ${WIN_PAIRS.length === 1 ? 'works' : 'work'}: ${WIN_PAIRS.map(pairLabel).join(' and ')}.` : `${WIN_PAIRS.length} pairs work, e.g. ${WIN_PAIRS.slice(0, 4).map(pairLabel).join(', ')}.`}</p>
      <p>How many people you reach depends on <strong>where</strong> you start and <strong>how many rounds</strong> you have.</p>
      ${!s.oneRoundTried ? '<p class="muted">Try the one-round comparison above before moving on.</p>' : ''}
      <button class="primary" data-action="advance" data-key="advance">Next: someone drops out →</button></div>`);
  }
  if (attempts2.length > 0 && s.stage1Pair) {
    parts.push(`<p class="muted small">Two-round attempts: ${attempts2.map((a) => `${pairLabel(a.seeds)} → ${a.count}`).join(' · ')}</p>`);
  }
  return parts.join('');
}

function comparisonTable() {
  const ids = [1, 7, 6]; // Ava, Maya, Nia
  const maxB = Math.max(...ORIG_BTW.values());
  const rows = ids.map((id) => {
    const wins = WIN_PAIRS.filter((p) => p.includes(id)).length;
    const w = Math.round((ORIG_BTW.get(id) / maxB) * 100);
    return `<tr><th scope="row">${shapeIcon(nodeById.get(id).society)} ${nm(id)}</th>
      <td>${ORIG_DEG.get(id)}</td>
      <td><span class="bar" style="--w:${w}%"></span> ${ORIG_BTW.get(id)} <span class="muted">(${ORIG_BTW_REL.get(id).toFixed(2)})</span></td>
      <td>${ORIG_ART.includes(id) ? 'yes' : 'no'}</td>
      <td>${wins}</td></tr>`;
  }).join('');
  return `<table class="compare"><caption>Original network (before Nia dropped out). Computed in the browser.</caption>
    <thead><tr><th scope="col">Student</th><th scope="col">Degree</th><th scope="col">Betweenness <span class="muted">(relative)</span></th><th scope="col">Removal splits network?</th><th scope="col">Winning 2-round pairs</th></tr></thead>
    <tbody>${rows}</tbody></table>`;
}

function stage2() {
  const s = state;
  const parts = [];
  parts.push(`<div class="card brief"><h2 tabindex="-1"><span class="num">2</span> The organiser drops out</h2>
    <p><strong>Nia</strong> can no longer volunteer. She has only two contacts: Ben and Maya.</p>
    <p class="goal">If Nia and her ties are removed, what happens to the festival team?</p></div>`);
  if (!s.s2Revealed) {
    const opts = [['connected', 'Everyone can still reach everyone'], ['two', 'It splits into two groups'], ['more', 'It splits into three or more groups']];
    parts.push(`<div class="card"><fieldset><legend>Your prediction (optional)</legend>
      ${opts.map(([v, t]) => `<label class="opt"><input type="radio" name="s2" value="${v}" data-action="s2predict" data-key="s2-${v}" ${s.s2Prediction === v ? 'checked' : ''}> ${t}</label>`).join('')}
      </fieldset><button class="primary" data-action="reveal" data-key="reveal">Remove Nia</button></div>`);
    return parts.join('');
  }
  const comps = components(G.currentGraph(s));
  const predOk = { connected: comps.length === 1, two: comps.length === 2, more: comps.length > 2 }[s.s2Prediction];
  parts.push(`<div class="card result miss"><p><strong>The team splits into ${comps.length} groups</strong>: ${comps.map((c, i) => `${groupName(i)} with ${c.length} (${list(c)})`).join('; ')}.</p>
    ${s.s2Prediction ? `<p class="pred">${predOk ? 'Your prediction was right.' : 'Not what you predicted.'}</p>` : ''}</div>`);
  // path checker
  let pathMsg = '<p class="muted">Click any two students to look for a path between them.</p>';
  if (ui.pathPick.length === 1) pathMsg = `<p>From ${nm(ui.pathPick[0])} to… pick a second student.</p>`;
  if (ui.pathPick.length === 2) {
    const [a, b] = ui.pathPick;
    const p = shortestPath(G.currentGraph(s), a, b);
    pathMsg = p ? `<p>Path: ${p.map(nm).join(' → ')} (${plural(p.length - 1, 'step')}).</p>`
      : `<p><strong>No path</strong> from ${nm(a)} to ${nm(b)}. A message cannot get from one group to the other, however many rounds you wait.</p>`;
  }
  parts.push(`<div class="card"><h3>Check a path</h3>${pathMsg}${ui.pathPick.length ? '<button data-action="clearPath" data-key="clearPath">Clear</button>' : ''}</div>`);
  parts.push(`<div class="card explain"><h3>Few contacts, big role</h3>
    <p>Nia had only two contacts, yet every path between the Film Society side and everyone else ran through her. A student whose removal splits a network into separate parts is an <dfn>articulation point</dfn> (or cut vertex).</p>
    ${comparisonTable()}
    <dl class="defs">
      <dt>Degree</dt><dd>How many people you can tell directly. Ava is highest: good for immediate outreach.</dd>
      <dt>Betweenness</dt><dd>How many shortest paths between <em>other</em> pairs run through you, i.e. how much you broker between parts of the network. Maya is highest (36 of 66 possible pairs), Nia a close second with half Ava’s degree.</dd>
      <dt>Articulation point</dt><dd>Whether removing you disconnects someone. Ava, Maya and Nia all are, for different reasons: Ava holds Cleo, Dan and Eva; Nia and Maya hold the two halves together.</dd>
      <dt>Good starter for <em>this</em> task</dt><dd>Depends on your partner and the deadline. Maya brokers the most, yet no two-round winning pair includes her: the Film Society is three steps away.</dd>
    </dl>
    <button class="primary" data-action="advance" data-key="advance">Next: make one introduction →</button></div>`);
  return parts.join('');
}

function stage3() {
  const s = state;
  const parts = [];
  const before = G.droppedGraph();
  const beforeComps = components(before);
  parts.push(`<div class="card brief"><h2 tabindex="-1"><span class="num">3</span> Make one introduction</h2>
    <p>Introducing two students adds a tie between them.</p>
    <p class="goal">You have time to introduce one pair of students. Can you reconnect the festival team?</p>
    <p class="small muted">Click two students on the board who don’t know each other yet, then press <em>Confirm introduction</em>.</p></div>`);

  if (!s.reconnected) {
    if (s.tie) {
      const att = s.tieAttempts.at(-1);
      const gi = beforeComps.findIndex((c) => c.includes(s.tie[0]));
      parts.push(`<div class="card result miss"><p><strong>Still ${plural(att.componentsAfter.length, 'group')}</strong> (${att.componentsAfter.join(' and ')} students).</p>
        <p>${pairLabel(s.tie)} are both in ${groupName(gi)}. The new tie is a shortcut inside that group, but no path crosses to the other group.</p>
        <button class="primary" data-action="retryTie" data-key="retryTie">Try a different pair</button></div>`);
    } else {
      const prev = G.previewTie(s);
      const pick = s.pick.map((id) => `<span class="chip">${shapeIcon(nodeById.get(id).society)}${nm(id)}</span>`).join(' ↔ ');
      parts.push(`<div class="card"><h3>Introduce</h3>
        <p class="chips">${pick || '<span class="muted">Click two students who don’t know each other yet.</span>'}${s.pick.length === 1 ? ' ↔ <span class="muted">?</span>' : ''}</p>
        ${s.message ? `<p class="warn" role="alert">${esc(s.message.text)}</p>` : ''}
        ${prev ? `<p>The dashed line shows the proposed tie.</p>` : ''}
        <button class="primary" data-action="confirmTie" data-key="confirmTie" ${prev ? '' : 'disabled'}>Confirm introduction</button>
        ${s.pick.length ? '<button data-action="clearPick" data-key="clearPick">Clear</button>' : ''}</div>`);
      parts.push(`<p class="muted small">Now: ${beforeComps.map((c, i) => `${groupName(i)} (${c.length})`).join(', ')}.</p>`);
    }
    if (s.tieAttempts.length) parts.push(`<p class="muted small">Tried: ${s.tieAttempts.map((a) => `${pairLabel(a.tie)} → ${a.componentsAfter.join('+')}`).join(' · ')}</p>`);
    return parts.join('');
  }

  // Reconnected
  const after = G.repairedGraph(s);
  const comps = components(after);
  parts.push(`<div class="card result ok"><p><strong>Reconnected.</strong> Introducing ${pairLabel(s.tie)} joins the two groups into one group of ${comps[0].length}.</p>
    <p>Any tie across the two groups would have worked: one tie is enough to restore a path between every pair.</p>
    <button data-action="toggleBefore" data-key="toggleBefore" aria-pressed="${ui.showBefore}">${ui.showBefore ? 'Show after' : 'Compare: show before'}</button></div>`);

  const hadNia = s.stage1Pair.includes(DROPOUT_ID);
  if (!s.replay) {
    parts.push(`<div class="card"><h3>Run the outreach again</h3>
      <p>Your Stage 1 pair was <strong>${pairLabel(s.stage1Pair)}</strong>.${hadNia ? ' Nia has dropped out, so pick a replacement starter on the board.' : ''}</p>
      <p class="chips">${s.replaySeeds.map((id) => `<span class="chip">${shapeIcon(nodeById.get(id).society)}${nm(id)}<button class="x" data-action="replaySeed" data-arg="${id}" data-key="rs-${id}" aria-label="Remove ${nm(id)}">×</button></span>`).join('')}${s.replaySeeds.length < 2 ? ' <span class="muted">+ choose one on the board</span>' : ''}</p>
      <button class="primary" data-action="runReplay" data-key="runReplay" ${s.replaySeeds.length === 2 ? '' : 'disabled'}>Send the message (2 rounds)</button></div>`);
    return parts.join('');
  }
  const sum = outreachSummary(after, s.replay.history);
  parts.push(`<div class="card"><h3>${pairLabel(s.replay.seeds)} · 2 rounds</h3>${roundStepper(s.replay, 'replay')}${runResult(s.replay, after)}
    <button data-action="editReplay" data-key="editReplay">Change starters</button></div>`);
  if (s.replay.step === s.replay.history.length - 1) {
    parts.push(`<div class="card explain"><h3>Two separate questions</h3>
      <table class="split"><tr><th scope="row">Structure</th><td>${comps.length === 1 ? `Connected: one group of ${comps[0].length}` : `${comps.length} groups`}</td></tr>
      <tr><th scope="row">Outreach by the deadline</th><td>${sum.count} of ${sum.total} in two rounds</td></tr></table>
      <p>${sum.reachedAll ? 'This time both hold: everyone is connected <em>and</em> close enough to a starter.' : 'Connected means a path exists. Reaching everyone by Friday needs a <em>short</em> path from a starter, and some students are still too far away.'}</p>
      <button class="primary" data-action="advance" data-key="advance">Mission debrief →</button></div>`);
  }
  return parts.join('');
}

function stataPanel() {
  const rows = [...NODES].sort((a, b) => ORIG_BTW.get(b.id) - ORIG_BTW.get(a.id) || a.id - b.id).map((n) =>
    `<tr><td>${n.id}</td><td>${esc(n.name)}</td><td>${SOCIETIES[n.society].name}</td><td>${ORIG_DEG.get(n.id)}</td><td>${ORIG_BTW.get(n.id)}</td><td>${ORIG_BTW_REL.get(n.id).toFixed(3)}</td></tr>`).join('');
  let log;
  if (ui.stataLog === undefined) log = '<p class="muted">Loading Stata output…</p>';
  else if (ui.stataLog === null) log = '<p class="muted">No Stata output file is included with this build.</p>';
  else log = `<details><summary>Stata output (produced by Stata running <code>missing_link.do</code>)</summary><pre class="log">${esc(ui.stataLog)}</pre></details>`;
  return `<section class="card stata" aria-labelledby="stata-h"><h3 id="stata-h">Run it in Stata</h3>
    <p>Reproduce the degree and betweenness comparison on the same network with <a href="https://nwcommands.org/" target="_blank" rel="noopener">nwcommands</a>. Download all three files into one folder and run <code>do missing_link.do</code>.</p>
    <ul class="downloads">
      <li><a href="../data/missing_link_edges.csv" download>missing_link_edges.csv</a> <span class="muted">${EDGES.length} ties, listed once, by student id</span></li>
      <li><a href="../data/missing_link_nodes.csv" download>missing_link_nodes.csv</a> <span class="muted">${NODES.length} students: id, name, society</span></li>
      <li><a href="../data/missing_link.do" download>missing_link.do</a> <span class="muted">imports as undirected, runs <code>nwdegree</code> and <code>nwbetween</code>, lists by student</span></li>
    </ul>
    <details><summary>What the do-file does</summary><pre class="code">nwfromedge from_id to_id, name(festival) undirected keeporiginal
nwdegree festival, generate(degree)
nwbetween festival, generate(between)
rename _nodeoriginal id
merge 1:1 id using \`nodes', assert(match) nogenerate
gsort -between id
list id name society degree between between_rel</pre>
    <p class="small">Results are matched to names by the student id kept in <code>_nodeoriginal</code>, never by row order.</p></details>
    <details><summary>Browser-computed results (for comparison)</summary>
    <table class="nodes-table"><caption>Computed in the browser, not by Stata. Relative betweenness = betweenness / 66 pairs.</caption>
    <thead><tr><th>id</th><th>name</th><th>society</th><th>degree</th><th>betweenness</th><th>relative</th></tr></thead><tbody>${rows}</tbody></table></details>
    ${log}
    <h4>Classroom follow-up</h4>
    <p>Add one tie to the <em>original</em> network, for example Ava–Pia (append <code>1,12,Ava,Pia</code> to the edge list). Before rerunning, write down: who will have the highest degree now? Will Maya still rank first on betweenness? What happens to Nia’s betweenness? Then rerun the do-file and compare.</p>
    <h4>Tutorials</h4>
    <ul>
      <li><a href="https://nwcommands.org/tutorials/09-centrality/" target="_blank" rel="noopener">Tutorial 9: Centrality</a> (<code>nwdegree</code>, <code>nwbetween</code> and more)</li>
      <li><a href="https://nwcommands.org/tutorials/10-paths-ego-networks/" target="_blank" rel="noopener">Tutorial 10: Paths &amp; ego networks</a> (geodesics, reachability)</li>
      <li><a href="https://nwcommands.org/tutorials/12-brokerage/" target="_blank" rel="noopener">Tutorial 12: Brokerage &amp; structural holes</a> (bridges, brokerage roles)</li>
    </ul></section>`;
}

function stage4() {
  const s = state;
  const won = s.attempts.filter((a) => a.deadline === DEADLINE_ROUNDS && a.reachedAll).at(-1);
  const one = s.attempts.filter((a) => a.deadline === 1).at(-1);
  const after = G.repairedGraph(s);
  const rsum = s.replay ? outreachSummary(after, s.replay.history) : null;
  return `<div class="card brief"><h2 tabindex="-1">Mission debrief</h2>
    <p class="small muted">The board shows the original network with each student’s degree and betweenness (computed in the browser).</p>
    <ol class="lessons">
      <li><strong>Direct contacts give fast reach.</strong> ${one ? `In one round, ${pairLabel(one.seeds)} reached ${one.count}.` : ''} Ava has the highest <dfn>degree</dfn> (4).</li>
      <li><strong>Few contacts can still connect a network.</strong> Nia had degree 2, but removing her split the team into groups of 5 and 7: she was an <dfn>articulation point</dfn>. Maya had the highest <dfn>betweenness</dfn>.</li>
      <li><strong>Reach depends on starting positions and rounds.</strong> ${won ? `${pairLabel(won.seeds)} reached all 13 in two rounds; ` : ''}starters in different parts of the network cover more.</li>
      <li><strong>One removal can split, one tie can reconnect.</strong> Your introduction ${pairLabel(s.tie)} joined the groups${rsum ? `, and your replay reached ${rsum.count} of ${rsum.total} in two rounds` : ''}.</li>
      <li><strong>Reproduce it in Stata.</strong> The panel below has the data and a do-file.</li>
    </ol>
    <p class="small">High betweenness, being an articulation point and being a good starter answer different questions: brokerage on shortest paths, fragility, and reach for a given task and deadline.</p>
    <p><button data-action="goto" data-arg="1" data-key="goto1">Replay stage 1</button> <button data-action="goto" data-arg="2" data-key="goto2">Replay stage 2</button> <button data-action="goto" data-arg="3" data-key="goto3">Replay stage 3</button></p></div>
    ${stataPanel()}`;
}

function renderPanel() {
  const body = { 1: stage1, 2: stage2, 3: stage3, 4: stage4 }[state.stage]();
  panel.innerHTML = body + inspector();
  if (state.stage === 4 && ui.stataLog === undefined) loadStataLog();
}

function renderProgress() {
  const names = ['Get the word out', 'Someone drops out', 'One introduction', 'Debrief'];
  progress.innerHTML = names.map((t, i) => {
    const n = i + 1;
    const cur = n === state.stage;
    const done = n < state.stage;
    return `<li class="${cur ? 'cur' : done ? 'done' : ''}">${done
      ? `<button data-action="goto" data-arg="${n}" data-key="prog-${n}" title="Replay this stage (later progress resets)">${n}. ${t}</button>`
      : `<span ${cur ? 'aria-current="step"' : ''}>${n}. ${t}</span>`}</li>`;
  }).join('');
}

let focusKey = null;
function rememberFocus() {
  focusKey = document.activeElement?.dataset?.key ?? null;
}
function restoreFocus() {
  if (!focusKey) return;
  const el = document.querySelector(`[data-key="${CSS.escape(focusKey)}"]`);
  if (el && el !== document.activeElement && !el.disabled) el.focus({ preventScroll: true });
  else if (!el || el.disabled) {
    // The focused control disappeared: move focus to the panel's first primary action.
    const alt = panel.querySelector('[data-key$="-play"]') || panel.querySelector('h2[tabindex]') || panel.querySelector('button:not([disabled])');
    if (alt && document.activeElement === document.body) alt.focus({ preventScroll: true });
  }
}

function render() {
  rememberFocus();
  renderProgress();
  renderBoard();
  renderPanel();
  restoreFocus();
  document.body.dataset.stage = state.stage;
}

function announce(text) {
  live.textContent = '';
  setTimeout(() => { live.textContent = text; }, 30);
}

async function loadStataLog() {
  ui.stataLog = null;
  try {
    const r = await fetch('../data/missing_link_output.log');
    ui.stataLog = r.ok ? await r.text() : null;
  } catch { ui.stataLog = null; }
  if (state.stage === 4) render();
}

// ---------- actions ----------

function stopTimer() {
  if (ui.timer) { clearInterval(ui.timer); ui.timer = null; }
}

function set(next, { keepTimer = false } = {}) {
  if (!keepTimer) stopTimer();
  state = next;
  render();
}

function announceRound(which) {
  const r = state[which];
  if (!r) return;
  const cur = r.history[r.step];
  const total = G.currentGraph(state).nodes.length;
  announce(`Round ${r.step}: ${r.step === 0 ? `${list(r.seeds)} know` : cur.newly.length ? `${cur.newly.map(nameOf).join(', ')} heard the message` : 'nobody new'}. ${cur.count} of ${total} informed.`.replace(/<[^>]+>/g, ''));
}

function play(which) {
  if (ui.timer) { stopTimer(); render(); return; }
  let r = state[which];
  if (r.step === r.history.length - 1) set(G.stepTo(state, 0, which));
  announceRound(which);
  const delay = reducedMotion.matches ? 1600 : 1100;
  ui.timer = setInterval(() => {
    r = state[which];
    if (!r || r.step >= r.history.length - 1) { stopTimer(); render(); return; }
    set(G.stepTo(state, r.step + 1, which), { keepTimer: true });
    announceRound(which);
    if (state[which].step >= state[which].history.length - 1) { stopTimer(); render(); }
  }, delay);
  render();
}

function nodeActivate(id) {
  ui.inspect = id;
  const s = state;
  if (s.stage === 1) {
    const next = G.toggleSeed(s, id);
    if (next.message) announce(next.message.text);
    else announce(`${nameOf(id)} ${next.selection.includes(id) ? 'selected' : 'deselected'}. ${next.selection.length} of 2 chosen.`);
    set(next);
  } else if (s.stage === 2 && s.s2Revealed) {
    if (id === DROPOUT_ID) { render(); return; }
    ui.pathPick = ui.pathPick.includes(id) ? ui.pathPick.filter((x) => x !== id) : ui.pathPick.length >= 2 ? [id] : [...ui.pathPick, id];
    render();
    if (ui.pathPick.length === 2) {
      const p = shortestPath(G.currentGraph(state), ...ui.pathPick);
      announce(p ? `Path: ${p.map(nameOf).join(' to ')}` : `No path between ${nameOf(ui.pathPick[0])} and ${nameOf(ui.pathPick[1])}.`);
    }
  } else if (s.stage === 3) {
    if (ui.showBefore) ui.showBefore = false;
    if (!s.reconnected) {
      if (s.tie) { render(); return; } // a failed tie is shown; retry first
      const next = G.pickForTie(s, id);
      if (next.message) announce(next.message.text);
      else if (next.pick.length === 2) announce(`Proposed introduction: ${next.pick.map(nameOf).join(' and ')}. Confirm in the panel.`);
      set(next);
    } else {
      if (id === DROPOUT_ID) { announce('Nia has dropped out.'); render(); return; }
      if (!s.replaySeeds.includes(id) && s.replaySeeds.length >= 2) { announce('Two starters already chosen. Remove one first.'); render(); return; }
      set(G.toggleReplaySeed(s, id));
    }
  } else {
    render();
  }
}

svg.addEventListener('click', (e) => {
  const g = e.target.closest('.node');
  if (g) nodeActivate(Number(g.dataset.id));
});
svg.addEventListener('keydown', (e) => {
  const g = e.target.closest('.node');
  if (!g) return;
  if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); nodeActivate(Number(g.dataset.id)); }
});
svg.addEventListener('focusin', (e) => {
  const g = e.target.closest('.node');
  if (g && ui.inspect !== Number(g.dataset.id)) { ui.inspect = Number(g.dataset.id); applyInspect(); renderPanelKeepFocus(); }
});
svg.addEventListener('mouseover', (e) => {
  const g = e.target.closest('.node');
  if (g && ui.inspect !== Number(g.dataset.id) && !document.activeElement?.closest?.('#panel')) {
    ui.inspect = Number(g.dataset.id); applyInspect(); renderPanelKeepFocus();
  }
});

// Refresh only the inspector card (keeps focus and clicks on the board intact).
function renderPanelKeepFocus() {
  const old = panel.querySelector('.inspect');
  if (!old) return;
  const tmp = document.createElement('div');
  tmp.innerHTML = inspector();
  old.replaceWith(tmp.firstElementChild);
}

panel.addEventListener('input', (e) => {
  if (e.target.dataset.action === 'predict') state = G.setPrediction(state, e.target.value);
});

function handleAction(el) {
  const a = el.dataset.action;
  const arg = el.dataset.arg != null ? Number(el.dataset.arg) : null;
  const which = el.dataset.which || 'run';
  switch (a) {
    case 'run': {
      set(G.runOutreach(state));
      announceRound('run');
      if (!reducedMotion.matches) play('run');
      break;
    }
    case 'deselect': set(G.toggleSeed(state, arg)); break;
    case 'edit': set({ ...state, run: null }); break;
    case 'deadline': set(G.setDeadline(state, arg)); break;
    case 'oneRound': {
      const seeds = state.run.seeds;
      let s = G.setDeadline(state, 1);
      s = { ...s, selection: seeds };
      set(G.runOutreach(s));
      announceRound('run');
      if (!reducedMotion.matches) play('run');
      break;
    }
    case 'best': ui.best = true; render(); break;
    case 'hint': ui.hint = true; render(); break;
    case 'step': set(G.stepTo(state, arg, which)); announceRound(which); break;
    case 'prev': set(G.stepTo(state, state[which].step - 1, which)); announceRound(which); break;
    case 'next': set(G.stepTo(state, state[which].step + 1, which)); announceRound(which); break;
    case 'play': play(which); break;
    case 'advance': {
      ui.pathPick = []; ui.showBefore = false; ui.hint = false; ui.best = false;
      const next = G.advance(state);
      set(next);
      announce(`Stage ${next.stage}.`);
      panel.scrollTop = 0;
      panel.querySelector('h2')?.focus?.();
      break;
    }
    case 'reveal': set(G.revealDropout(state)); announce('Nia removed. The network splits into two groups, of 5 and 7.'); break;
    case 'clearPath': ui.pathPick = []; render(); break;
    case 'confirmTie': {
      const next = G.confirmTie(state);
      set(next);
      const c = components(G.repairedGraph(next));
      announce(next.reconnected ? `Reconnected: one group of ${c[0].length}.` : `Still ${c.length} groups.`);
      break;
    }
    case 'clearPick': set({ ...state, pick: [], message: null }); break;
    case 'retryTie': set(G.retryTie(state)); break;
    case 'toggleBefore': ui.showBefore = !ui.showBefore; render(); break;
    case 'replaySeed': set(G.toggleReplaySeed(state, arg)); break;
    case 'runReplay': set(G.runReplay(state)); announceRound('replay'); if (!reducedMotion.matches) play('replay'); break;
    case 'editReplay': set({ ...state, replay: null }); break;
    case 'goto': ui.pathPick = []; ui.showBefore = false; set(G.goToStage(state, arg)); break;
    case 'restart': {
      ui.inspect = null; ui.pathPick = []; ui.showBefore = false; ui.hint = false; ui.best = false;
      set(G.restart());
      announce('Case restarted.');
      break;
    }
    default: break;
  }
}

document.addEventListener('click', (e) => {
  const el = e.target.closest('[data-action]');
  if (!el || el.disabled || el.tagName === 'INPUT') return;
  handleAction(el);
});
panel.addEventListener('change', (e) => {
  if (e.target.dataset.action === 's2predict') set(G.predictSplit(state, e.target.value));
});
panel.addEventListener('keydown', (e) => {
  if (e.target.dataset.action === 'predict' && e.key === 'Enter' && state.selection.length === 2) {
    state = G.setPrediction(state, e.target.value);
    handleAction({ dataset: { action: 'run' } });
  }
});

// Expose for debugging / automated checks in the browser console.
window.__missingLink = { get state() { return state; }, G, set: (s) => set(s) };

render();
