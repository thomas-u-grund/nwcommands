---
title: "Speed"
parent: "nwrem (REM)"
nav_order: 8
description: "Run times of nwrem 1.7.3 against relevent 1.2.1 on the same event sequences and effects, where nwrem is faster, where relevent did not finish, and what the ratios do not show."
permalink: /nwrem/speed/
---

# Speed compared with relevent
{: .no_toc }

1. TOC
{:toc}

## Benchmark

Simulated event sequences of 200 to 20,000 events among 20 to 100 actors, and five sets of effects (two degree effects;
four degree effects; the four degree effects plus two inertia effects `frpsndsnd frrecsnd`; two degree and two recency
effects `rsndsnd rrecsnd`; two degree and three covariate effects): 30 cells. Both programs fit the ordinal likelihood by
maximum likelihood (`rem.dyad(..., ordinal = TRUE, fit.method = "MLE", gof = FALSE)` in relevent). `nwrem` always
computes the covariance matrix, so relevent with `hessian = TRUE` is the like-for-like setting; relevent without the
Hessian is shown as well. Median seconds over the fits of a cell, up to five.

| Effects | Events / actors | relevent, Hessian (s) | relevent, no Hessian (s) | nwrem (s) | relevent / nwrem | largest difference (SE) |
|---|---|---:|---:|---:|---:|---:|
| S1: 2 degree effects | 200 / 20 | 0.145 | 0.111 | 0.006 | 24.2 | <0.01 |
|  | 1,000 / 30 | 1.12 | 0.788 | 0.011 | 102 | <0.01 |
|  | 5,000 / 20 | 3.30 | 2.53 | 0.016 | 206 | <0.01 |
|  | 5,000 / 50 | 16.6 | 12.0 | 0.025 | 665 | <0.01 |
|  | 5,000 / 100 | 58.6 | 40.4 | 0.046 | 1,274 | <0.01 |
|  | 20,000 / 100 | 399 | 331 | 0.205 | 1,947 | <0.01 |
| S2: 4 degree effects | 200 / 20 | 0.298 | 0.157 | 0.007 | 42.6 | <0.01 |
|  | 1,000 / 30 | 3.17 | 1.69 | 0.019 | 167 | <0.01 |
|  | 5,000 / 20 | 8.91 | 5.42 | 0.018 | 495 | <0.01 |
|  | 5,000 / 50 | 49.9 | 30.2 | 0.030 | 1,663 | <0.01 |
|  | 5,000 / 100 | 155 | 74.9 | 0.055 | 2,810 | <0.01 |
|  | 20,000 / 100 | timeout | 588 | 0.249 | 2,360\* | – |
| S3: S2 + 2 inertia effects | 200 / 20 | 7.22 | 3.44 | 0.011 | 657 | <0.01 |
|  | 1,000 / 30 | 109 | 48.6 | 0.056 | 1,954 | <0.01 |
|  | 5,000 / 20 | 328 | 183 | 0.145 | 2,265 | <0.01 |
|  | 5,000 / 50 | timeout | timeout | 0.637 | – | – |
|  | 5,000 / 100 | skipped | skipped | 1.31 | – | – |
|  | 20,000 / 100 | skipped | skipped | 9.48 | – | – |
| S4: 2 degree + 2 recency effects | 200 / 20 | 0.410 | 0.254 | 0.009 | 45.6 | <0.01 |
|  | 1,000 / 30 | 4.46 | 2.66 | 0.048 | 92.9 | <0.01 |
|  | 5,000 / 20 | 13.3 | 8.30 | 0.118 | 113 | <0.01 |
|  | 5,000 / 50 | 86.4 | 65.0 | 0.578 | 149 | <0.01 |
|  | 5,000 / 100 | 209 | 128 | 0.779 | 268 | <0.01 |
|  | 20,000 / 100 | timeout | timeout | 6.65 | – | – |
| S5: 2 degree + 3 covariate effects | 200 / 20 | 0.567 | 0.334 | 0.009 | 63.0 | <0.01 |
|  | 1,000 / 30 | 5.45 | 2.96 | 0.022 | 248 | <0.01 |
|  | 5,000 / 20 | 15.5 | 9.59 | 0.025 | 619 | <0.01 |
|  | 5,000 / 50 | 84.2 | 50.2 | 0.040 | 2,106 | <0.01 |
|  | 5,000 / 100 | 303 | 170 | 0.074 | 4,090 | <0.01 |
|  | 20,000 / 100 | timeout | timeout | 0.337 | – | – |
{: .compact-table }

*timeout*: no fit of relevent finished within 600 seconds. *skipped*: relevent was not run, because a smaller cell of the
same effects had timed out or taken more than 300 seconds. \* The ratio is for relevent without the Hessian, because the fit with the Hessian
timed out. The largest difference is the largest difference over the effects between the mean estimates of the two
programs, in standard errors of relevent (with the Hessian).

All 126 fits of `nwrem` finished without error, in 0.006 seconds (200 events) to 9.5 seconds (20,000 events and 100
actors, inertia effects). relevent finished 225 of its 236 fits: 5 reached the limit of 600 seconds and 6 were not run.
In the 24 cells in which relevent finished with the Hessian it needed 24 to 4,090 times the time of `nwrem` (median 382);
without the Hessian it finished in 25 cells and needed 18.5 to 2,360 times as long. The smallest ratios are in the
smallest cells and with the recency effects, the largest in the cells with 5,000 events and covariate or degree effects.
Where relevent timed out, the ratio is larger than 600 seconds divided by the time of `nwrem`. The mean estimates of the
two programs differ by at most 0.0064 standard errors of relevent.

## Where the speed comes from

The ratios here measure differences in algorithm, not between Stata and R. The cost of a fit is the number of times the
likelihood is evaluated times the cost of one evaluation, and the programs differ in both (figures from the [paper on the model packages](../../papers/grund_network_models_paper.pdf)).

- **The normalizing sum.** For every event the ordinal likelihood divides the rate of the pair that had the event by the
  sum of the rates of all ordered pairs. With 100 actors there are 9,900 pairs, so adding them up pair by pair for each
  of 20,000 events is about 200 million terms in every evaluation. `nwrem` splits the sum for the degree and covariate
  effects into a part of the sender and a part of the receiver, so an event costs of the order of the number of actors,
  plus a correction over the pairs that have been in contact for effects of pairs.
- **The number of evaluations.** `nwrem` computes the log likelihood, its analytic gradient and its analytic Hessian in
  one call of the plug-in and takes Newton steps: 4 to 6 evaluations per fit. relevent calls `optim()` without a gradient
  and approximates gradient and Hessian by finite differences: 47 to 282 calls of the objective per fit, each growing
  with the number of events times the square of the number of actors. In one cell it made 230 calls of 1.32 seconds
  where `nwrem` made 4 evaluations of 12 milliseconds.
- **remstimate** (the current R package family, remverse) also evaluates value, gradient and Hessian in compiled code,
  but takes 37 to 100 iterations, each over the complete array of events, pairs of actors and statistics; its peak
  memory rose to 27 GB for 20,000 events with inertia effects.

The differences grow with the size of the problem: from the smallest to the largest cell with two degree effects the time
grew by a factor of about 34 for `nwrem` and 3,100 for relevent. Where effects depend on pairs of actors (inertia,
recency), `nwrem` itself is slower, and the ratios are smaller.

## What the ratios do not show

- **Where relevent did not finish, nothing is known** beyond the limit of 600 seconds, so the largest cells are not in the
  median.
- **Log likelihoods** are reported on two scales: relevent gives -2 times the log likelihood. After this transformation the
  values of all 225 finished fits of relevent agree with those of `nwrem` to a relative difference of at most 3e-8.
- **One computer.** One Linux computer (Intel Core i7-12700K, StataNow 19.5 MP, R 4.6.0 with the reference BLAS). Every
  fit was pinned to one processor core with single-threaded libraries; for `nwrem` the number of Stata processors was not
  also set to one. A rerun of all `nwrem` fits on 3 December with that setting gave identical estimates, standard errors and log likelihoods, and median times 0.91 to 1.05 times those shown (within 1% in the large cells). Peak memory was not recorded. A second computer did not repeat this comparison.
- **Later releases than the other packages.** `nwrem` 1.7.3 with `nwcommands` 3.43.1 and relevent 1.2.1, measured on 2
  December 2026.
- A ratio of times is not a ratio for the same piece of work: the programs do not always do the same amount of it.

The other model packages are compared with their R counterparts on the page [Speed compared with R](../../nwcommands/speed/).
