---
title: "nwergm (ERGM)"
nav_order: 5
has_children: true
permalink: /nwergm/
description: "nwergm: exponential random graph models (ERGM) for Stata, after R's ergm, with Bayesian estimation and ERGMs for egocentric data. Installation, tutorials, a map of the terms, a guide for ergm users and how to cite."
parent: "Packages and reference"
---

<h1 class="pkg-logo"><img src="{{ '/assets/images/packages/nwergm.png' | relative_url }}" alt="nwergm" width="212" height="76"></h1>

Exponential random graph models (ERGM) for Stata: why a network looks the way it does, and which
local patterns (reciprocity, clustering, homophily) build it.
{: .fs-6 .fw-300 }

[Install](install/){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[What it is](what-is/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Tutorials](../tutorials/nwergm/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Manual](https://doi.org/10.5281/zenodo.23661331){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[nwergm on GitHub](https://github.com/thomas-u-grund/nwergm){: .btn .fs-5 .mb-4 .mb-md-0 }

## What nwergm is

`nwergm` fits exponential-family random graph models to a network that is observed once. The model
describes the probability of the whole network as a function of a few network statistics (the
number of ties, of reciprocated pairs, of triangles, of ties between people of the same group, ...), each with a
coefficient that is estimated from the data. A coefficient tells you whether the pattern occurs more or less
often than expected by chance, given the other patterns in the model. `nwergm` estimates the models by maximum
pseudolikelihood where this is exact and by Monte Carlo maximum likelihood otherwise, and it provides the tools to check, compare and
simulate from the fitted model; since version 1.10.0 it can also fit the model by Bayesian inference and to a sample of egos instead of a whole network. It is a port of the R package `ergm` of the statnet project to Stata and is part
of the nwcommands family of packages.

## Who it is for

`nwergm` is for people who work in Stata, or prefer it to R, and who want to fit ERGMs there. The tutorials
start from a plain-language explanation, then run a real command and read the real output. It does not aim
to replace `ergm`. R's `ergm` is the reference implementation and the more complete program, and the page
[nwergm and R's ergm](rergm/) says exactly what `nwergm` has and what it lacks.

**Speed is a good reason to use it.** In our benchmark of eight ERGMs (30 to 1,000 nodes), `nwergm` was faster
than R's `ergm` on every model with default settings: 3.3 to 5.6 times, 3.5 in the median (`nwergm` 1.16.1, `ergm`
4.12.0, one Linux computer, one thread). The two programs do not make the same number of sampling steps. The
[speed page](speed/) has the times, the method and the cases where `nwergm` is not faster.

## Key facts

| | |
|---|---|
| Terms | 161 of the 171 documented terms of R's `ergm` 4.12.0, `ergm.multi` 0.3.0, `tergm` 4.2.2 and `ergm.count` 4.1.3 (94.2%): all 139 terms of `ergm` (125 on binary networks, the 14 valued-only terms and the operator `B` in `nwergm valued`; two only in part: `Curve` with linear maps only and `altkstar` with an estimated decay for `method(mple)` only), all 15 of `ergm.multi`, both of `ergm.count` and 5 of the 15 of `tergm`; the 10 missing are the edge-age terms of `tergm`; see [nwergm and R's ergm](rergm/). |
| Agreement with ergm | for each term, the observed statistics, the maximum pseudolikelihood estimates and the Monte Carlo maximum likelihood estimates were compared with `ergm` 4.12.0 |
| Estimators | maximum pseudolikelihood (also penalized and other variants), Monte Carlo maximum likelihood, contrastive divergence, stochastic approximation; Bayesian estimation by the exchange algorithm (`estimate(bayes)`, after R's `Bergm`; [Bayesian ERGM](bayesian/)) |
| Egocentric data | `nwergm ego`: an ERGM fitted to a sample of egos and their alters, after R's `ergm.ego` ([Ego-network ERGM](ego/)) |
| Networks | directed, undirected and two-mode (bipartite); binary ties, and the values of ties (counts, bounded integers, continuous values) with `nwergm valued` |
| Valued networks | `nwergm valued`, after R's `ergm.count`: Poisson, geometric, binomial, discrete-uniform, standard-normal and uniform reference measures; covariate, mutual, covariance and transitive and cyclical weights terms; the operators `B`, `Sum`, `Prod`, `Exp`, `Log`, `cdf`, `S`, `Symmetrize` and others; missing ties, offsets, two-mode networks, constraints, simulation and goodness of fit; a native sampler, with `parallel()` chains. The observed statistics equal R's `summary()`, and the fits agree with `ergm` 4.12.0 and `ergm.count` 4.1.3 within Monte Carlo error. One process, Poisson counts, `sum nonzero mutual nodeicovar`: 1.2 seconds for 30 nodes, 15 seconds for 100 nodes, 3 minutes for 300 nodes; with `parallel(8)` 2.6 seconds for 100 nodes and 29 seconds for 300 nodes |
| Networks over time and samples of networks | `nwergm stergm` (separable temporal ERGM, formation, persistence and dissolution, after `tergm` 4.2.2), `nwergm temporal` (pooled estimation for a sequence of networks, after `btergm`), `nwergm multi` (one model for a sample of networks or for layers of one network, one-mode or two-mode, after `ergm.multi` 0.3.0) and `nwergm ergmito` (exact likelihood of small networks, after `ergmito`) |
| Missing data | missing dyads handled as in R (Handcock and Gile); missing covariate values are refused, as in R |
| Fit statistics | log-likelihood, deviance, AIC, BIC, `estat ic`, `lrtest`, `predict` |
| Constraints | sampling and observation constraints (`constraints()`, `obsconstraints()`) |
| Dialog boxes | `db nwergm` sets every term and option; `db nwergm_simulate` and `db nwergm_estat` cover simulation and postestimation (from version 1.1.1); `db nwergm_valued`, `db nwergm_stergm`, `db nwergm_temporal`, `db nwergm_multi` and `db nwergm_ergmito` (from version 1.18.0) |
| Postestimation | goodness of fit (`estat gof`), MCMC diagnostics (`estat mcmcdiag`), plots with `saving()`, `export()` and graph options (from version 1.11.0), simulation from a fit (`nwergm simulate`) |
| Engine | a compiled plugin for the Monte Carlo sampler (macOS, Linux, Windows) |
| Speed | Faster than R's `ergm` on all eight of our benchmark models (3.3 to 5.6 times, default settings, one thread, version 1.16.1); see [Speed compared with ergm](speed/) |
| Version | 1.21.1 (10 December 2026) |
| License | GNU General Public License, version 3 |

The operator terms (`operators()`), the term `balance`, the curved two-mode terms and `altkstar` with an estimated decay were added in version 1.1.0; earlier releases do not have them.

## Tutorials and reference

- [Tutorials](../tutorials/nwergm/): five worked tutorials. New to `nwergm`? Start with [Tutorial 1](tutorial-1-first-ergm/).
- [Install](install/): core first, then `nwergm`; releases, updating, the plugin.
- [Bayesian ERGM](bayesian/): `estimate(bayes)`, priors, posterior summaries and diagnostics.
- [Ego-network ERGM](ego/): `nwergm ego` for samples of egos and their alters.
- [nwergm and R's ergm](rergm/): what is the same, what differs, a translation table.
- [Terms](terms/): a map of the term families.
- [How to cite](citation/)
- [nwalaam](../nwalaam/): the companion package for a yes/no outcome on the actors of a network (autologistic actor attribute models, ALAAM), where `nwergm` models the ties
- [nwlsm](../nwlsm/) and [nwsbm](../nwsbm/): the companion packages for latent space models and stochastic block models, which describe the same kind of network by positions and by blocks rather than by local patterns

## Links

- Source code and releases: [github.com/thomas-u-grund/nwergm](https://github.com/thomas-u-grund/nwergm)
- Stata's own documentation: `help nwergm`, `help nwergm_estat` and the other help topics listed on the [Terms](terms/) page;
  or the [`nwergm` reference page](../reference/nwergm)

The core `nwcommands` is introduced in the [tutorials](../tutorials/); the other model
packages are described in [Intro to Longitudinal Network Models](../tutorials/20-intro-longitudinal-models/).
