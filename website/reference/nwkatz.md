---
title: "nwkatz"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Katz and Bonacich power centrality"
---

# `nwkatz`

Katz and Bonacich power centrality

## Syntax

```stata
nwkatz 
[netname]
,
gen:erate(varname)
[alpha(real)
walks
bonp:ow
replace
sym
nosym
geodesic_options
force
bin:ary]
```

| | |
|---|---|
| `alpha(real)` | penalization factor for calculation of weights; default = 1 (distance-decay mode) or **0.9/rho** (walk-counting mode, `walks`) |
| `walks` | switch to the literature's own genuine walk-counting Katz/Bonacich centrality, *(I - alpha\*A)^-1 \* 1*, instead of this command's own default distance-decay formula (see Description) |
| `bonp:ow` | Bonacich power centrality, *(I - alpha\*A)^-1 \* A \* 1* scaled as `sna::bonpow`; `alpha()` may be negative; implies `walks` |
| `gen:erate`(*`varname`*) | **Required.** Variable name for Katz centrality scores; for a directed network the variables *varname***\_out** and *varname***\_in** are generated |
| `replace` | Replace existing variable |
| `sym` | On a directed network, symmetrize first (the larger of the two directions of a tie); the *\_in* and *\_out* variables are then equal |
| `nosym` | The default, accepted for old scripts: a directed network keeps the direction of its ties |
| *[geodesic_options](nwgeodesic)* | options for calculating distances (forwarded to the internal [nwgeodesic](nwgeodesic) call); not used when `walks` is specified |
| `force` | Run the command although its estimated time is more than 2 minutes (it stops with r(484) otherwise) |
| `bin:ary` | With `walks`: ignore the tie values of a valued network (by default the walks are weighted by them); the distance-decay form always counts steps |

## Description

Calculates a distance-decay centrality measure, inspired by Katz's (1953) attenuation idea, for each node *i* in a network and saves the result as a variable. It is an extension of degree centrality (see [nwdegree](nwdegree)): degree centrality counts each node's direct neighbors; this measure counts all other reachable nodes, but penalizes ones that are further away.

Formally, this command computes:

*nwkatz(i) = sum(alpha ^ dist(i,j)), over all j reachable from i*

where *dist(i,j)* is the [geodesic (shortest-path) distance](nwgeodesic) between nodes *i* and *j*, and unreachable pairs contribute 0.

**The DEFAULT formula (without `walks`) is not the same as the Katz centrality defined in** **the literature.** Katz's (1953) original measure counts the total number of *walks* of every length between two nodes, attenuated by *alpha* raised to the walk length, and is computed as *(I - alpha\*A)^-1 \* 1* (a matrix-inverse, eigenvector-family measure closely related to Bonacich power centrality) - not as a sum over *shortest-path distances* the way this command's own default formula does. The two measures are related in spirit (both attenuate a node's reach by distance/length) but are mathematically different and will generally give different node rankings, especially on networks with many alternate paths between the same pair of nodes, since true Katz centrality credits every walk, not just the shortest one. This note makes the choice of default formula, and its relationship to the cited reference, explicit rather than implied by the command name and citation alone.

`walks` switches to the genuine, literature-standard walk-counting Katz/Bonacich formula instead: *x = (I - alpha\*A)^-1 \* 1*, solved via a linear solve (not an explicit matrix inverse). `alpha()` must then satisfy *|alpha| \* rho < 1* (rho = the network's own spectral radius) or the implied infinite walk sum diverges - `nwkatz` checks this and errors with the valid range if violated. Default `alpha()` in this mode is **0.9/rho**, a conventional "safely inside the convergent range" choice; on a network with rho = 0 (no cycles, so every walk is finite and every `alpha()` is valid) the default is 1. Directed networks get separate in/out-walk variants, the same convention the default distance-decay formula already uses.

**Alpha centrality.** With `walks` the variable *varname***\_in** of a directed network (and *varname* of an undirected one) is the alpha centrality of Bonacich and Lloyd (2001): `alpha()` is the attenuation factor *beta* of `igraph::alpha_centrality`, every node has the exogenous source 1, and the numbers are those of `igraph::alpha_centrality(graph, alpha = beta)`.

**Bonacich power centrality.** Option `bonpow` gives the power centrality of Bonacich (1987), `sna::bonpow` (without rescaling) and `igraph::power_centrality` with *rescale = FALSE*: *c = (I - alpha\*A)^-1 \* A \* 1*, scaled so that the squares of the scores add up to the number of nodes. `alpha()` can be negative: with a negative `alpha()` a node gains from the ties to nodes that have few ties of their own (a position of power in exchange networks), with a positive one from ties to well-connected nodes. *varname***\_out** is built from the ties a node sends (the `sna::bonpow` default), *varname***\_in** from the ties it receives (the transposed network); an undirected network has one variable. The walk sum converges for |`alpha()`| smaller than 1 over the largest absolute eigenvalue; as in `sna` and `igraph` other values are not refused, they give what the matrix expression gives, and the command stops with error 498 only when *I - alpha\*A* is singular. The default `alpha()` is the `walks` default. The unscaled `walks` score *(I - alpha\*A)^-1 \* 1* is 1 + *alpha* times the unscaled power score: the same ranking for a positive `alpha()`, the reverse ranking for a negative one, but not the numbers of `sna` or `igraph`. A network without any tie gives 0 for every node (`sna::bonpow` gives NaN). Tie values are used as weights unless `binary` is given.

With a [netlist](netlist) the command runs once for each network and creates *name*_*netname*, where *name* is the name given in `generate()`. A network named twice is run once. No variable is written when one of the names is already taken (without `replace`) or when the command fails for one of the networks.

## Network types

**Directed:** *\_in* and *\_out* variables; a directed network is analysed as it is in both forms (*\_out*: distances from a node to the nodes it reaches, or walks that start at it; *\_in*: those that arrive at it; `walks` *\_in* equals `igraph::alpha_centrality`); `sym` symmetrizes first, and the output says which was done. Missing ties count as no tie and the output says how many there are. **Valued:** `walks` and `bonpow` weight the walks by the tie values (`binary` counts a tie once); the distance-decay form counts steps (the output says so). **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

The distance-decay score (without `walks`) is summed over breadth-first searches from every node in the plugin, without a matrix of distances, unless *geodesic\_options* are given or the platform has no plugin (then the matrix of [nwgeodesic](nwgeodesic) is used, which needs much more memory). `walks` (and `bonpow`) solves a dense linear system and needs the matrix: it takes about 3 minutes at 5,000 nodes, grows with the cube of the number of nodes, and is refused with error 484 when the estimate is above the limit of the suite; option `force` runs it anyway.

Without `walks` the time grows with the number of nodes times the number of ties like that of [nwcloseness](nwcloseness): when the estimated time is more than 2 minutes (about 63,000 nodes with 10 ties per node) the command stops at once with r(484) and a message; option `force` runs it anyway. With `walks` the matrix is dense and a network of more than 20,000 nodes is refused.

## Examples

```stata
. nwwebuse florentine, nwclear
. nwkatz flomarriage, generate(_katz)
. sum _katz
. nwkatz flomarriage, generate(_alpha) walks alpha(0.1)
. nwkatz flomarriage, generate(_bonpow) bonpow alpha(-0.1)
```

## Stored results

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Katz, L. (1953). A New Status Index Derived from Sociometric Index. *Psychometrika*, 39-43.

Bonacich, P. (1987). Power and centrality: a family of measures. *American Journal of Sociology* 92(5), 1170-1182.

Bonacich, P. and Lloyd, P. (2001). Eigenvector-like measures of centrality for asymmetric relations. *Social Networks* 23(3), 191-201.

## Also see

- [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwdegree](nwdegree), [nwevcent](nwevcent), [nwcentral](nwcentral), [nwprestige](nwprestige)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
