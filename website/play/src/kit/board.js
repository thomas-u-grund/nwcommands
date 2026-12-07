// A reusable SVG network board for the exercises.
//
//   const board = createBoard(svgElement, { nodes, edges, directed, groups, title });
//   board.render(view);           // draw; `view` says what to show (all fields optional)
//   board.onActivate((id) => …);  // click, tap, Enter or Space on a node
//   board.onInspect((id) => …);   // hover or keyboard focus on a node
//
// nodes:  [{ id, name, x, y, group? }]   coordinates in the viewBox (default 0 0 1000 640)
// edges:  [[a, b], …] or [[a, b, value], …]; undirected unless directed: true
// groups: { key: { name, shape: 'circle'|'square'|'diamond'|'triangle', color } }
//
// view fields:
//   positions  Map id -> {x, y}      overrides node coordinates (layouts, dragging)
//   edges      [[a,b(,v)]]           edges to draw instead of the board's own
//   hidden     Set/array of ids      not drawn at all
//   ghost      Set/array of ids      drawn faded and dashed, not clickable
//   status     Map id -> 'seed'|'new'|'informed'|'unreached'|'dim'|'on'
//   rings      Map id -> 'selected'|'pick'|'path'|'mark'
//   badges     Map id -> { text, kind: 'seed'|'ink'|'ok'|'warn' }
//   tags       Map id -> { text, kind: 'new'|'note' }    small label above a node
//   sub        Map id -> text        a line under the name (a metric)
//   fill       Map id -> CSS colour  overrides the group colour
//   scale      Map id -> number      node size factor (default 1)
//   edgeClass  Map edgeKey -> class  extra class: 'edge-path', 'edge-stop', 'edge-new', 'edge-dim', 'edge-pos', 'edge-neg', 'edge-hot'
//   edgeLabel  Map edgeKey -> text   a small label at the middle of an edge (tie values, + / −)
//   extra      [{ a, b, cls, curve, label }]  edges that are not in the network (previews, proposals)
//   arrows     [[from, to]]          amber "passes it on" arrows
//   stops      [[a, b]]              a ✕ mark at the middle of the edge
//   blobs      [{ ids, label, tone }] shaded groups; tone 0..5 picks a colour
//   description text for screen readers (svg <desc>)
//   draggable  true                  nodes can be dragged (see onDrag)
import { edgeKey } from '../graph.js';

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const asSet = (x) => (x instanceof Set ? x : new Set(x ?? []));
const R = 26;

export function shapePath(shape, r = R, cls = 'shape') {
  if (shape === 'square') { const s = r * 0.9; return `<rect class="${cls}" x="${-s}" y="${-s}" width="${2 * s}" height="${2 * s}" rx="7"/>`; }
  if (shape === 'diamond') { const s = r * 1.18; return `<path class="${cls}" d="M0,${-s} L${s},0 L0,${s} L${-s},0Z"/>`; }
  if (shape === 'triangle') { const s = r * 1.25; return `<path class="${cls}" d="M0,${-s} L${s * 0.95},${s * 0.65} L${-s * 0.95},${s * 0.65}Z"/>`; }
  return `<circle class="${cls}" r="${r}"/>`;
}

/** A small inline SVG icon of a group's shape and colour, for legends and the panel. */
export function groupIcon(group) {
  if (!group) return '';
  return `<svg class="icon" viewBox="-32 -32 64 64" aria-hidden="true" style="--fill:${group.color}">${shapePath(group.shape ?? 'circle')}</svg>`;
}

export function createBoard(svg, opts) {
  const { nodes, directed = false, groups = {}, title = 'Network' } = opts;
  let baseEdges = opts.edges;
  const nodeById = new Map(nodes.map((n) => [n.id, n]));
  let activate = () => {};
  let inspect = () => {};
  let drag = null;
  let view = {};
  let inspected = null;
  let lastSig = '';

  const pos = (id) => view.positions?.get(id) ?? nodeById.get(id);

  function line(a, b, cls, { shortenA = 0, shortenB = 0, offset = 0, extra = '' } = {}) {
    const p = pos(a), q = pos(b);
    const dx = q.x - p.x, dy = q.y - p.y, len = Math.hypot(dx, dy) || 1;
    const ux = dx / len, uy = dy / len, nx = -uy * offset, ny = ux * offset;
    return `<line class="${cls}" x1="${p.x + ux * shortenA + nx}" y1="${p.y + uy * shortenA + ny}" x2="${q.x - ux * shortenB + nx}" y2="${q.y - uy * shortenB + ny}" ${extra}/>`;
  }

  /** A curve between a and b that bends away from other nodes. Returns { d, mid }. */
  function curve(a, b) {
    const p = pos(a), q = pos(b);
    const dx = q.x - p.x, dy = q.y - p.y, len = Math.hypot(dx, dy) || 1;
    const nx = -dy / len, ny = dx / len;
    const others = nodes.filter((n) => n.id !== a && n.id !== b).map((n) => pos(n.id));
    let best = null;
    for (const k of [0, 0.12, -0.12, 0.22, -0.22, 0.32, -0.32, 0.42, -0.42]) {
      const cx = (p.x + q.x) / 2 + nx * k * len, cy = (p.y + q.y) / 2 + ny * k * len;
      let clear = Infinity;
      for (let t = 0.08; t <= 0.92; t += 0.04) {
        const x = (1 - t) ** 2 * p.x + 2 * (1 - t) * t * cx + t * t * q.x;
        const y = (1 - t) ** 2 * p.y + 2 * (1 - t) * t * cy + t * t * q.y;
        for (const o of others) clear = Math.min(clear, Math.hypot(o.x - x, o.y - y));
      }
      if (!best || clear > best.clear) best = { cx, cy, clear };
      if (clear >= 60) break;
    }
    const { cx, cy } = best;
    return { d: `M${p.x},${p.y} Q${cx},${cy} ${q.x},${q.y}`, mid: { x: 0.25 * p.x + 0.5 * cx + 0.25 * q.x, y: 0.25 * p.y + 0.5 * cy + 0.25 * q.y } };
  }

  function blobsSvg(blobs, edges) {
    if (!blobs?.length) return '';
    return blobs.map((b, i) => {
      const inB = new Set(b.ids);
      const tone = b.tone ?? i;
      const bands = edges.filter(([x, y]) => inB.has(x) && inB.has(y))
        .map(([x, y]) => `<line x1="${pos(x).x}" y1="${pos(x).y}" x2="${pos(y).x}" y2="${pos(y).y}" stroke-width="96" stroke-linecap="round"/>`).join('');
      const circles = b.ids.map((id) => `<circle cx="${pos(id).x}" cy="${pos(id).y}" r="58"/>`).join('');
      let label = '';
      if (b.label) {
        const top = b.ids.reduce((m, id) => (pos(id).y < pos(m).y ? id : m), b.ids[0]);
        const cx = b.ids.reduce((s, id) => s + pos(id).x, 0) / b.ids.length;
        const w = Math.max(120, b.label.length * 8.5 + 30);
        const lx = Math.max(w / 2 + 6, Math.min(1000 - w / 2 - 6, cx));
        const ly = Math.max(24, pos(top).y - 74);
        label = `<g class="blob-label" aria-hidden="true"><rect x="${lx - w / 2}" y="${ly - 17}" width="${w}" height="30" rx="15"/><text x="${lx}" y="${ly + 4}">${esc(b.label)}</text></g>`;
      }
      return `<g class="blob tone-${tone % 6}" aria-hidden="true">${circles}${bands}</g>${label}`;
    }).join('');
  }

  function render(v = {}) {
    view = v;
    const sig = JSON.stringify(v, (k, x) => (x instanceof Map ? [...x] : x instanceof Set ? [...x] : x));
    if (sig === lastSig) { applyInspect(); return; }
    lastSig = sig;
    const focusKey = svg.contains(document.activeElement) ? document.activeElement.dataset?.key : null;

    const hidden = asSet(v.hidden), ghost = asSet(v.ghost);
    const edges = (v.edges ?? baseEdges).filter(([a, b]) => !hidden.has(a) && !hidden.has(b));
    const edgeSet = new Set(edges.map(([a, b]) => `${a}>${b}`));
    const ek = (a, b) => (directed ? `${a}>${b}` : edgeKey(a, b));

    const edgeSvg = edges.map(([a, b]) => {
      const k = ek(a, b);
      const cls = ['edge', v.edgeClass?.get(k), (ghost.has(a) || ghost.has(b)) && 'edge-ghost'].filter(Boolean).join(' ');
      const data = `data-a="${a}" data-b="${b}"`;
      if (!directed) return line(a, b, cls, { extra: data });
      const mutual = edgeSet.has(`${b}>${a}`);
      const ra = R * (v.scale?.get(a) ?? 1) + 4, rb = R * (v.scale?.get(b) ?? 1) + 3;
      return line(a, b, `${cls} edge-arc`, { shortenA: ra, shortenB: rb, offset: mutual ? 9 : 0, extra: `${data} marker-end="url(#${svg.id}-head)"` });
    }).join('');

    const labels = v.edgeLabel ? [...v.edgeLabel].map(([k, text]) => {
      const [a, b] = k.split(directed ? '>' : '-').map(Number);
      if (!nodeById.has(a) || !nodeById.has(b) || hidden.has(a) || hidden.has(b)) return '';
      const p = pos(a), q = pos(b);
      const x = (p.x + q.x) / 2, y = (p.y + q.y) / 2;
      const w = Math.max(26, String(text).length * 10 + 12);
      return `<g class="edge-label" aria-hidden="true"><rect x="${x - w / 2}" y="${y - 13}" width="${w}" height="24" rx="12"/><text x="${x}" y="${y + 5}">${esc(text)}</text></g>`;
    }).join('') : '';

    const extra = (v.extra ?? []).map((e) => {
      const c = curve(e.a, e.b);
      const tag = e.label ? `<g class="tie-tag" aria-hidden="true"><rect x="${c.mid.x - (e.label.length * 4.6 + 14)}" y="${c.mid.y - 15}" width="${e.label.length * 9.2 + 28}" height="26" rx="6"/><text x="${c.mid.x}" y="${c.mid.y + 4}">${esc(e.label)}</text></g>` : '';
      return (e.curve === false ? line(e.a, e.b, `edge ${e.cls ?? 'edge-preview'}`) : `<path class="edge ${e.cls ?? 'edge-preview'}" fill="none" d="${c.d}"/>`) + tag;
    }).join('');

    const arrows = (v.arrows ?? []).map(([a, b]) => line(a, b, 'carry', { shortenA: 34, shortenB: 34, extra: `marker-end="url(#${svg.id}-arrow)"` })).join('');
    const stops = (v.stops ?? []).map(([a, b]) => {
      const p = pos(a), q = pos(b);
      return `<g class="stop-mark" aria-hidden="true" transform="translate(${(p.x + q.x) / 2},${(p.y + q.y) / 2})"><circle r="13"/><path d="M-5,-5 L5,5 M5,-5 L-5,5"/></g>`;
    }).join('');

    const nodeSvg = nodes.filter((n) => !hidden.has(n.id)).map((n) => {
      const p = pos(n.id);
      const g = groups[n.group];
      const st = v.status?.get(n.id);
      const ring = v.rings?.get(n.id);
      const isGhost = ghost.has(n.id);
      const k = v.scale?.get(n.id) ?? 1;
      const cls = ['node', n.group != null && `grp-${n.group}`, isGhost && 'ghost', st && `st-${st}`, ring && `ring-${ring}`, v.draggable && 'draggable'].filter(Boolean).join(' ');
      const fill = v.fill?.get(n.id) ?? g?.color ?? '#b9aed0';
      const parts = [`<circle class="hit" r="${Math.max(44, 44 * k)}"/>`, `<circle class="focus-ring" r="${42 * k}"/>`];
      if (ring) parts.push(`<circle class="ring" r="${37 * k}"/>`);
      if (st === 'new') parts.push(`<circle class="new-ring" r="${37 * k}"/>`);
      parts.push(shapePath(g?.shape ?? 'circle', R * k, 'under'));
      parts.push(`<g style="--fill:${fill}">${shapePath(g?.shape ?? 'circle', R * k)}</g>`);
      const badge = v.badges?.get(n.id);
      if (badge) parts.push(`<g class="badge badge-${badge.kind ?? 'ink'}" transform="translate(${22 * k},${-24 * k})"><circle r="12"/><text y="5">${esc(badge.text)}</text></g>`);
      const tag = v.tags?.get(n.id);
      if (tag) {
        const w = Math.max(54, tag.text.length * 8 + 18);
        parts.push(`<g class="tag tag-${tag.kind ?? 'note'}" transform="translate(0,${-48 * k})"><rect x="${-w / 2}" y="-13" width="${w}" height="22" rx="5"/><text y="4">${esc(tag.text)}</text></g>`);
      }
      parts.push(`<text class="label" y="${26 * k + 26}">${esc(n.name)}</text>`);
      const sub = v.sub?.get(n.id);
      if (sub != null) parts.push(`<text class="metric" y="${26 * k + 48}">${esc(sub)}</text>`);
      const desc = [n.name, g?.name, sub, st && st !== 'on' ? st : null, ring ? 'selected' : null, tag?.text, isGhost ? 'removed' : null].filter(Boolean).join(', ');
      const pressed = ring || st === 'seed' ? 'true' : 'false';
      return `<g class="${cls}" data-id="${n.id}" data-key="node-${n.id}" transform="translate(${p.x},${p.y})" ${isGhost ? 'aria-disabled="true"' : ''} tabindex="0" role="button" aria-pressed="${pressed}" aria-label="${esc(desc)}">${parts.join('')}</g>`;
    }).join('');

    svg.innerHTML = `<title>${esc(title)}</title><desc>${esc(v.description ?? '')}</desc>
      <defs>
        <marker id="${svg.id}-arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" class="arrowhead"/></marker>
        <marker id="${svg.id}-head" viewBox="0 0 10 10" refX="10" refY="5" markerWidth="17" markerHeight="17" markerUnits="userSpaceOnUse" orient="auto"><path d="M0,1 L10,5 L0,9 z" class="edgehead"/></marker>
      </defs>
      <g class="blobs">${blobsSvg(v.blobs, edges)}</g>
      <g class="edges">${edgeSvg}${extra}${arrows}</g>
      ${labels}${stops}
      <g class="nodes">${nodeSvg}</g>`;
    applyInspect();
    if (focusKey) svg.querySelector(`[data-key="${CSS.escape(focusKey)}"]`)?.focus({ preventScroll: true });
  }

  function applyInspect() {
    svg.querySelectorAll('.node').forEach((g) => g.classList.toggle('inspected', Number(g.dataset.id) === inspected));
    svg.querySelectorAll('.edge[data-a]').forEach((l) =>
      l.classList.toggle('edge-inspect', inspected != null && (Number(l.dataset.a) === inspected || Number(l.dataset.b) === inspected)));
  }

  const nodeOf = (e) => {
    const g = e.target.closest?.('.node');
    if (!g || g.getAttribute('aria-disabled') === 'true') return null;
    return Number(g.dataset.id);
  };

  // Pointer dragging (only when view.draggable). A drag that moves less than 6 units is a click.
  let dragging = null;
  function svgPoint(e) {
    const pt = svg.createSVGPoint();
    pt.x = e.clientX; pt.y = e.clientY;
    return pt.matrixTransform(svg.getScreenCTM().inverse());
  }
  svg.addEventListener('pointerdown', (e) => {
    if (!view.draggable || !drag) return;
    const id = nodeOf(e);
    if (id == null) return;
    const p = svgPoint(e);
    dragging = { id, start: p, moved: false };
    svg.setPointerCapture(e.pointerId);
  });
  svg.addEventListener('pointermove', (e) => {
    if (!dragging) return;
    const p = svgPoint(e);
    if (!dragging.moved && Math.hypot(p.x - dragging.start.x, p.y - dragging.start.y) < 6) return;
    dragging.moved = true;
    const x = Math.max(40, Math.min(960, p.x)), y = Math.max(40, Math.min(600, p.y));
    drag(dragging.id, x, y, false);
  });
  svg.addEventListener('pointerup', (e) => {
    if (!dragging) return;
    const d = dragging;
    dragging = null;
    if (d.moved) {
      const p = svgPoint(e);
      drag(d.id, Math.max(40, Math.min(960, p.x)), Math.max(40, Math.min(600, p.y)), true);
      svg.dataset.suppressClick = '1';
    }
  });

  svg.addEventListener('click', (e) => {
    if (svg.dataset.suppressClick) { delete svg.dataset.suppressClick; return; }
    const id = nodeOf(e);
    if (id != null) activate(id);
  });
  svg.addEventListener('keydown', (e) => {
    const id = nodeOf(e);
    if (id == null) return;
    if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); activate(id); return; }
    // Arrow keys move a node when dragging is on (keyboard alternative to the mouse).
    if (view.draggable && drag && e.key.startsWith('Arrow')) {
      e.preventDefault();
      const p = pos(id), s = e.shiftKey ? 60 : 20;
      const dx = e.key === 'ArrowLeft' ? -s : e.key === 'ArrowRight' ? s : 0;
      const dy = e.key === 'ArrowUp' ? -s : e.key === 'ArrowDown' ? s : 0;
      drag(id, Math.max(40, Math.min(960, p.x + dx)), Math.max(40, Math.min(600, p.y + dy)), true);
    }
  });
  const onHover = (e) => {
    const id = nodeOf(e);
    if (id != null && id !== inspected) { inspected = id; applyInspect(); inspect(id); }
  };
  svg.addEventListener('focusin', onHover);
  svg.addEventListener('mouseover', (e) => { if (!document.activeElement?.closest?.('.panel')) onHover(e); });

  return {
    render,
    curve,
    setEdges(e) { baseEdges = e; lastSig = ''; },
    onActivate(fn) { activate = fn; },
    onInspect(fn) { inspect = fn; },
    onDrag(fn) { drag = fn; },
    setInspect(id) { inspected = id; applyInspect(); },
    get inspected() { return inspected; },
  };
}
