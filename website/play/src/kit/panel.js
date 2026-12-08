// HTML building blocks for the exercise panel. Every function returns a string.
// Interactive elements carry data-action (handled by app.js) and a stable data-key
// (so keyboard focus survives a re-render).
import { TUTORIALS, tutorialUrl } from './catalogue.js';

export const esc = (s) => String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

/** "A", "A and B", "A, B and C" (already-escaped strings in, string out). */
export function list(items) {
  const n = items.map(String);
  if (n.length <= 1) return n.join('');
  return `${n.slice(0, -1).join(', ')} and ${n.at(-1)}`;
}
export const plural = (n, one, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;

/** The opening card: number, title, story, and the question in bold. */
export function brief({ title, text = '', goal = '' }) {
  return `<div class="card brief"><h2 tabindex="-1">${title}</h2>${text}${goal ? `<p class="goal">${goal}</p>` : ''}</div>`;
}

export function card(inner, cls = '') {
  return `<div class="card ${cls}">${inner}</div>`;
}

export function button(label, action, { arg, key, primary = false, disabled = false, pressed, cls = '' } = {}) {
  return `<button class="${[primary && 'primary', cls].filter(Boolean).join(' ')}" data-action="${action}"${arg != null ? ` data-arg="${esc(arg)}"` : ''} data-key="${esc(key ?? `${action}${arg != null ? `-${arg}` : ''}`)}"${disabled ? ' disabled' : ''}${pressed != null ? ` aria-pressed="${pressed}"` : ''}>${label}</button>`;
}

/**
 * A prediction as radio buttons. options: [[value, label], …]. The app calls the action
 * with { value } when one is chosen.
 */
export function choice({ legend, name, options, value, action, disabled = false }) {
  return `<fieldset${disabled ? ' disabled' : ''}><legend>${legend}</legend>${options.map(([v, t]) =>
    `<label class="opt"><input type="radio" name="${name}" value="${esc(v)}" data-action="${action}" data-key="${name}-${esc(v)}" ${String(value) === String(v) ? 'checked' : ''}> <span>${t}</span></label>`).join('')}</fieldset>`;
}

/** A number guess. The app calls the action with { value } on every input. */
export function numberGuess({ label, min, max, value, action, key = 'guess' }) {
  return `<label class="predict">${label}<input type="number" min="${min}" max="${max}" inputmode="numeric" data-action="${action}" data-key="${key}" value="${value ?? ''}" placeholder="${min}–${max}"></label>`;
}

/** A slider. The app calls the action with { value } (a number) on every input. */
export function slider({ label, min, max, step = 1, value, action, key = 'slider', unit = '' }) {
  return `<label class="slider">${label} <output>${esc(value)}${unit}</output>
    <input type="range" min="${min}" max="${max}" step="${step}" value="${value}" data-action="${action}" data-key="${key}" data-unit="${esc(unit)}" aria-valuetext="${esc(value)}${unit}"></label>`;
}

/** Segmented single choice (like a toggle group). */
export function segmented({ label, options, value, action }) {
  return `<div class="seg" role="radiogroup" aria-label="${esc(label)}"><span>${label}</span>${options.map(([v, t]) =>
    `<button role="radio" aria-checked="${String(value) === String(v)}" data-action="${action}" data-arg="${esc(v)}" data-key="${action}-${esc(v)}">${t}</button>`).join('')}</div>`;
}

/** Outcome box. ok: true (green), false (red), null (neutral). */
export function result(html, ok = null) {
  return `<div class="result ${ok === true ? 'ok' : ok === false ? 'miss' : 'neutral'}">${html}</div>`;
}

/** "You guessed X; it is Y." */
export function guessLine(guess, actual, fmt = (x) => x) {
  if (guess == null || guess === '') return '';
  return `<p class="pred">You guessed <strong>${esc(fmt(guess))}</strong>; ${String(guess) === String(actual) ? 'spot on.' : `it is <strong>${esc(fmt(actual))}</strong>.`}</p>`;
}

/** The step where the idea gets its name. terms: [{ term, text }]. */
export function nameIt(heading, intro, terms = []) {
  return `<div class="card explain"><h3>${heading}</h3>${intro}${terms.length ? `<dl class="defs">${terms.map((t) => `<dt>${t.term}</dt><dd>${t.text}</dd>`).join('')}</dl>` : ''}</div>`;
}

/** A link to a tutorial (and section). */
export function tutorialLink(n, anchor = '', text = '') {
  const t = TUTORIALS[n];
  return `<a href="${tutorialUrl(n, anchor)}" target="_blank" rel="noopener">${text || `Tutorial ${n}: ${esc(t.title)}`}</a>`;
}

/** Step-through control for anything with numbered steps (rounds, draws, ...). */
export function stepper({ step, last, action = 'step', label = 'Step', playing = false, play = true }) {
  const dots = last <= 12 ? `<div class="dots" role="group" aria-label="${label}s">${Array.from({ length: last + 1 }, (_, i) =>
    `<button class="dot ${i === step ? 'on' : ''}" data-action="${action}" data-arg="${i}" data-key="${action}-dot-${i}" aria-label="${label} ${i}" aria-current="${i === step ? 'step' : 'false'}">${i}</button>`).join('')}</div>` : `<span class="small">${label} ${step} of ${last}</span>`;
  return `<div class="stepper"><div class="stepper-row">
    <button data-action="${action}" data-arg="${Math.max(0, step - 1)}" data-key="${action}-prev" ${step === 0 ? 'disabled' : ''}>◀ Back</button>
    ${dots}
    <button data-action="${action}" data-arg="${Math.min(last, step + 1)}" data-key="${action}-next" ${step === last ? 'disabled' : ''}>Next ▶</button>
    ${play ? `<button data-action="${action}-play" data-key="${action}-play">${playing ? 'Pause' : step === last ? 'Replay' : 'Play'}</button>` : ''}
  </div></div>`;
}

/**
 * The closing card: the same idea in Stata.
 *  slug:      the exercise; files are served from data/
 *  files:     [{ name, desc }]   downloads (the do-file last)
 *  doFile:    name of the do-file to run
 *  code:      the key commands, shown as an excerpt
 *  log:       the Stata output text (string), null when there is none, undefined while loading
 *  browser:   optional HTML (a table of the values the browser computed), labelled as such
 *  followUp:  HTML: a classroom follow-up question
 *  tutorials: [{ n, anchor?, text? , note? }]
 */
export function stataCard({ files, doFile, code, log, browser = '', followUp = '', tutorials = [] }) {
  const logHtml = log === undefined ? '<p class="muted small">Loading the Stata output…</p>'
    : log === null ? '<p class="muted small">No Stata output is included with this build.</p>'
      : `<details><summary>Stata output (produced by Stata running <code>${esc(doFile)}</code>)</summary><pre class="log">${esc(log)}</pre></details>`;
  return `<section class="card stata" aria-labelledby="stata-h"><h3 id="stata-h">In Stata</h3>
    <p>The same network and the same idea with <a href="https://nwcommands.org/" target="_blank" rel="noopener">nwcommands</a>. Download the files into one folder and run <code>do ${esc(doFile)}</code>.</p>
    <ul class="downloads">${files.map((f) => `<li><a href="data/${esc(f.name)}" download>${esc(f.name)}</a> <span class="muted">${f.desc}</span></li>`).join('')}</ul>
    ${code ? `<details><summary>The key commands</summary><pre class="code">${esc(code)}</pre></details>` : ''}
    ${browser ? `<details><summary>Values computed in the browser (for comparison)</summary>${browser}</details>` : ''}
    ${logHtml}
    ${followUp ? `<h4>Classroom follow-up</h4>${followUp}` : ''}
    ${tutorials.length ? `<h4>Read on</h4><ul>${tutorials.map((t) => `<li>${tutorialLink(t.n, t.anchor, t.text)}${t.note ? ` <span class="muted small">${t.note}</span>` : ''}</li>`).join('')}</ul>` : ''}
  </section>`;
}

/** A simple table. head: [..], rows: [[..]], caption optional. Cells are HTML. */
export function table(head, rows, caption = '') {
  return `<table>${caption ? `<caption>${caption}</caption>` : ''}<thead><tr>${head.map((h) => `<th scope="col">${h}</th>`).join('')}</tr></thead><tbody>${rows.map((r) => `<tr>${r.map((c, i) => (i === 0 ? `<th scope="row">${c}</th>` : `<td>${c}</td>`)).join('')}</tr>`).join('')}</tbody></table>`;
}
