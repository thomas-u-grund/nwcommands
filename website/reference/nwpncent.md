---
title: "nwpncent"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "PN centrality of signed networks"
---

# `nwpncent`

PN centrality of signed networks

## Syntax

```stata
nwpncent
[netname]
,
gen:erate(varname)
[replace
silent]
```

| | |
|---|---|
| `gen:erate`(*`varname`*) | **Required.** Name of the new variable that stores the PN centrality |
| `replace` | replace an existing variable |
| `silent` | suppress the display of results |

## Description

`nwpncent` calculates the positive-negative (PN) centrality of Everett and Borgatti (2014) for a network with positive and negative ties (liking and disliking, alliance and conflict, trust and distrust) and saves it as a Stata variable. Positive and negative ties are read from the signs of the tie values.

With *A* the symmetrized tie matrix, in which every negative tie counts twice as much as its value, and beta = -1 / (2 (*n* - 1)), the scores are the row sums of the inverse of (*I* + beta *A*), that is the solution *c* of (*I* + beta *A*) *c* = 1. A node with many positive ties and few negative ties has a high score; the negative ties of its neighbours, and of their neighbours, lower it. The values of the scores depend on the size of the network and have no natural scale: compare them within one network. A node without ties has the score 1.

The measure is defined for symmetric data. A directed network is symmetrized by the larger of the two values of every pair, as in UCINET: a negative tie then counts only when the tie in the other direction is also negative, and a negative tie that is answered by no tie at all is lost. The output says so. A network without any negative tie gives scores that are well defined but not what PN centrality was built for; the output says so as well. The network must have at least two nodes. If the matrix cannot be inverted the command stops with error 498.

Missing ties are treated as 0 before the network is symmetrized, and their number is shown. (xucinet's `xpncentrality` in R symmetrizes first and turns a pair with a missing value in one direction into 0; the two agree whenever no pair has a missing tie in only one direction.)

The *degree* of the negative ties of a node is not a separate command: build the network of the negative ties and use [nwdegree](nwdegree) on it, see the example.

With a [netlist](netlist) the command runs once for each network and creates *name*_*netname*, where *name* is the name given in `generate()`. A network named twice is run once. No variable is written when one of the names is already taken (without `replace`) or when the command fails for one of the networks.

## Network types

**Signed:** this is the command for them. **Directed:** symmetrized by the larger value. **Undirected:** used as it is. **Valued:** the tie values are the weights; negative values are doubled. **Two-mode:** the network is read as the bipartite graph. **Missing ties:** treated as 0. See [nwnetworktypes](nwnetworktypes).

## Limits

The system of *n* equations is solved by iteration on the stored ties (10,000 nodes with 10 ties per node take under a second). Only a network whose ties are so strong that the iteration cannot converge is solved with the dense matrix; if its dense matrices would need more memory than the limit of the suite (12 GB, about 22,000 nodes) it is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

A small signed network and its PN centrality:

```stata
. nwset, mat((0,1,-1,0\1,0,1,-1\-1,1,0,1\0,-1,1,0)) name(sg) undirected labs(A,B,C,D)
. nwpncent sg, generate(pn)
```
The degree of the negative ties, with `nwgenerate` building the network of the negative ties:

```stata
. nwgenerate neg = (sg < 0)
. nwdegree neg, generate(negdeg)
```

## Stored results

`nwpncent` stores in `r()`:

- **`r(N)`** --- number of nodes
- **`r(beta)`** --- beta, -1/(2(n-1))
- **`r(negweight)`** --- the weight of the negative ties, 2
- **`r(npos)`, `r(nneg)`** --- number of positive and of negative tie pairs after symmetrization
- **`r(network)`, `r(generate)`** --- name of the network and of the new variable

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Everett, M.G. and Borgatti, S.P. (2014). Networks containing negative ties. *Social Networks* 38, 111-120.

The numbers agree with `xucinet::xpncentrality` (Borgatti, Agneessens and Everett), which follows UCINET.

## Also see

- [nwdegree](nwdegree), [nwevcent](nwevcent), [nwkatz](nwkatz), [nwbalance](nwbalance), [nwhits](nwhits)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
