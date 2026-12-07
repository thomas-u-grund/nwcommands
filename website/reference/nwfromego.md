---
title: "nwfromego"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Network of egocentric survey data: ego, alter and alter-alter tables"
---

# `nwfromego`

Network of egocentric survey data: ego, alter and alter-alter tables

## Syntax

```stata
nwfromego
egoid alterid
[,
aa:ties(source)
aaf:rom(varname)
aat:o(varname)
aav:alue(varname)
ego:s(source)
inc:ludeego
egot:ie(#)
dir:ected
name(newnetname)
nwc:lear]
The data in memory are the alters: one row for each person named by a respondent, with the id of the respondent
(egoid) and the id of the alter (alterid, unique within the ego), and the variables that describe the alters.
source is the name of a frame or a file of Stata data.
```

| | |
|---|---|
| `aa:ties(source)` | the alter-alter ties, one row for each tie: the ego id (a variable with the name *egoid*) and the ids of the two alters |
| `aaf:rom(varname)`, `aat:o(varname)` | **Required** with `aaties()`: the variables of the alter-alter data that hold the ids of the two alters of a tie (values of *alterid*) |
| `aav:alue(varname)` | variable of the alter-alter data with the value of the tie; default: every tie has the value 1 |
| `ego:s(source)` | the data of the egos, one row for each ego, with a variable *egoid*; needs `includeego` |
| `inc:ludeego` | add a node for each ego, tied to each of its alters |
| `egot:ie(#)` | value of the tie between an ego and each of its alters; default 1; needs `includeego` |
| `dir:ected` | the ties are directed: an alter-alter tie goes from `aafrom()` to `aato()`, and an ego sends a tie to each of its alters; default: undirected |
| `name(newnetname)` | name of the new network; default **egonet** |
| `nwc:lear` | drop the networks that exist; without it the command stops if a network exists |

## Description

`nwfromego` turns the tables of an egocentric survey (the layout of the R package `egor`) into one network. A survey that asks each respondent (ego) to name alters, to describe them and to say which of them know each other has three tables: the egos, the alters and the alter-alter ties. The command makes one network from them. The network is the disjoint union of the networks of all egos: a node for each alter and, with `includeego`, for each ego; the ties of an ego network are only between nodes of that ego.

The data in memory are replaced by one row for each node: the ego nodes first within each ego (with `includeego`), then the alters in the order of *alterid*. The rows keep the variables of the alters; with `egos()` the rows of the egos have the variables of the ego data. A variable of the same name in both is one variable: an ego and an alter are both persons, so `sex` is the sex of the person of the node. Keep a copy of the data if you need them as they were. Variable `_isego` is 1 on the rows of the egos and 0 on the others (with `includeego`).

The node names are `ego`*id* for an ego and `e`*id*`_a`*alterid* for an alter, with characters that are not letters, digits, **_** or **.** replaced by **_**. Names that are the same after the replacement (the ids `a b` and `a_b`) get `_1`, `_2`, ... added in the order of the rows.

An ego without alters is a node without ties (with `egos()` the egos of the ego data are all in the network). An alter-alter tie that is given twice, or in both directions in an undirected network, is one tie; if the values differ, the value of the last row counts. A tie of an alter with itself is left out. A tie without a value, and a tie with the value 0, is left out. It is an error if an alter id occurs twice within an ego, if an id is missing, if an alter-alter tie names an alter that the ego does not have, or if an alter belongs to an ego that is not in the ego data.

## The statistics of the egos

With `includeego` each ego is tied to all of its alters, so the commands for the nodes of a network give the statistics of the ego networks of the survey on the rows of the egos (`if _isego == 1`). The statistics of the egor package, and the commands that give them with the same numbers:

- p2col :**egor****nwcommands**
- p2col :`ego_density()`[nwego](nwego): `densvar()` (density of the ties between the alters); `sizevar()` is the number of alters
- p2col :`composition()`[nwegocomp](nwegocomp): `attribute()` `type(categorical)`, the numbers *generate*`_f`*#* and the shares *generate*`_p`*#*
- p2col :`comp_ei()`[nwegosim](nwegosim): `attribute()` `type(categorical)`, the variable *generate*`_ei`
- p2col :`alts_diversity_count()`the number of the categories with *generate*`_f`*#* above 0 ([nwegocomp](nwegocomp))
- p2col :`alts_diversity_entropy()`from the shares *generate*`_p`*#* of [nwegocomp](nwegocomp)
- p2col :`ego_constraint()`[nwburt](nwburt): `_constraint`

The Blau index and the IQV of the composition are *generate*`_blau` and *generate*`_iqv` of [nwegocomp](nwegocomp). The other commands of the ego family are [nwegotie](nwegotie), [nwegorecip](nwegorecip) and [nwaltergen](nwaltergen). The alters of the egos have statistics too, but they are not ego-network statistics: use the rows of the egos.

The numbers agree with `egor` to 1e-8 or better, with these differences. [nwegocomp](nwegocomp) leaves the alters with a missing value of the attribute out of the shares, `egor` counts them as a category of their own. [nwburt](nwburt) gives 0 for an ego without alters and `egor` a missing value. [nwego](nwego) gives a missing density for an ego with fewer than two alters, `egor` gives `NaN`.

## Size

The network is stored without a matrix of all pairs and is made in seconds, for example 33,000 nodes (3,000 egos with 10 alters each) in a second; [nwego](nwego), [nwdegree](nwdegree) and [nwburt](nwburt) work on it. [nwegocomp](nwegocomp), [nwegosim](nwegosim) and the other commands that need the matrix of all pairs refuse such a large network. Make the network of a part of the egos at a time (keep the alters of the egos of the part, `keep if`) and stack the results.

## Examples

Three tables made here: two egos with three and two alters, and the ties between the alters.

```stata
. clear
. input egoid alterid str6 job
.   1 1 "nurse"
.   1 2 "nurse"
.   1 3 "driver"
.   2 1 "driver"
.   2 2 "nurse"
. end
. frame create aa
. frame aa: input egoid a b
.   1 1 2
.   1 2 3
.   2 1 2
. end
. frame create egos
. frame egos: input egoid sex
.   1 1
.   2 0
. end
```
One network of the three tables, with a node for each ego; then the size and the density of the ego networks and the composition of the alters by their job:

```stata
. nwfromego egoid alterid, aaties(aa) aafrom(a) aato(b) egos(egos) includeego nwclear
. nwego, sizevar(size) densvar(dens) silent
. nwegocomp, attribute(job) generate(jc) type(categorical)
. list egoid size dens jc_f1 jc_f2 if _isego == 1
```

## Stored results

`nwfromego` stores in `r()`:

- **Scalars**
- **`r(nodes)`** --- number of nodes
- **`r(egos)`** --- number of egos
- **`r(alters)`** --- number of alters
- **`r(aaties)`** --- number of ties between alters
- **Macros**
- **`r(network)`** --- name of the new network

## References

Krenz, T., Krivitsky, P., Vacca, R., Bojanowski, M. and Herz, A. (2025). *egor: Import and Analyse Ego-Centered Network Data*. R package version 1.25.10. https://CRAN.R-project.org/package=egor. The layout of the tables and the statistics follow this package; the numbers above were checked against it.

## Also see

- [nwfromedge](nwfromedge), [nwego](nwego), [nwegocomp](nwegocomp), [nwegosim](nwegosim), [nwegotie](nwegotie), [nwegorecip](nwegorecip), [nwaltergen](nwaltergen), [nwburt](nwburt)

---

*nwcommands version 3.48.0, 7 December 2026* ([check your installed version](nwversion))
