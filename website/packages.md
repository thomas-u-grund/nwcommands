---
title: "Packages and reference"
nav_order: 4
has_children: true
has_toc: false
permalink: /packages/
description: "The nwcommands core and the seven model packages for Stata: what each does, how to install it, its reference pages and manual."
---

# Packages and reference
{: .no_toc }

One page for each package: what it does, how to install it, its reference pages, its manual and how to cite it. The
core is needed for all the others. To learn how to use a package, go to the [tutorials](../tutorials/).

<div class="pkg-grid">
  <a class="pkg-card" href="{{ '/nwcommands/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwcommands.png' | relative_url }}" alt="nwcommands" width="228" height="50"></span>
    <span class="pkg-card-text">The core: import, describe, analyze and plot networks</span>
  </a>
  <a class="pkg-card" href="{{ '/nwergm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwergm.png' | relative_url }}" alt="nwergm" width="140" height="50"></span>
    <span class="pkg-card-text">Exponential random graph models (ERGM)</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsaom/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsaom.png' | relative_url }}" alt="nwsaom" width="167" height="50"></span>
    <span class="pkg-card-text">Stochastic actor-oriented models (SAOM)</span>
  </a>
  <a class="pkg-card" href="{{ '/nwdynam/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwdynam.png' | relative_url }}" alt="nwdynam" width="203" height="50"></span>
    <span class="pkg-card-text">Dynamic network actor models (DyNAM)</span>
  </a>
  <a class="pkg-card" href="{{ '/nwrem/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwrem.png' | relative_url }}" alt="nwrem" width="129" height="50"></span>
    <span class="pkg-card-text">Relational event models (REM)</span>
  </a>
  <a class="pkg-card" href="{{ '/nwalaam/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwalaam.png' | relative_url }}" alt="nwalaam" width="168" height="50"></span>
    <span class="pkg-card-text">Autologistic actor attribute models (ALAAM)</span>
  </a>
  <a class="pkg-card" href="{{ '/nwlsm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwlsm.png' | relative_url }}" alt="nwlsm" width="127" height="50"></span>
    <span class="pkg-card-text">Latent space models</span>
  </a>
  <a class="pkg-card" href="{{ '/nwsbm/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwsbm.png' | relative_url }}" alt="nwsbm" width="140" height="50"></span>
    <span class="pkg-card-text">Stochastic block models</span>
  </a>
</div>

For all packages: [Installation](../nwcommands/install/) and [Speed compared with R](../nwcommands/speed/). All commands
of the core are in the [core command reference](../reference/).

## Companion tools

<div class="pkg-grid">
  <a class="pkg-card" href="{{ '/nwknotly/' | relative_url }}">
    <span class="pkg-card-logo"><img src="{{ '/assets/images/packages/nwknotly.png' | relative_url }}" alt="nwknotly" width="166" height="50"></span>
    <span class="pkg-card-text">Collect a network live in the room: the Stata part of knotly</span>
  </a>
</div>

**nwknotly** collects a network live: people scan a code, answer on their phones, and the network grows on your screen
and arrives in Stata. It needs the core. See [the nwknotly tutorial](../tutorials/25-collecting-networks/) and the
[knotly website](https://thomas-u-grund.github.io/knotly/), which also covers the R package and the web version.

```stata
. net install nwknotly, from("https://raw.githubusercontent.com/thomas-u-grund/knotly/main/stata/") replace
```
