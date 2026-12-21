---
title: "nwegocomp"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Composition of the ego networks by a node attribute"
---

# `nwegocomp`

Composition of the ego networks by a node attribute

## Syntax

```stata
nwegocomp
[netname]
,
att:ribute(varname)
gen:erate(newvarname)
[type(categorical|continuous)
ties(any|out|in|reciprocated)
ignoreown
weight:ing(analytic|none|multiply)
replace]
```

| | |
|---|---|
| `att:ribute`(*varname*) | **Required.** The node attribute, a variable of the data set (row *i* is node *i*) |
| `gen:erate`(*newvarname*) | **Required.** Start of the names of the new variables, see [New variables](nwegocomp) |
| `type(string)` | `categorical` or `continuous`; default: categorical for a string variable, continuous for a numeric variable |
| `ties(string)` | which ties define the alters of a node: `any` (a tie in either direction; the default), `out` (ties the node sends), `in` (ties it receives) or `reciprocated` (ties in both directions) |
| `ignoreown` | categorical attribute: leave out the alters that are in the category of ego |
| `weight:ing(string)` | continuous attribute: `analytic` (tie values are analytic weights; the default), `none` (every alter counts once) or `multiply` (the attribute value of an alter is multiplied by the tie value) |
| `replace` | replace existing variables with these names |

## Description

For every node (ego), `nwegocomp` describes who its alters are, in terms of one attribute, and saves the numbers as new variables. A categorical attribute (a type of workplace, a gender, an office) gives the number and the share of the alters in each category and the heterogeneity of the mix (the Blau index and the index of qualitative variation, IQV). A continuous attribute (an age, a score) gives the mean, the sum, the minimum, the maximum and the spread of the attribute among the alters.

The alters of a node are the nodes with which it has a tie that has a value above 0 (a negative value is not a tie); `ties()` says in which direction. On a valued network the tie values weigh the alters: the count of a category is the sum of the tie values to its alters (on a binary network, the number of alters). A node is not its own alter, and a node whose attribute is missing is not counted as an alter.

For one summary statistic of the alters on a variable of the data set (`mean`, `sum`, `diversity`, `proportion`, ...) with more options for the neighbourhood, such as `hop()`, see [nwaltergen](nwaltergen).

## New variables

**Categorical attribute.** The categories are the distinct values of the attribute, in the order of their values (alphabetical for a string); they are numbered 1, 2, ..., *K* and each variable label says which category is meant.

- ***generate***\_f***#*** --- number of alters in category *#*, weighted by the tie values
- ***generate***\_p***#*** --- share of the alters in category *#* (missing if the node has no alters)
- ***generate***\_blau**** --- Blau index, 1 minus the sum of the squared shares
- ***generate***\_iqv**** --- IQV, the Blau index divided by its largest possible value 1 - 1/*K* (0 if the attribute has one category)

**Continuous attribute.** The statistics are over the alters with a known value of the attribute.

- ***generate***\_avg**** --- mean (weighted by the tie values with `weighting(analytic)`)
- ***generate***\_sum**** --- sum of the attribute values of the alters (not weighted)
- ***generate***\_min**, *generate***\_max**** --- smallest and largest value
- ***generate***\_sd**** --- standard deviation (divides by the sum of the weights)
- ***generate***\_estsd**** --- estimate of the standard deviation (the divisor is reduced by one alter)
- ***generate***\_cv**** --- coefficient of variation, *\_sd*/*\_avg* (0 if the mean is 0)
- ***generate***\_num**** --- number of alters
- ***generate***\_wnum**** --- sum of the weights of the alters

A node without alters has 0 alters and missing values for the other statistics.

## Network types

**Directed:** `ties()` chooses the direction; `any` takes the larger of the two values of a pair, `reciprocated` the smaller. An **undirected** network gives the same result for every `ties()`. **Valued:** the tie values weigh the alters as described above; a value of 0 or less is no tie. **Two-mode:** refused (error 6088); project it first ([nw2project](nw2project)). **Signed:** a negative value is not a tie. **Missing ties:** a pair with a missing tie value in either direction needed by `ties()` is left out for ego (it is not counted as 0 and not as a tie); the output gives the number of missing ties. See [nwnetworktypes](nwnetworktypes).

## Remarks

A numeric attribute is read as continuous unless `type(categorical)` says that its values are category codes. If it has no more than five different values, all whole numbers, `nwegocomp` says so in the output, because such an attribute is usually a set of codes. A node whose own attribute value is missing has alters and counts, but with `ignoreown` no alter is left out for it.

The command needs the dense matrix of the network and refuses a network too large for it; compute it for a part of the network ([nwsubset](nwsubset), [nwkeepnodes](nwkeepnodes)).

The numbers are the same as those of the routines of the ego-network menu of UCINET for composition (Borgatti, Everett and Johnson 2018) and were checked against the R package `xucinet` (Borgatti, Agneessens and Everett), which reproduces them, on directed and undirected, binary and valued networks with missing ties, an isolated node, missing attribute values and an attribute with a single category (largest difference below 1e-14).

## Examples

```stata
. nwwebuse lazega, nwclear
. nwegocomp lazega_adv, attribute(office) generate(_oc)
. nwegocomp lazega_adv, attribute(office) generate(_oc) ties(out) ignoreown replace
. nwegocomp lazega_adv, attribute(age) generate(_ac)
. sum _ac_avg _ac_sd
```

## Stored results

`nwegocomp` stores in `r()`:

- **Scalars**
- **`r(nodes)`** --- number of nodes
- **`r(ncat)`** --- number of categories (categorical attribute)
- **Matrices**
- **`r(freq)`** --- categorical attribute: number of nodes and share of nodes in each category
- **Macros**
- **`r(type)`** --- `categorical` or `continuous`
- **`r(ties)`** --- the `ties()` used
- **`r(attribute)`** --- the attribute
- **`r(vars)`** --- the new variables, in the order of the tables above
- **`r(weighting)`** --- continuous attribute: the weighting used

## References

Blau, P.M. (1977). *Inequality and Heterogeneity*. New York: Free Press.

Borgatti, S.P., Everett, M.G. and Johnson, J.C. (2018). *Analyzing Social Networks*, 2nd ed. London: Sage.

## Also see

- [nwegosim](nwegosim), [nwegotie](nwegotie), [nwegorecip](nwegorecip), [nwaltergen](nwaltergen), [nwego](nwego), [nwegoplot](nwegoplot), [nwhomophily](nwhomophily)

---

*nwcommands version 3.61.1, 21 December 2026* ([check your installed version](nwversion))
