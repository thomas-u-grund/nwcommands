---
title: "Speed"
parent: "nwalaam (ALAAM)"
nav_order: 8
description: "Run times of nwalaam 1.4.2 against the Python program ALAAMEE on seven models, with stochastic approximation and with equilibrium expectation, and what the ratios do not show."
permalink: /nwalaam/speed/
---

# Speed compared with ALAAMEE
{: .no_toc }

1. TOC
{:toc}

## Benchmark

Seven models, each fitted with five seeds: the karate club network (K1; density, activity, contagion; the exact maximum
likelihood estimates are known), the Lazega friendship network with corporate law practice as the outcome (L1), the first
wave of the Glasgow data with smoking as the outcome (G1) and four simulated networks of 50 to 500 actors (S50 to S200
and S500). ALAAMEE is a Python program (commit 23b80aa of 20 July 2025). Both programs have two estimators, stochastic
approximation (SA) and equilibrium expectation (EE), which do not give the same estimates, so each program is compared
with the other within an estimator. Median seconds over five seeds.

| Model | ALAAMEE, SA (s) | nwalaam, SA (s) | ratio | ALAAMEE, EE, 10 runs (CPU s) | nwalaam, EE, 10 runs (s) | ratio | nwalaam, EE, 30 runs (s) |
|---|---:|---:|---:|---:|---:|---:|---:|
| K1: karate club, 34 actors | 13.5 | 0.303 | 44.6 | 2,378 | 13.6 | 175 | 40.6 |
| L1: Lazega, 71 lawyers, directed | 79.4 | 2.34 | 34.0 | 3,016 | 26.6 | 114 | 79.9 |
| G1: Glasgow, 50 pupils, directed | 14.5 | 0.419 | 34.7 | 2,595 | 19.9 | 130 | 59.7 |
| S50: simulated, 50 actors | 8.94 | 0.727 | 12.3 | 3,077 | 32.4 | 95.0 | 97.2 |
| S100: simulated, 100 actors | 45.1 | 0.710 | 63.5 | 3,136 | 34.4 | 91.3 | 103 |
| S200: simulated, 200 actors | 61.1 | 0.799 | 76.4 | 3,152 | 38.8 | 81.3 | 117 |
| S500: simulated, 500 actors | 153 | 0.822 | 186 | 3,231 | 39.4 | 82.0 | 118 |
{: .compact-table }

For EE the times are those of 10 runs; ALAAMEE needs one process per run and the table gives the sum of their times, and the last column
gives `nwalaam` with its default of 30 runs.

With SA, ALAAMEE needed 9 to 153 seconds and `nwalaam` 0.3 to 2.3 seconds: 12 to 186 times as long (median 45). With EE,
10 runs of ALAAMEE needed 2,380 to 3,230 seconds (summed over the elapsed times of its 10 processes, which ran eight at a
time) and 10 runs of `nwalaam` 14 to 39 seconds (81 to 175
times as long); with 30 runs `nwalaam` needed 41 to 118 seconds.

## Agreement

- **SA.** The means of the estimates over five seeds differ by at most 0.13 standard errors of ALAAMEE, and the
  standard errors of `nwalaam` are 0.94 to 1.03 times those of ALAAMEE. On the karate club all five fits of `nwalaam`
  converged and the mean estimates (0.534, -0.838, 1.474) are close to the exact values (0.535, -0.832, 1.461). SA of ALAAMEE gave
  estimates in only one of five seeds on this network; the others stopped with a singular covariance matrix.
- **EE.** The means differ by at most 0.002 standard errors in all models except L1, where the contagion estimate is
  0.43 with `nwalaam` and 0.48 with ALAAMEE (0.28 standard errors of its script), and varies more between seeds with
  `nwalaam` (standard deviation 0.049 against 0.011). The standard errors that the R script of ALAAMEE gives for EE are 3.6 to
  7.9 times larger than those that follow from the Fisher information of the statistics that ALAAMEE writes out, and
  the standard errors of `nwalaam` are 0.53 to 1.21 times these. The reason was not found and the script was not changed.

## Where the speed comes from

Under stochastic approximation the two programs do not do the same amount of work, so the ratio of the times does not
say what one proposal costs: a repetition of `nwalaam` is 107 proposals, and ALAAMEE takes between one and 18 repetitions
of its own loop. Equilibrium expectation lets the cost of a proposal be measured directly, because both programs make
50,000 iterations of 1,000 proposals per run: a proposal costs 4.2 to 5.7 microseconds in ALAAMEE and 27 to 76
nanoseconds in `nwalaam`, a factor of 74 to 153 (from the [paper on the model packages](../../papers/grund_network_models_paper.pdf)).

A sampling profile of ALAAMEE, which is written in Python, shows where the time goes: calls of numpy on arrays of three
to six elements, made once per proposal, hold 46 to 58% of the samples, the random number functions 14 to 18%, the
sampler loop in Python 13 to 15% and the change statistics 9 to 22%. Time inside numpy is attributed to the line of
Python that calls it, so these shares show where the samples fall, not what a change to the program would save.

## What the ratios do not show

- **SA and EE differ.** In the simulated network of 50 actors the density is about -7 with SA (standard error 3.3) and
  -2.9 with EE, against -2.5 in the simulation. Do not compare an SA fit with an EE fit.
- **ALAAMEE ran 10 EE runs, not its usual 30,** because one run takes about five minutes, and ran eight fits at a time on separate cores, so that the
  machine was somewhat loaded; `nwalaam` ran alone.
- **Not run:** ALAAMEE with 30 EE runs, directed triangle effects, goodness of fit, other numbers of threads, other
  computers, and MPNet.
- **One computer, later releases.** One Linux computer (Intel Core i7-12700K, StataNow 19.5 MP, one thread, pinned to one core);
  `nwalaam` 1.4.2 with `nwcommands` 3.43.1, measured on 2 December 2026.

The other model packages are compared with their R counterparts on the page [Speed compared with R](../../nwcommands/speed/).
