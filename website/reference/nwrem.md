---
title: "nwrem"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "nwrem: relational event models (REM), in the separate nwrem package (GPL-3)."
---

# `nwrem`

`nwrem` fits relational event models to a timestamped sequence of events, by the ordinal partial likelihood or the waiting-time likelihood, after the R package `relevent`, with the statistics and models of `remstats`.

`nwrem` is not part of the core `nwcommands`. It is a package of its own, released under the
GNU General Public License, version 3, and it needs the core installed first.

| | |
|---|---|
| License | GPL-3 |
| Repository | [github.com/thomas-u-grund/nwrem](https://github.com/thomas-u-grund/nwrem) |
| Install | `nwinstall, modelpkg(nwrem)` (after the core; `nwinstall, everything` installs the core and the seven model packages) |
| Version | `nwrem version`; release history on [GitHub](https://github.com/thomas-u-grund/nwrem/releases) |
| Without `nwinstall` | `net install nwrem, from(https://raw.githubusercontent.com/thomas-u-grund/nwrem/main/) replace` |

`nwrem version` shows the installed release and `nwversion` lists all model packages. Updating the
core never overwrites the package; to update the package, repeat the `nwinstall` line. Inside Stata, `help nwrem` gives the complete syntax, options and examples.

What it offers:

- the 27 effects of `relevent` and the statistics of `remstats` (inertia, reciprocity, degrees, two-paths, shared partners, recency, baseline) with memory and scaling
- covariates of actors and pairs, also changing over time; user statistics, interactions, event weights, case-control sampling
- typed events, undirected events and the actor-oriented model
- maximum likelihood, posterior mode and Bayesian estimation (`bayes(mcmc)`, `bayes(sir)`)
- `estat residuals`, `estat simulate`, `estat rank`, `estat actors` and `estat time`

A first model:

```stata
. nwrem chat, nodsnd nidrec
```

Section: [nwrem](../nwrem/). First tutorial: [A first relational event model](../nwrem/tutorial-1-first-rem/). `nwrem` is written from Butts (2008) and cross-checked with the R package `relevent`; it is not a replacement for it.
