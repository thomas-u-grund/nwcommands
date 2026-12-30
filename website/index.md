---
title: Home
nav_order: 1
description: "nwcommands: network analysis for Stata. Import, generate, describe, analyze and plot networks; fit statistical network models with the companion packages nwsaom (SAOM), nwergm (ERGM), nwdynam (DyNAM), nwrem (REM), nwalaam (ALAAM), nwlsm (latent space models) and nwsbm (stochastic block models)."
permalink: /
---

<div class="aur-hero is-globe">
  <iframe class="globe-frame" data-src="{{ '/assets/globe/flights.html?bare&rs=.39' | relative_url }}" title="Airline routes on a globe: drag to turn it"></iframe>
  <script>(function(){var f=document.currentScript.previousElementSibling,vw=document.documentElement.clientWidth,r=parseFloat(getComputedStyle(document.documentElement).fontSize),bw=Math.min(78*r,vw-3*r),m=(vw-bw)/2,wide=vw>=62*r;
  f.src=f.getAttribute('data-src')+'&cx='+(wide?(0.77*bw/(bw+m)).toFixed(3):'.77');})();</script>
  <div class="aur-hero-text">
    <h1 class="aur-title">Network analysis<br><em>for Stata.</em></h1>
    <p class="aur-lead">nwcommands adds network analysis to Stata. It imports and describes networks, draws them, and fits models such as ERGM and SAOM. Every command works from the command line, and most also have a dialog box. It is free software under the GPL-3.</p>
    <p class="aur-btns">
      <a class="btn btn-primary" href="{{ '/start/' | relative_url }}">Start here</a>
      <a class="btn" href="{{ '/start/what-is-a-network/' | relative_url }}">What is a network?</a>
      <a class="btn" href="{{ '/reference/' | relative_url }}">Command reference</a>
    </p>
    <pre class="hero2-install"><span>. net install nwcommands, from(https://nwcommands.org/net/) replace</span>
<span>. nwinstall, everything</span></pre>
    <p class="hero2-fast"><a href="{{ '/nwcommands/speed/' | relative_url }}">How fast? The model packages compared with R.</a></p>
  </div>
  <p class="globe-cap">Airline routes (OpenFlights, 2014), drawn with <code>nwglobe</code>. Drag to turn the globe. <a href="#globe-code">Stata code</a></p>
</div>
<script src="{{ '/assets/js/net.js' | relative_url }}"></script>

<p class="plainstats"><b>162</b> commands, <b>148</b> of them with a dialog box, and <b>7</b> model packages. The model packages run up to <b>382&times;</b> faster than their R references in the best case; the <a href="{{ '/nwcommands/speed/' | relative_url }}">comparison page</a> gives typical figures and the settings.</p>

<div class="startlist">
  <h2>Where to start</h2>
  <a href="{{ '/start/what-is-a-network/' | relative_url }}"><b>Learn the basics</b><span>What a network is, how nwcommands stores one, and how to install and plot.</span></a>
  <a href="{{ '/tutorials/03-importing-exporting/' | relative_url }}"><b>Load your data</b><span>Import an edge list, a matrix or survey answers.</span></a>
  <a href="{{ '/which-package/' | relative_url }}"><b>Fit a model</b><span>ERGM, SAOM, DyNAM, REM, ALAAM, latent space and block models.</span></a>
  <a href="{{ '/tutorials/25-collecting-networks/' | relative_url }}"><b>Collect data</b><span>Students or respondents enter ties on their phones.</span></a>
</div>

<div class="band-full"><div class="band-inner"><div class="story-section">
  <h2 id="see-it">A short walk through an analysis</h2>
  <p class="stage-sub">The animation shows five steps: import a network, draw it, describe it, test it against chance, and fit a model. It plays when you scroll to it and lasts 22 seconds.</p>
{% include story.html %}
  <p class="stage-btns"><a class="btn btn-primary" href="{{ '/start/' | relative_url }}">Start here</a> <a class="btn" href="{{ '/videos/' | relative_url }}">Video tutorials</a></p>
</div></div></div>

## Made with nwcommands

<div class="gallery">
  <figure class="g-wide"><img src="{{ '/assets/images/figure-styles/fs_flows_ribbons.png' | relative_url }}" alt="Ribbon diagram of moves between US states"><figcaption><code>nwplot flows, layout(chord, ribbons)</code>: who moves where, grouped by region.</figcaption></figure>
  <figure><img src="{{ '/assets/images/home/plot-clean.png' | relative_url }}" alt="Friendship network of 33 pupils, coloured by smoking, size by number of friends"><figcaption><code>layout(kk)</code>, colour: smoking, size: friends</figcaption></figure>
  <figure><a href="{{ '/start/' | relative_url }}"><img src="{{ '/assets/images/start/florentine.png' | relative_url }}" alt="Marriage ties among 16 Florentine families"></a><figcaption>Marriage ties among Florentine families</figcaption></figure>
  <figure><img src="{{ '/assets/images/home/large-network.jpg' | relative_url }}" alt="A network of 2,000 nodes in 12 communities, coloured by community, with semi-transparent ties"><figcaption><code>layout(stress)</code>, <code>edgeopacity(40)</code>: 2,000 nodes, colour: community</figcaption></figure>
  <figure><img src="{{ '/assets/images/whats-new/wn_hive.svg' | relative_url }}" alt="Hive plot"><figcaption><code>layout(hive)</code></figcaption></figure>
</div>

<div class="band-full"><div class="band-inner"><div class="stage">
  <h2 id="knotly">Collect network data in class or in a survey</h2>
  <p class="stage-sub">Participants open a link on their phone and pick the people they know, or draw ties. You watch the network form on your screen. The result loads straight into Stata with <a href="{{ '/nwknotly/' | relative_url }}">nwknotly</a>; the web tool is <a href="https://thomas-u-grund.github.io/knotly/">knotly</a>. There is nothing to install and no account to make.</p>
  <p class="stage-btns"><a class="btn btn-primary" href="{{ '/tutorials/25-collecting-networks/' | relative_url }}">The tutorial</a> <a class="btn" href="https://thomas-u-grund.github.io/knotly/">knotly website</a></p>
  <video class="frame" src="{{ '/assets/images/home/knotly-screen.mp4' | relative_url }}" poster="{{ '/assets/images/home/knotly-screen.jpg' | relative_url }}" width="1100" height="660" autoplay muted loop playsinline aria-label="A screen with a QR code; the network grows as people join"></video>
  <div class="steps3">
    <div><b>Set it up</b><span>Paste your list of names and write your own questions, or let people draw their personal networks.</span></div>
    <div><b>Show the code</b><span>Participants scan the QR code with their phones. There is nothing to install.</span></div>
    <div><b>See it grow</b><span>The network builds up on your screen. Save it for R, Stata, Gephi or a spreadsheet.</span></div>
  </div>
</div></div></div>

## The packages
{: #the-packages }

<div class="pkg-grid">
  <a class="pkg-card" href="{{ '/nwcommands/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwcommands.png' | relative_url }}" alt="nwcommands" width="228" height="50"></span>
    <span class="pkg-card-text">The core: import, describe, analyze and plot networks</span>
  </a>
  <a class="pkg-card" href="{{ '/nwergm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwergm.png' | relative_url }}" alt="nwergm" width="140" height="50"></span>
    <span class="pkg-card-text">Exponential random graph models (ERGM)</span>
    <span class="pkg-card-speed">3.5&times; as fast as ergm</span>
    <span class="pkg-card-cov">all terms of ergm, 161 of 171 with its extensions</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsaom/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsaom.png' | relative_url }}" alt="nwsaom" width="167" height="50"></span>
    <span class="pkg-card-text">Stochastic actor-oriented models (SAOM)</span>
    <span class="pkg-card-speed">3.9&times; as fast as RSiena</span>
    <span class="pkg-card-cov">97% of the effects of RSiena</span>
  </a>
  <a class="pkg-card" href="{{ '/nwdynam/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwdynam.png' | relative_url }}" alt="nwdynam" width="203" height="50"></span>
    <span class="pkg-card-text">Dynamic network actor models (DyNAM)</span>
    <span class="pkg-card-speed">114&times; as fast as goldfish</span>
    <span class="pkg-card-cov">all 23 effects of goldfish</span>
  </a>
  <a class="pkg-card" href="{{ '/nwrem/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwrem.png' | relative_url }}" alt="nwrem" width="129" height="50"></span>
    <span class="pkg-card-text">Relational event models (REM)</span>
    <span class="pkg-card-speed">382&times; as fast as relevent</span>
    <span class="pkg-card-cov">all 27 effects of relevent</span>
  </a>
  <a class="pkg-card" href="{{ '/nwalaam/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwalaam.png' | relative_url }}" alt="nwalaam" width="168" height="50"></span>
    <span class="pkg-card-text">Autologistic actor attribute models (ALAAM)</span>
    <span class="pkg-card-speed">45&times; as fast as ALAAMEE</span>
    <span class="pkg-card-cov">all 78 effects of ALAAMEE</span>
  </a>
  <a class="pkg-card" href="{{ '/nwlsm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwlsm.png' | relative_url }}" alt="nwlsm" width="127" height="50"></span>
    <span class="pkg-card-text">Latent space models</span>
    <span class="pkg-card-speed">4.7&times; as fast as latentnet</span>
    <span class="pkg-card-cov">all 4 families and 11 of 14 terms of latentnet</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsbm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsbm.png' | relative_url }}" alt="nwsbm" width="140" height="50"></span>
    <span class="pkg-card-text">Stochastic block models</span>
    <span class="pkg-card-speed">3.3&times; as fast as sbm</span>
    <span class="pkg-card-cov">the model configurations of sbm: multiplex, multipartite, node covariates</span>
  </a>
  <a class="pkg-card" href="{{ '/nwknotly/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwknotly.png' | relative_url }}" alt="nwknotly" width="166" height="50"></span>
    <span class="pkg-card-text">Collect a network live in the room or in a survey (companion tool)</span>
  </a>
</div>


<div class="band-full"><div class="band-inner"><div class="band">
  <h2 id="install">Two lines to get started</h2>
  <pre class="band-code"><span>. net install nwcommands, from(https://nwcommands.org/net/) replace</span>
<span>. nwinstall, everything</span></pre>
  <p>Needs Stata 17 or later; Stata BE is enough.</p>
  <p class="band-btns"><a class="btn btn-primary" href="{{ '/start/' | relative_url }}">Start here</a> <a class="btn" href="{{ '/start/what-is-a-network/' | relative_url }}">What is a network?</a></p>
  <p class="band-small">Speed and coverage are measured against the R packages on one Linux computer, one thread, with the default settings, as the median over our benchmark models. <a href="{{ '/nwcommands/speed/' | relative_url }}">Method, all results and limits</a>.</p>
</div></div></div>

## What's new

**Version 3.66 (30 December 2026).** More network analysis: centrality of groups, small-world and rich-club coefficients, more ways to find communities, link prediction with evaluation, and random networks with known communities (see [What's new](whats-new/)).

**Version 3.65 (29 December 2026).** `nwbackbone` has eleven new methods to reduce a valued network to its most important ties, from significance tests to the maximum spanning tree (see [What's new](whats-new/)).

**Version 3.64 (26 December 2026).** Time-window statistics (`nwtseries`), plots with bundled ties and the two-mode indices (`nw2level`) are faster, with the same results (see [What's new](whats-new/)).

**Version 3.62 (23 December 2026).** `nwglobe` draws a network whose nodes are places on Earth as a globe you can turn with the mouse, and can write a video of it (see [What's new](whats-new/)). The example network `airlines` has 700 airports and their routes.

**Version 3.61 (21 December 2026).** `nwcollapse` merges nodes into groups on large networks and `nwhomophily` is seven times faster (see [What's new](whats-new/)).

**Version 3.60 (20 December 2026).** Betweenness, closeness and distances use several processors (Stata/MP), and random walks and random networks work on much larger networks (see [What's new](whats-new/)).

**Version 3.58 (16 December 2026).** `nwedit` changes a network in a window, `nwegomerge` merges ego networks, and with the companion package [`nwknotly`](tutorials/25-collecting-networks/) a group builds a network together on their phones (see the [knotly website](https://thomas-u-grund.github.io/knotly/): Stata, R and a web version).

<p style="display:flex;gap:1rem;align-items:center;margin:1.2rem 0">
<a href="https://thomas-u-grund.github.io/knotly/"><img src="{{ '/assets/images/knotly-icon.png' | relative_url }}" alt="knotly logo" width="60" height="60"></a>
<span><b><a href="https://thomas-u-grund.github.io/knotly/">knotly</a>: collect networks in the room or in your survey.</b> People scan a QR code and answer on their phones, and the network grows on your screen. It comes with Stata (<code>nwknotly</code>), an R package and a web version that needs no software. <a href="https://thomas-u-grund.github.io/knotly/">Go to the knotly website &rarr;</a></span>
</p>

**Version 3.57 (15 December 2026).** Draw a network instead of typing it in. `nwdraw` opens a drawing window: click to add people, drag from one to another to add a tie, give the ties kinds and colours, and press *Send to Stata*. You get a network and node variables for the positions, ready for `nwplot`. Tick the map box to draw an interview network map with rings and sectors around "you". You can also save the drawing as a JPEG or EPS picture. See [`nwdraw`](reference/nwdraw).

<div class="home-figs">
  <figure>
    <a href="{{ '/reference/nwdraw/' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_nwdraw.png' | relative_url }}" alt="The nwdraw window: a network map with rings and sectors around you, and the panel for kinds of ties on the right"></a>
    <figcaption>An interview network map with rings and sectors (<code>nwdraw, map</code>)</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwdraw/' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_nwdraw_plain.png' | relative_url }}" alt="The nwdraw window: a drawn network with nine people, node colours and shapes, and two kinds of ties"></a>
    <figcaption>A plain drawing with two kinds of ties (<code>nwdraw</code>)</figcaption>
  </figure>
</div>

**Version 3.56 (13 December 2026).** Earlier additions to the core:

- **Degree centralization of valued networks:** from the tie values or from the numbers of ties (`nwdegree, centralization()`).
- **Node borders:** a ring around every node whose colour and width show two more variables (`nwplot, bordercolor() borderwidth()`).
- **Semi-transparent ties:** dense networks become readable (`nwplot, edgeopacity()`, [tutorial 6](tutorials/06-visualization/)).

<div class="home-figs">
  <figure>
    <a href="{{ '/tutorials/06-visualization/' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_ribbons.png' | relative_url }}" alt="Ribbon diagram of flows between groups"></a>
    <figcaption>A ribbon diagram of flows (<code>layout(chord, ribbons)</code>)</figcaption>
  </figure>
  <figure>
    <a href="{{ '/tutorials/06-visualization/' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_blocks.png' | relative_url }}" alt="Network coloured by group next to its sociomatrix in block colours"></a>
    <figcaption>A network and its block-coloured sociomatrix (<code>nwplotmatrix, blockcolor()</code>)</figcaption>
  </figure>
</div>

More in the other packages and elsewhere:

- **Models:** valued and temporal ERGMs, Bayesian relational event models, SAOMs with relational history effects, DyNAMs for interaction groups, multipartite block models, additive and multiplicative effects models, and more: see [What's new](whats-new/).
- **Videos:** [short video tutorials](videos/), from installation to testing hypotheses, and on the statistical models.
- **Workshops:** two workshops are planned for Sunbelt 2027 in Montreal. To organize one elsewhere, get in touch: see [Teaching and workshops](teaching/).
- **For readers of the book:** [do-files and an exercise bank](book/).

[All new features](whats-new/) · [News](news/) · [Release notes](releases/)

<div class="globe-note" id="globe-code">
  <p>The globe at the top of this page is drawn with <a href="{{ '/reference/nwglobe' | relative_url }}"><code>nwglobe</code></a>, which takes a network whose nodes have a latitude and a longitude and writes one web page that turns with the mouse. The network <code>airlines</code> comes with nwcommands: the 700 busiest airports of 2014 and the routes between them, from <a href="https://openflights.org/data">OpenFlights</a> (Open Database License).</p>
<pre>. nwwebuse airlines, nwclear
. nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55) title("Airline routes, 2014")</pre>
</div>
