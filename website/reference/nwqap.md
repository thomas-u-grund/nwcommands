---
title: "nwqap"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Multivariate QAP regression"
---

# `nwqap`

Multivariate QAP regression

## Syntax

```stata
nwqap 
depnet
[indepvars]
[,
perm:utations(#)
mode(mode)
type(regcmd)
typeoptions(regoptions)
detail
save(filename)
predict(newnetname)
replace
plot
name(string)
gsaving(filename)
export(filename[, options])
twoway_options
qapspp
force]
```

| | |
|---|---|
| `perm:utations(#)` | number of QAP permutations; default = 500 |
| `mode`(*[mode](nwexpand)*) | modes for expanding variables to networks |
| `type`(*[regcmd](nwqap)*) | regression command to be used for dyad dataset; default = *logit* |
| `typeoptions(regoptions)` | options to be passed on to the regression command |
| `detail` | display details of regression results and the permutation progress lines |
| `save`(*`filename`*) | save coefficients from permutations in file |
| `predict(newnetname)` | store the fitted dyad-level values (from **type()**'s own default prediction, e.g. Pr(y=1) for **logit**/**probit**, the fitted mean for **regress**) as a new valued network |
| `replace` | with `predict()`: overwrite a network of that name if it exists; see [nwoptions](nwoptions) |
| `plot` | Draw one histogram panel per coefficient (including the constant), each with a dashed reference line at the observed coefficient against its own `permutations()` null draws - the same comparison R's **sna::plot.qaptest()** draws, generalized to every coefficient in the regression |
| `name(string)` | Name for the combined graph created by `plot`; default = **qap** |
| `gsav:ing(filename)` | Save the graph (not `save()`, which saves the permutation data) to a `.gph` file; an existing file is replaced |
| `exp:ort(filename[, options])` | Write the graph with `graph export`; the file extension sets the format |
| *twoway\_options* | Other options of `twoway`, applied last; without `plot`, `saving()`, `export()` and these options give an error |
| `qapspp` | Use double semi-partialling (Dekker, Krackhardt & Snijders 2007) instead of the plain permutation p-value for every independent variable's own coefficient - see [qapspp](nwqap) below |
| `force` | Run the command although its matrices would not fit in memory (it stops with r(484) above 10,000 nodes otherwise) |

## Description

MR-QAP is a multiple regression procedure used to assess the impact of independent variables upon a dependent variable. In standard regression techniques, the typical "unit of analysis" is an individual observation. In MR-QAP analysis, the unit of analysis is a dyad, a pair of individuals who may or may not have some sort of relation connecting them to one another.

`nwqap` reshapes a network to a dataset of edges/arcs. For example, a directed network with 10 nodes is transformed in a dataset with 90 dyads (selfloops are not permitted).

The dependent variable is *y\_ij*, indicating the network relationship between nodes *i* and *j*.

Independent variables can be other [networks](netname) or normal `variables`. Normal variables are expanded to networks of the same size as the dependent network using [nwexpand](nwexpand). The default **mode** is **"same"** (see [here](nwexpand) for other modes. When more than one `varname` is specified as independent variable, different modes can be selected for each variable, e.g. **mode(same dist invdist)** chooses mode **"dist"** for the second `varname` that appears as independent variable.

`nwqap` performs the regression specified in **type()**, by default `logit` regression is choosen. But notice that any other type of regression can be used (e.g. `probit`, `xtmixed`). Furthermore, options are passed on to the selected regression command with **typeoptions()**. This gives a lot of flexibility to perform dyad-level regression. For example instead of logistic regression one can use probit regression with option *asis*:

- **nwqap glasgow2 glasgow1, type(probit) typeoptions(asis)**

The raw output of this dyad-level regression is displayed with option **detail**.

`predict(newnetname)` stores **type()**'s own fitted dyad-level values - whatever statistic that regression command's own default `predict` reports (predicted probability for **logit**/**probit**/**cloglog**, the fitted linear mean for **regress**, etc.) - as a new valued network, e.g. for comparing predicted tie probabilities against the observed network as a goodness-of-fit check. Captured from the one real (non-permuted), observed-data regression this command already runs internally to obtain **type()**'s own coefficients - not from any of the `permutations(int)` null-model draws. The diagonal (excluded from estimation, like every self-tie in this command's dyadic reshaping) is set to 0 in the resulting network. A name collision with an existing network is handled the same non-destructive way every other network-creating command in this package handles it (auto-renamed with a warning, unless *newnetname* is free).

Once a dataset is assembled and a regression is carried out, the resulting coefficients indicate the direction of the effect of independent variables upon the dependent variable. However, calculating the standard error of these coefficients has been shown to lead to biased results when autocorrelation exists - which occurs, for instance, when interpersonal relations determine individual behavior (Krackhardt 1988).

Since this method is employed to test hypotheses that suggest interpersonal relations matter, a different significance test is needed. The second step of QAP regression, therefore, is to repeatedly permute rows and columns of the matrix representing the dependent variable and after each permutation to re-compute regression coefficients. Indicators of statistical significance report the proportion of results from randomly altered matrices with regression coefficients as high as those from the unaltered dependent variable matrix (Krackhardt 1987).

In this second step, `nwqap` randomly permutes rows and columns (together) of the dependent matrix (dependent network) and recomputes the regression, storing all coefficients. By default this step is repeated 500 times. The number of permutations can be changed with the option **permutations**. The coefficients of all these permutations are saved with `save(filename)`. Based one the distribution of coefficients, `nwqap` calculates adjusted p-values and saves them in *e(pvalues)*.

`plot` draws this same permutation distribution visually: one histogram panel per coefficient (the constant included), each with a dashed vertical line at that coefficient's real, unpermuted value against a histogram of its own `permutations()` null draws - the standard visual check for a QAP test (is the real coefficient out in the tail of what pure permutation produces, or comfortably inside it?), the same comparison R's **sna** package's **plot.qaptest()** draws for a single coefficient, generalized here to every coefficient in the regression at once. Grayscale by design, matching every other plot this package produces.

*References*

Grund, T. and Densley, J. (2012). "Ethnic Heterogeneity in the Activity and Structure of a Black Street Gang." European Journal of Criminology, Vol. 9, Issue 3, pp. 388-406.

Krackhardt, David. (1987). "QAP Partialling as a Test of Spuriousness." Social Networks 9: 171-186.

Krackhardt, David. (1988). "Predicting with Networks: Nonparametric Multiple Regression Analysis of Dyadic Data." Social Networks 10: 359-381.

## qapspp - double semi-partialling

Plain MR-QAP's own standard permutation test (the default, no `qapspp`) permutes the WHOLE dependent network at once and refits the FULL model on every permuted draw - a valid test that a variable has SOME association with the outcome, but not a valid test that it has an association *net of the other independent variables*, since permuting the whole network scrambles every variable's own relationship to it simultaneously, not just the one being tested. This is exactly the "QAP partialling" problem Krackhardt (1987) originally identified.

`qapspp` instead uses the double semi-partialling (DSP) of Dekker, Krackhardt and Snijders (2007, "Sensitivity of MRQAP Tests to Collinearity and Autocorrelation Conditions", *Psychometrika* 72(4)). For each independent variable *x\_k* in turn, *x\_k* is regressed by ordinary least squares on the other independent variables and a constant, and the rows and columns of the matrix of residuals are permuted together. The unchanged dependent network is then regressed on the other independent variables, the constant and the permuted residuals, and the *t* statistic of the permuted residuals is kept. The observed *t* statistic comes from the same regression with the residuals not permuted; it is the *t* statistic of *x\_k* in the linear regression on all independent variables. The p-value is two-sided: the share of permutation statistics at least as large in absolute value, with the observed one counted as one more draw. The *t* statistic is used because it is asymptotically pivotal; Dekker et al. found that permutation tests of this kind behave better with it than with the coefficient itself. This is the procedure of `netlm(..., nullhyp = "qapspp")` in the R package `sna`.

The observed *t* statistics are stored in `e(dsp_t)`. They are not to be compared with a *t* table, and the printed table does not show them. `e(V)` holds, on its diagonal, the variance of the permutation distribution of each linear coefficient. The constant keeps the p-value of the plain permutation, because semi-partialling is not defined for it. The test is always a linear one, whatever `type()` is: for a logit or probit model the printed coefficients are those of the model, and the p-values come from the linear regression.

Up to nwcommands 3.39.0, `qapspp` also residualized the dependent network and compared coefficients instead of *t* statistics. Its p-values differ from those of the present version.

## Missing values

A pair of nodes with a missing value in the dependent network or in any independent variable is left out of the regression. An attribute that is missing for a node makes every pair that needs it missing (in the default `mode(same)` too: two unknown values are not "different"). A note gives the number of nodes without a value and of pairs left out; **e(N)** counts the pairs used and **e(nmissing)** those left out. Each permutation moves the missing values of the permuted matrix with it and leaves out the pairs that are then missing, so the number of pairs differs a little between permutations. With `qapspp`, the observed *t* statistic is that of the linear regression on the pairs where everything is observed. Leaving pairs out is justified only if which values are missing does not depend on the unobserved values themselves; the command cannot tell.

## Network types

**Directed:** (i,j) and (j,i) both enter, also when undirected. **Valued:** with `type(logit)` (default), `probit`, `cloglog`, `scobit` a nonzero value of the dependent network is a tie (a note says so); `type(regress)` uses the values; independent networks enter with values. **Two-mode:** not supported (error 6088; use [nwproject](nwproject) first). **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

The regression runs on one observation for every dyad, in Stata memory. With `type(regress)`, 5,000 nodes need about 3 GB and 10,000 nodes about 11.6 GB. Memory is about 120 bytes per dyad, so networks above 10,000 nodes need more than 12 GB.

QAP regresses the dyads of the networks, one observation per pair of nodes, and holds about 15 matrices of *n*-by-*n* (10,000 nodes: 11.6 GB). Above 10,000 nodes the command stops at once with r(484) and a message with the memory needed (48 GB at 20,000 nodes); option `force` runs it anyway.

## Examples

```stata
. nwwebuse glasgow, nwclear
. nwqap glasgow2 glasgow1 smoke1 sport1
. nwqap glasgow2 glasgow1 smoke1 sport1, predict(glasgow2_fitted)

        Multiple Regression Quadratic Assignment Procedure

          Estimation    =  QAP
          Regression    =  logit
          Permutations  =  500
          Number of vertices=  50
          Number of arcs=  116

-----------------------+-------------------------
              glasgow2 |      Coef.    P-value
-----------------------+-------------------------
              glasgow1 |   3.652579        0
           same_smoke1 |    .514058     .018
           same_sport1 |    .217359     .394
                 _cons |  -4.125208
-----------------------+-------------------------
```
This example shows that two individuals are more likely to be friends at time2 (glasgow2) when they already were friends at time1 (glasgow1). Furthermore two individuals *i* and *j* are more likely to be friends at time2 when they both scored the same on smoking at time1 (smoke1). There is no effect for both having scored the same on sport1.

## Saving and exporting the graph

`name()` names the graph in memory, `gsaving()` writes it to a `.gph` file and `export()` writes it with `graph export`: the file extension sets the format, and `width()` and the other `graph export` options follow a comma. A graph or file of the same name is replaced; a trailing `, replace` is accepted and ignored. Other options go to `twoway` and come last, so they replace the defaults.

```stata
. nwwebuse glasgow, nwclear
. nwqap glasgow2 glasgow1 smoke1 sport1, plot export(qap.png, width(1200))
```

## Stored results

`nwqap` is an **eclass** command: results are posted with `ereturn`, so `estimates store`, `estimates table`, and other standard postestimation commands that only need *e(b)*/*e(V)* (e.g. `test`, `lincom`) work as usual. *e(V)* is a diagonal matrix built from each coefficient's own QAP-permutation variance, not a classical OLS/logit covariance matrix - dyadic network data violates the independent- observations assumption those classical formulas require, which is the entire reason QAP permutation testing exists in the first place. The data set holds one row per node, not per dyad, so fitted values cannot be stored in a variable: after `nwqap`, `predict` *newnetname* stores the dyad-level fitted values of the last model as a new valued network (the same as `predict(newnetname)` at estimation time; the values are kept in memory until the next `nwqap`, and `predict` takes no variable name, `if` or `in`; its only option is `replace`, to overwrite a network of that name).

- **Scalars**
- **e(N)** --- number of dyad-level observations
- **e(permutations)** --- number of QAP permutations
- **e(nmissing)** --- pairs of nodes left out because of a missing value

- **Macros**
- **e(cmd)** --- **nwqap**
- **e(title)** --- title of estimation
- **e(depvar)** --- name of dependent network
- **e(qap\_regcmd)** --- regression command used (**type()**)
- **e(predict)** --- **nwqap\_p**, program used by `predict` (only when **type()** has a default prediction)
- **e(fit\_directed)** --- **true** or **false**, direction of the network `predict` creates (as **e(predict)**)
- **e(fit\_labs)** --- node labels of the network `predict` creates (as **e(predict)**)

- **Matrices**
- **e(b)** --- coefficient vector
- **e(V)** --- diagonal matrix of QAP-permutation coefficient variances
- **e(pvalues)** --- matrix with QAP p-values, in the same column order as **e(b)**
- **e(dsp\_t)** --- with `qapspp`: the observed t statistics of the independent variables

## Also see

- `nwergm`, [nwpermute](nwpermute)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
