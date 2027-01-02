---
title: "nwcentral"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Information, subgraph and current-flow centrality, VoteRank and trophic levels"
---

# `nwcentral`

Information, subgraph and current-flow centrality, VoteRank and trophic levels

## Syntax

```stata
nwcentral
[netname]
,
mea:sure(measure)
gen:erate(varname)
[bin:ary
top(#)
replace
force
silent]
```

| | |
|---|---|
| `mea:sure`(*measure*) | **Required.** **information**, **subgraph**, **currentflow**, **voterank** or **trophic** |
| `gen:erate`(*`varname`*) | **Required.** Variable name for the scores |
| `bin:ary` | ignore the tie values of a valued network: every tie that is not 0 counts as 1 |
| `top(#)` | **voterank**: the number of nodes to elect; the default is as many as receive a vote |
| `replace` | replace an existing *generate()* variable |
| `force` | run although the estimated time or memory is above the limit |
| `silent` | suppress the display of results |

## Description

`nwcentral` calculates centrality and position measures that no other command of the package gives and saves the values of the nodes as one Stata variable. **information** and **subgraph** follow the R packages `sna` and `igraph`; **currentflow**, **voterank** and **trophic** follow Python's NetworkX. The other classic measures are options of the commands for their family: **harmonic** centrality is an option of [nwcloseness](nwcloseness), **stress** and **load** centrality are options of [nwbetween](nwbetween), and Bonacich power centrality and alpha centrality are given by [nwkatz](nwkatz).

**information**. The information centrality of Stephenson and Zelen (1989), `sna::infocent`: the harmonic mean of the information in all paths from the node, from the matrix *B* with *1 - a\_ij* off the diagonal (1 where there is no tie) and 1 + the degree on it; the score is 1 / (C_ii + (T - 2 R_i) / n) with C the inverse of *B*, T its trace, R_i its row sum and n the number of nodes. Nodes without any tie score 0 (as in `sna`), and the matrix is built for the other nodes. A directed network is symmetrized first, with the larger of the two values. The command stops with error 498 when the matrix is singular, which is the case when the network is not connected (the isolates apart): the information centrality of Stephenson and Zelen is defined for a connected network. Both measures need a network of at least two nodes (error 198).

**subgraph**. The subgraph centrality of Estrada and Rodriguez-Velazquez (2005), `igraph::subgraph_centrality`: the number of closed walks of every length that start and end at the node, each weighted by 1 over the factorial of its length, which is the diagonal of the matrix exponential of the adjacency matrix. A directed network is symmetrized first. A node without ties scores 1.

**currentflow**. Current-flow (random-walk) betweenness (Newman 2005; Brandes and Fleischer 2005): the network is read as an electrical circuit in which a tie of value w is a conductor with conductance w; for every pair of other nodes one unit of current flows from one to the other, and the score is the average current that passes through the node, so that it also counts paths that are not the shortest. The values lie between 0 and 1 (normalized by (*n* - 1)(*n* - 2)/2). A directed network is symmetrized first, with the larger of the two values. The network must be connected (error 498 otherwise); tie values must not be negative.

**voterank**. VoteRank (Zhang et al. 2016) picks a set of spreaders one at a time. Every node starts with voting ability 1 and votes for its neighbours; the node with the most votes is elected, its own ability is set to 0 and the ability of its neighbours is lowered by 1 over the average degree. The variable holds the order of election (1 = first) and is missing for a node that was never elected: the election stops when no node receives a vote, or after `top(#)` nodes. In a directed network a node is elected by the votes of the nodes it sends ties to (as NetworkX). Tie values are ignored. Of nodes with the same number of votes the one that comes first in the network is elected.

**trophic**. Trophic levels of a directed network (Levine 1980; Johnson et al. 2014), ties pointing from prey to predator: a basal node (no incoming ties) has level 1, every other node 1 plus the average level of the nodes that send ties to it, weighted by the tie values. **r(incoherence)** is the trophic incoherence: the standard deviation over all ties of the difference between the level of the receiver and of the sender (0 for a perfectly layered network). Every node must be reachable from a basal node along the ties (error 498 otherwise; a network without a basal node, such as a cycle, has no trophic levels). The network must be directed (error 198). Self-loops are ignored by all three measures.

## Network types

**Directed:** symmetrized first, a tie in either direction counting with the larger of the two values; the output says so. **Valued:** the values are used as weights (`sna::infocent` drops them when it symmetrizes a directed valued network; here the larger of the two values is used); **binary** ignores them (`igraph::subgraph_centrality` ignores weights too). **Two-mode:** refused with error 6088 (project the network with [nw2project](nw2project) first). **Signed:** **currentflow** and **trophic** refuse negative values (error 498); the others do not check. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

**information**, **subgraph** and **currentflow** work on dense n x n matrices; the command refuses a network whose matrices would need more memory than the limit, or that would take more than a few minutes, and says what to use instead ([nwevcent](nwevcent), [nwpagerank](nwpagerank), [nwdegree](nwdegree)); option **force** runs it anyway. With 2,000 nodes **information** takes about 3 seconds and **subgraph** 18 seconds. **currentflow** takes TIMECF. **voterank** and **trophic** work on the ties and are fast at any size. **currentflow**, **voterank** and **trophic** need the compiled plugin.

For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse gang, nwclear
. nwcentral gang, measure(information) generate(_info)
. nwcentral gang, measure(subgraph) generate(_subg)
. correlate _info _subg
. nwcentral gang, measure(voterank) top(5) generate(_vote)
. nwwebuse florentine, nwclear
. nwdropnodes flomarriage, nodes(pucci)
. nwcentral flomarriage, measure(currentflow) generate(_cf)
```

## Stored results

`nwcentral` stores the following in `r()`:

- **Scalars**
- **`r(N)`** --- number of nodes
- **`r(elected)`** --- number of nodes elected (**voterank**)
- **`r(incoherence)`** --- trophic incoherence (**trophic**)

- **Macros**
- **`r(network)`** --- name of the network
- **`r(measure)`** --- the measure
- **`r(generate)`** --- name of the new variable

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Brandes, U. and Fleischer, D. (2005). Centrality measures based on current flow. *STACS 2005*, Lecture Notes in Computer Science 3404, 533-544.

Johnson, S., Dominguez-Garcia, V., Donetti, L. and Munoz, M.A. (2014). Trophic coherence determines food-web stability. *PNAS* 111, 17923-17928.

Levine, S. (1980). Several measures of trophic structure applicable to complex food webs. *Journal of Theoretical Biology* 83, 195-207.

Newman, M.E.J. (2005). A measure of betweenness centrality based on random walks. *Social Networks* 27, 39-54.

Zhang, J.-X., Chen, D.-B., Dong, Q. and Zhao, Z.-D. (2016). Identifying a set of influential spreaders in complex networks. *Scientific Reports* 6, 27823.

Estrada, E. and Rodriguez-Velazquez, J.A. (2005). Subgraph centrality in complex networks. *Physical Review E* 71, 056103.

Stephenson, K. and Zelen, M. (1989). Rethinking centrality: methods and examples. *Social Networks* 11(1), 1-37.

## Also see

- [nwdegree](nwdegree), [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwevcent](nwevcent), [nwkatz](nwkatz), [nwpagerank](nwpagerank), [nwpncent](nwpncent), [nwhits](nwhits), [nwprestige](nwprestige)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
