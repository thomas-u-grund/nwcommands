---
title: "nwcentral"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Harmonic, stress, load, information, subgraph, alpha and Bonacich power centrality"
---

# `nwcentral`

Harmonic, stress, load, information, subgraph, alpha and Bonacich power centrality

## Syntax

```stata
nwcentral
[netname]
,
mea:sure(measure)
gen:erate(varname)
[be:ta(#)
al:pha(#)
exo(varname)
rev:erse
sym:metrize
bin:ary
stand:ardize
replace
force
silent]
```

| | |
|---|---|
| `mea:sure`(*measure*) | **Required.** One of **harmonic**, **stress**, **load**, **information**, **subgraph**, **alpha**, **bonpow** |
| `gen:erate`(*`varname`*) | **Required.** Variable name for the scores |
| `be:ta(#)` | **alpha** and **bonpow**: the attenuation factor of the walks, default 1 (it may be negative) |
| `al:pha(#)` | **harmonic** on a valued network: the step cost of a tie is 1 / value^alpha, default 1 |
| `exo(varname)` | **alpha**: numeric variable with the exogenous source of each node (in node order), default 1 for every node |
| `rev:erse` | on a directed network, turn the ties around: **harmonic** counts the distances to the node, **alpha** and **bonpow** the walks in the other direction |
| `sym:metrize` | on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values |
| `bin:ary` | ignore the tie values of a valued network: every tie that is not 0 counts as 1 |
| `stand:ardize` | **harmonic**: divide by the number of nodes minus 1 |
| `replace` | replace an existing *generate()* variable |
| `force` | run although the estimated time or memory is above the limit |
| `silent` | suppress the display of results |

## Description

`nwcentral` calculates seven centrality measures that are not covered by [nwdegree](nwdegree), [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwevcent](nwevcent) and [nwpagerank](nwpagerank) and saves the scores of the nodes as one Stata variable. The definitions and the numbers follow the R packages `igraph` and `sna`.

**harmonic**. The sum of the inverse distances from the node to all other nodes, *sum_j 1 / d(i,j)*, with 1 / infinity = 0 for nodes that cannot be reached (Marchiori and Latora 2000; Boldi and Vigna 2014; `igraph::harmonic_centrality`). Unlike closeness it is defined on a network that is not connected. Option **standardize** divides by the number of nodes minus 1.

**stress**. The number of shortest paths between other pairs of nodes that run through the node (Shimbel 1953; `sna::stresscent`). Every shortest path counts once, so a pair of nodes with several shortest paths adds each of them; the ends of a path do not count. A directed network counts ordered pairs, an undirected network unordered pairs.

**load**. The load of Goh, Kahng and Kim (2001) as in `sna::loadcent`: every node sends one packet to every node it can reach; at each node on the way the packets split in equal shares among the predecessors on shortest paths, so that load, unlike stress, shares a pair of nodes with several shortest paths out in fractions. As `sna::loadcent` counts it, the packets sent and received by the node itself are included, and every node holds one packet of its own: a node without ties has load 1, and in an undirected network every pair is counted in both directions.

**information**. The information centrality of Stephenson and Zelen (1989), `sna::infocent`: the harmonic mean of the information in all paths from the node, from the matrix *B* with *1 - a_ij* off the diagonal (1 where there is no tie) and 1 + the degree on it; the score is 1 / (C_ii + (T - 2 R_i) / n) with C the inverse of *B*, T its trace, R_i its row sum and n the number of nodes. Nodes without any tie score 0 (as in `sna`), and the matrix is built for the other nodes. A directed network is symmetrized first, with the larger of the two values.

**subgraph**. The subgraph centrality of Estrada and Rodriguez-Velazquez (2005), `igraph::subgraph_centrality`: the number of closed walks of every length that start and end at the node, each weighted by 1 over the factorial of its length, which is the diagonal of the matrix exponential of the adjacency matrix. A directed network is symmetrized first. A node without ties scores 1.

**alpha**. The alpha centrality of Bonacich and Lloyd (2001), `igraph::alpha_centrality`: *x = (I - beta A') x0*, the sum over walks that end at the node of the exogenous source of the start node, each step attenuated by *beta*. The source *x0* is 1 for every node unless **exo()** gives another variable. `nwkatz` with option **walks** gives the same numbers.

**bonpow**. The power centrality of Bonacich (1987), `sna::bonpow` and `igraph::power_centrality` (without rescaling): *(I - beta A)^-1 A 1*, scaled so that the squares of the scores add up to the number of nodes. The attenuation factor **beta()** can be negative: with a negative **beta()** a node gains from the ties to nodes that have few ties of their own (a position of power in exchange networks), with a positive one from ties to well-connected nodes. The score is built from the ties the node sends; **reverse** builds it from the ties it receives. `nwkatz` with option **walks** gives *(I - beta A)^-1 1*, which is 1 + *beta* times the unscaled score: the same ranking for a positive **beta()**, the reverse ranking for a negative one, but not the numbers of `sna` or `igraph`.

**alpha** and **bonpow** need the matrix *I - beta A* to be invertible; the command stops with error 498 otherwise. The walk sum converges for |*beta*| smaller than 1 over the largest absolute eigenvalue of the network; outside this range the values are what the matrix expression gives, as in `igraph` and `sna`, and mean nothing as a count of walks.

## Network types

**Directed:** **harmonic** follows the direction of the ties and measures the distances from the node (**reverse**: to the node); **stress** and **load** send along the direction of the ties; **alpha** counts the walks that arrive at the node, **bonpow** the walks that start at it; **information** and **subgraph** symmetrize first; **symmetrize** symmetrizes before every measure. The output states how the network was analysed. **Valued:** **harmonic** uses the values as the strength of a tie, the distance of a step being 1 / value^**alpha()** (as [nwcloseness](nwcloseness); the result equals `igraph::harmonic_centrality` with weights 1 / value^alpha); **information**, **subgraph**, **alpha** and **bonpow** use the values as weights; **stress** and **load** use the shortest paths of the network without values (as `sna` does); **binary** ignores the values everywhere. **Two-mode:** refused with error 6088 (project the network with [nw2project](nw2project) first). **Signed:** not checked. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

**harmonic**, **stress** and **load** search from every node (Mata; about 3 million tie visits per second): a network with 2,000 nodes and 10 ties per node takes about 7, 13 and 17 seconds. The valued **harmonic** searches with a plain distance scan and is refused above 5,000 nodes. **information**, **subgraph**, **alpha** and **bonpow** work on dense n x n matrices; the command refuses a network whose matrices would need more memory than the limit, or that would take more than a few minutes, and says what to use instead ([nwevcent](nwevcent), [nwpagerank](nwpagerank), [nwdegree](nwdegree)); option **force** runs it anyway. With 2,000 nodes **information** takes about 3 seconds, **subgraph** 18 seconds and **alpha** and **bonpow** under 1 second.

For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse gang, nwclear
. nwcentral gang, measure(harmonic) generate(_harm) standardize
. nwcentral gang, measure(stress) generate(_stress)
. nwcentral gang, measure(load) generate(_load)
. nwcentral gang, measure(information) generate(_info)
. nwcentral gang, measure(subgraph) generate(_subg)
. nwcentral gang, measure(alpha) beta(0.05) generate(_alpha)
. nwcentral gang, measure(bonpow) beta(-0.05) generate(_bonpow)
. nwcentral gang, measure(bonpow) beta(0.05) generate(_bonpow2)
. correlate _bonpow _bonpow2 _harm _info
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

Bonacich, P. (1987). Power and centrality: a family of measures. *American Journal of Sociology* 92(5), 1170-1182.

Bonacich, P. and Lloyd, P. (2001). Eigenvector-like measures of centrality for asymmetric relations. *Social Networks* 23(3), 191-201.

Boldi, P. and Vigna, S. (2014). Axioms for centrality. *Internet Mathematics* 10(3-4), 222-262.

Estrada, E. and Rodriguez-Velazquez, J.A. (2005). Subgraph centrality in complex networks. *Physical Review E* 71, 056103.

Goh, K.-I., Kahng, B. and Kim, D. (2001). Universal behavior of load distribution in scale-free networks. *Physical Review Letters* 87, 278701.

Marchiori, M. and Latora, V. (2000). Harmony in the small-world. *Physica A* 285, 539-546.

Shimbel, A. (1953). Structural parameters of communication networks. *Bulletin of Mathematical Biophysics* 15, 501-507.

Stephenson, K. and Zelen, M. (1989). Rethinking centrality: methods and examples. *Social Networks* 11(1), 1-37.

## Also see

- [nwdegree](nwdegree), [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwevcent](nwevcent), [nwkatz](nwkatz), [nwpagerank](nwpagerank), [nwpncent](nwpncent), [nwhits](nwhits)

---

*nwcommands version 3.45.0, 5 December 2026* ([check your installed version](nwversion))
