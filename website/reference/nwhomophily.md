---
title: "nwhomophily"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Generate a homophily network"
---

# `nwhomophily`

Generate a homophily network

## Syntax

```stata
nwhomophily 
varlist
,
homophily(h1 h2 ...)
density(float)
[mode(expand_mode)
nodes(integer)
name(string)
replace
xvars
undirected
ntimes(int)]
```

| | |
|---|---|
| `homophily`(*`h1 h2 ...`*) | degree of homophily for each variable in `varlist` |
| `density(float)` | density of the new network |
| `mode`(*[expand_mode](nwexpand)*) | mode used to generate probabilities for ties, one entry per variable; default = *same* |
| `nodes(integer)` | number of nodes; if not specified the number of valid cases of *`varname`* is used |
| `name(newnetname)` | name of the new random network; default = *homophily* |
| `replace` | overwrite a network of the name given in `name()` if it exists; see [nwoptions](nwoptions) |
| `xvars` | generate Stata variables for the network |
| `undirected` | generate an undirected network |
| `ntimes(int)` | number of networks to be generated, named *name*_1, *name*_2, ...; default = 1; **r(netlist)** lists them |

## Description

`nwhomophily` generates a homophily network - a network where ties between nodes *i* and *j* are more/less likely to exist when the two nodes have the same values on `varlist`. Basically, this command is a convenience wrapper for [nwdyadprob](nwdyadprob).

Each possible tie in the new network has the probability *p\_ij* to exist. These proabilities are derived from a weight *w\_ij* and the values defined in **homophily()** and **density()**.

The weight *w\_ij* is calculated on the basis of the identity/similarity of nodes *i* and *j* on variables in `varlist` (see [nwexpand](nwexpand)). By default,

*w\_ij = (varname[i] == varname[j])*, i.e. node *i* and node *j* have the same value on a variable.

Another way to calculate *w\_ij* would be using  **mode(absdistinv)**

*w\_ij = max(absdist) - abs(var[i] - var[j])* - a bounded inverse-distance transform (closer pairs score higher), not a literal *1/|diff|* reciprocal, deliberately avoiding the numerical blowup a true reciprocal would cause for near-equal values (see the caveat below)

For more information on how *w\_ij* is calculated based on **mode()** see [nwexpand](nwexpand).

The probability *p\_ij* is defined as:

*p\_ij =  (exp(w\_ij \* homophily) / (sum\_allk\_alll(exp(w\_kl \* homophily)))*

The following example generates a variable *gender* and creates networks where ties are more likely to exist between nodes with the same gender.

```stata
. nwclear
. set obs 20
. gen gender = (_n > 10) + 2
. gen genderlabel = "Name"
. label define genderlabel 2 "male" 3 "female"
. label values gender genderlabel
```
So far, we just generated the variable *gender*. The next step produces the homophily network based on this variable and a positive **homophily()** effect. The size of this effect can be interpreted just like a logistic regression coefficient for homophilious ties to exist (conditioning on **density()**).

```stata
. nwhomophily gender, density(0.05) homophily(5)
. nwplot, color(gender) layout(circle) title("homophily = 5")
. graph save g1, replace
```
Next, we produce a network with a negative homophily parameter (heterophily). In this network, ties are more likely between nodes of different gender.

```stata
. nwhomophily gender, density(0.05) homophily(-5)
. nwplot, color(gender) layout(circle) title("homophily = -5")
. graph save g2, replace
```
Lastly, let us produce a network with no homohily effect at all.

```stata
. nwhomophily gender, density(0.05) homophily(0)
. nwplot, color(gender) layout(circle) title("homophily = 0")
. graph save g3, replace
```
All three new networks can be displayed in comparison:

```stata
. graph combine g1.gph g2.gph g3.gph
```
Notice that when *nwhomophily* is used together with *z* variables in `varlist`, the option **homophily()** also needs to have *z* entries. The next example also shows how the command works with non-categorical variables. After generating a categorical variable *gender* and a metric variable *income*, this would generate a homophily network where ties are less likely to exist between individuals with the same gender (effect size = -2) and more likely to exist between individuals who have similar (not the same) income (effect size = 0.5).

```stata
. generate income = 10 * runiform()
. nwhomophily gender income, density(0.05) homophily(-2 0.5) mode(same absdistinv)
```
**mode(absdistinv)**'s own weight scales with the raw magnitude of the underlying variable (unlike **mode(same)**'s bounded 0/1 indicator) - a large *homophily()* coefficient combined with a large-magnitude variable (e.g. income in the thousands) can produce weights skewed enough that the underlying sampler fails; scale the variable (e.g. to a 0-10 range) or use a smaller *homophily()* coefficient for **absdistinv**/**distinv** in that case.

## Remarks

The program needs no additional packages: the weighted sampling of ties is built in (it gives the same sample as the user-written **gsample**, for the same random-number seed). Nothing is downloaded or installed.

A node without a value of a variable is in no group of that variable: in `mode(same)`, its pairs count as "not the same" (as in [nwexpand](nwexpand) without `keepmissing`).

## Network types

Generates a one-mode network. **Directed:** directed by default, `undirected` for undirected. **Valued:** no, ties are 0/1. **Two-mode:** not applicable. **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Limits

The tie probabilities are an *n*-by-*n* matrix and the ties are drawn with these weights from all dyads ([nwdyadprob](nwdyadprob)), so the time and the memory grow with the square of the number of nodes. Since version 3.61.0 the ties are drawn from the matrix itself (the same ties for the same seed as before): 5,000 nodes take about 12 seconds instead of 80 (Stata/BE on a Mac). Above 10,000 nodes the command stops at once with r(484) (more than 100,000,000 dyads), before any matrix is built. The memory is about 86 bytes per dyad (8.6 GB at 10,000 nodes) and the time grows like *n*^2.2 (about 70 seconds at 10,000 nodes on a Linux PC).

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [Like with like](/play/like-with-like/): Do people mostly stay inside their own group? Then read [Tutorial 15: Homophily, Assortativity & Mixing](/tutorials/15-homophily-mixing/).
<!-- try-it-first: end -->

## Also see

- [nwdyadprob](nwdyadprob)

---

*nwcommands version 3.61.3, 21 December 2026* ([check your installed version](nwversion))
