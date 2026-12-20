/* nwcommands site: small enhancements. Without JavaScript the pages work; the left menu then shows every section.
   - copy buttons on code blocks (copies only the Stata commands of a session)
   - wide screens: the search box moves into the top bar; the left menu shows only the current section
   - "On this page" list at the right
   - slow depth movement of elements with data-depth (home page), unless the visitor prefers reduced motion */
(function () {
  var main = document.querySelector('.main-content'); if (!main) return;
  var body = document.body, wide = window.matchMedia('(min-width: 50rem)').matches;

  function nwCmds(txt) {
    var lines = txt.replace(/\n$/, '').split('\n'), out = [], any = false, inCmd = false;
    lines.forEach(function (l) {
      if (/^\.( |$)/.test(l)) { any = true; inCmd = true; out.push(l.replace(/^\. ?/, '')); }
      else if (inCmd && /^> /.test(l)) { out.push(l.replace(/^> /, '')); }
      else { inCmd = false; }
    });
    return any ? out.join('\n') : txt;
  }
  var COPY = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15V5a2 2 0 0 1 2-2h10"/></svg>';
  var DONE = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 13l4 4L19 7"/></svg>';
  document.querySelectorAll('div.highlighter-rouge, pre.hero2-install, pre.band-code').forEach(function (b) {
    var btn = document.createElement('button'); btn.type = 'button'; btn.className = 'copy-btn'; btn.innerHTML = COPY;
    btn.title = 'Copy to clipboard'; btn.setAttribute('aria-label', 'Copy code to clipboard');
    btn.onclick = function () {
      var t = nwCmds((b.querySelector('pre') || b).innerText);
      if (navigator.clipboard) navigator.clipboard.writeText(t);
      btn.innerHTML = DONE; btn.classList.add('done');
      setTimeout(function () { btn.innerHTML = COPY; btn.classList.remove('done'); }, 1200);
    };
    b.appendChild(btn);
  });

  if (wide) {
    var bar = document.querySelector('.nwtop');
    var search = document.querySelector('.search');
    if (bar && search) bar.insertBefore(search, bar.querySelector('.nwlinks'));
    var more = bar && bar.querySelector('details.nwmore');
    document.addEventListener('click', function (e) { if (more && !more.contains(e.target)) more.removeAttribute('open'); });

    var nav = document.querySelector('#site-nav > ul.nav-list');
    var tops = nav ? [].slice.call(nav.children) : [];
    var sec = body.getAttribute('data-section') || '', activeTop = null;
    tops.forEach(function (li) { var a = li.querySelector(':scope > a'); if (a && a.textContent.trim() === sec) activeTop = li; });
    var sub = activeTop ? activeTop.querySelector(':scope > ul.nav-list') : null;
    if (sub) {
      tops.forEach(function (li) { if (li !== activeTop) li.classList.add('nw-hide'); });
      var a0 = activeTop.querySelector(':scope > a'), h = document.createElement('a');
      h.className = 'nw-sec-title'; h.href = a0.href; h.textContent = a0.textContent.trim();
      nav.parentNode.insertBefore(h, nav);
      activeTop.classList.add('nw-open');
      [].slice.call(activeTop.children).forEach(function (c) { if (c.matches('a.nav-list-link,button.nav-list-expander')) c.style.display = 'none'; });
      sub.style.display = 'block';
    } else { body.classList.add('nw-nosidebar'); }
  }


  /* Festive extra: from 1 December to 6 January a Santa hat sits on the home page title and a sled now and then crosses
     the top of the page. ?xmas=1 shows it any time, ?xmas=0 switches it off. Not shown with reduced motion (the hat stays). */
  (function () {
    var q = location.search.match(/[?&]xmas=(\d)/), d = new Date(), m = d.getMonth(), day = d.getDate();
    var season = m === 11 || (m === 0 && day <= 6);
    if (q ? q[1] !== '1' : !season) return;
    var title = document.querySelector('.aur-title');
    if (!title) return;
    var hat = document.createElement('span'); hat.className = 'xhat'; hat.setAttribute('aria-hidden', 'true');
    hat.innerHTML = '<svg viewBox="0 0 100 80"><path d="M10 66 C14 28 40 8 76 14 C70 22 72 30 82 40 C88 48 90 58 92 66 Z" fill="#d7263d"/><path d="M76 14 C84 20 92 22 98 20 C94 30 90 32 82 40 C72 30 70 22 76 14Z" fill="#b81c31"/><rect x="4" y="60" width="94" height="17" rx="8.5" fill="#fff"/><circle cx="90" cy="19" r="9" fill="#fff"/></svg>';
    title.appendChild(hat);
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    var hero = document.querySelector('.aur-hero'); if (!hero) return;
    var sled = document.createElement('div'); sled.className = 'xsled'; sled.setAttribute('aria-hidden', 'true');
    sled.innerHTML = '<svg viewBox="0 -14 380 154"><path d="M136 58 C190 52 230 62 276 70" stroke="#7a4b22" stroke-width="1.6" fill="none"/><g><path d="M260 86 L226 112 M268 90 L240 122" stroke="#7a4b22" stroke-width="5" stroke-linecap="round" fill="none"/><path d="M300 88 L330 108 M308 86 L346 100" stroke="#7a4b22" stroke-width="5" stroke-linecap="round" fill="none"/><path d="M226 112 l-6 2 M240 122 l-6 2 M330 108 l5 3 M346 100 l6 2" stroke="#3b2411" stroke-width="5" stroke-linecap="round"/><ellipse cx="282" cy="76" rx="36" ry="17" fill="#9a6a38"/><path d="M248 70 C242 64 240 60 244 56" stroke="#9a6a38" stroke-width="6" stroke-linecap="round" fill="none"/><path d="M306 64 C316 54 322 46 328 40" stroke="#9a6a38" stroke-width="11" stroke-linecap="round" fill="none"/><ellipse cx="338" cy="38" rx="14" ry="9" fill="#9a6a38" transform="rotate(-20 338 38)"/><circle cx="350" cy="41" r="4.2" fill="#d7263d"/><circle cx="335" cy="33" r="1.8" fill="#222"/><path d="M326 28 L322 12 M322 12 L314 8 M322 12 L324 3 M330 27 L336 12 M336 12 L344 9 M336 12 L335 3" stroke="#6e4720" stroke-width="2.6" stroke-linecap="round" fill="none"/><path d="M254 84 C262 92 296 94 312 82" stroke="#e8c99a" stroke-width="5" stroke-linecap="round" fill="none" opacity=".55"/></g><path d="M10 124 C8 114 22 112 34 112 L196 112 C212 112 220 104 216 94" stroke="#c99a1d" stroke-width="5" stroke-linecap="round" fill="none"/><path d="M40 112 L40 104 M110 112 L110 104 M184 112 L184 104" stroke="#c99a1d" stroke-width="4" stroke-linecap="round"/><path d="M22 104 L22 70 C22 62 28 58 36 58 L150 58 C162 58 168 66 176 78 C184 92 198 98 212 98 L212 104 Z" fill="#d7263d"/><path d="M22 96 L212 96" stroke="#f2c14e" stroke-width="3.5"/><path d="M30 58 C20 40 30 22 56 20 C84 20 94 38 86 58 Z" fill="#0f7a5e"/><path d="M44 24 C52 18 66 18 74 24" stroke="#f2c14e" stroke-width="4" fill="none" stroke-linecap="round"/><circle cx="60" cy="40" r="6" fill="#e29204"/><rect x="46" y="31" width="9" height="9" fill="#7f15f3" transform="rotate(-12 50 35)"/><path d="M100 66 C98 50 110 42 128 44 C144 44 152 52 152 66 Z" fill="#d7263d"/><path d="M100 66 C98 50 110 42 128 44 C124 50 122 58 124 66Z" fill="#b81c31" opacity=".55"/><path d="M100 60 L152 60" stroke="#222" stroke-width="4.5"/><rect x="118" y="57" width="10" height="7" rx="1" fill="#f2c14e"/><rect x="120" y="59" width="6" height="3" fill="#222"/><path d="M142 50 C154 50 162 56 170 62" stroke="#d7263d" stroke-width="10" stroke-linecap="round" fill="none"/><circle cx="173" cy="63" r="5.6" fill="#222"/><path d="M114 24 C112 4 128 -8 144 -1 C150 2 152 12 152 24 Z" fill="#d7263d"/><path d="M144 -1 C150 2 152 12 152 24 L142 24 C146 14 146 4 144 -1Z" fill="#b81c31" opacity=".6"/><path d="M118 2 C104 -8 88 -2 84 16 C96 6 108 12 114 26Z" fill="#d7263d"/><circle cx="84" cy="17" r="7" fill="#fff"/><circle cx="82" cy="15" r="2.4" fill="#e8e8f2"/><ellipse cx="131" cy="34" rx="16" ry="14" fill="#f6d3b0"/><ellipse cx="141" cy="39" rx="5.5" ry="4" fill="#f09a8c" opacity=".55"/><path d="M123 22 C126 18 136 18 144 22" stroke="#e2b88f" stroke-width="1" fill="none" opacity=".7"/><rect x="109" y="18" width="46" height="11" rx="5.5" fill="#fff"/><circle cx="116" cy="23" r="3" fill="#ececf6"/><circle cx="128" cy="26" r="3" fill="#ececf6"/><circle cx="141" cy="23" r="3" fill="#ececf6"/><circle cx="150" cy="26" r="2.6" fill="#ececf6"/><path d="M137 30 C139 27 143 27 145 30" stroke="#fff" stroke-width="3.2" stroke-linecap="round" fill="none"/><ellipse cx="141" cy="33" rx="2" ry="2.4" fill="#2a2230"/><circle cx="141.7" cy="32.2" r=".7" fill="#fff"/><circle cx="148" cy="37" r="4.2" fill="#f0968a"/><circle cx="147" cy="35.8" r="1.2" fill="#fbc5bb"/><path d="M114 28 C108 32 108 42 114 46 C118 42 118 34 114 28Z" fill="#fff"/><path d="M114 40 C108 52 112 68 132 72 C148 70 156 56 150 42 C146 48 138 50 132 48 C124 48 118 46 114 40Z" fill="#fff"/><path d="M120 52 C124 60 128 64 134 66 M130 52 C132 58 136 62 142 62 M140 54 C142 58 146 60 150 58" stroke="#d9d9ea" stroke-width="1.6" fill="none" stroke-linecap="round"/><path d="M146 41 C152 38 160 40 160 45 C154 44 150 46 146 45Z" fill="#fff"/><path d="M146 42 C140 38 131 40 130 45 C136 44 141 46 146 45Z" fill="#fff"/><path d="M148 44 C153 43 157 44 160 45" stroke="#d9d9ea" stroke-width="1.2" fill="none"/></svg>';
    hero.appendChild(sled);
    function fly() {
      sled.style.top = (6 + Math.random() * 18).toFixed(0) + '%';
      sled.classList.remove('go'); void sled.offsetWidth; sled.classList.add('go');
    }
    setTimeout(fly, (q && q[1] === "1") ? 1500 : 4000);
    if (window.nwNet && window.nwNet.tree) {
      var grow = function () { window.nwNet.tree(true); setTimeout(function () { window.nwNet.tree(false); }, 7000); };
      setTimeout(grow, (q && q[1] === "1") ? 9000 : 15000); setInterval(grow, 45000);
    }
    setInterval(fly, 26000 + Math.random() * 12000);
  })();

  var items = [].slice.call(document.querySelectorAll('[data-depth]'));
  if (items.length && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
    var mx = 0, my = 0;
    var up = function () { items.forEach(function (e) { var d = parseFloat(e.dataset.depth); e.style.transform = 'translate3d(' + (mx * d * 420).toFixed(1) + 'px,' + ((my * d * 300) + scrollY * d * -1.6).toFixed(1) + 'px,0)'; }); };
    addEventListener('pointermove', function (e) { mx = e.clientX / innerWidth - .5; my = e.clientY / innerHeight - .5; up(); });
    addEventListener('scroll', up, { passive: true });
  }

  var hs = [].slice.call(main.querySelectorAll('h2[id],h3[id]')).filter(function (h) { return h.textContent.trim() && !h.classList.contains('no_toc'); });
  if (hs.length < 3) return;
  var rail = document.createElement('aside'); rail.className = 'otp'; rail.setAttribute('aria-label', 'On this page');
  rail.innerHTML = '<h4>On this page</h4><ul></ul>'; var ul = rail.querySelector('ul'), links = [];
  hs.forEach(function (h) { var li = document.createElement('li'), a = document.createElement('a'); a.href = '#' + h.id; a.textContent = h.textContent.replace(/^#\s*/, ''); if (h.tagName === 'H3') a.className = 'h3'; li.appendChild(a); ul.appendChild(li); links.push([a, h]); });
  document.body.appendChild(rail);
  function place() { var r = main.getBoundingClientRect(), left = r.right + 28; if (window.innerWidth - left >= 190 && !body.classList.contains('nw-nosidebar')) { rail.style.display = 'block'; rail.style.left = left + 'px'; } else { rail.style.display = 'none'; } }
  function spy() { var y = window.scrollY + 110, cur = links[0]; links.forEach(function (p) { if (p[1].offsetTop <= y) cur = p; }); links.forEach(function (p) { p[0].classList.toggle('on', p === cur); }); }
  place(); spy(); addEventListener('resize', place); addEventListener('scroll', spy, { passive: true });
})();
