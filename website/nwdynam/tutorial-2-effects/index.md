---
title: "Tutorial 2: Effects and interpretation"
parent: "nwdynam: DyNAM"
nav_order: 2
description: "Add covariates, closure effects, recency windows and weights to a DyNAM with nwdynam, and compare models by their log likelihoods."
---

# Tutorial 2: Effects and interpretation

**Goal.** Extend the model of [Tutorial 1](../tutorial-1-first-dynam/) with actor attributes, closure effects and recency, read the new
coefficients, and decide with a likelihood-ratio test which additions earn their place.

**Data.** The same 631 emails among 144 employees of the manufacturing company (see [Tutorial 1](../tutorial-1-first-dynam/); Michalski 2020, Harvard Dataverse,
[doi:10.7910/DVN/6Z3CGX](https://doi.org/10.7910/DVN/6Z3CGX), CC0 1.0; Nurek and Michalski 2020, *Applied Sciences* 10(5), 1699; see [Data sets](../../datasets/)), plus attributes
of the employees from the company file `manufacturing_nodes`: `level`, the number of steps to the CEO in the reporting hierarchy
(0 to 5), and `division`, the branch of the CEO the employee belongs to (twelve values; we turn it into the numeric variable `div`).
Both files are loaded from the web with `nwwebuse`. You need the core `nwcommands` and `nwdynam` (see [Install](../install/)); the commands were run with `nwdynam` 1.14.1
and the core 3.57.0. Script and log: [example.do](example.do), [example.log](example.log).

## Put the attributes where `nwdynam` looks for them

Covariate effects read a variable with one row per actor, in the actor order of the network. `nwload ..., xvars`
creates exactly such a dataset (one row per actor, with the actor's label in `_nwnode`), and we then merge the attributes
into it. The merge sorts the rows, so we restore the original order afterwards. This is the one step where it is easy to
go wrong, so check the result:

```stata
. nwload mail, xvars
. gen long row = _n
. rename _nwnode label
. merge m:1 label using `actors', keep(master match) nogenerate
. sort row
. list label level div in 1/4

     +----------------------+
     | label   level    div |
     |----------------------|
  1. |  E102       2    E36 |
  2. |  E103       2    E85 |
  3. |  E104       1   E104 |
  4. |  E105       2   E104 |
     +----------------------+

. list label level div in 130/133

     +----------------------+
     | label   level    div |
     |----------------------|
130. |   E49       4    E69 |
131. |    E5       2    E36 |
132. |   E53       2    E85 |
133. |   E63       2   E104 |
     +----------------------+
```

(The 102 employees who appear in the log come first, then the 42 added isolates, each group in label order. All 144 rows
are matched. `div` is a numeric variable that carries the division as its value label, which is why `E36` is printed.)

## Homophily: do people write to others in their own division?

`same(div)` is 1 when sender and candidate belong to the same division. We fit the baseline model of Tutorial 1,
store it, add the effect, and put the two side by side:

```stata
. nwdynam mail, inertia recip indeg
. estimates store base
. nwdynam mail, inertia recip indeg same(div)
. estimates store samediv
. estimates table base samediv, b(%9.3f) stats(ll N)

--------------------------------------
    Variable |   base       samediv   
-------------+------------------------
     inertia |     1.756       1.705  
       recip |     2.880       2.830  
       indeg |     0.106       0.111  
        same |                 0.583  
-------------+------------------------
          ll | -2287.728   -2271.560  
           N |       631         631  
--------------------------------------

. lrtest samediv base

Likelihood-ratio test
Assumption: base nested within samediv

 LR chi2(1) =  32.34
Prob > chi2 = 0.0000
```

The coefficient of `same` is 0.58 with a standard error of 0.10 (z = 5.66, not shown above; the full table is in
[example.log](example.log)): an employee is `exp(0.58)`, about 1.8 times more likely to write to a colleague of the own division, over and
above repetition and reciprocation. The likelihood-ratio test agrees (chi-squared 32.34 with one degree of freedom, p < 0.001), and the other coefficients hardly move. `estimates store`,
`estimates table` and `lrtest` work on `nwdynam` results because the fit leaves `e(b)`, `e(V)` and `e(ll)` behind.
(The test is meaningful for nested models fitted to the same events.)

## Closure: do friends of friends write to each other?

`trans` counts the two-paths sender, third person, candidate on the emails so far; `nodetrans` measures how embedded the
candidate is in such structures:

```stata
. nwdynam mail, inertia recip indeg trans
...
       indeg |   .0914751    .009192     9.95   0.000     .0734592    .1094911
       trans |   .4979757   .1029408     4.84   0.000     .2962154    .6997359
...
. display "log likelihood: " %9.2f e(ll)
log likelihood:  -2276.96

. nwdynam mail, inertia recip indeg nodetrans
...
   nodetrans |   .0395802   .0229601     1.72   0.085    -.0054207    .0845811
...
. display "log likelihood: " %9.2f e(ll)
log likelihood:  -2286.28
```

`trans` is clearly positive (0.50, z = 4.84) and raises the log likelihood from -2287.73 to -2276.96: a colleague who is
reachable through a third person is more likely to be written to, beyond repetition and reciprocation, a sign of triadic closure. `nodetrans` is
small, with an interval that includes zero (p = 0.085), and the log likelihood hardly changes (-2286.28). Only the part of a
model that has support in the data is worth keeping.

## Recency and weights

By default `inertia` is 1 if the pair *ever* wrote before. Two alternatives change what "before" means:

```stata
. nwdynam mail, inertiawindow(0.5) recip indeg
...
     inertia |   1.645431   .1342069    12.26   0.000      1.38239    1.908471
       recip |   3.180657   .1264564    25.15   0.000     2.932807    3.428507
       indeg |   .1205117   .0078405    15.37   0.000     .1051447    .1358787
. display "log likelihood: " %9.2f e(ll)
log likelihood:  -2293.29

. nwdynam mail, weightedinertia recip indeg
...
     inertia |    .435188   .0507835     8.57   0.000     .3356541    .5347219
       recip |   3.448747   .1201109    28.71   0.000     3.213334    3.684161
       indeg |   .1268333   .0077187    16.43   0.000      .111705    .1419616
. display "log likelihood: " %9.2f e(ll)
log likelihood:  -2330.25
```

`inertiawindow(0.5)` counts a past email only if it was sent within the last half day (the unit
is the unit of your time variable, here days). The log likelihood falls from -2287.73 to -2293.29 with the same number of
parameters: in these days a pair that wrote earlier is as likely to write again whether the earlier email was recent or not, so cutting off
the old emails loses information; reciprocity gets stronger (3.18).
`weightedinertia` counts how many times the pair wrote instead of whether they did; this model fits clearly worse
(-2330.25): how often a pair wrote is a worse guide to the next email than whether they wrote. Models with the same number of parameters, as here, can be compared
by their log likelihood directly; the window and the weights are not nested in the plain effect, so there is no
likelihood-ratio test between them.

## A covariate in the rate model

In the rate sub-model a covariate describes the actor who acts, and is called `ego`:

```stata
. nwdynam mail, submodel(rate) indeg outdeg
. estimates store rate0
. nwdynam mail, submodel(rate) indeg outdeg ego(level)
. estimates store rate1
...
       indeg |   .0299723   .0119162     2.52   0.012      .006617    .0533276
      outdeg |   .2764382   .0178773    15.46   0.000     .2413993    .3114771
         ego |  -.1267997   .0418054    -3.03   0.002    -.2087369   -.0448626

. lrtest rate1 rate0

 LR chi2(1) =   9.23
Prob > chi2 = 0.0024
```

Each step down the hierarchy multiplies an employee's rate of writing by `exp(-0.13)`, about 0.88: people closer to the top
send emails sooner, and the improvement in fit is moderate (chi-squared 9.23, p = 0.002). This is an association in these data, not an
explanation: the level in the hierarchy is related to the tasks, the workload and the number of colleagues of an employee.

## Several variables at once

`same()`, `diff()`, `sim()`, `alter()`, `ego()` and `tertius()` take a list of variables, and every variable gets its own coefficient, named after the term and the variable. As a second characteristic of the candidate we use the number of direct reports (`span`, which is 0 for employees without subordinates; the lines that build it from the company file are in [example.do](example.do)):

```stata
. nwdynam mail, inertia recip indeg alter(level span)
...
-------------+----------------------------------------------------------------
     inertia |     1.7526     .14119    12.41   0.000     1.475873    2.029327
       recip |   2.879855   .1398525    20.59   0.000     2.605749    3.153961
       indeg |   .1038978   .0084401    12.31   0.000     .0873556      .12044
 alter_level |  -.0773313   .0493943    -1.57   0.117    -.1741424    .0194798
  alter_span |   .0010322   .0170296     0.06   0.952    -.0323452    .0344095
------------------------------------------------------------------------------
```

`alter(level span)` is the same model as `alter(level) alter(span)`: the coefficients are `alter_level` and `alter_span`, and neither is clearly different from zero here, so who the candidate is in the hierarchy adds little once repetition and reciprocation are in.

## Things to try

- Try `diff(level)` or `sim(level)` instead of `same(div)`; `sim` is exactly `-diff`, so do not enter both.
- Try `alter(level)` in the choice model: do employees write more often to people high up in the hierarchy?
- Try different window lengths for `inertiawindow()` (one day is 1) and watch the log likelihood.
- Add `recipwindow()` to give reciprocity its own window.

## Next

[Tutorial 3](../tutorial-3-limits/) looks at what the models cannot tell you with little data.
