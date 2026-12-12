---
title: "nwsaom"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "nwsaom: stochastic actor-oriented models (SAOM), in the separate nwsaom package (GPL-3)."
---

# `nwsaom`

`nwsaom` estimates stochastic actor-oriented models for the evolution of one or several networks (and, optionally, of actor behavior) between two or more observed waves, after RSiena. Estimation is by the method of moments (the default), maximum likelihood (`ml`) or Bayesian methods (`nwsaom bayes`).

`nwsaom` is not part of the core `nwcommands`. It is a package of its own, released under the
GNU General Public License, version 3, and it needs the core installed first.

| | |
|---|---|
| License | GPL-3 |
| Repository | [github.com/thomas-u-grund/nwsaom](https://github.com/thomas-u-grund/nwsaom) |
| Install | `nwinstall, modelpkg(nwsaom)` (after the core; `nwinstall, everything` installs the core and the seven model packages) |
| Version | `nwsaom version`; release history on [GitHub](https://github.com/thomas-u-grund/nwsaom/releases) |
| Without `nwinstall` | `net install nwsaom, from(https://raw.githubusercontent.com/thomas-u-grund/nwsaom/main/) replace` |

`nwsaom version` shows the installed release and `nwversion` lists all model packages. Updating the
core never overwrites the package; to update the package, repeat the `nwinstall` line. Inside Stata, `help nwsaom` gives the complete syntax, options and examples.

Section: [nwsaom](../nwsaom/), with an installation page, worked tutorials and a guide for RSiena users. `nwsaom` follows the R package RSiena and is not a replacement for it.

What it offers:

- 1,163 of the 1,201 effects in the effects table of RSiena 1.6.6 (one more in part), including interactions, endowment and creation effects, composition change, missing data and several groups, and relational history effects (`history`, `historygwesp()`)
- estimation by the method of moments (the algorithm controls of RSiena's `sienaAlgorithmCreate()` through `rmoptions()`), the generalized method of moments (`gmm()`, also with non-directed and two-mode networks and with changing covariates), maximum likelihood and Bayes, including the hierarchical Bayesian analysis of several groups that follows the R package multiSiena
- periods that only gain (or only lose) ties are simulated in that direction only, as RSiena does by default (`noallowonly` switches this off); constraints between two networks in `nwsaom multinet` are detected as in RSiena (`noconstraints` switches this off)
- several dependent networks with `nwsaom multinet` (also a two-mode network next to a one-mode network and a behavior), the settings model, a continuous behavior, and meta-analysis of several fits
- covariate effects on every behavior of a model with several behaviors (up to 16 covariates)
- several groups together with changing dyadic covariates, structural zeros and ones and two-mode networks; structural zeros and ones with maximum likelihood and Bayes; more of `nwsaom multinet` with two-mode networks (missing ties, composition change, goodness of fit, a behavior of the events)
- postestimation: `estat gof`, `estat score`, `estat timetest`, `estat importance`, `estat simulate`

A first model:

```stata
. nwsaom, waves(glasgow1 glasgow2 glasgow3) outdegree reciprocity transtrip samex(smoke1) seed(1)
```

First tutorial: [A first SAOM](../nwsaom/tutorial-1-first-saom/).
