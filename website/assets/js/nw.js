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
    sled.innerHTML = '<svg viewBox="0 0 330 110"><g fill="none" stroke-linecap="round" stroke-linejoin="round"><path d="M6 72 L60 66 M44 52 L74 60" stroke="#8a5a2b" stroke-width="3"/><path d="M60 66 L98 62 M98 62 L132 58" stroke="#8a5a2b" stroke-width="3"/></g>'
      + '<g><ellipse cx="38" cy="60" rx="21" ry="13" fill="#8a5a2b"/><circle cx="60" cy="48" r="9" fill="#8a5a2b"/><path d="M62 40 L56 28 M66 40 L72 28 M56 28 L52 24 M72 28 L77 24" stroke="#6e4720" stroke-width="2.4" fill="none" stroke-linecap="round"/><circle cx="69" cy="49" r="3" fill="#d7263d"/><path d="M26 71 L24 86 M48 71 L50 86" stroke="#6e4720" stroke-width="3" stroke-linecap="round"/></g>'
      + '<path d="M82 70 L100 64 L116 68" stroke="#e29204" stroke-width="1.6" fill="none"/>'
      + '<path d="M120 52 C120 80 150 86 190 86 L292 86 C304 86 308 76 302 70 C294 80 280 78 270 74 L270 52 Z" fill="#d7263d"/><path d="M108 90 L316 90 C324 90 326 80 318 78" stroke="#8a5a2b" stroke-width="4" fill="none" stroke-linecap="round"/><path d="M130 86 L130 92 M200 86 L200 92 M280 86 L280 92" stroke="#8a5a2b" stroke-width="3"/>'
      + '<ellipse cx="232" cy="50" rx="32" ry="16" fill="#00836f"/><path d="M214 40 C220 32 232 30 242 34" stroke="#fff" stroke-width="2" fill="none" opacity=".5"/>'
      + '<circle cx="168" cy="44" r="12" fill="#f6d3b0"/><path d="M156 42 C158 28 174 26 180 40 C176 36 164 36 156 42Z" fill="#fff"/><path d="M156 42 C154 28 168 22 182 28 L190 22 C190 32 186 38 180 40 C176 34 162 34 156 42Z" fill="#d7263d"/><circle cx="191" cy="21" r="4" fill="#fff"/><path d="M158 50 C160 60 176 60 178 50 C172 54 164 54 158 50Z" fill="#fff"/><path d="M148 62 C148 52 156 50 168 56 C180 50 190 52 192 62 L194 86 L146 86Z" fill="#d7263d"/><path d="M146 80 L194 80" stroke="#222" stroke-width="4"/></svg>';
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
