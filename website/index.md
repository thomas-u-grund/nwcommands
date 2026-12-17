---
title: Home
nav_order: 1
description: "nwcommands: network analysis for Stata. Import, generate, describe, analyze and plot networks; fit statistical network models with the companion packages nwsaom (SAOM), nwergm (ERGM), nwdynam (DyNAM), nwrem (REM), nwalaam (ALAAM), nwlsm (latent space models) and nwsbm (stochastic block models)."
permalink: /
---

<h1><img src="{{ '/assets/images/nwcommands-logo.png' | relative_url }}" alt="nwcommands" width="480"></h1>

Fast network analysis in Stata: import, generate, describe, analyze and plot networks, and fit statistical
network models, from the Stata command line or from dialog boxes.
{: .fs-6 .fw-300 }

[How fast? The model packages compared with R](nwcommands/speed/)
{: .fs-3 }

[Start here](start/){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Tutorials](tutorials/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Command reference](reference/){: .btn .fs-5 .mb-4 .mb-md-0 }

<div class="home-figs">
  <figure>
    <a href="{{ '/start/' | relative_url }}"><img src="{{ '/assets/images/start/florentine.png' | relative_url }}" alt="Plot of the marriage ties among 16 Florentine families"></a>
    <figcaption>Marriage ties among Florentine families, drawn with <code>nwplot</code></figcaption>
  </figure>
  <figure>
    <a href="{{ '/tutorials/06-visualization/' | relative_url }}"><img src="{{ '/tutorials/06-visualization/interactive_pictograms.png' | relative_url }}" alt="Interactive plot of an advice network with pictograms for men and women"></a>
    <figcaption>An interactive plot with pictograms (<code>nwplot, interactive</code>)</figcaption>
  </figure>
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
    <span class="pkg-card-speed">3.5&times; as fast as ergm*</span>
    <span class="pkg-card-cov">all terms of ergm, 161 of 171 with its extensions&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsaom/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsaom.png' | relative_url }}" alt="nwsaom" width="167" height="50"></span>
    <span class="pkg-card-text">Stochastic actor-oriented models (SAOM)</span>
    <span class="pkg-card-speed">3.9&times; as fast as RSiena*</span>
    <span class="pkg-card-cov">97% of the effects of RSiena&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwdynam/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwdynam.png' | relative_url }}" alt="nwdynam" width="203" height="50"></span>
    <span class="pkg-card-text">Dynamic network actor models (DyNAM)</span>
    <span class="pkg-card-speed">114&times; as fast as goldfish*</span>
    <span class="pkg-card-cov">all 23 effects of goldfish&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwrem/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwrem.png' | relative_url }}" alt="nwrem" width="129" height="50"></span>
    <span class="pkg-card-text">Relational event models (REM)</span>
    <span class="pkg-card-speed">382&times; as fast as relevent*&Dagger;</span>
    <span class="pkg-card-cov">all 27 effects of relevent&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwalaam/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwalaam.png' | relative_url }}" alt="nwalaam" width="168" height="50"></span>
    <span class="pkg-card-text">Autologistic actor attribute models (ALAAM)</span>
    <span class="pkg-card-speed">45&times; as fast as ALAAMEE*&Dagger;</span>
    <span class="pkg-card-cov">all 78 effects of ALAAMEE&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwlsm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwlsm.png' | relative_url }}" alt="nwlsm" width="127" height="50"></span>
    <span class="pkg-card-text">Latent space models</span>
    <span class="pkg-card-speed">4.7&times; as fast as latentnet*</span>
    <span class="pkg-card-cov">all 4 families and 11 of 14 terms of latentnet&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsbm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsbm.png' | relative_url }}" alt="nwsbm" width="140" height="50"></span>
    <span class="pkg-card-text">Stochastic block models</span>
    <span class="pkg-card-speed">3.3&times; as fast as sbm*&dagger;</span>
    <span class="pkg-card-cov">the model configurations of sbm: multiplex, multipartite, node covariates&sect;</span>
  </a>
</div>


## Install

```stata
. net install nwcommands, from(https://nwcommands.org/net/) replace
. nwinstall, everything
```

Needs Stata 17 or later; Stata BE is enough. New here? [Start here](start/) takes you from installation to your
first network, then to your own data.

{% include video.html key="trailer" %}

\* Median over our benchmark models: one Linux computer, one thread, default settings, 26 November 2026 (goldfish: its compiled engine).
&dagger; R with its reference linear algebra library; with Intel's MKL, tried on one network, R was faster.
&Dagger; Measured on 2 December 2026 with later releases. REM: median over the 24 of 30 cells in which relevent finished. ALAAM: against ALAAMEE, a Python program.
&sect; Coverage counts what the R package documents. nwsaom: 1,163 of the 1,201 effects of RSiena 1.6.6. nwergm: all 139 terms of ergm 4.12.0 (Curve with linear maps only and altkstar with an estimated decay for MPLE only are partial), and 161 of the 171 terms of ergm, ergm.multi 0.3.0, tergm 4.2.2 and ergm.count 4.1.3 (all of ergm.multi and ergm.count, five of the 15 of tergm); missing are ten edge-age terms of tergm. nwrem: all 27 effects of relevent. nwdynam: all 23 effects of goldfish 1.6.12 and all 32 combinations of effect and sub-model of its interaction-group model (some arguments are not available). nwalaam: all 78 change statistics of ALAAMEE 2.4.4. nwlsm: all 4 distribution families and all 14 model terms of latentnet 2.12.0, all 32 dyad-independent terms of ergm, all 13 models of amen 1.4.5. nwsbm: the model configurations of sbm 1.0.0 (simple, bipartite, multiplex, multipartite, with node covariates, dynamic), with the limits named in the manual. The package pages list what is missing. The programs do not always do the same amount of work: [method, all results and limits](nwcommands/speed/).
{: .fs-2 }
