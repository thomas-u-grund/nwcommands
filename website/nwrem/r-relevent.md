---
title: "nwrem and relevent"
parent: "nwrem (REM)"
nav_order: 7
permalink: /nwrem/r-relevent/
description: "Where nwrem comes from, what it shares with the R package relevent, what it lacks, how it was compared, and a translation table from relevent to nwrem."
---

# nwrem and relevent

`nwrem` implements the relational event framework of Carter Butts (2008), and relevent, Butts' R package, is the program it
was checked against. `nwrem` is not affiliated with or endorsed by the relevent project, and errors in `nwrem` are the
author's. If you can use R, relevent remains the reference and the more complete program; `nwrem` is for people who work
in Stata, or prefer it.

## Where the package comes from

In plain words, as in the notice that ships with the package: `nwrem` implements the statistical model of Butts (2008). It
was developed with the R package relevent as the reference implementation and as the target of the cross-checks. Because the
package follows the structure of relevent, it is distributed under the GNU General Public License, version 3, which is
compatible with relevent's license (GPL, version 2 or later). The package exists because of that work.

The software was developed with Claude Code (Anthropic), an AI coding assistant, working under the author's direction;
its correctness rests on numerical comparison with the R package.

## What is the same

- **The model.** The ordinal partial likelihood of Butts (2008) with maximum likelihood estimation, the analogue of `rem.dyad()` with
  `ordinal = TRUE` and `fit.method = "MLE"`; the likelihood that uses the waiting times (`interval`); the posterior mode (`postmode`,
  relevent's `fit.method = "BPM"`); fits with a restricted risk set.
- **The effects** of the table below, with relevent's definitions: the degree statistics are normalised shares, and the
  degree-accumulation semantics were checked against the output of relevent's `acl.deg()`.
- **The comparison.** Coefficients and log likelihoods were compared with `rem.dyad()` of relevent 1.2-1 on identical simulated event
  sequences; they agree within the tolerances of the package's test scripts. Run times against relevent are on the [speed page](../speed/). See [Tutorial 3](../tutorial-3-comparing/) for how
  the optimizer's starting point changes the fifth digit at most.

## What differs

Not implemented in `nwrem`:

- the random numbers of relevent's simulation-based fits (`fit.method = "MCMC"` and `"BSIR"`): `nwrem` has its own Bayesian estimation (`bayes(mcmc)`, `bayes(sir)`), but its draws cannot be compared draw by draw with R's;
- predictions for new data;
- the participation shifts that relevent defines with undefined targets: relevent's coefficients for them are always zero.

One statistic differs on purpose: relevent 1.2-1 computes `OSPSnd` asymmetrically (a pair counts twice in one direction and not
at all in the other); `ospsnd` in `nwrem` is the symmetric statistic that the definition describes, and it was checked against
`rem()` of relevent fed with that statistic.

Beyond relevent, `nwrem` fits the statistics and models of the R package `remstats` (memory and scaling, time-varying covariates, tie covariates, user statistics, interactions, event weights, case-control sampling, typed and undirected events, the actor-oriented model), and offers `estat residuals`, `estat simulate`, `estat rank`, `estat actors` and `estat time`. There is no intercept (an intercept cancels out of the ordinal likelihood, so it is not
estimable there). Every fit runs in a compiled plugin. Data preparation differs as well: instead of an
R edgelist matrix you declare the events with `nwset ..., eventtime()`, add actors that never appear in the log with
`nwaddnodes`, and read actor attributes from the dataset of the actors (`nwload ..., xvars`).

## Translation table

| relevent | nwrem |
|---|---|
| the event list passed to `rem.dyad(edgelist, n, ...)` | `nwset sender receiver, directed eventtime(t) name(net)` (actors absent from the log: `nwaddnodes`) |
| `rem.dyad(..., ordinal = TRUE, fit.method = "MLE")` | `nwrem net, <effects>` |
| `NODSnd` | `nodsnd` |
| `NIDRec` | `nidrec` |
| `NIDSnd` | `nidsnd` |
| `NODRec` | `nodrec` |
| `NTDegSnd`, `NTDegRec` | `ntdegsnd`, `ntdegrec` |
| `FrPSndSnd` | `frpsndsnd` (inertia) |
| `FrRecSnd` | `frrecsnd` (reciprocity of receipt) |
| `RSndSnd`, `RRecSnd` | `rsndsnd`, `rrecsnd` |
| `OTPSnd`, `ITPSnd`, `OSPSnd`, `ISPSnd` | `otpsnd`, `itpsnd`, `ospsnd`, `ispsnd` (triadic and shared-partner effects) |
| `FESnd`, `FERec`, `FEInt` | `fesnd`, `ferec`, `feint` (one coefficient per actor except the first) |
| `PSAB-BA`, `PSAB-BY`, `PSAB-XA`, `PSAB-XB`, `PSAB-XY`, `PSAB-AY` | `psabba`, `psabby`, `psabxa`, `psabxb`, `psabxy`, `psabay` |
| `CovSnd`, `CovRec`, `CovInt` with `covar = list(...)` | `covsnd(varlist)`, `covrec(varlist)`, `covint(varlist)`, variables holding one value per actor |
| `CovEvent` | `covevent(netlist)`, networks with the same actors holding the pair values |
| `ordinal = FALSE` (waiting times) | `interval` with `starttime()` and `endtime()` |
| `conditioned.obs` | `condition(k)` |
| `fit.method = "BPM"` with `prior.mean`, `prior.scale`, `prior.nu` | `postmode` with `priormean()`, `priorscale()`, `priordf()` |
| `rem()` with a support matrix | `riskset(net)` (a pair with value 0 cannot occur), `entry(var)` and `exit(var)` for actors that enter or leave |
| `summary()` of the fit | the table printed by `nwrem`; `e(b)`, `e(V)`, `e(ll)`, `e(N)`, `e(nodes)` |

## Acknowledgment

`nwrem` rests on the work of Carter T. Butts, who developed the relational event framework and the relevent package. If you
use `nwrem`, please cite the paper and the package, as on the page [How to cite](../citation/).
