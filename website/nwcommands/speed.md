---
title: "Speed compared with R"
parent: "Packages"
nav_order: 3
description: "Run times of the Stata model packages against ergm, RSiena, goldfish, latentnet, sbm, blockmodels, relevent and ALAAMEE, with the cases where R is faster and what the ratios do not show."
permalink: /nwcommands/speed/
---

# Speed compared with R
{: .no_toc }

This page compares the run time of the model packages with the R packages for the same models. It says where the Stata
packages were faster, where they were not, and what a ratio of times does not show. Times depend on the model, the
data and the machine. Treat the tables as examples, not as promises.

1. TOC
{:toc}

## Summary

The table gives the time of the R program divided by the time of the Stata command: above 1 means that Stata was
faster. A *case* is one model on one data set. All were measured on one Linux computer with one thread, the first eight rows on 26 November 2026 (except the R times of
the MKL row, which were not timed in the same run), the last three on 2 December 2026 with later releases. In the last two rows the other program is ALAAMEE, a Python program. For `nwrem`, only cells in which relevent finished enter the
median (6 of 30 did not); for `nwalaam` the cases are seven models with five seeds each.

| Comparison | Cases | Median | Range | Agreement of the results |
|---|---:|---:|---:|---|
| [nwergm 1.16.1 and ergm 4.12.0](../../nwergm/speed/), default settings | 8 | 3.5 | 3.3 to 5.6 | within 0.07 standard errors |
| [nwsaom 1.9.2 and RSiena 1.6.14](../../nwsaom/speed/) | 27 | 3.9 | 2.0 to 14.3 | within 0.09 standard errors |
| [nwdynam 1.11.2 and goldfish 1.6.12](../../nwdynam/speed/), compiled engine | 30 | 114 | 20 to 249 | same estimates in 29 cases |
| nwdynam and goldfish, default engine | 30 | 403 | 38 to 1,991 | same estimates in 29 cases |
| [nwlsm 1.0.6 and latentnet 2.12.0](../../nwlsm/speed/) | 3 | 4.7 | 3.6 to 5.0 | similar effective sample size per draw |
| [nwsbm 1.1.0 and sbm 1.0.0](../../nwsbm/speed/), reference BLAS | 4 | 3.3 | 2.7 to 4.2 | same partition and ICL |
| nwsbm and blockmodels 1.2.1, reference BLAS | 4 | 3.2 | 2.8 to 4.2 | same partition and ICL |
| nwsbm and sbm, R with the MKL library | 1 | **0.8: R faster** | | same partition and ICL |
| [nwrem 1.7.3 and relevent 1.2.1](../../nwrem/speed/), with the Hessian (2 December) | 24 of 30 | 382 | 24 to 4,090 | within 0.01 standard errors |
| [nwalaam 1.4.2 and ALAAMEE](../../nwalaam/speed/), stochastic approximation (2 December) | 7 | 45 | 12 to 186 | within 0.13 standard errors |
| nwalaam and ALAAMEE, equilibrium expectation, 10 runs (2 December) | 7 | 114 | 81 to 175 | within 0.28 standard errors, but see the page |

In the cases in which every fit converged, the medians are about the same (3.8 for nwsaom; 108 and 391 for the two
engines of goldfish). The largest ratio against goldfish's default engine, 1,991, belongs to a case in which goldfish
did not converge; without it the largest is 765. In the `nwrem` rows, relevent timed out or was not run in 6 of the 30 cells, so
the ratios there are larger than the ones in the table. With ALAAMEE, stochastic approximation and equilibrium expectation give different estimates, so they
are compared separately; ALAAMEE ran 10 runs of equilibrium expectation, not its usual 30.

### The same comparison in two pictures

The first picture shows the time of one fit for every model and size in the reference program (across) and with the
Stata command (up): below the solid line the Stata command needed less time, and the dashed and dotted lines mark ten,
one hundred and one thousand times less. The second shows that the programs give the same answers: every dot is one
estimated quantity, and on the line the two programs agree. Both pictures come from the paper cited below, which uses
its own set of models and one common measuring protocol, so single points differ from the tables on this page and
its relational event comparison is with remverse, not relevent.

<figure>
  <img src="{{ '/assets/images/speed/fit_times.svg' | relative_url }}" alt="Seven panels, one per model family, each a scatter of the time of one fit in the reference program against the time with the Stata command on logarithmic scales; nearly all points lie well below the line of equal time">
  <figcaption>Time of one fit, reference program against Stata command, by model family.</figcaption>
</figure>

<figure>
  <img src="{{ '/assets/images/speed/agreement.png' | relative_url }}" alt="Seven panels, one per model family, each a scatter of the estimates of the reference program against those of the Stata command; the points lie on the diagonal">
  <figcaption>Estimates of the reference program against those of the Stata command, by model family.</figcaption>
</figure>

### What a ratio does not show

- **Not the same work.** The programs do not always do the same amount of work, for example in the number of
  simulation steps or optimization runs of a fit.
- **One computer, one thread.** Several threads, another computer or other settings can change the ratios.
- **The library behind R matters.** With Intel's MKL, tried on one network, R's block model packages were faster than
  `nwsbm`. The R times of that test were not timed in the same run as those of `nwsbm`.
- **Millisecond fits** are close to the resolution of the timer; do not read their ratios as precise.

### Where the advantage comes from

None of the R packages is slow R code: ergm's and latentnet's samplers are C, RSiena's simulation and the block model
code of sbm and blockmodels are C++, and goldfish has C++ estimation engines. A difference
in time is therefore not one between compiled and interpreted code. The Stata packages run their inner loops in a
compiled plug-in written in C, with Mata driving the rest. The plug-ins update the statistics from each single change
instead of recomputing them, store networks as lists of ties where possible and, in several packages, can use threads.
These are descriptions of the design, not measurements.

Where the time goes is examined in a paper,
[Fitting Statistical Network Models in Stata with nwcommands](../../papers/grund_network_models_paper.pdf)
(unpublished manuscript, with an [online appendix](../../papers/grund_network_models_appendix.pdf)), which profiles the
programs and counts the work of a fit. The reasons differ between model families, and no single remedy would close all
the gaps. The table gives, for one profiled case of each reference program, the operation that takes most of its time;
the shares come from different kinds of measurement, so they are not comparable across rows.

| Reference program | Most of its time goes into | Share | What the Stata package does differently |
|---|---|---:|---|
| ergm | the compiled sampler | 75% | a cheaper proposal (1.5 to 2 times); it does not make fewer proposals |
| RSiena | the compiled simulation | 97% | the same number of ministeps, 3.7 to 4.3 times less time per ministep and 3.6 to 4.1 times fewer instructions |
| goldfish | preparing the event statistics | 97% | computes the statistics inside the plug-in; a fit that reuses goldfish's preparation is far quicker |
| latentnet | the search for starting values | 69% | starts from multidimensional scaling and a logistic regression |
| sbm, blockmodels | R's reference BLAS | 64% | its own arithmetic: 4.7 to 6.1 times less time per iteration; R with MKL is faster |
| remstimate (remverse) | the compiled likelihood | 93% | splits the normalizing sum; 4 to 6 evaluations instead of 37 to 100 |
| relevent | the compiled likelihood, called 47 to 282 times | more than 86% | analytic gradient and Hessian instead of finite differences |
| ALAAMEE | Python code, including calls of numpy | 75% | a proposal costs 27 to 76 nanoseconds instead of 4 to 6 microseconds |
{: .compact-table }

Most of the time of the profiled Stata fits is spent inside the compiled plug-ins: 79 to 100%, except in the two shortest
fits (0.03 and 0.04 seconds), where the share is 60% for `nwdynam` and 68% for `nwrem`. The share includes any preparation
that happens inside a plug-in. The details for ergm, RSiena, goldfish, latentnet, sbm and blockmodels, relevent,
remstimate and ALAAMEE are on the speed page of the package. The paper uses its own set of models and other releases of
the packages, so its ratios differ from the tables on this page.

---

## The packages one by one

The tables, the cases and their limits are on the speed page of each package:

- [nwergm and ergm](../../nwergm/speed/)
- [nwsaom and RSiena](../../nwsaom/speed/)
- [nwdynam and goldfish](../../nwdynam/speed/)
- [nwlsm and latentnet](../../nwlsm/speed/)
- [nwsbm, sbm and blockmodels](../../nwsbm/speed/)
- [nwrem and relevent](../../nwrem/speed/)
- [nwalaam and ALAAMEE](../../nwalaam/speed/)

---

## How we measured

- **Date and machine.** 26 November 2026, one desktop computer: Intel Core i7-12700K (8 performance and 4 efficiency
  cores), 125 GB of memory, Ubuntu 22.04.
- **One thread.** Every fit was pinned to one core, and every program was limited to one thread. Stata was
  StataNow 19.5 MP. Up to three benchmarks ran at once, each on its own physical core.
- **Versions.** `nwcommands` 3.39.0, `nwergm` 1.16.1, `nwsaom` 1.9.2, `nwdynam` 1.11.2, `nwlsm` 1.0.6, `nwsbm` 1.1.0; R 4.6.0 with its reference BLAS, `ergm` 4.12.0, RSiena 1.6.14, goldfish 1.6.12, `latentnet` 2.12.0, `sbm` 1.0.0, `blockmodels` 1.2.1.
  For the comparisons of 2 December: `nwcommands` 3.43.1, `nwrem` 1.7.3, `nwalaam` 1.4.2, relevent 1.2.1, ALAAMEE (Python 3.11.4, commit 23b80aa), on
  the same computer. Every fit was pinned to one core; for `nwrem` the number of Stata processors was not also set to one. A rerun of all `nwrem` fits on 3 December with that setting gave identical estimates, standard errors and log likelihoods, and median times 0.91 to 1.05 times those shown (within 1% in the large cells). The fits of ALAAMEE ran
  eight at a time on separate cores, those of `nwalaam` alone. A second computer did not repeat them.
- **What is timed.** Each fit ran in its own process after an untimed warm-up fit in the same process, which loads
  the code and the compiled library. The timer covers the estimation call only, not loading the data.
- **Repeats.** The two programs ran in turn. The tables show medians over up to five fits per case, seven for the ERGMs (fewer for fits over 60 seconds), with different seeds. A fit had a
  limit of 600 seconds.
- **Same data and model.** Both programs read the same data and fit the same model with their default control settings.
- **Scripts and raw timings** of this run are not yet in the public repository.

Last updated 3 December 2026.

## Notes on the figures on the home page

The package cards on the [home page](/) show one speed ratio and one coverage figure for each package. This is how they were obtained.

- \* Median over our benchmark models: one Linux computer, one thread, default settings, 26 November 2026 (goldfish: its compiled engine).
- &dagger; R with its reference linear algebra library; with Intel's MKL, tried on one network, R was faster.
- &Dagger; Measured on 2 December 2026 with later releases. REM: median over the 24 of 30 cells in which relevent finished. ALAAM: against ALAAMEE, a Python program.
- &sect; Coverage counts what the R package documents. nwsaom: 1,163 of the 1,201 effects of RSiena 1.6.6. nwergm: all 139 terms of ergm 4.12.0 (Curve with linear maps only and altkstar with an estimated decay for MPLE only are partial), and 161 of the 171 terms of ergm, ergm.multi 0.3.0, tergm 4.2.2 and ergm.count 4.1.3 (all of ergm.multi and ergm.count, five of the 15 of tergm); missing are ten edge-age terms of tergm. nwrem: all 27 effects of relevent. nwdynam: all 23 effects of goldfish 1.6.12 and all 32 combinations of effect and sub-model of its interaction-group model (some arguments are not available). nwalaam: all 78 change statistics of ALAAMEE 2.4.4. nwlsm: all 4 distribution families and all 14 model terms of latentnet 2.12.0, all 32 dyad-independent terms of ergm, all 13 models of amen 1.4.5. nwsbm: the model configurations of sbm 1.0.0 (simple, bipartite, multiplex, multipartite, with node covariates, dynamic), with the limits named in the manual. The package pages list what is missing. The programs do not always do the same amount of work: [method, all results and limits](nwcommands/speed/).
