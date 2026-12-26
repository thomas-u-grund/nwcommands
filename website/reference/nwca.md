---
title: "nwca"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Correspondence analysis of the matrix of a network"
---

# `nwca`

Correspondence analysis of the matrix of a network

## Syntax

```stata
nwca
[netname]
,
gen:erate(stub)
[dim:ensions(#)
replace
silent]
```

| | |
|---|---|
| `gen:erate`(*stub*) | **Required.** Stub of the new variables with the coordinates (see below) |
| `dim:ensions`(*#*) | number of dimensions; default = 2; reduced to the rank of the table (the smaller of the number of rows and columns, minus 1) if larger |
| `replace` | replace existing variables |
| `silent` | suppress the display |

## Description

`nwca` runs a correspondence analysis of the matrix of a network, read as a table of non-negative values (counts, frequencies or tie values). It puts the rows and the columns of the table on one map: rows with similar profiles lie close together, columns with similar profiles lie close together, and a row lies near the columns it has most of its values in. The coordinates are principal coordinates on both margins (the default scaling of UCINET).

On a **two-mode** network the rows are the nodes of the first mode and the columns the nodes of the second mode (people and the organizations they belong to). Every node receives one coordinate per dimension in the variables *stub*1, *stub*2, ...: nodes of the first mode their row coordinates, nodes of the second mode their column coordinates, so that one scatter plot of *stub*2 against *stub*1 shows the map of both modes.

On a **one-mode** network the rows are the nodes as senders and the columns the nodes as receivers. The row coordinates are in *stub*1, *stub*2, ... and the column coordinates in *stub*c1, *stub*c2, ... (row *i* of the data set is node *i*).

The computation follows the usual steps. Missing cells are replaced by the mean of all cells that are not missing. Rows and columns with a sum of 0 are left out (their variables are missing). With the table **P** (divided by its total), row masses **r** and column masses **c**, the matrix S = D(r)^(-1/2) (P - r c') D(c)^(-1/2) is decomposed into singular values d(k). The inertia of dimension k is d(k)^2; the total inertia is the sum over all dimensions, k = 1, ..., rank; the chi-square statistic is N times the total inertia (N is the sum of the table) with (rows - 1) x (columns - 1) degrees of freedom. Coordinates are D(r)^(-1/2) U d for the rows and D(c)^(-1/2) V d for the columns. The sign of a dimension is arbitrary; here the row with the coordinate of largest absolute value is positive. If two singular values are equal, the coordinates of those dimensions are not unique.

The chi-square test is meaningful for a table of counts of independent observations, not for the ties of a network, which are not independent; read the inertia as a measure of association and the percentages as the share of it that each dimension holds. The diagonal of a one-mode network (self-loops) is 0 unless the network has self-loops.

## Network types

**Two-mode:** rows are mode 1, columns mode 2. **One-mode:** rows and columns are all nodes; ties go from the row node to the column node, so a directed network is not symmetrized. **Valued:** the tie values are the cells; **negative values** stop the command (error 411). **Unvalued:** the cells are 0 and 1. **Missing ties:** replaced by the mean cell, as above; their number is returned. **Fewer than two rows or two columns with ties:** the command stops. See [nwnetworktypes](nwnetworktypes).

## Examples

Map of people and organizations of a two-mode network

```stata
. nwclear
. use "https://nwcommands.org/examples/institutions.dta", clear
. nwset person institution, twomode name(mynet)
. nwca mynet, generate(_ca)
. matrix list r(singular)
. twoway scatter _ca2 _ca1, mlabel(_nwnode) aspectratio(1) yline(0) xline(0)
```
Senders and receivers of a valued one-mode network, three dimensions

```stata
. nwwebuse lazega, nwclear
. nwca lazega_adv, generate(_ca) dimensions(3)
```

## Stored results

`nwca` stores the following in `r()`:

- **Scalars**
- **`r(inertia)`** --- total inertia
- **`r(chi2)`, `r(df)`, `r(p)`** --- chi-square statistic, degrees of freedom and p-value of the table
- **`r(N)`** --- sum of the table (after replacing missing cells)
- **`r(rank)`** --- rank of the table, min(rows, columns) - 1
- **`r(dimensions)`** --- number of dimensions computed
- **`r(nmissing)`, `r(fill)`** --- number of missing cells replaced and the value used

- **Matrices**
- **`r(singular)`** --- rank x 4: singular value, inertia, percent of the total inertia, cumulative percent
- **`r(rowcoord)`** --- row principal coordinates, one row per row of the table that was kept
- **`r(colcoord)`** --- column principal coordinates
- **`r(rowcontrib)`** --- contribution of each row to the inertia of each dimension, in percent (the columns sum to 100)
- **`r(colcontrib)`** --- the same for the columns
- **`r(rowkept)`** --- node numbers of the rows in `r(rowcoord)`
- **`r(colkept)`** --- node numbers of the columns in `r(colcoord)`

## References

Greenacre, M. (2017). *Correspondence Analysis in Practice*, 3rd edition. Chapman & Hall/CRC.

Borgatti, S.P., Everett, M.G., Johnson, J.C. and Agneessens, F. (2022). *Analyzing Social Networks Using R*. Sage. (The results were checked against the R package `xucinet`, which follows this book.)

## Also see

- [nwmds](nwmds), [nw2project](nw2project), [nw2nested](nw2nested), [nwhierarchy](nwhierarchy), [nwconcor](nwconcor), [nwplotmatrix](nwplotmatrix)

---

*nwcommands version 3.64.2, 26 December 2026* ([check your installed version](nwversion))
