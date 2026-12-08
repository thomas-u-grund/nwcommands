// The exercise loop: state in, board view and panel HTML out, actions back to state.
//
//   createExercise({
//     slug,                       // folder name, must be in catalogue.js
//     board: { nodes, edges, directed, groups, title },
//     legend: [{ html }],         // optional items for the legend under the board
//     init: () => state,
//     phase: (state) => 0..5,     // Question, Guess, Try, See, Name it, In Stata
//     view: (state, ui) => boardView,      // see board.js
//     panel: (state, ui) => html,          // see panel.js
//     onNode: (state, id, ui) => next,     // click/Enter on a node
//     actions: { name: (state, { arg, value, el }, ui) => next },
//     inspector: (state, id, ui) => html,  // optional card for the hovered/focused node
//   });
//
// `next` is either a new state, or { state, say, focus } where `say` is read out by
// screen readers and `focus` is a data-key (or 'heading') to move focus to.
// `ui` is a scratch object for view-only things (open details, timers); it is not reset.
// ui.text(url) returns the text of a file (undefined while loading, null if missing).
// ui.play(action, from, last, ms) steps an action through from..last on a timer.
import { exerciseBySlug, tutorialUrl, TUTORIALS, PACKAGES } from './catalogue.js';
import { createBoard } from './board.js';
import { esc } from './panel.js';

export const PHASES = ['Question', 'Guess', 'Try', 'See', 'Name it', 'In Stata'];
export const reducedMotion = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;

export function createExercise(spec) {
  const ex = exerciseBySlug.get(spec.slug);
  if (!ex) throw new Error(`Unknown exercise ${spec.slug}: add it to src/kit/catalogue.js`);
  document.title = `${ex.title} · Try it first · nwcommands`;
  // A package exercise takes the package colour for the top line and the brief, as its section does on nwcommands.org.
  if (ex.package && PACKAGES[ex.package]?.logo) document.documentElement.style.setProperty('--pkg', PACKAGES[ex.package].logo);

  const root = document.getElementById('app');
  const main = ex.tutorials?.[0];
  const goesWith = main ? `<a href="${tutorialUrl(main)}" target="_blank" rel="noopener">Tutorial ${main}: ${esc(TUTORIALS[main].title)}</a>`
    : `<a href="${ex.readUrl}" target="_blank" rel="noopener">${esc(ex.readTitle)}</a>`;
  root.innerHTML = `
  <a class="skip" href="#panel">Skip to the exercise panel</a>
  <header class="topbar">
    <div class="brand">
      <span class="pin" aria-hidden="true"></span>
      <h1>${esc(ex.title)}</h1>
      <span class="sub">Try it first · goes with ${goesWith}</span>
    </div>
    <nav aria-label="Steps"><ol id="progress" class="progress"></ol></nav>
    <span class="top-actions"><a class="btnlink" href="../">All exercises</a><button data-action="__restart" data-key="__restart">Start again</button></span>
  </header>
  <main class="layout">
    <section class="board" aria-label="Network board">
      <svg id="graph" viewBox="${spec.board.viewBox ?? '0 0 1000 640'}" focusable="false" tabindex="-1" role="group" aria-label="${esc(spec.board.title ?? 'Network')}: press Tab to move between nodes and Enter to choose"></svg>
      <ul class="legend" aria-label="Legend">${(spec.legend ?? []).map((l) => `<li>${l.html}</li>`).join('')}</ul>
      ${spec.legendNote ? `<p class="legend-note">${spec.legendNote}</p>` : ''}
      <div id="below"></div>
    </section>
    <aside id="panel" class="panel" tabindex="-1" aria-label="Exercise panel"></aside>
  </main>
  <div id="live" class="sr-only" aria-live="polite" aria-atomic="true"></div>`;

  const svg = document.getElementById('graph');
  const panelEl = document.getElementById('panel');
  const below = document.getElementById('below');
  const live = document.getElementById('live');
  const progress = document.getElementById('progress');
  const board = createBoard(svg, spec.board);

  let state = spec.init();
  const texts = new Map();
  const ui = {
    inspect: null,
    timer: null,
    text(url) {
      if (!texts.has(url)) {
        texts.set(url, undefined);
        fetch(url).then((r) => (r.ok ? r.text() : null)).catch(() => null).then((t) => { texts.set(url, t); render(); });
      }
      return texts.get(url);
    },
    play(action, from, last, ms = 1100) {
      if (ui.timer) { stop(); render(); return; }
      let i = from >= last ? 0 : from;
      dispatch(action, { arg: String(i) });
      ui.timer = setInterval(() => {
        i += 1;
        if (i > last) { stop(); render(); return; }
        dispatch(action, { arg: String(i) }, { keepTimer: true });
        if (i >= last) { stop(); render(); }
      }, reducedMotion() ? Math.max(ms, 1600) : ms);
      render();
    },
    get playing() { return ui.timer != null; },
  };
  function stop() { if (ui.timer) { clearInterval(ui.timer); ui.timer = null; } }

  function announce(text) {
    if (!text) return;
    live.textContent = '';
    setTimeout(() => { live.textContent = String(text).replace(/<[^>]+>/g, ''); }, 30);
  }

  function renderProgress() {
    const ph = spec.phase ? spec.phase(state) : 0;
    progress.innerHTML = PHASES.map((t, i) => `<li class="${i === ph ? 'cur' : i < ph ? 'done' : ''}"><span ${i === ph ? 'aria-current="step"' : ''}>${t}</span></li>`).join('');
  }

  let focusKey = null;
  function render() {
    const active = document.activeElement;
    if (active && active !== document.body && panelEl.contains(active)) focusKey = active.dataset?.key ?? (active.id ? `#${active.id}` : null);
    renderProgress();
    board.render(spec.view(state, ui));
    const insp = ui.inspect != null && spec.inspector ? spec.inspector(state, ui.inspect, ui) : '';
    panelEl.innerHTML = spec.panel(state, ui) + (spec.inspector ? `<div class="inspect-slot">${insp || '<div class="card inspect muted"><p>Hover over, tap or <kbd>Tab</kbd> to a node to see its ties.</p></div>'}</div>` : '');
    below.innerHTML = spec.below ? spec.below(state, ui) : '';
    if (focusKey) {
      const el = focusKey.startsWith('#') ? document.getElementById(focusKey.slice(1))
        : panelEl.querySelector(`[data-key="${CSS.escape(focusKey)}"]`) ?? below.querySelector(`[data-key="${CSS.escape(focusKey)}"]`);
      if (el && focusKey.startsWith('#') && !el.hasAttribute('tabindex')) el.setAttribute('tabindex', '-1');
      if (el && !el.disabled && el !== document.activeElement) el.focus({ preventScroll: true });
      else if ((!el || el.disabled) && (document.activeElement === document.body || !document.activeElement)) {
        (panelEl.querySelector('[data-key$="-play"]') || panelEl.querySelector('h2[tabindex]'))?.focus({ preventScroll: true });
      }
    }
  }

  function apply(next, { keepTimer = false } = {}) {
    // An action that returns undefined changed nothing (for example it started a timer).
    if (!keepTimer && next !== undefined) stop();
    if (next && typeof next === 'object' && 'state' in next && Object.keys(next).every((k) => ['state', 'say', 'focus'].includes(k))) {
      state = next.state;
      if (next.focus === 'heading' || next.focus?.startsWith('#')) focusKey = null;
      else if (next.focus) focusKey = next.focus;
      render();
      if (next.focus === 'heading') { panelEl.scrollTop = 0; panelEl.querySelector('h2[tabindex], h3[tabindex]')?.focus({ preventScroll: true }); }
      else if (next.focus?.startsWith('#')) {
        const el = document.getElementById(next.focus.slice(1));
        if (el) {
          if (!el.hasAttribute('tabindex')) el.setAttribute('tabindex', '-1');
          el.focus({ preventScroll: true });
          // Scroll inside the panel when it scrolls on its own (wide screens), else the page.
          if (panelEl.scrollHeight > panelEl.clientHeight + 4 && panelEl.contains(el)) {
            panelEl.scrollTop += el.getBoundingClientRect().top - panelEl.getBoundingClientRect().top - 8;
          } else el.scrollIntoView({ block: 'start' });
        }
      } else if (next.focus) document.querySelector(`[data-key="${CSS.escape(next.focus)}"]`)?.focus({ preventScroll: true });
      announce(next.say);
    } else {
      if (next !== undefined) state = next;
      render();
    }
  }

  function dispatch(action, payload, opts) {
    if (action === '__restart') {
      ui.inspect = null;
      board.setInspect(null);
      return apply({ state: spec.init(), say: 'Started again.', focus: 'heading' });
    }
    const fn = spec.actions?.[action];
    if (!fn) { console.warn('No action', action); return; }
    apply(fn(state, payload, ui), opts);
  }

  board.onActivate((id) => {
    ui.inspect = id;
    if (spec.onNode) apply(spec.onNode(state, id, ui));
  });
  board.onInspect((id) => {
    ui.inspect = id;
    const slot = panelEl.querySelector('.inspect-slot');
    if (slot && spec.inspector) slot.innerHTML = spec.inspector(state, id, ui) || '';
  });
  if (spec.onDrag) board.onDrag((id, x, y, done) => apply(spec.onDrag(state, id, x, y, done, ui)));

  document.addEventListener('click', (e) => {
    const el = e.target.closest('[data-action]');
    if (!el || el.disabled || el.tagName === 'INPUT' || el.closest('svg')) return;
    dispatch(el.dataset.action, { arg: el.dataset.arg ?? null, el });
  });
  const onInput = (e) => {
    const el = e.target;
    if (!el.dataset?.action || el.tagName !== 'INPUT') return;
    if (el.type === 'radio' && e.type !== 'change') return;
    if (el.type === 'number' && e.type === 'change') return;
    const value = el.type === 'range' ? Number(el.value) : el.type === 'checkbox' ? el.checked : el.value;
    const fn = spec.actions?.[el.dataset.action];
    if (!fn) return;
    const next = fn(state, { value, el }, ui);
    // Typing a number or dragging a slider must not rebuild the input under the cursor.
    if (el.type === 'number') { state = next?.state ?? next; renderProgress(); return; }
    if (el.type === 'range' && e.type === 'input') {
      state = next?.state ?? next;
      const out = el.closest('label')?.querySelector('output');
      if (out) out.textContent = `${value}${el.dataset.unit ?? ''}`;
      el.setAttribute('aria-valuetext', `${value}${el.dataset.unit ?? ''}`);
      board.render(spec.view(state, ui));
      renderProgress();
      return;
    }
    focusKey = el.dataset.key;
    apply(next);
  };
  document.addEventListener('input', onInput);
  document.addEventListener('change', onInput);

  // For checks in the browser console.
  window.__exercise = { get state() { return state; }, dispatch, set: (s) => apply(s), ui };
  render();
  return { dispatch, get state() { return state; } };
}
