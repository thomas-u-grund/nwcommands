---
title: "nwcentral"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Information and subgraph centrality"
---

# `nwcentral`

Information and subgraph centrality

## Syntax

```stata
nwcentral
[netname]
,
mea:sure(measure)
gen:erate(varname)
[bin:ary
replace
force
silent]
```

| | |
|---|---|
| `mea:sure`(*measure*) | **Required.** **information** or **subgraph** |
| `gen:erate`(*`varname`*) | **Required.** Variable name for the scores |
| `bin:ary` | ignore the tie values of a valued network: every tie that is not 0 counts as 1 |
| `replace` | replace an existing *generate()* variable |
| `force` | run although the estimated time or memory is above the limit |
| `silent` | suppress the display of results |

## Description

`nwcentral` calculates two centrality measures that no other command of the package gives and saves the scores of the nodes as one Stata variable. The definitions and the numbers follow the R packages `sna` and `igraph`. The other classic measures are options of the commands for their family: **harmonic** centrality is an option of [nwcloseness](nwcloseness), **stress** and **load** centrality are options of [nwbetween](nwbetween), and Bonacich power centrality and alpha centrality are given by [nwkatz](nwkatz).

**information**. The information centrality of Stephenson and Zelen (1989), `sna::infocent`: the harmonic mean of the information in all paths from the node, from the matrix *B* with *1 - a\_ij* off the diagonal (1 where there is no tie) and 1 + the degree on it; the score is 1 / (C_ii + (T - 2 R_i) / n) with C the inverse of *B*, T its trace, R_i its row sum and n the number of nodes. Nodes without any tie score 0 (as in `sna`), and the matrix is built for the other nodes. A directed network is symmetrized first, with the larger of the two values. The command stops with error 498 when the matrix is singular, which is the case when the network is not connected (the isolates apart): the information centrality of Stephenson and Zelen is defined for a connected network. Both measures need a network of at least two nodes (error 198).

**subgraph**. The subgraph centrality of Estrada and Rodriguez-Velazquez (2005), `igraph::subgraph_centrality`: the number of closed walks of every length that start and end at the node, each weighted by 1 over the factorial of its length, which is the diagonal of the matrix exponential of the adjacency matrix. A directed network is symmetrized first. A node without ties scores 1.

## Network types

**Directed:** symmetrized first, a tie in either direction counting with the larger of the two values; the output says so. **Valued:** the values are used as weights (`sna::infocent` drops them when it symmetrizes a directed valued network; here the larger of the two values is used); **binary** ignores them (`igraph::subgraph_centrality` ignores weights too). **Two-mode:** refused with error 6088 (project the network with [nw2project](nw2project) first). **Signed:** not checked. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

Both measures work on dense n x n matrices; the command refuses a network whose matrices would need more memory than the limit, or that would take more than a few minutes, and says what to use instead ([nwevcent](nwevcent), [nwpagerank](nwpagerank), [nwdegree](nwdegree)); option **force** runs it anyway. With 2,000 nodes **information** takes about 3 seconds and **subgraph** 18 seconds.

For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse gang, nwclear
. nwcentral gang, measure(information) generate(_info)
. nwcentral gang, measure(subgraph) generate(_subg)
. correlate _info _subg
```

## Stored results

`nwcentral` stores the following in `r()`:

- **Scalars**
- **`r(N)`** --- number of nodes

- **Macros**
- **`r(network)`** --- name of the network
- **`r(measure)`** --- the measure
- **`r(generate)`** --- name of the new variable

## References

Estrada, E. and Rodriguez-Velazquez, J.A. (2005). Subgraph centrality in complex networks. *Physical Review E* 71, 056103.

Stephenson, K. and Zelen, M. (1989). Rethinking centrality: methods and examples. *Social Networks* 11(1), 1-37.

## Also see

- [nwdegree](nwdegree), [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwevcent](nwevcent), [nwkatz](nwkatz), [nwpagerank](nwpagerank), [nwpncent](nwpncent), [nwhits](nwhits), [nwprestige](nwprestige)

---

*nwcommands version 3.61.2, 21 December 2026* ([check your installed version](nwversion))
