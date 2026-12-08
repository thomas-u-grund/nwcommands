---
title: "Tutorial 2: Terms and model specification"
parent: "nwergm: ERGM"
nav_order: 2
description: "How to choose and read the terms of an ERGM with nwergm: structural, degree, triad and covariate terms, nodematch and nodemix, and the decay of gwesp."
---

# Tutorial 2: Terms and model specification

**Goal.** Learn how a model is written in `nwergm` and how to read the coefficient of each kind of
term: covariate terms (`nodematch`, `nodefactor`, `nodemix`, `nodeicov`), structural terms (`mutual`)
and triad terms (`gwesp`, with its decay parameter).

* This is Tutorial 2. It builds on [Tutorial 1: A first ERGM](/nwergm/tutorial-1-first-ergm/),
  which fits a first model and explains `edges`, MPLE and MCMLE.
* You need the core `nwcommands` and the package `nwergm` (see [Install](../install/)).

**Data.** Two networks that ship with `nwcommands` and are loaded with `nwwebuse`: `gang`, co-offending
among 54 members of a London youth gang (undirected, with attributes such as `Birthplace`, `Residence` and
`Prison`; collected by Grund and Densley, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), and
`lazega`, the friendship network among 71 lawyers of a law firm (directed, with `practice`, `seniority` and
others). The commands below were run with `nwergm` 1.19.0 and the core 3.52.2; the complete script and log
are in [example.do](example.do) and [example.log](example.log). Models fitted by Monte Carlo involve
simulation, so a repetition with another `seed()` gives slightly different numbers.
Output is shortened to the coefficient table and the log-likelihood line; `...` marks what is left out.

## How a model is written

```stata
nwergm netname, structural(edges term1 term2(...) ...) [options]
```

A model is a list of terms written as in R's `ergm`, inside `structural()`. `edges` is required (it
is the intercept). Each coefficient is the change in the log-odds of a tie when the statistic of the
term grows by one, given everything else in the model. Arguments are written as in R:
`gwesp(decay=0.5 fixed)` is a fixed decay, and without `fixed` the decay is estimated (the curved
term). One restriction: nodal attributes must be **numeric**, so a string variable has to be encoded
first (the categorical terms such as `nodematch()` also take a string variable, which is encoded for
the duration of the command).

The terms can equally be written as options of `nwergm`: `nwergm netname, edges nodematch(x) gwesp(0.5)`
is the same model as `nwergm netname, structural(edges nodematch(x) gwesp(decay=0.5 fixed))`, with the same
coefficients and output, and the two ways can be mixed in one call (a term is given once, in either
place). The first part of this tutorial uses `structural()`; the models of the Lazega network use the
options, as the other tutorials do, and the last model is fitted with a mixture of both. The table in
[Terms](../terms/) lists every term in both forms.

## Covariate terms on the gang network

```stata
. nwwebuse gang, nwclear
. tabulate Birthplace
. tabulate Prison
```

`Birthplace` is a numeric variable with value labels: 1 Caribbean, 2 East Africa, 3 UK and 4 West Africa.
`Prison` is 1 for a member who has been to prison and 0 otherwise. With only `edges` the coefficient is the
log-odds of the density of the network:

```stata
. nwergm gang, structural(edges)

Exponential-family random graph model

Network:               =  gang
Nodes:                 =  54
Ties:                  =  133
Directed:              =  No
Estimation:            =  MPLE

------------------------------------------------------------------------------
        gang | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------+----------------------------------------------------------------
       edges |  -2.278231   .0910451   -25.02   0.000    -2.456676   -2.099786
------------------------------------------------------------------------------

Maximum pseudolikelihood estimate; this is the maximum likelihood estimate only if the model is
dyad-independent.

             Null Deviance:    1983.8  on 1431 degrees of freedom
         Residual Deviance:     885.2  on 1430 degrees of freedom

Log-likelihood:  -442.5971 (df = 1)   AIC:     887.2   BIC:     892.5
```

`nodematch(Birthplace)` adds one statistic: the number of ties between members born in the same place.

```stata
. nwergm gang, structural(edges nodematch(Birthplace))
...
--------------------------------------------------------------------------------------
                gang | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
---------------------+----------------------------------------------------------------
               edges |  -2.595255   .1239024   -20.95   0.000    -2.838099    -2.35241
nodematch_Birthplace |   .8522854    .184398     4.62   0.000     .4908721    1.213699
--------------------------------------------------------------------------------------
...
Log-likelihood:  -432.2406 (df = 2)   AIC:     868.5   BIC:     879.0
```

The coefficient is 0.85: the odds of a tie between two members born in the same place are exp(0.85), about
2.3 times the odds for members born in different places. Adding residence and prison works the same way, one
coefficient per variable:

```stata
. nwergm gang, structural(edges nodematch(Birthplace Residence Prison))
...
--------------------------------------------------------------------------------------
                gang | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
---------------------+----------------------------------------------------------------
               edges |  -2.773275   .1918032   -14.46   0.000    -3.149202   -2.397347
nodematch_Birthplace |   .8636333   .1847897     4.67   0.000     .5014522    1.225814
 nodematch_Residence |   .1755271   .1848984     0.95   0.342    -.1868671    .5379212
    nodematch_Prison |   .1551435   .1839659     0.84   0.399     -.205423      .51571
--------------------------------------------------------------------------------------
...
Log-likelihood:  -431.4483 (df = 4)   AIC:     870.9   BIC:     892.0
```

Only birthplace stands out (0.86, p < 0.001). Sharing a residence (0.18, p = 0.342) or the same prison
history (0.16, p = 0.399) adds little. Every term so far depends only on the attributes of the two members,
so the model is **dyad-independent**: `nwergm` reports the maximum pseudolikelihood estimate (MPLE), which
for such a model is the maximum likelihood estimate, and no simulation is needed.

### Pooled or differential homophily

`nodematch` pools all levels of an attribute into one coefficient. `nodematchdiff()` gives one
coefficient per level, so you can see whether homophily is equally strong for every birthplace:

```stata
. nwergm gang, structural(edges nodematchdiff(Birthplace))
...
----------------------------------------------------------------------------------------
                  gang | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-----------------------+----------------------------------------------------------------
                 edges |  -2.595255   .1239024   -20.95   0.000    -2.838099    -2.35241
nodematch_Birthplace_1 |   1.283068   .3255935     3.94   0.000     .6449167     1.92122
nodematch_Birthplace_2 |    2.18979   .5414144     4.04   0.000     1.128637    3.250942
nodematch_Birthplace_3 |   .1973594   .2505646     0.79   0.431    -.2937383    .6884571
nodematch_Birthplace_4 |   1.762346   .2951117     5.97   0.000     1.183937    2.340754
----------------------------------------------------------------------------------------
...
Log-likelihood:  -418.0698 (df = 5)   AIC:     846.1   BIC:     872.5
```

The preference for members born in the same place is clear among those born in the Caribbean (1.28), East
Africa (2.19) and West Africa (1.76), but not among those born in the UK (0.20, p = 0.431). The pooled
coefficient of 0.85 hides this difference.

### Activity by group and mixing between groups

`nodefactor()` asks whether members of a group have more ties overall: one coefficient per level, the
first level being the reference, as in R. `nodemix()` gives one coefficient per cell of the mixing
matrix, again with the first cell as the reference:

```stata
. nwergm gang, structural(edges nodematch(Birthplace) nodefactor(Birthplace) nodemix(Prison))
...
-----------------------------------------------------------------------------------------
                   gang | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
------------------------+----------------------------------------------------------------
                  edges |  -2.440038   .2945687    -8.28   0.000    -3.017382   -1.862694
   nodematch_Birthplace |    1.19277   .1958198     6.09   0.000     .8089703     1.57657
nodefactor_Birthplace_2 |   .0565505    .218757     0.26   0.796    -.3722053    .4853063
nodefactor_Birthplace_3 |  -.7065825   .1534339    -4.61   0.000    -1.007307   -.4058576
nodefactor_Birthplace_4 |    .018591   .1657863     0.11   0.911    -.3063442    .3435262
     nodemix_Prison_0_1 |    .168678   .2339259     0.72   0.471    -.2898083    .6271644
     nodemix_Prison_1_1 |   .7621636   .2621749     2.91   0.004     .2483103    1.276017
-----------------------------------------------------------------------------------------
...
Log-likelihood:  -409.7101 (df = 7)   AIC:     833.4   BIC:     870.3
```

The reference for `nodefactor` is the Caribbean-born group. The UK-born (`nodefactor_Birthplace_3`,
-0.71) have fewer ties, given the other terms; the East and West African-born do not differ clearly. This is
a statement about how many ties members have, not about with whom they offend. The two `nodemix_Prison`
cells are measured against ties between two members who have not been to prison: ties between two who have
are more frequent (0.76, p = 0.004), while mixed pairs do not differ clearly.

## Dyad-dependent terms on the Lazega network

A term such as `mutual` (the number of reciprocated pairs) depends on more than one dyad at a time, so
the model is dyad-dependent. `nwergm` then switches to Monte Carlo maximum likelihood on its own, and
`seed()` makes the simulation repeatable. As in R's `ergm`, the number of simulated networks adapts to the model (the iteration counts below differ between models for this reason). `nodeicov()` is the effect of a numeric attribute on
**receiving** ties.

```stata
. nwwebuse lazega, nwclear
. encode practice, generate(prac)
```

```stata
. nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority)
...
------------------------------------------------------------------------------------
         lazega_fr | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------------+----------------------------------------------------------------
             edges |  -2.509987   .1112197   -22.57   0.000    -2.727974   -2.292001
            mutual |   .9891673    .152539     6.48   0.000     .6901962    1.288138
    nodematch_prac |   .9062105   .0950595     9.53   0.000     .7198972    1.092524
nodeicov_seniority |  -.0066358   .0022502    -2.95   0.003    -.0110462   -.0022254
------------------------------------------------------------------------------------

MCMLE converged after 3 iteration(s).
...
Log-likelihood: -1697.5977 (df = 4)   AIC:    3403.2   BIC:    3429.2
```

`mutual` is 0.99: friendships are strongly reciprocal. Lawyers of the same practice are more likely to
be friends, and the negative `nodeicov_seniority` says that lawyers with a higher value of `seniority`
receive slightly fewer friendship nominations.

### The decay of gwesp

Friends of friends tend to become friends. `gwesp(decay)` counts tied pairs that have shared partners,
with diminishing weight for each additional partner; `decay` sets how fast the weight diminishes (a
small decay means that the second and third shared partner add little, a large decay that each shared
partner counts nearly fully). The right value is an empirical question. Here are two values:

```stata
. nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(0.5) seed(1)
...
------------------------------------------------------------------------------------
         lazega_fr | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------------+----------------------------------------------------------------
             edges |  -3.318445   .1335225   -24.85   0.000    -3.580144   -3.056746
            mutual |   .8058073   .1547052     5.21   0.000     .5025907    1.109024
    nodematch_prac |   .7113241   .0808705     8.80   0.000     .5528208    .8698274
nodeicov_seniority |  -.0044112   .0017983    -2.45   0.014    -.0079358   -.0008866
         gwesp_0.5 |   .4896686   .0639934     7.65   0.000     .3642438    .6150933
------------------------------------------------------------------------------------

MCMLE converged after 6 iteration(s).
...
Log-likelihood: -1667.5431 (df = 5)   AIC:    3345.1   BIC:    3377.6
Monte Carlo standard error of the log-likelihood:  .31731
```

```stata
. nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(1) seed(1)
...
------------------------------------------------------------------------------------
         lazega_fr | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------------+----------------------------------------------------------------
             edges |  -3.174441   .1088259   -29.17   0.000    -3.387736   -2.961146
            mutual |   .7959325   .1652927     4.82   0.000     .4719648      1.1199
    nodematch_prac |   .6906735   .0844029     8.18   0.000      .525247    .8561001
nodeicov_seniority |  -.0044404   .0017035    -2.61   0.009    -.0077793   -.0011016
           gwesp_1 |   .3276536   .0366647     8.94   0.000     .2557922     .399515
------------------------------------------------------------------------------------

MCMLE converged after 6 iteration(s).
...
Log-likelihood: -1666.6226 (df = 5)   AIC:    3343.2   BIC:    3375.8
Monte Carlo standard error of the log-likelihood:  .27572
```

Both values give a clearly positive closure effect and similar other coefficients, but the two
`gwesp` coefficients cannot be compared by size, because the statistic is scaled differently. Compare
the models through the log-likelihood, AIC and BIC (see [Tutorial 4](../tutorial-4-missing-comparing/)):
here -1667.5 for decay 0.5 and -1666.6 for decay 1, a small difference. To let the data choose the
decay, the curved term `gwespfree()` estimates it as a parameter.

### Adding a degree term

Terms for the degree distribution (`gwidegree()`, `gwodegree()`, `degree()`, `kstar()` and others)
are added in the same way:

```stata
. nwergm lazega_fr, edges mutual nodematch(prac) nodeicov(seniority) gwesp(0.5) gwidegree(0.5) seed(1)
...
------------------------------------------------------------------------------------
         lazega_fr | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------------+----------------------------------------------------------------
             edges |  -3.364308   .1413717   -23.80   0.000    -3.641391   -3.087224
            mutual |   .8053138   .1612583     4.99   0.000     .4892534    1.121374
    nodematch_prac |   .7135008   .0794225     8.98   0.000     .5578355    .8691661
nodeicov_seniority |  -.0046807   .0018154    -2.58   0.010    -.0082388   -.0011226
         gwesp_0.5 |   .5081486   .0673715     7.54   0.000     .3761029    .6401944
     gwidegree_0.5 |   1.576342   1.932898     0.82   0.415    -2.212069    5.364753
------------------------------------------------------------------------------------

MCMLE converged after 8 iteration(s).
...
Log-likelihood: -1667.0506 (df = 6)   AIC:    3346.1   BIC:    3385.2
Monte Carlo standard error of the log-likelihood:   .30686
```

The coefficient of the in-degree term (1.58) is small relative to its standard error (1.93), so it adds
nothing here. Keep a term only if it answers your question or improves the model.

### The same model with both ways of writing

The terms of the model with `gwesp(0.5)` above can be split between the options and `structural()` in any
way; the model, and the numbers, do not change. Here `mutual` stays an option and the other terms are in
`structural()`:

```stata
. nwergm lazega_fr, edges mutual structural(nodematch(prac) nodeicov(seniority) gwesp(decay=0.5 fixed)) seed(1)
...
------------------------------------------------------------------------------------
         lazega_fr | Coefficient  Std. err.      z    P>|z|     [95% conf. interval]
-------------------+----------------------------------------------------------------
             edges |  -3.318445   .1335225   -24.85   0.000    -3.580144   -3.056746
            mutual |   .8058073   .1547052     5.21   0.000     .5025907    1.109024
    nodematch_prac |   .7113241   .0808705     8.80   0.000     .5528208    .8698274
nodeicov_seniority |  -.0044112   .0017983    -2.45   0.014    -.0079358   -.0008866
         gwesp_0.5 |   .4896686   .0639934     7.65   0.000     .3642438    .6150933
------------------------------------------------------------------------------------

MCMLE converged after 6 iteration(s).
...
```

These are the coefficients of the `gwesp(0.5)` model above, digit for digit. In `structural()` the term
`gwesp(decay=0.5 fixed)` has a fixed decay; `gwesp(decay=0.5)` without `fixed` would be the curved term with
an estimated decay, as in R.

## Things to try

- Replace `nodematch(prac)` by `nodematchdiff(prac)` and see whether homophily differs between the
  two practices.
- Add `nodeocov(seniority)` (the effect on **sending** ties).
- Fit the Lazega model with `gwesp(0.25)` and with `gwesp(0.75)` and compare AIC with `estimates stats`.
- Try `edgecov(lazega_cow)` to ask whether lawyers who are co-workers are friends; a dyadic covariate
  is another network in memory.
- `help nwergm` lists all term options; [Terms](../terms/) is a map of the families.

## Where next

[Tutorial 3](../tutorial-3-diagnostics/) shows how to check that a Monte Carlo fit can be trusted and
how well the fitted model reproduces the network.
