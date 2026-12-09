---
title: "nwergm"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "nwergm: exponential-family random graph models (ERGM), in the separate nwergm package (GPL-3)."
---

# `nwergm`

`nwergm` fits exponential-family random graph models to a network, after the R package `ergm` (statnet): maximum pseudolikelihood where the model is dyad-independent and Monte Carlo maximum likelihood otherwise.

`nwergm` is not part of the core `nwcommands`. It is a package of its own, released under the
GNU General Public License, version 3, and it needs the core installed first.

| | |
|---|---|
| License | GPL-3 |
| Repository | [github.com/thomas-u-grund/nwergm](https://github.com/thomas-u-grund/nwergm) |
| Install | `nwinstall, modelpkg(nwergm)` (after the core; `nwinstall, everything` installs the core and the seven model packages) |
| Version | `nwergm version`; release history on [GitHub](https://github.com/thomas-u-grund/nwergm/releases) |
| Without `nwinstall` | `net install nwergm, from(https://raw.githubusercontent.com/thomas-u-grund/nwergm/main/) replace` |

`nwergm version` shows the installed release and `nwversion` lists all model packages. Updating the
core never overwrites the package; to update the package, repeat the `nwinstall` line. Inside Stata, `help nwergm` gives the complete syntax, options and examples.

What it offers:

- a large set of terms: 161 of the 171 documented terms of R's `ergm` 4.12.0, `ergm.multi` 0.3.0, `tergm` 4.2.2 and `ergm.count` 4.1.3 (94.2%), among them all 139 terms of `ergm` (two only in part: `Curve` with linear maps only and `altkstar` with an estimated decay for `method(mple)` only) and all 15 of `ergm.multi`
- ERGMs for networks with counts or other tie values (`nwergm valued`, after `ergm.count`), with a fast native sampler and parallel chains (`parallel()`)
- networks over time (`nwergm stergm`, `nwergm temporal`), samples of networks and layers (`nwergm multi`), and exact likelihood for small networks (`nwergm ergmito`)
- missing dyads are handled as in R, constraints, offsets, `predict`, and simulation from a fit
- postestimation: `estat gof`, `estat mcmcdiag`, `estat ic`

A first model:

```stata
. nwergm flomarriage, edges nodecov(wealth)
```

Section: [nwergm](../nwergm/). First tutorial: [Tutorial 1: A first ERGM](/nwergm/tutorial-1-first-ergm/). `nwergm` follows the R package `ergm` (statnet) and is not a replacement for it.
