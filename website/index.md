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

**Version 3.52 (8 December 2026).** The latest additions to the core:

- **Temporal networks:** statistics of a temporal network in a series of time windows, for the network and for each node (`nwtseries`), and windows in `nwattime, from() to()` ([tutorial 24](tutorials/24-events-time-windows/)).
- **Speed:** much faster work with many stored networks.
- **Events and webs:** a timeline plot of relational events (`nwplotevents`) and the bipartite network-level indices of a two-mode web (`nw2level`, after `bipartite`).
- **Flows and blocks:** [ribbon diagrams](tutorials/06-visualization/) of flows between groups (`nwplot`, in the style of `circlize` and `migest`) and sociomatrices in block colours (`nwplotmatrix`).
- **Time and layers:** time-respecting paths in temporal networks (`nwtpath`) and multilayer networks (`nwmultiplex`).
- **Updates:** `nwupdate` finds and installs new releases (from 3.47.0; older installations update once with `nwinstall, all`).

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

- **Models:** valued and temporal ERGMs, Bayesian relational event models, SAOMs with missing data, additive and multiplicative effects models, and more: see [What's new](whats-new/).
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
    <span class="pkg-card-cov">92% of the terms of ergm&sect;</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsaom/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsaom.png' | relative_url }}" alt="nwsaom" width="167" height="50"></span>
    <span class="pkg-card-text">Stochastic actor-oriented models (SAOM)</span>
    <span class="pkg-card-speed">3.9&times; as fast as RSiena*</span>
    <span class="pkg-card-cov">92% of the effects of RSiena&sect;</span>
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
    <span class="pkg-card-cov">all simple and bipartite models of sbm, plus dependent multiplex layers&sect;</span>
  </a>
</div>

\* Median over the models of our benchmark: one Linux computer, one thread, default settings, 26 November 2026. For goldfish, its compiled engine, the faster one.
&dagger; With R's reference linear algebra library; with Intel's MKL, tried on one network, R was faster.
&Dagger; Measured on 2 December 2026, with later releases: for REM, the median over the cells in which relevent finished (24 of 30; it timed out or was not run in the rest); for ALAAM, stochastic approximation against ALAAMEE, a Python program.
&sect; Coverage counts what the R package itself documents. nwsaom: 1,107 of the 1,201 effects in the effects table of RSiena 1.6.6. nwergm: 157 of the 171 documented terms of ergm 4.12.0, ergm.multi 0.3.0, tergm 4.2.2 and ergm.count 4.1.3. nwrem: all 27 effects of relevent. nwdynam: all 23 effects of goldfish 1.6.12 in its three DyNAM sub-models (41 combinations); some arguments of an effect are not available (for example transform functions other than sqrt and log1p), and the model for interaction groups covers 22 of 32 effect and sub-model combinations. nwalaam: all 78 change statistics of ALAAMEE 2.4.4. nwlsm: all 4 distribution families of latentnet 2.12.0 (Bernoulli, binomial, Poisson, normal); of the 14 model terms that latentnet documents, 11 are available, seven of them in full, and three are not; 17 of the 32 dyad-independent covariate terms of ergm are available, and the two-mode terms and self-loop terms are not; all 13 models of amen 1.4.5 are available in `nwame`. nwsbm: all simple and bipartite models of sbm 1.0.0 (Bernoulli, Poisson and Gaussian ties, with edge covariates and missing ties) and multiplex models with independent or dependent one-mode layers (Gaussian layers with one variance per layer, a variance for every pair of blocks, as in sbm, or one common variance), 24 of the 28 model configurations of sbm 1.0.0; node covariates for the block membership, multiplex models with bipartite layers and multipartite models are not available. The package pages list what is missing.
The programs do not always do the same amount of work: [method, all results and limits](nwcommands/speed/).
{: .fs-2 }

## Install

```stata
. net install nwcommands, from(https://nwcommands.org/net/) replace
. nwinstall, everything
```

Needs Stata 17 or later; Stata BE is enough. New here? [Start here](start/) takes you from installation to your
first network, then to your own data.

{% include video.html key="trailer" %}
