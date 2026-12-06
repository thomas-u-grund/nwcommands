---
title: "nwdynam"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "nwdynam: Dynamic Network Actor Models (DyNAM), in the separate nwdynam package (GPL-3)."
---

# `nwdynam`

`nwdynam` fits dynamic network actor models to a timestamped sequence of events, after the R package `goldfish`: a rate sub-model for who acts next and a choice sub-model for whom the actor chooses (plus a coordination variant for undirected events).

`nwdynam` is not part of the core `nwcommands`. It is a package of its own, released under the
GNU General Public License, version 3, and it needs the core installed first.

| | |
|---|---|
| License | GPL-3 |
| Repository | [github.com/thomas-u-grund/nwdynam](https://github.com/thomas-u-grund/nwdynam) |
| Install | `nwinstall, modelpkg(nwdynam)` (after the core; `nwinstall, everything` installs the core and the seven model packages) |
| Version | `nwdynam version`; release history on [GitHub](https://github.com/thomas-u-grund/nwdynam/releases) |
| Without `nwinstall` | `net install nwdynam, from(https://raw.githubusercontent.com/thomas-u-grund/nwdynam/main/) replace` |

`nwdynam version` shows the installed release and `nwversion` lists all model packages. Updating the
core never overwrites the package; to update the package, repeat the `nwinstall` line. Inside Stata, `help nwdynam` gives the complete syntax, options and examples.

What it offers:

- structural effects such as inertia, reciprocity, degrees, total degree and closure, with recency windows, decayed counts and recency statistics
- event values: a third variable in `nwset sender receiver value, eventtime()` gives each event a value, which the weighted effects sum (as goldfish's `increment`)
- node and dyadic covariates, also covariates that change over time, effects through other networks and case-control sampling of the risk set (`controls()`)
- goldfish's estimation options: `transform()`, `tertiusagg()`, `fix()`, `scorefrom()` and `scoreto()`
- postestimation: `estat ic`, `eventlik`, `eventprob`, `outliers`, `changepoints`, `choiceplot`, `rateplot`, and `estat gof`, `estat simulate`, `estat residuals`
- further commands: `nwdynamprep` (event, actor and covariate-change tables to a network ready for `nwdynam`), `nwdynampool` (pooled estimation over several event sequences), `nwdynamsim` (simulation of whole event processes), `nwdynami` (interaction groups, DyNAM-i) and `nwdynamisim` (simulation of interaction groups)
- maximum likelihood estimation

A first model:

```stata
. nwdynam chat, submodel(rate)
```

Section: [nwdynam](../nwdynam/). First tutorial: [A first DyNAM](../nwdynam/tutorial-1-first-dynam/). `nwdynam` follows the R package `goldfish` and is not a replacement for it.
