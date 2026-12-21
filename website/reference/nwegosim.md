---
title: "nwegosim"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Similarity of ego and alters on a node attribute (homophily of each node)"
---

# `nwegosim`

Similarity of ego and alters on a node attribute (homophily of each node)

## Syntax

```stata
nwegosim
[netname]
,
att:ribute(varname)
gen:erate(newvarname)
[type(categorical|continuous)
ties(any|out|in|reciprocated)
corr:ection(#)
m:ethod(methodlist)
norm:alize(none|additive|ratio|interval)
replace]
```

| | |
|---|---|
| `att:ribute`(*varname*) | **Required.** The node attribute, a variable of the data set (row *i* is node *i*) |
| `gen:erate`(*newvarname*) | **Required.** Start of the names of the new variables, see [New variables](nwegosim) |
| `type(string)` | `categorical` or `continuous`; default: categorical for a string variable, continuous for a numeric variable |
| `ties(string)` | which ties of ego are used: `out` (ties it sends; the default), `in` (ties it receives), `any` (a tie in either direction) or `reciprocated` (ties in both directions) |
| `corr:ection(#)` | categorical attribute: a number added to each cell of ego's 2 x 2 table before Yule's Q, the odds ratio and the log odds; default 0; 0.5 is the Haldane-Anscombe correction |
| `m:ethod(methodlist)` | continuous attribute: any of `zegers`, `minovermax`, `absdiff`, `sqdiff`, `product`, `negabsdiff`, or `all`; default `negabsdiff` |
| `norm:alize(string)` | continuous attribute: rescale it first: `none` (default), `additive` (subtract the mean), `ratio` (divide by the root of the sum of squares around the mean) or `interval` (z-scores) |
| `replace` | replace existing variables with these names |

## Description

For every node (ego), `nwegosim` measures how much the nodes it is tied to resemble it on one attribute: the homophily of each node. The measures are saved as new variables, so that they can be used in a regression or a plot.

**Categorical attribute.** For ego, every other node with a known category is a case, and the network is dichotomized (a tie is a value above 0). Ego's 2 x 2 table has the cells *a* (tie, same category), *b* (tie, other category), *c* (no tie, same category) and *d* (no tie, other category). The measures are computed from it; nothing is computed for a node without ties of the kind chosen with `ties()`.

**Continuous attribute.** For each other node, the similarity of the two nodes on the attribute is calculated with the chosen `method()`; the measure of ego is the Pearson correlation, over all other nodes, between the tie value of ego to the node and this similarity (population moments). A positive value means that ego has stronger ties to nodes that are more similar.

## New variables

**Categorical attribute.**

- ***generate***\_h**** --- *H* = *a*/(*a*+*b*), the share of ego's ties that go to its own category
- ***generate***\_hstar**** --- *H\** = *H* minus the share of the other nodes in ego's category, (*a*+*c*)/*n*
- ***generate***\_coleman**** --- Coleman's index: *H\** divided by 1 - (*a*+*c*)/*n* if *H\** >= 0, by (*a*+*c*)/*n* otherwise
- ***generate***\_ei**** --- E-I index, (*b*-*a*)/(*a*+*b*)
- ***generate***\_jaccard**** --- *a*/(*a*+*b*+*c*)
- ***generate***\_yuleq**** --- Yule's Q, (*ad*-*bc*)/(*ad*+*bc*)
- ***generate***\_kappa**** --- Cohen's kappa of tie and same category, scaled by its largest value
- ***generate***\_phi**** --- phi coefficient
- ***generate***\_bona**** --- Bona's measure, (*ad* - sqrt(*abcd*))/(*ad* - *bc*)
- ***generate***\_odds**, *generate***\_logodds**** --- odds ratio *ad*/*bc* and its logarithm
- ***generate***\_fin**, *generate***\_fout**** --- *a* and *b*: the number of ties inside and outside ego's category

Each measure is missing where its denominator is 0 (for example, the odds ratio of a table with an empty cell, unless `correction()` is used). The attribute has to be known for ego.

**Continuous attribute.** One variable per method, named *generate***\_***method*. The similarities of ego (value *x*) and another node (value *y*) are

- **zegers** --- 2*xy*/(*x*^2 + *y*^2) (Zegers and ten Berge 1985)
- **minovermax** --- min(*x*,*y*)/max(*x*,*y*); equal values give 1 and a value of 0 is read as 0.01
- **absdiff** --- |*x* - *y*|
- **sqdiff** --- (*x* - *y*)^2
- **product** --- *xy*
- **negabsdiff** --- -|*x* - *y*|

**absdiff** and **sqdiff** are differences: a positive correlation means that the ties of ego go to nodes that are less like it.

## Network types

**Directed:** `ties()` chooses the direction; `any` takes the larger of the two values of a pair, `reciprocated` the smaller. An **undirected** network gives the same result for every `ties()`. **Valued:** the categorical measures dichotomize (a value above 0 is a tie); the continuous measures use the values. **Two-mode:** refused (error 6088). **Signed:** a negative value is not a tie for the categorical measures and enters the correlation of the continuous ones. **Missing ties:** a pair with a missing tie value needed by `ties()` is left out for ego, as a case of the 2 x 2 table and of the correlation; the output gives the number of missing ties. See [nwnetworktypes](nwnetworktypes).

## Remarks

A numeric attribute is read as continuous unless `type(categorical)` says that its values are category codes; with no more than five whole-number values `nwegosim` points this out.

The command needs the dense matrix of the network and refuses a network too large for it; compute it for a part of the network ([nwsubset](nwsubset), [nwkeepnodes](nwkeepnodes)).

The numbers are the same as those of the ego-alter similarity routines of the ego-network menu of UCINET (Borgatti, Everett and Johnson 2018) and were checked against the R package `xucinet` (Borgatti, Agneessens and Everett), which reproduces them, on directed and undirected, binary and valued networks with missing ties, an isolated node, missing attribute values and an attribute with a single category (largest difference below 1e-14). `correction()` is an addition of `xucinet`, not of UCINET.

## Examples

```stata
. nwwebuse lazega, nwclear
. nwegosim lazega_adv, attribute(gender) generate(_gs) type(categorical)
. sum _gs_h _gs_ei _gs_yuleq
. nwegosim lazega_adv, attribute(gender) generate(_gs) type(categorical) correction(0.5) replace
. nwegosim lazega_adv, attribute(age) generate(_as) method(all) normalize(interval)
```

## Stored results

`nwegosim` stores in `r()`:

- **Scalars**
- **`r(nodes)`** --- number of nodes
- **`r(correction)`** --- the correction (categorical attribute)
- **Macros**
- **`r(type)`** --- `categorical` or `continuous`
- **`r(ties)`** --- the `ties()` used
- **`r(attribute)`** --- the attribute
- **`r(vars)`** --- the new variables, in the order of the tables above
- **`r(method)`, `r(normalize)`** --- continuous attribute: the methods and the normalization used

## References

Borgatti, S.P., Everett, M.G. and Johnson, J.C. (2018). *Analyzing Social Networks*, 2nd ed. London: Sage.

Coleman, J.S. (1958). Relational analysis: the study of social organizations with survey methods. *Human Organization* 17, 28-36.

Krackhardt, D. and Stern, R.N. (1988). Informal networks and organizational crises: an experimental simulation. *Social Psychology Quarterly* 51, 123-140.

Zegers, F.E. and ten Berge, J.M.F. (1985). A family of association coefficients for metric scales. *Psychometrika* 50, 17-24.

## Also see

- [nwegocomp](nwegocomp), [nwegotie](nwegotie), [nwegorecip](nwegorecip), [nwhomophily](nwhomophily), [nwmixing](nwmixing), [nwassortativity](nwassortativity), [nwego](nwego)

---

*nwcommands version 3.61.1, 21 December 2026* ([check your installed version](nwversion))
