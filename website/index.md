---
title: Home
nav_order: 1
description: "nwcommands: network analysis for Stata. Import, generate, describe, analyze and plot networks; fit statistical network models with the companion packages nwsaom (SAOM), nwergm (ERGM), nwdynam (DyNAM), nwrem (REM), nwalaam (ALAAM), nwlsm (latent space models) and nwsbm (stochastic block models)."
permalink: /
---

<div class="aur-hero">
  <div class="aur-blob a1" data-depth="-.10"></div><div class="aur-blob a2" data-depth=".08"></div><div class="aur-blob a3" data-depth=".16"></div>
  <canvas id="aur-canvas" aria-hidden="true"></canvas>
  <div class="aur-hero-text">
    <h1 class="aur-title">Networks,<br><em>in Stata.</em></h1>
    <p class="aur-lead">Fast network analysis: import, generate, describe, analyze and plot networks, and fit statistical network models, from the command line or from dialog boxes.</p>
    <p class="aur-btns">
      <a class="btn btn-primary" href="{{ '/start/' | relative_url }}">Start here</a>
      <a class="btn" href="{{ '/start/what-is-a-network/' | relative_url }}">What is a network?</a>
      <a class="btn" href="{{ '/reference/' | relative_url }}">Command reference</a>
    </p>
    <pre class="hero2-install"><span>. net install nwcommands, from(https://nwcommands.org/net/) replace</span>
<span>. nwinstall, everything</span></pre>
    <p class="hero2-fast"><a href="{{ '/nwcommands/speed/' | relative_url }}">How fast? The model packages compared with R &rarr;</a></p>
  </div>
</div>
<script src="{{ '/assets/js/net.js' | relative_url }}"></script>
<script>NWNet(document.getElementById('aur-canvas'),{dark:false,parallax:1.2,n:80,edge:.9});</script>

<div class="aur-stats">
  <div><b>161</b><span>commands</span></div>
  <div><b>148</b><span>dialog boxes</span></div>
  <div><b>7</b><span>model packages</span></div>
  <div><b>up to 382&times;</b><span>faster than the R reference</span></div>
</div>

<div class="paths">
  <a class="rv" href="{{ '/start/what-is-a-network/' | relative_url }}"><b>New to networks?</b><span>What a network is and how nwcommands stores it, then install and plot.</span></a>
  <a class="rv" href="{{ '/tutorials/03-importing-exporting/' | relative_url }}"><b>I have data</b><span>Import an edge list, a matrix or a survey.</span></a>
  <a class="rv" href="{{ '/which-package/' | relative_url }}"><b>I need a model</b><span>ERGM, SAOM, DyNAM, REM, ALAAM, latent space or block model?</span></a>
  <a class="rv" href="{{ '/tutorials/25-collecting-networks/' | relative_url }}"><b>I want to collect data</b><span>Let a class or a survey build the network on their phones.</span></a>
</div>

## Made with nwcommands

<div class="gallery">
  <figure class="g-wide"><img src="{{ '/assets/images/figure-styles/fs_flows_ribbons.png' | relative_url }}" alt="Ribbon diagram of moves between US states"><figcaption><code>nwplot flows, layout(chord, ribbons)</code>: who moves where, grouped by region.</figcaption></figure>
  <figure><img src="{{ '/assets/images/home/plot-kk.png' | relative_url }}" alt="Friendship network of 50 pupils in a Kamada-Kawai layout, coloured by smoking"><figcaption><code>layout(kk)</code>, colour: smoking, size: popularity</figcaption></figure>
  <figure><img src="{{ '/assets/images/home/plot-stress.png' | relative_url }}" alt="The same network in a stress layout, coloured by sport"><figcaption><code>layout(stress)</code>, colour: sport</figcaption></figure>
  <figure><a href="{{ '/start/' | relative_url }}"><img src="{{ '/assets/images/start/florentine.png' | relative_url }}" alt="Marriage ties among 16 Florentine families"></a><figcaption>Marriage ties among Florentine families</figcaption></figure>
  <figure><a href="{{ '/tutorials/06-visualization/' | relative_url }}"><img src="{{ '/tutorials/06-visualization/interactive_pictograms.png' | relative_url }}" alt="Interactive plot of an advice network with pictograms for men and women"></a><figcaption>An interactive plot with pictograms (<code>nwplot, interactive</code>)</figcaption></figure>
  <figure class="g-half"><img src="{{ '/assets/images/whats-new/wn_chord.svg' | relative_url }}" alt="Chord diagram"><figcaption><code>layout(chord)</code></figcaption></figure>
  <figure class="g-half"><img src="{{ '/assets/images/whats-new/wn_hive.svg' | relative_url }}" alt="Hive plot"><figcaption><code>layout(hive)</code></figcaption></figure>
</div>

<div class="stage">
  <p class="feature-kicker">Collect data</p>
  <h2 id="knotly">Watch a network appear in the room.</h2>
  <p class="stage-sub">With <a href="{{ '/nwknotly/' | relative_url }}">nwknotly</a> and the <a href="https://thomas-u-grund.github.io/knotly/">knotly</a> web tool, people pick names or draw ties on their phones, and the network grows on your screen. When you are done, it is in Stata. Free, no app and no account.</p>
  <p class="stage-btns"><a class="btn btn-primary" href="{{ '/tutorials/25-collecting-networks/' | relative_url }}">The tutorial</a> <a class="btn" href="https://thomas-u-grund.github.io/knotly/">knotly website</a></p>
  <video class="frame" src="{{ '/assets/images/home/knotly-screen.mp4' | relative_url }}" poster="{{ '/assets/images/home/knotly-screen.jpg' | relative_url }}" width="1100" height="660" autoplay muted loop playsinline aria-label="A screen with a QR code; the network grows as people join"></video>
  <div class="steps3">
    <div><b>Set it up</b><span>Paste your list of names and write your own questions, or let people draw their personal networks.</span></div>
    <div><b>Show the code</b><span>Participants scan the QR code with their phones. There is nothing to install.</span></div>
    <div><b>See it grow</b><span>The network builds up on your screen. Save it for R, Stata, Gephi or a spreadsheet.</span></div>
  </div>
</div>

<div class="feature feature-flip">
  <div class="feature-text">
    <p class="feature-kicker">In 22 seconds</p>
    <h2 id="see-it">A short look at nwcommands.</h2>
    <p>The free package for network analysis in Stata: import, plot, analyze and model, in one suite. For a longer introduction, <a href="{{ '/videos/' | relative_url }}">the video tutorials</a> go through the commands one by one.</p>
    <p><a class="btn btn-primary" href="{{ '/start/' | relative_url }}">Start here</a> <a class="btn" href="{{ '/videos/' | relative_url }}">All videos</a></p>
  </div>
  <div class="feature-media">
{% include video.html key="trailer" %}
  </div>
</div>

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


<div class="band">
  <h2 id="install">Two lines to get started</h2>
  <pre class="band-code"><span>. net install nwcommands, from(https://nwcommands.org/net/) replace</span>
<span>. nwinstall, everything</span></pre>
  <p>Needs Stata 17 or later; Stata BE is enough.</p>
  <p class="band-btns"><a class="btn btn-primary" href="{{ '/start/' | relative_url }}">Start here</a> <a class="btn" href="{{ '/start/what-is-a-network/' | relative_url }}">What is a network?</a></p>
  <p class="band-small">Speed and coverage are measured against the R packages on one Linux computer, one thread, with the default settings, as the median over our benchmark models. <a href="{{ '/nwcommands/speed/' | relative_url }}">Method, all results and limits</a>.</p>
</div>

## What's new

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

