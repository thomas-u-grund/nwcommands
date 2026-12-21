---
title: "nwmds"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Classical multidimensional scaling of the matrix of a network"
---

# `nwmds`

Classical multidimensional scaling of the matrix of a network

## Syntax

```stata
nwmds
[netname]
,
gen:erate(stub)
type(similarities|dissimilarities)
[dim:ensions(#)
replace
silent]
```

| | |
|---|---|
| `gen:erate`(*stub*) | **Required.** Stub of the new variables: *stub*1, *stub*2, ... hold the coordinates of the nodes |
| `type`(*similarities*\|*dissimilarities*) | **Required.** Larger values mean closer (**similarities**) or further apart (**dissimilarities**); **s** and **d** are accepted |
| `dim:ensions`(*#*) | number of dimensions of the map; default = 2; must be smaller than the number of nodes |
| `replace` | replace existing *stub*# variables |
| `silent` | suppress the display |

## Description

`nwmds` places the nodes of a one-mode network on a map of `dimensions()` dimensions so that the distances between the points reproduce the values of the network's matrix as well as possible. The method is classical (Torgerson) scaling: the squared dissimilarities are double-centred and the coordinates are the eigenvectors of the largest eigenvalues, scaled by the square roots of the eigenvalues (as `cmdscale` of R). The coordinates are stored in the variables *stub*1, *stub*2, ... of the data set, row *i* for node *i*.

The network is read as a matrix of proximities. Typical inputs are a matrix of geodesic distances (for example from [nwgeodesic](nwgeodesic)), of similarities of nodes (from [nwsimilar](nwsimilar) or [nwdissimilar](nwdissimilar)) or the ties of a valued network. Similarities are, for example, ties, correlations or co-membership counts; dissimilarities are distances or geodesic distances. A binary adjacency matrix read as `type(dissimilarities)` puts nodes that are tied far apart, and as `type(similarities)` puts them close; the type has no default for this reason.

The following steps are taken, and reported:

1. A matrix that is not symmetric is symmetrized by averaging x(i,j) and x(j,i).

2. With `type(similarities)`, the values become dissimilarities as m - x, where m is the largest off-diagonal value. The diagonal is not used.

3. The diagonal of the dissimilarities is 0; negative dissimilarities are set to 0.

The sign of a dimension is arbitrary. Here it is chosen so that the node with the coordinate of largest absolute value in the dimension has a positive coordinate. Dimensions with an eigenvalue that is not positive cannot be computed: if fewer than `dimensions()` eigenvalues are positive, the other variables are not created and a warning is shown.

Only classical scaling is offered. Non-metric (ordinal) scaling is not.

## Network types

**Directed:** symmetrized by averaging, as above. **Valued:** the tie values are the proximities. **Unvalued:** the matrix of 0 and 1. **Two-mode:** not supported; scale a one-mode network of one mode (for example from [nw2project](nw2project)), or use [nwca](nwca). **Missing ties:** the command stops (error 416); a missing proximity cannot be scaled. For geodesic distances of a disconnected network replace the unreachable pairs by a finite value first. **Self-loops:** ignored. See [nwnetworktypes](nwnetworktypes).

## Examples

Map of the karate club by geodesic distance

```stata
. nwwebuse karate, nwclear
. nwgeodesic karate, name(dist)
. nwmds dist, generate(_mds) type(dissimilarities)
. twoway scatter _mds2 _mds1, mlabel(_nwnode) aspectratio(1)
```
The ties of the network read as similarities, three dimensions

```stata
. nwmds karate, generate(_mdss) type(similarities) dimensions(3)
```

## Stored results

`nwmds` stores the following in `r()`:

- **Scalars**
- **`r(dimensions)`** --- number of dimensions computed
- **`r(stress)`** --- stress, sqrt(sum (d - dhat)^2 / sum d^2) over all pairs, with d the dissimilarities and dhat the distances on the map
- **`r(gof1)`** --- goodness of fit 1: sum of the absolute values of the `dimensions()` largest eigenvalues over the sum of the absolute values of all
- **`r(gof2)`** --- goodness of fit 2: the same with the squares of the positive eigenvalues; missing if fewer than `dimensions()` are positive
- **`r(max)`** --- the largest off-diagonal value used to convert similarities; missing for dissimilarities
- **`r(symmetrized)`** --- 1 if the matrix was symmetrized, else 0

- **Matrices**
- **`r(eigenvalues)`** --- 1 x n row vector of all eigenvalues of the double-centred matrix, largest first
- **`r(scree)`** --- the positive eigenvalues and their proportion of the sum of the positive eigenvalues

## References

Torgerson, W.S. (1952). Multidimensional scaling: I. Theory and method. *Psychometrika* 17, 401-419.

Gower, J.C. (1966). Some distance properties of latent root and vector methods used in multivariate analysis. *Biometrika* 53, 325-338.

Borgatti, S.P., Everett, M.G., Johnson, J.C. and Agneessens, F. (2022). *Analyzing Social Networks Using R*. Sage. (The results were checked against the R package `xucinet`, which follows this book.)

## Also see

- [nwca](nwca), [nwhierarchy](nwhierarchy), [nwconcor](nwconcor), [nwdissimilar](nwdissimilar), [nwsimilar](nwsimilar), [nwgeodesic](nwgeodesic), [nwspectral](nwspectral)

---

*nwcommands version 3.61.1, 21 December 2026* ([check your installed version](nwversion))
