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


  /* Festive extra: from 1 December to 6 January the network on the home page grows into a Christmas tree.
     ?xmas=1 shows it any time, ?xmas=0 switches it off. Not shown with reduced motion. */
  (function () {
    var q = location.search.match(/[?&]xmas=(\d)/), d = new Date(), m = d.getMonth(), day = d.getDate();
    var season = m === 11 || (m === 0 && day <= 6);
    if (q ? q[1] !== '1' : !season) return;
    if (!document.querySelector('.aur-title')) return;
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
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
