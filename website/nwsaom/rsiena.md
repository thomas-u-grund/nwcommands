---
title: "nwsaom and RSiena"
parent: "nwsaom (SAOM)"
nav_order: 7
permalink: /nwsaom/rsiena/
description: "What nwsaom shares with RSiena, what it lacks, how it was compared, and a translation table from RSiena functions to nwsaom commands."
---

# nwsaom and RSiena

`nwsaom` follows the Siena project closely and exists because of it. The stochastic actor-oriented
model is due to Tom Snijders. RSiena (Ripley, Snijders, Boda, Voros, Preciado and many contributors)
is the reference implementation, and multiSiena (Snijders, Koskinen, Ripley) supplies the Bayesian
estimator that `nwsaom bayes` follows. `nwsaom` is not affiliated with or endorsed by the Siena
project, and errors in `nwsaom` are the author's. If you can use R, RSiena remains the reference
and the more complete program.

## What is the same

- **The model and the effects.** The effect library follows RSiena's table of effects. In the effects table of
  RSiena 1.6.6 (`getEffects()` over twelve data configurations) 1,201 rows, `nwsaom` implements 1,159 of them and one more in part, and every implemented effect was compared with `siena07` (three by the observed statistic only).
  The effects that RSiena 1.6.7 to 1.6.14 added or changed (for example WXZX and the two-mode
  toU) are implemented and compared with RSiena 1.6.14 but are not part of these counts; the counts
  change with RSiena releases.
- **The algorithm and the defaults.** Method of moments by Robbins-Monro stochastic approximation in
  three phases, conditional estimation for one network, the same starting values, the same convergence
  rule (all t-ratios below 0.1, overall maximum ratio below 0.25), centered covariates.
- **The output.** Coefficients, rates and convergence statistics as in RSiena; the option `detail`
  prints RSiena's names of the effects.
- **The postestimation tools:** goodness of fit, score tests, time-heterogeneity test, relative importance.

## What differs

Not implemented in `nwsaom` (all of these stop with an error message):

- maximum likelihood and Bayesian estimation with missing data in a non-directed network, in a two-mode network or in
  `nwsaom multinet` (which stops at missing ties whatever the estimator), for a two-mode network together with a behavior,
  and for several groups with a behavior or with composition change. Under these two estimators, non-directed model
  types other than the forcing model are refused, because RSiena's own maximum likelihood does not evaluate them;
- with `groups()`, structural zeros and ones (`structural()` and the codes 10 and 11), two-mode networks,
  `nwsaom multinet` and time-varying dyadic covariates (`tvdyadcov()`, `tvdyadcovrecip()`, `tvdyadx()`);
- generalized method of moments statistics of changing covariates (`gmm()` with `tvcov()`);
- inside `nwsaom multinet`: composition change and missing ties, and `estat gof`, `estat simulate` and `estat importance`
  when one network is two-mode (only `estat score` and `estat timetest` work then);
- a behavior on the second node set of a two-mode network coupled to the networks (RSiena cannot do this either): the
  behavior always belongs to the actors, and a behavior given for the events only stops with an error.

The joint estimation of one model in several groups is the option `groups()`, see
[Tutorial 14](../tutorial-14-several-groups/); groups fitted separately can be combined with `nwsaom meta`, the
counterpart of `siena08`. A hierarchical Bayesian analysis of several groups (`hierarchical random()`) follows the R
package multiSiena and is not in the standard RSiena package.

Maximum likelihood and Bayesian estimation cover directed networks with missing data (at most one behavior), a
non-directed network of the forcing model, two-mode networks (without a behavior), two directed networks in
`nwsaom multinet` (with or without a behavior), and several groups of a directed network without a behavior,
also with missing ties. Only binary ties are supported. A few implementation details differ
and are disclosed in the help: for example `estat gof` simulates fresh networks at the estimates instead
of reusing those stored during the fit. With composition change, the simulations after a fit (`estat simulate`, `estat gof`, `estat mems`) let the
actors that are active at the start of a period act in it until its end; joining and leaving at times inside a period
are used by the fit but not by these simulations.

## How the estimates were compared

For each implemented effect the observed statistic was compared with the one `siena07` computes, and the
estimates were compared over at least two seeds; for a few effects, where the estimates are degenerate in
both programs, only the statistic could be compared. The comparisons were made with RSiena 1.6.14 (see `nwsaom version`).
Because both programs estimate by simulation, results agree within simulation noise, not to the last digit.
The manual (PDF) gives the validation in detail.

## Speed

`nwsaom` runs its simulations in a compiled, multithreaded plugin and evaluates the change statistics of an
actor in batches. In our benchmark on a single thread, `nwsaom` was faster than RSiena in all 27 models
(median 3.9 times, 2.0 to 14.3; version 1.9.2). The tables, the cases where it is not faster and the
method are on the page [Speed compared with RSiena](../speed/).

## Translation table

| RSiena | nwsaom |
|---|---|
| `sienaNet`, `sienaDataCreate` | `nwset` for the networks; waves and covariates are named in the `nwsaom` options |
| `print01Report` | `nwsaom describe, waves(...)` |
| `coCovar`, `varCovar` | variables in the dataset; `tvcov()` for changing covariates |
| `getEffects`, `includeEffects` | effect options of `nwsaom` (`outdegree`, `reciprocity`, `transtrip`, `gwesp()`, `egox()`, `altx()`, `samex()`, `simx()`, ...); `detail` shows RSiena's names |
| `includeInteraction` | `interact()` |
| effect type `endow`, `creation` | `endow()`, `creation()` |
| `includeEffects(fix, test)`, `score.Test` | `fix()` and `estat score` |
| `sienaAlgorithmCreate` (`n1`, `n3`, `seed`, `firstg`, `nsub`, `n2start`, `reduceg`, `truncation`, `doubleaveraging`, `diagonalize`, `standardizevar`, `cond`, `maxlike`, cores) | `k0()`, `k3()`, `seed()`, `firstg()`, `rmoptions()`, `unconditional`, `ml`, `cores()` |
| `siena07` | `nwsaom` |
| `siena07(gmm = TRUE)`, `includeGMoMStatistics` | `gmm()` (also with missing data, composition change, groups and, with covariate statistics, a non-directed network) |
| `allowOnly` of `sienaDependent` | the default; `noallowonly` simulates both directions |
| constraints between networks (`higher`, `disjoint`, `atLeastOne`) | detected in `nwsaom multinet`; `noconstraints` |
| `MaxDegree`, `Offset`, `behModelType` of the algorithm and data | `maxdegree()`, `offset()`, `behmodeltype()` |
| `createSettings`, `sienaDependent(type = "continuous")` | `settings`, `nwsaom continuous` |
| `siena07` with `simOnly = TRUE` | `nwsaom simulate`, `estat simulate` |
| `sienaGOF`, `plot.sienaGOF` | `estat gof` |
| `sienaTimeTest` | `estat timetest` |
| `sienaRI` | `estat importance` |
| `sienaGroupCreate` and `siena07` | `groups()` (and `gwaves()`) on a data set with the groups stacked |
| `siena08` | `nwsaom meta` |
| `sienaCompositionChange` | `present()`, `joinat()`, `leaveat()` |
| missing data in `sienaDataCreate` | `missnet()`, `missbeh()` |
| `multi_siena` / `sienaBayes` | `nwsaom bayes` (directed networks, with or without one behavior, also with missing data; two-mode networks and non-directed networks of the forcing model without missing data, `nwsaom multinet` without missing data, and groups without a behavior; `hierarchical random()` for the hierarchical analysis of several groups) |
| several dependent networks | `nwsaom multinet` |
| `netmediate` (MEMS) | `estat mems` |

RSiena has renamed several of its functions in recent versions (for example `siena` for `siena07`,
`test_gof` for `sienaGOF`); the older names are used above.

## About the software

The software was developed with Claude Code (Anthropic), an AI coding assistant, working under the author's
direction; its correctness rests on numerical comparison with RSiena.

## References

Snijders, T.A.B. (2001). The statistical evaluation of social network dynamics. *Sociological Methodology* 31.
Ripley, R.M., Snijders, T.A.B., Boda, Z., Voros, A., Preciado, P. Manual for RSiena.
Lospinoso, J., Snijders, T.A.B. (2019). Goodness of fit for stochastic actor-oriented models. *Methodological Innovations* 12(3).
