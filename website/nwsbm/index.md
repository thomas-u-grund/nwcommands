---
title: "nwsbm (block models)"
nav_order: 11
has_children: true
permalink: /nwsbm/
description: "nwsbm: stochastic block models and latent block models for networks in Stata, following the R packages sbm, blockmodels and greed. Installation, two worked tutorials and how to cite."
parent: "Packages and reference"
---

<h1 class="pkg-logo"><img src="{{ '/assets/images/packages/nwsbm.png' | relative_url }}" alt="nwsbm" width="213" height="76"></h1>

Stochastic block models for networks in Stata: which actors play the same role in the network, and how do the roles connect.
{: .fs-6 .fw-300 }

[Install](install/){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[What it is](what-is/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Tutorials](../tutorials/nwsbm/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Manual](https://doi.org/10.5281/zenodo.24398296){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[nwsbm on GitHub](https://github.com/thomas-u-grund/nwsbm){: .btn .fs-5 .mb-4 .mb-md-0 }

## What nwsbm is

`nwsbm` fits the stochastic block model (Nowicki and Snijders 2001; Daudin, Picard and Robin 2008) to a network that is observed once (and, as multiplex and dynamic models, to several networks on the same actors or to waves of one network). The actors are sorted into blocks, and the probability of a tie (or the
mean of a tie value) depends only on the blocks of the two actors. The result is a partition of the actors into groups with the same pattern of ties, a small matrix that says how likely ties are within and between the blocks,
and, for every actor, the probability of belonging to each block. The number of blocks is chosen by a criterion, the integrated classification likelihood (ICL), instead of being set by hand. `nwsbm` fits the models by variational EM
in a compiled plugin and is part of the nwcommands family of packages.

Blocks are not communities. A community model looks for groups with many ties inside; a block model looks for groups of actors that behave alike, which can be the opposite (a core with many ties and a periphery with few, hubs and leaves, two sides that tie only to each other).

## Who it is for

`nwsbm` is for people who work in Stata, or prefer it to R, and who want to partition a network by the pattern of its ties. It follows the R packages `blockmodels` (Leger) and `sbm` (Chiquet, Donnet, Barbillon and Lacoste) for the objective, the
ICL and the model names, and `greed` (Côme, Jouvin, Latouche and Bouveyron) for the degree-corrected model and the exact ICL. It does not replace them. `nwsbm` is not affiliated with or endorsed by their authors; errors in `nwsbm` are the author's.
Which model suits which question, block model, [latent space model](../nwlsm/) or [ERGM](../nwergm/), is explained on [Which package do I need?](../which-package/#latent-space-block-model-or-ergm).

**Speed is a good reason to use it.** On four simulated networks of 50 to 300 actors, `nwsbm` was 2.7 to 4.2 times as
fast as `sbm` and 2.8 to 4.2 times as fast as `blockmodels`, when R used its reference linear algebra library
(`nwsbm` 1.1.0, one Linux computer, one thread). With Intel's MKL library, tried on one network, R was faster. The
[speed page](speed/) has the times and the method.

## Key facts

| | |
|---|---|
| Model | stochastic block model for one-mode networks (undirected, directed); latent block model for two-mode networks |
| Edge models | Bernoulli (binary ties), Poisson (counts), Gaussian (real-valued ties, with one variance, estimated or fixed); missing ties are left out |
| More models | a multiplex block model for several networks on the same actors (shared blocks, one parameter matrix per layer, as `sbm` and `blockmodels`; Gaussian layers with a variance for every pair of blocks, `blockvar`, or one variance for all layers, `commonvar`; layers that depend on each other given the blocks, `dependent`: two Bernoulli layers or any number of Gaussian layers; layers may be two-mode), a multipartite block model (`nwsbm net1 net2 ..., groups(...)`: Bernoulli, Poisson or Gaussian ties between several sets of actors), node covariates of the block memberships (`nodecovariates()`, `nodecovariates2()`, `noconstant`; one-mode and two-mode networks, as `nodesCovariates` of `sbm`), a dynamic block model for waves of a binary network (Markov chain of memberships, as `dynsbm`), and zero-inflated Poisson and zero-inflated Gaussian block models for one-mode and two-mode networks (`model(zipoisson)`, `model(zigaussian)`) |
| Degree correction | `degreecorrected` (Karrer and Newman 2011) with the Poisson model, also with covariates, one-mode and two-mode |
| Selection of the number of blocks | ICL as in `blockmodels` and `sbm`, over `minblocks()` to `maxblocks()`; `icl(exact)`: the exact ICL of `greed` for the Bernoulli and the degree-corrected Poisson model, and for the Poisson and Gaussian models, also the Gaussian model with covariates |
| Covariates | dyadic covariates (networks of the session, and absolute, equal or signed differences of node variables) for all three edge models, one-mode and two-mode, with standard errors (conditional on the estimated blocks) |
| Estimation | variational EM in a compiled plugin (macOS, Linux, Windows); spectral, split, merge and random starts evaluated in parallel threads, with the same result for any number of threads |
| After the fit | `estat fitted`, `estat simulate`, `estat gof` (including `ppc`, a posterior predictive check) and `estat bootstrap` after degree-corrected, covariate and zero-inflated fits (`estat fitted`, `simulate` and `gof` after multiplex and dynamic fits, but not after a `dependent` fit), bootstrap standard errors of covariate coefficients, `estat icl`, `estat blocks`, memberships and posterior probabilities with `generate()`; `nwsbmplot` (blocked adjacency matrix, block graph); dialog boxes |
| Agreement with R | the number of blocks, the memberships (adjusted Rand index 1) and the ICL agree with `sbm` 1.0.0 and `blockmodels` 1.2.1 on the test networks (Bernoulli, Poisson, Gaussian, two-mode, with and without covariates; the ICL to a relative difference of about 5e-8 with covariates), and with `sbm` for the multiplex models with independent and with dependent layers, including block-specific and common Gaussian variances (the ICL to a relative difference of about 4e-8), and with `sbm` for the multipartite models and the node covariates of the block memberships (ICL, memberships and parameters equal `sbm` at fixed numbers of blocks), and with `greed` 0.6.2 for the degree-corrected model and the exact ICL |
| Recovery | planted partitions and planted covariate coefficients are recovered on simulated networks; the zero-inflated models, degree correction with covariates and the posterior predictive check have no counterpart in R and are verified by independent maximum likelihood fits, exact enumeration on small networks and simulation |
| Not available | degree correction with covariates for Bernoulli and Gaussian networks (degree correction is Poisson-only, as in R); exact ICL for Bernoulli and Poisson covariate models (no closed form); `estat gof, ppc` after dynamic fits; zero-inflated models together with `degreecorrected`, `blockvar`, covariates or `icl(exact)` |
| Engine | a compiled plugin; there is no slower fallback |
| Speed | See [Speed compared with sbm and blockmodels](speed/) |
| Version | 1.4.1 (10 December 2026) |
| License | GNU General Public License, version 3 |

## What is not implemented

- Degree correction with covariates for Bernoulli and Gaussian networks (degree correction exists for the Poisson model only), and `blockvar` with covariates.
- The exact ICL for Bernoulli and Poisson models with covariates, and for multiplex, dynamic and zero-inflated fits.
- Covariates, degree correction and the other single-network options in multiplex and dynamic fits.
- `estat fitted`, `simulate`, `gof` and `bootstrap` after a multiplex fit with `dependent`. As in R, a missing tie in a dependent fit counts as 0.
- Gaussian multiplex layers have one variance per layer by default; `blockvar` (a variance for every pair of blocks) is the model of `sbm`. A multiplex fit leaves the diagonal out unless you give `selfloops`.
- `greed` searches by greedy merge and swap moves on the exact criterion and can find a partition a node or two better than the variational partition at which `icl(exact)` is evaluated.
- Deliberate differences from `sbm`: a constant is added in the regression on node covariates (`noconstant` plus an own column of ones reproduces R); the numbers of blocks are searched on the full grid (multipartite models: at most 4000 combinations) and not along R's forward-backward path; actors are matched across networks by position; the ICL of a Gaussian two-mode `dependent` fit keeps the quirk of `blockmodels`.
- Where R's covariate models differ from the true likelihood (missing ties treated as zeros, an approximate Bernoulli estimator by default, a wrong value for the two-mode Bernoulli case), `nwsbm` follows the exact model and says so in its help file.
- A version below 1.0 is a young package: use it alongside the R packages where the result matters, and report what you find.

## Tutorials and reference

- [Tutorials](../tutorials/nwsbm/): two worked tutorials. New to `nwsbm`? Start with [Tutorial 1](tutorial-1-first-sbm/).
- [Install](install/): core first, then `nwsbm`; releases, updating, the plugin.
- [How to cite](citation/)
- [nwlsm](../nwlsm/): the companion package that places actors in a latent space, where `nwsbm` groups them.

