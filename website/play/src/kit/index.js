// The index page: one card per exercise, in tutorial order.
import { EXERCISES, PACKAGE_EXERCISES, PACKAGES, TUTORIALS, tutorialUrl } from './catalogue.js';
import { esc } from './panel.js';

const ul = document.getElementById('exercises');
ul.innerHTML = EXERCISES.map((e) => `
  <li class="ex-card">
    <h3><a href="${e.slug}/">${esc(e.title)}</a></h3>
    <p class="q">${esc(e.question)}</p>
    <p class="idea">${esc(e.idea)}</p>
    <p class="tut">Then read: ${e.tutorials.map((n) => `<a href="${tutorialUrl(n)}"><span class="tnum">${n}</span> ${esc(TUTORIALS[n].title)}</a>`).join(' · ')}</p>
  </li>`).join('');

// The model packages: listed once their exercise exists (its folder has logic.js; a dev server answers any folder with a page).
const pk = document.getElementById('package-exercises');
if (pk) {
  Promise.all(PACKAGE_EXERCISES.map((e) => fetch(`${e.slug}/logic.js`, { method: 'HEAD' }).then((r) => (r.ok ? e : null)).catch(() => null)))
    .then((built) => {
      const list = built.filter(Boolean);
      if (!list.length) { pk.closest('section').hidden = true; return; }
      pk.innerHTML = list.map((e) => `
  <li class="ex-card">
    <h3><a href="${e.slug}/">${esc(e.title)}</a></h3>
    <p class="q">${esc(e.question)}</p>
    <p class="idea">${esc(e.idea)}</p>
    <p class="tut">Package: <a href="https://nwcommands.org/${e.package}/"><span class="tnum">${esc(e.package)}</span> ${esc(PACKAGES[e.package].title)}</a> · <a href="${e.readUrl}">first tutorial</a></p>
  </li>`).join('');
    });
}
