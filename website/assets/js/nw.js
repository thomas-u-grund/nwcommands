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
    sled.innerHTML = '<svg viewBox="-130 -14 940 190"><defs><symbol id="dr" viewBox="0 -14 140 110" overflow="visible"><path d="M34 56 L14 76 L6 72 M42 58 L26 84 L18 82" stroke="#b9792f" stroke-width="7" stroke-linecap="round" stroke-linejoin="round" fill="none"/><path d="M84 58 L112 70 L122 64 M78 60 L104 84 L114 80" stroke="#b9792f" stroke-width="7" stroke-linecap="round" stroke-linejoin="round" fill="none"/><path d="M6 72 l-4 2 M18 82 l-4 2 M122 64 l4 -2 M114 80 l5 -1" stroke="#3b2411" stroke-width="7" stroke-linecap="round"/><path d="M28 44 C20 40 18 34 22 30 C26 34 30 38 34 42Z" fill="#e8c99a"/><ellipse cx="60" cy="50" rx="35" ry="16" fill="#d29547"/><ellipse cx="62" cy="58" rx="26" ry="7" fill="#f0d4a2" opacity=".55"/><path d="M42 36 C54 28 72 28 82 38 L80 52 C68 44 54 44 42 52Z" fill="#d7263d"/><path d="M44 44 C56 38 70 38 80 44" stroke="#f2c14e" stroke-width="2" fill="none" stroke-dasharray="3 3"/><path d="M84 44 C94 40 100 32 106 24" stroke="#d29547" stroke-width="13" stroke-linecap="round" fill="none"/><path d="M92 40 L98 32" stroke="#d7263d" stroke-width="5" stroke-linecap="round"/><circle cx="95" cy="42" r="3.4" fill="#f2c14e"/><ellipse cx="114" cy="21" rx="14" ry="8.5" fill="#d29547" transform="rotate(-16 114 21)"/><ellipse cx="124" cy="23" rx="4.6" ry="3.4" fill="#3b2411" transform="rotate(-16 124 23)"/><circle cx="113" cy="17" r="2" fill="#2a1a0c"/><circle cx="113.6" cy="16.4" r=".7" fill="#fff"/><path d="M104 14 C98 8 96 6 98 2 C102 6 106 10 108 14Z" fill="#b9792f"/><path d="M108 12 L102 -4 M102 -4 L93 -8 M102 -4 L103 -13 M115 12 L122 -3 M122 -3 L131 -5 M122 -3 L121 -12" stroke="#5a3715" stroke-width="2.8" stroke-linecap="round" fill="none"/></symbol></defs><circle cx="-117.1" cy="59.7" r="0.6" fill="#f5b400" opacity="0.15"/><circle cx="-114.2" cy="58.7" r="0.7" fill="#b794f6" opacity="0.17"/><circle cx="-104.5" cy="85.4" r="1.0" fill="#7ad8d7" opacity="0.20"/><circle cx="-106.4" cy="76.2" r="0.7" fill="#f5b400" opacity="0.22"/><circle cx="-103.2" cy="61.0" r="0.7" fill="#b794f6" opacity="0.24"/><circle cx="-93.6" cy="87.3" r="1.2" fill="#7ad8d7" opacity="0.27"/><circle cx="-91.0" cy="64.8" r="0.8" fill="#f5b400" opacity="0.29"/><circle cx="-88.8" cy="84.4" r="1.4" fill="#b794f6" opacity="0.31"/><circle cx="-83.2" cy="61.5" r="1.2" fill="#7ad8d7" opacity="0.34"/><circle cx="-81.2" cy="76.9" r="0.8" fill="#f5b400" opacity="0.36"/><circle cx="-79.2" cy="62.2" r="1.7" fill="#b794f6" opacity="0.39"/><circle cx="-72.5" cy="79.0" r="1.0" fill="#7ad8d7" opacity="0.41"/><circle cx="-68.5" cy="80.2" r="1.8" fill="#f5b400" opacity="0.43"/><circle cx="-65.4" cy="78.2" r="1.3" fill="#b794f6" opacity="0.46"/><circle cx="-63.8" cy="75.7" r="1.0" fill="#7ad8d7" opacity="0.48"/><circle cx="-62.6" cy="89.8" r="0.8" fill="#f5b400" opacity="0.50"/><circle cx="-61.0" cy="83.3" r="1.2" fill="#b794f6" opacity="0.53"/><circle cx="-53.5" cy="78.1" r="1.3" fill="#7ad8d7" opacity="0.55"/><circle cx="-46.2" cy="68.4" r="1.5" fill="#f5b400" opacity="0.57"/><circle cx="-49.0" cy="84.5" r="1.3" fill="#b794f6" opacity="0.60"/><circle cx="-44.2" cy="88.9" r="1.4" fill="#7ad8d7" opacity="0.62"/><circle cx="-38.9" cy="94.9" r="1.1" fill="#f5b400" opacity="0.64"/><circle cx="-39.3" cy="70.8" r="2.3" fill="#b794f6" opacity="0.67"/><circle cx="-31.3" cy="71.4" r="1.6" fill="#7ad8d7" opacity="0.69"/><circle cx="-31.2" cy="79.7" r="1.1" fill="#f5b400" opacity="0.71"/><circle cx="-23.4" cy="95.8" r="2.9" fill="#b794f6" opacity="0.74"/><circle cx="-19.5" cy="98.4" r="1.1" fill="#7ad8d7" opacity="0.76"/><circle cx="-19.5" cy="98.9" r="2.6" fill="#f5b400" opacity="0.79"/><circle cx="-14.9" cy="98.4" r="2.4" fill="#b794f6" opacity="0.81"/><circle cx="-8.1" cy="75.3" r="1.5" fill="#7ad8d7" opacity="0.83"/><circle cx="-7.4" cy="69.9" r="2.0" fill="#f5b400" opacity="0.86"/><circle cx="0.3" cy="77.2" r="1.2" fill="#b794f6" opacity="0.88"/><circle cx="-3.4" cy="71.7" r="3.0" fill="#7ad8d7" opacity="0.90"/><circle cx="2.7" cy="76.4" r="1.5" fill="#f5b400" opacity="0.93"/><path d="M-40 51 l1.6 4.4 4.4 1.6 -4.4 1.6 -1.6 4.4 -1.6 -4.4 -4.4 -1.6 4.4 -1.6z" fill="#f5b400" opacity=".7"/><path d="M-78 79 l1.6 4.4 4.4 1.6 -4.4 1.6 -1.6 4.4 -1.6 -4.4 -4.4 -1.6 4.4 -1.6z" fill="#f5b400" opacity=".7"/><path d="M-8 39 l1.6 4.4 4.4 1.6 -4.4 1.6 -1.6 4.4 -1.6 -4.4 -4.4 -1.6 4.4 -1.6z" fill="#f5b400" opacity=".7"/><path d="M173 63 C235 89 298 106 352 105" stroke="#8a2b2b" stroke-width="1.5" fill="none"/><path d="M173 63 C299 89 425 87 534 73" stroke="#8a2b2b" stroke-width="1.5" fill="none"/><path d="M173 63 C363 89 553 100 716 95" stroke="#8a2b2b" stroke-width="1.5" fill="none"/><use href="#dr" x="0" y="0" width="140" height="110" transform="translate(262 56) scale(0.95) rotate(-4 60 50)"/><use href="#dr" x="0" y="0" width="140" height="110" transform="translate(444 34) scale(0.95) rotate(-2 60 50)"/><use href="#dr" x="0" y="0" width="140" height="110" transform="translate(626 50) scale(0.95) rotate(-6 60 50)"/><!-- sled --><path d="M10 124 C8 114 22 112 34 112 L196 112 C212 112 220 104 216 94" stroke="#c99a1d" stroke-width="5" stroke-linecap="round" fill="none"/><path d="M40 112 L40 104 M110 112 L110 104 M184 112 L184 104" stroke="#c99a1d" stroke-width="4" stroke-linecap="round"/><path d="M22 104 L22 70 C22 62 28 58 36 58 L150 58 C162 58 168 66 176 78 C184 92 198 98 212 98 L212 104 Z" fill="#d7263d"/><path d="M22 96 L212 96" stroke="#f2c14e" stroke-width="3.5"/><!-- sack --><path d="M30 58 C20 40 30 22 56 20 C84 20 94 38 86 58 Z" fill="#0f7a5e"/><path d="M44 24 C52 18 66 18 74 24" stroke="#f2c14e" stroke-width="4" fill="none" stroke-linecap="round"/><circle cx="60" cy="40" r="6" fill="#e29204"/><rect x="46" y="31" width="9" height="9" fill="#7f15f3" transform="rotate(-12 50 35)"/><!-- santa --><path d="M100 66 C98 50 110 42 128 44 C144 44 152 52 152 66 Z" fill="#d7263d"/><path d="M100 66 C98 50 110 42 128 44 C124 50 122 58 124 66Z" fill="#b81c31" opacity=".55"/><path d="M100 60 L152 60" stroke="#222" stroke-width="4.5"/><rect x="118" y="57" width="10" height="7" rx="1" fill="#f2c14e"/><rect x="120" y="59" width="6" height="3" fill="#222"/><path d="M142 50 C154 50 162 56 170 62" stroke="#d7263d" stroke-width="10" stroke-linecap="round" fill="none"/><circle cx="173" cy="63" r="5.6" fill="#222"/><!-- hat --><path d="M114 24 C112 4 128 -8 144 -1 C150 2 152 12 152 24 Z" fill="#d7263d"/><path d="M144 -1 C150 2 152 12 152 24 L142 24 C146 14 146 4 144 -1Z" fill="#b81c31" opacity=".6"/><path d="M118 2 C104 -8 88 -2 84 16 C96 6 108 12 114 26Z" fill="#d7263d"/><circle cx="84" cy="17" r="7" fill="#fff"/><circle cx="82" cy="15" r="2.4" fill="#e8e8f2"/><!-- face --><ellipse cx="131" cy="34" rx="16" ry="14" fill="#f6d3b0"/><ellipse cx="141" cy="39" rx="5.5" ry="4" fill="#f09a8c" opacity=".55"/><path d="M123 22 C126 18 136 18 144 22" stroke="#e2b88f" stroke-width="1" fill="none" opacity=".7"/><!-- fur brim --><rect x="109" y="18" width="46" height="11" rx="5.5" fill="#fff"/><circle cx="116" cy="23" r="3" fill="#ececf6"/><circle cx="128" cy="26" r="3" fill="#ececf6"/><circle cx="141" cy="23" r="3" fill="#ececf6"/><circle cx="150" cy="26" r="2.6" fill="#ececf6"/><!-- eye, brow, nose --><path d="M137 30 C139 27 143 27 145 30" stroke="#fff" stroke-width="3.2" stroke-linecap="round" fill="none"/><ellipse cx="141" cy="33" rx="2" ry="2.4" fill="#2a2230"/><circle cx="141.7" cy="32.2" r=".7" fill="#fff"/><circle cx="148" cy="37" r="4.2" fill="#f0968a"/><circle cx="147" cy="35.8" r="1.2" fill="#fbc5bb"/><!-- hair at the ear, moustache, beard --><path d="M114 28 C108 32 108 42 114 46 C118 42 118 34 114 28Z" fill="#fff"/><path d="M114 40 C108 52 112 68 132 72 C148 70 156 56 150 42 C146 48 138 50 132 48 C124 48 118 46 114 40Z" fill="#fff"/><path d="M120 52 C124 60 128 64 134 66 M130 52 C132 58 136 62 142 62 M140 54 C142 58 146 60 150 58" stroke="#d9d9ea" stroke-width="1.6" fill="none" stroke-linecap="round"/><path d="M146 41 C152 38 160 40 160 45 C154 44 150 46 146 45Z" fill="#fff"/><path d="M146 42 C140 38 131 40 130 45 C136 44 141 46 146 45Z" fill="#fff"/><path d="M148 44 C153 43 157 44 160 45" stroke="#d9d9ea" stroke-width="1.2" fill="none"/></svg>';
    hero.appendChild(sled);
    function fly() {
      // from the bottom left, low across the page, then climbing to the upper right, with a few wiggles
      var W = innerWidth, Hh = hero.getBoundingClientRect().height, w = sled.getBoundingClientRect().width, n = 90, kf = [], i;
      var rise = Hh * (0.55 + Math.random() * 0.2), amp = 10 + Math.random() * 8, waves = 4 + Math.random() * 2, ph = Math.random() * 6.28;
      function pos(t) {
        var c = Math.max(0, (t - 0.38) / 0.62), base = -rise * c * c * (3 - 2 * c);
        return [-w - 20 + t * (W + 2 * w + 40), base + Math.sin(t * waves * 6.283 + ph) * amp * (0.35 + 0.65 * Math.sin(t * 3.14159))];
      }
      for (i = 0; i <= n; i++) {
        var t = i / n, p = pos(t), q = pos(Math.min(1, t + 0.01)), a = Math.atan2(q[1] - p[1], q[0] - p[0]) * 57.3;
        kf.push({ transform: 'translate(' + p[0].toFixed(1) + 'px,' + p[1].toFixed(1) + 'px) rotate(' + (a * 0.8).toFixed(1) + 'deg)', opacity: (t < 0.04 ? t / 0.04 : t > 0.96 ? (1 - t) / 0.04 : 1), offset: t });
      }
      sled.animate(kf, { duration: 13000, easing: 'linear', fill: 'none' });
    }
    setTimeout(fly, (q && q[1] === "1") ? 1500 : 4000);
    if (window.nwNet && window.nwNet.tree) {
      // the page opens with the tree, which then dissolves into the network; later it grows again now and then
      var grow = function () { window.nwNet.tree(true); setTimeout(function () { window.nwNet.tree(false); }, 7000); };
      if (window.nwNet.treeStart) { window.nwNet.treeStart(); setTimeout(function () { window.nwNet.tree(false); }, 5500); }
      setInterval(grow, 50000);
    }
  })();


  /* the 22-second animation (home page): starts when it is scrolled into view, pauses when it leaves, can be replayed */
  [].slice.call(document.querySelectorAll('.story')).forEach(function (st) {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) { st.classList.add('static'); return; }
    var dur = parseInt(st.getAttribute('data-dur'), 10) || 22200, timer = 0, left = dur, since = 0;
    function fin() { st.classList.add('done'); }
    function start() { st.classList.remove('play', 'done', 'paused'); void st.offsetWidth; st.classList.add('play'); clearTimeout(timer); left = dur; since = Date.now(); timer = setTimeout(fin, left); }
    function pause() { if (st.classList.contains('play') && !st.classList.contains('done') && !st.classList.contains('paused')) { st.classList.add('paused'); clearTimeout(timer); left -= Date.now() - since; } }
    function resume() { if (st.classList.contains('paused')) { st.classList.remove('paused'); since = Date.now(); timer = setTimeout(fin, left); } }
    var btn = st.querySelector('.story-replay'); if (btn) btn.onclick = start;
    if (!('IntersectionObserver' in window)) { start(); return; }
    new IntersectionObserver(function (es) {
      es.forEach(function (e) {
        if (e.isIntersecting) { if (!st.classList.contains('play')) start(); else resume(); }
        else if (st.classList.contains('done')) { st.classList.remove('play', 'done'); }
        else pause();
      });
    }, { threshold: 0.55 }).observe(st);
  });

  var items = [].slice.call(document.querySelectorAll('[data-depth]'));
  if (items.length && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
    var mx = 0, my = 0;
    var up = function () { items.forEach(function (e) { var d = parseFloat(e.dataset.depth); e.style.transform = 'translate3d(' + (mx * d * 420).toFixed(1) + 'px,' + ((my * d * 300) + scrollY * d * -1.6).toFixed(1) + 'px,0)'; }); };
    addEventListener('pointermove', function (e) { mx = e.clientX / innerWidth - .5; my = e.clientY / innerHeight - .5; up(); });
    addEventListener('scroll', up, { passive: true });
  }

  var hs = [].slice.call(main.querySelectorAll('h2[id],h3[id]')).filter(function (h) { return h.textContent.trim() && !h.classList.contains('no_toc'); });
  if (hs.length < 3 || body.classList.contains('nw-norail')) return;
  var rail = document.createElement('aside'); rail.className = 'otp'; rail.setAttribute('aria-label', 'On this page');
  rail.innerHTML = '<h4>On this page</h4><ul></ul>'; var ul = rail.querySelector('ul'), links = [];
  hs.forEach(function (h) { var li = document.createElement('li'), a = document.createElement('a'); a.href = '#' + h.id; a.textContent = h.textContent.replace(/^#\s*/, ''); if (h.tagName === 'H3') a.className = 'h3'; li.appendChild(a); ul.appendChild(li); links.push([a, h]); });
  document.body.appendChild(rail);
  function place() { var r = main.getBoundingClientRect(), left = r.right + 28; if (window.innerWidth - left >= 190 && !body.classList.contains('nw-nosidebar')) { rail.style.display = 'block'; rail.style.left = left + 'px'; } else { rail.style.display = 'none'; } }
  function spy() { var y = window.scrollY + 110, cur = links[0]; links.forEach(function (p) { if (p[1].offsetTop <= y) cur = p; }); links.forEach(function (p) { p[0].classList.toggle('on', p === cur); }); }
  place(); spy(); addEventListener('resize', place); addEventListener('scroll', spy, { passive: true });
})();
