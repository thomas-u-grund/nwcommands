---
title: "nwevcent"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Eigenvector centrality"
---

# `nwevcent`

Eigenvector centrality

## Syntax

```stata
nwevcent
[netname]
,
gen:erate(varname)
[sym
nosym
out
weighted
replace
bin:ary]
```

| | |
|---|---|
| `gen:erate`(*`varname`*) | **Required.** Variable name for eigenvector centrality scores |
| `sym` | on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values |
| `out` | on a directed network, the score of a node is built from the nodes it sends ties to (the out-ties) instead of the nodes that send ties to it (the default, as `igraph::eigen_centrality(directed = TRUE)`) |
| `nosym` | the default and accepted for backward compatibility: the ties of a directed network keep their direction |
| `weighted` | use the tie values of a valued network; redundant, this is the default (kept for compatibility) |
| `replace` | replace existing *generate()* variable |
| `bin:ary` | Ignore the tie values of a valued network (by default they are used) |

## Description

Calculates eigenvector centrality for each node *i* in a netwwork and saves the result as a Stata variable. It assigns relative scores to all nodes in the network based on the concept that connections to high-scoring nodes contribute more to the score of the node in question than equal connections to low-scoring nodes.

By default, a valued network is calculated on the tie values themselves, so that stronger ties contribute proportionally more, matching the standard weighted generalization of eigenvector centrality (Newman 2004, Bonacich power centrality). Option **binary** instead dichotomizes the network before calculation (any nonzero, non-missing tie value counts as a tie, regardless of magnitude). **weighted** is redundant and has no effect on an unvalued network (there is nothing to weight by).

Eigenvector centrality is only defined for connected networks; for a directed network the (strongly) connected case is the well-defined one: if some nodes cannot be reached from the others along the ties, the scores of the nodes outside the dominant strongly connected part are 0 or tiny, as in igraph (which also needs a strongly connected network for a unique result).

With a [netlist](netlist) the command runs once for each network and creates *name*_*netname*, where *name* is the name given in `generate()`. A network named twice is run once. No variable is written when one of the names is already taken (without `replace`) or when the command fails for one of the networks.

## Network types

**Directed:** the direction of the ties is used: the score of a node is built from the nodes that send ties to it (the in-ties, as `igraph::eigen_centrality(directed = TRUE)`; checked on the strongly connected Lazega advice network, 1e-8), and `out` builds it from the nodes it sends ties to; `sym` symmetrizes first (the larger of the two directions of a tie); `nosym` is the default and is accepted for backward compatibility. The output says whether the network was analysed as directed, undirected or symmetrized. **Valued:** the tie values are used by default (`weighted` is redundant); `binary` ignores them. **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not checked. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

The power iteration runs in the compiled graph plugin (the native kernel of `nwcommands`) when the plugin of your platform has it, and in Mata otherwise; both give the same result (they differ by less than 1e-10 relative).

For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse gang, nwclear
. nwevcent gang, generate(_evcent)
. sum _evcent
. nwevcent gang, generate(_evcent_w) weighted
```

## Stored results

- **Scalars**
- **r(ev\_central)** --- Freeman's eigenvector centralization (igraph *centr\_eigen*): the sum of the differences between the largest score and every score, scores scaled to a maximum of 1, divided by n - 2 (undirected) or n - 1 (directed)

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [Who is most important?](/play/most-important/): Point at the most important person. Then see four measures disagree. Then read [Tutorial 9: Centrality](/tutorials/09-centrality/).
<!-- try-it-first: end -->

## References

Newman, M.E.J. (2004). Analysis of weighted networks. *Physical Review E* 70, 056131.

Bonacich, P. (1972). Factoring and weighting approaches to status scores and clique identification. *Journal of Mathematical Sociology* 2(1), 113-120.

## Also see

- [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwdegree](nwdegree), [nwpagerank](nwpagerank), [nwkatz](nwkatz), [nwcentral](nwcentral), [nwprestige](nwprestige)

---

*nwcommands version 3.67.1, 2 January 2027* ([check your installed version](nwversion))
