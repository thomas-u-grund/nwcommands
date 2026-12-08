---
title: "Tutorial 1: A first ERGM"
parent: "nwergm: ERGM"
nav_order: 1
description: "Exponential-family random graph models with the nwergm package: a first model, missing data, information criteria and goodness of fit."
---

# Tutorial 1: A first ERGM

> **Display of the tables.** The coefficient tables on this page were produced before `nwergm` 1.8.0. From 1.8.0 on, a table prints the full term names and leaves out the confidence-interval columns when `linesize` is below 100; the option `ci` brings the intervals back (the names are then cut as before), and `noci` leaves them out. The numbers are the same.

{: .note }
> **Try it first.** [*What makes a tie likely?*](/play/ergm-ties/): Four pairs are not friends yet. Which tie is most likely to appear next? A short exercise in the browser, about five minutes, no Stata needed.


Every tutorial so far has treated a network's structure as a fixed thing to *describe* — count
ties, compute centrality, extract a path. An **exponential-family random graph model (ERGM)**
turns that around: instead of describing one observed network, it asks what statistical process
could plausibly have *generated* it, and estimates that process from the data.

{% include video.html key="ergm1" %}

## Installing nwergm

`nwergm` is its own package (GPL-3), separate from the core `nwcommands`. Install the core first
(see [Installation & Setup](/tutorials/01-installation-setup/)), then the model packages:

```stata
nwinstall, models
```

(`nwinstall, everything` does the core and the models in one step; `nwinstall, modelpkg(nwergm)` installs this package only.) Check what you have with
`nwergm version`, which prints the package release and stores it in `r(version)`:

```stata
. nwergm version
nwergm version 1.6.0, 13nov2026
```


The same page of output also names the core package and the native plugin the package uses. The
examples below were run with nwergm 1.6.0 and the core `nwcommands` 3.22.0.

## The idea

An ERGM models the probability of the entire observed network as a function of a handful of
network statistics — how many ties there are, whether ties tend to cluster into triangles,
whether nodes with the same attribute tend to tie to each other, and so on. Each statistic gets
its own coefficient, estimated so that the statistics of the *observed* network are about as
likely as possible under the fitted model. A coefficient's sign and size then say whether that
particular structural or covariate effect makes a tie more or less likely, holding the others
fixed — the same logic as a logistic regression coefficient, because a dyad-independent ERGM
*is* one.

## A minimal example

Every `nwergm` model needs an `edges` term — it plays the role of the intercept, and by itself
gives a model where every potential tie is equally likely:

(The terms are written here as options, `nwergm net, edges nodecov(wealth)`. The same model can be written as one
R-style termlist, `nwergm net, structural(edges nodecov(wealth))`, which is what [Tutorial 2](../tutorial-2-terms/)
recommends and uses; both give the same fit.)

```stata
. nwwebuse florentine, nwclear
```

```stata
. nwergm flomarriage, edges

Exponential-family random graph model

Network:               =  flomarriage
Nodes:                 =  16
Ties:                  =  20
Directed:              =  No
Estimation:            =  MPLE

------------------------------------------------------------------------------
 flomarriage | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------+----------------------------------------------------------------
       edges |  -1.609438    .244949    -6.57   0.000    -2.089529   -1.129347
------------------------------------------------------------------------------

Maximum pseudolikelihood estimate; this is the maximum likelihood estimate only if the model is dyad-independent.

             Null Deviance:     166.4  on 120 degrees of freedom
         Residual Deviance:     108.1  on 119 degrees of freedom

Log-likelihood:   -54.0673 (df = 1)   AIC:     110.1   BIC:     112.9
```


That coefficient isn't arbitrary — for an edges-only model it's exactly the log-odds of the
network's own density: `flomarriage` has 20 ties out of 120 possible dyads (density ≈ 0.167), and
`logit(0.167) ≈ -1.609`, matching the output above. Because every term here is dyad-independent,
the pseudolikelihood estimate *is* the maximum likelihood estimate, and the footer reports the
log-likelihood, AIC and BIC.

Adding a covariate asks a real question: are wealthier families more likely to have married
into each other?

```stata
. nwergm flomarriage, edges nodecov(wealth)

Exponential-family random graph model

Network:               =  flomarriage
Nodes:                 =  16
Ties:                  =  20
Directed:              =  No
Estimation:            =  MPLE

--------------------------------------------------------------------------------
   flomarriage | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
---------------+----------------------------------------------------------------
         edges |  -2.594929   .5360561    -4.84   0.000     -3.64558   -1.544278
nodecov_wealth |   .0105459   .0046743     2.26   0.024     .0013845    .0197073
--------------------------------------------------------------------------------

Maximum pseudolikelihood estimate; this is the maximum likelihood estimate only if the model is dyad-independent.

             Null Deviance:     166.4  on 120 degrees of freedom
         Residual Deviance:     103.1  on 118 degrees of freedom

Log-likelihood:   -51.5543 (df = 2)   AIC:     107.1   BIC:     112.7
```


`nodecov_wealth` is positive and significant (p = 0.024): combined family wealth is associated
with a higher chance of a marriage tie, controlling for the baseline density captured by `edges`.
`estat ic` repeats the information criteria in a table that is convenient for comparing models:

```stata
. estat ic

Akaike's information criterion and Bayesian information criterion

-----------------------------------------------------------------------------
       Model |        N     ll(null)    ll(model)    df       AIC       BIC
-------------+---------------------------------------------------------------
 flomarriage |      120      -83.178      -51.554     2    107.11    112.68
-----------------------------------------------------------------------------
Note: BIC uses N = number of informative dyads.
```


## Triadic closure and MCMC estimation

Terms that depend on other ties, such as `gwesp()` (geometrically weighted edgewise shared
partners, a smooth measure of triadic closure), make the model dyad-dependent. `nwergm` then
switches to Monte Carlo maximum likelihood on its own; `seed()` makes the run reproducible:

```stata
. nwergm flomarriage, edges gwesp(.5) seed(1)

Exponential-family random graph model

Network:               =  flomarriage
Nodes:                 =  16
Ties:                  =  20
Directed:              =  No
Estimation:            =  MCMLE
MCMC sample size:      =  243

------------------------------------------------------------------------------
 flomarriage | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------+----------------------------------------------------------------
       edges |  -1.690738   .3545529    -4.77   0.000    -2.385649   -.9958271
    gwesp_.5 |   .0917401   .2463391     0.37   0.710    -.3910756    .5745558
------------------------------------------------------------------------------

MCMLE converged after 1 iteration(s).
Evaluating log-likelihood at the estimate (bridge sampling with 16 bridges) ...

             Null Deviance:     166.4  on 120 degrees of freedom
         Residual Deviance:     108.0  on 118 degrees of freedom

Log-likelihood:   -53.9960 (df = 2)   AIC:     112.0   BIC:     117.6
Monte Carlo standard error of the log-likelihood:  .01282
```


As in R's `ergm`, the number of simulated networks is adaptive: `nwergm` keeps sampling until the effective sample size is large enough, so the "MCMC sample size" line reports the number of draws that this particular fit needed (243 here), not a fixed setting. The tutorial on diagnostics shows how to check a fit.

Here the closure term is small and not significant once the density is accounted for, in line
with the wealth effect being the more important explanation for these marriages.

## Goodness of fit

`estat gof` simulates networks from the fitted model and compares the observed network with them
on the model's own statistics and on geodesic distances, degrees and edgewise shared partners
(output shortened to the first two tables):

```stata
. estat gof

Goodness of fit: model statistics (100 simulated networks)
------------------------------------------------------------------
   Statistic |  Observed       Min      Mean       Max  MC p-value
-------------+----------------------------------------------------
       edges |        20        11     20.87        34        0.98
    gwesp_.5 |      8.39     -0.00      8.62     25.85        0.80
------------------------------------------------------------------

Goodness of fit: minimum geodesic distance (100 simulated networks)
------------------------------------------------------------------
    Distance |  Observed       Min      Mean       Max  MC p-value
-------------+----------------------------------------------------
           1 |        20        11     20.87        34        0.98
           2 |        35         7     34.23        63        1.00
           3 |        32         1     27.46        41        0.72
           4 |        15         0     12.58        24        0.72
           5 |         3         0      4.09        14        1.00
           6 |         0         0      1.33        10        1.00
           7 |         0         0      0.46         7        1.00
           8 |         0         0      0.16         3        1.00
           9 |         0         0      0.03         1        1.00
         Inf |        15         0     18.79       101        1.00
------------------------------------------------------------------
```

A Monte Carlo p-value close to zero for a statistic means the model does not reproduce that
feature of the network; here none of the tables flags a problem.
After an MCMC fit, `estat mcmcdiag` reports diagnostics of the simulation itself.

## Where to go from here

`nwergm` follows the R package `ergm` closely: besides the terms above it has homophily and mixing terms
(`nodematch()`, `nodefactor()`, `nodemix()`), degree and star terms, directed and two-mode
variants, curved terms with an estimated decay (`gwespfree()`), constraints, `predict`, and the
handling of missing dyads (they are dropped from the likelihood, as in R). See the
[`nwergm` reference page](../../reference/nwergm) for the package, its help file and the full
term list.
