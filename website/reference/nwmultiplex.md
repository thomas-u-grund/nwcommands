---
title: "nwmultiplex"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Multilayer (multiplex) networks: layer overlap, correlation, multiplex degree, neighbours and flattening"
---

# `nwmultiplex`

Multilayer (multiplex) networks: layer overlap, correlation, multiplex degree, neighbours and flattening

## Syntax

```stata
nwmultiplex overlap netlist [, force]
nwmultiplex correlate netlist [, bin:ary force]
nwmultiplex degree netlist, gen:erate(stem) [mode(all|out|in) replace force]
nwmultiplex neighbors netlist, gen:erate(stem) [mode(all|out|in) replace force]
nwmultiplex flatten netlist, n:ame(newnetname) [rule(union|intersection|count|sum) at:least(#) bin:ary replace force]
```

| | |
|---|---|
| `gen:erate(stem)` | stem of the new node variables (`degree` and `neighbors`; required) |
| `mode(all\|out\|in)` | directed layers: ties sent and received (default), sent, or received |
| `bin:ary` | use the presence of ties, not their values |
| `n:ame(newnetname)` | name of the flattened network (`flatten`; required) |
| `rule(rule)` | how the layers are combined; default `union` |
| `at:least(#)` | a tie is in the flattened network when it is present in at least *#* layers (an integer from 1 to the number of layers) |
| `replace` | replace existing variables or an existing network |
| `force` | run although the dense matrices would be large |

## Description

A multilayer (multiplex) network is the same set of nodes observed through several kinds of tie, for example friendship, advice and trade among the same people. In nwcommands the layers are networks that are held in memory side by side: the *netlist* is the list of layers, in the order given. The layers must have the same nodes (the same number, matched by position; if the node names differ the command says so), all be directed or all undirected, and all be one-mode or all two-mode with the same two sets of nodes. There must be at least two layers.

The measures are those of the R package multinet (Dickison, Magnani and Rossi 2016) and of Battiston, Nicosia and Latora (2014), and agree with multinet's `layer_comparison_ml` (`jaccard.edges`, `sm.edges`), `degree_ml`, `neighborhood_ml`, `xneighborhood_ml`, `relevance_ml`, `xrelevance_ml`, `connective_redundancy_ml` and `flatten_ml` (the `rule(count)` network has the weights of `flatten_ml(method="weighted")`), and with manynet's `to_aggregated` (rules max, min and sum are `union`, `intersection` and `sum`). multinet's other layer comparisons (actors, triangles, degree distributions) and its degree deviation are not offered here.

`nwmultiplex overlap` compares the sets of ties of the layers, for every pair of layers: the number of ties both layers share, the Jaccard index of the two sets of ties (shared ties divided by ties in either layer) and the simple matching coefficient (the share of pairs of nodes on which the two layers agree, tied in both or in neither). Undirected layers count every pair of nodes once, directed layers every ordered pair, two-mode layers every pair of a node of the first mode and one of the second. Self-loops are not counted. The command also gives the number of ties that are present in at least one layer and in all layers.

`nwmultiplex correlate` gives the Pearson correlation between the layers over the same pairs of nodes (as [nwcorrelate](nwcorrelate) does for two networks, without permutations). On valued layers the tie values are used; `binary` correlates the presence of ties instead. A layer in which all pairs have the same value has no defined correlation; the result is missing.

`nwmultiplex degree` creates the variables *stem*`_deg1`, *stem*`_deg2`, ... (the degree of each node in each layer), *stem*`_degall` (the overlapping degree: the sum of the layer degrees) and *stem*`_part` (the multiplex participation coefficient of Battiston et al. (2014), *M/(M-1) (1 - sum over layers of (degree in the layer / overlapping degree)^2)* for *M* layers, between 0 for a node whose ties are all in one layer and 1 for a node that is equally active in all layers; missing for a node without ties: multinet has no participation coefficient). For directed layers `mode(all)` (default) counts ties sent plus ties received, as `igraph` does with `mode="all"`, `mode(out)` the ties sent and `mode(in)` the ties received.

`nwmultiplex neighbors` creates the variables *stem*`_nbrs` (the number of different nodes the node is tied to in at least one layer: its multiplex neighbourhood), *stem*`_redund` (connective redundancy, 1 minus *stem*`_nbrs` divided by the overlapping degree; 0 when every neighbour is reached in one layer only, larger when the same neighbours are tied through several layers; 0 for a node without ties, as in multinet), *stem*`_x1`, *stem*`_x2`, ... (the exclusive neighbours of each layer: nodes that are neighbours in that layer and in no other), *stem*`_rel1`, ... (the relevance of each layer: its neighbours divided by *stem*`_nbrs`) and *stem*`_xrel1`, ... (the exclusive relevance: the exclusive neighbours of the layer divided by *stem*`_nbrs`). For a node without ties *stem*`_redund`, *stem*`_rel1`, ... and *stem*`_xrel1`, ... are 0, as in multinet. The numbers 1, 2, ... are the positions of the layers in the *netlist*. The new variables go on the rows of the first layer's nodes, as for the other commands that create node variables.

`nwmultiplex flatten` makes one network from all layers (the aggregated or flattened network): with `rule(union)` (default) a tie is present when it is present in any layer, with `rule(intersection)` when it is present in all layers, with `atleast(k)` when it is present in at least *k* layers, with `rule(count)` the tie value is the number of layers that have the tie and with `rule(sum)` the sum of the tie values of the layers (`binary`: of the indicators). The result takes the node names and the direction of the layers and, for two-mode layers, their two modes; `count` and `sum` give a valued network.

## Network types

**Directed:** supported (all layers directed). **Valued:** `overlap`, `degree` and `neighbors` are binary measures: they treat every non-zero value as a tie (and print a note); `correlate` and `flatten, rule(sum)` use the values unless `binary` is given; the other rules of `flatten` use the presence of ties. **Two-mode:** `overlap`, `correlate` and `flatten` are supported; `degree` and `neighbors` stop with error 6088. **Missing values** are treated as no tie. See [nwnetworktypes](nwnetworktypes).

## Limits

The measures hold about 4 *K* + 8 dense *n*-by-*n* matrices for *K* layers. The command stops at once with r(484) when they would need more memory than allowed; `force` runs it anyway.

## Examples

Three layers among five people, and the measures that compare them

```stata
. matrix A = (0,1,1,0,0\1,0,1,0,0\1,1,0,1,0\0,0,1,0,0\0,0,0,0,0)
. matrix B = (0,1,0,0,1\1,0,1,0,0\0,1,0,1,0\0,0,1,0,0\1,0,0,0,0)
. matrix C = (0,0,1,0,0\0,0,0,0,0\1,0,0,0,0\0,0,0,0,1\0,0,0,1,0)
. nwset, mat(A) name(friend) undirected
. nwset, mat(B) name(advice) undirected
. nwset, mat(C) name(trade) undirected
. nwmultiplex overlap friend advice trade
. nwmultiplex correlate friend advice trade
```
Multiplex degree and neighbourhood of every person, and the network of all ties

```stata
. nwmultiplex degree friend advice trade, generate(m)
. nwmultiplex neighbors friend advice trade, generate(n)
. list m_degall m_part n_nbrs n_redund n_x2
. nwmultiplex flatten friend advice trade, name(all)
. nwmultiplex flatten friend advice trade, name(twoplus) atleast(2)
```

## Stored results

All subcommands store

- **Scalars**
- **r(nlayers)** --- number of layers
- **r(nodes)** --- number of nodes

- **Macros**
- **r(layers)** --- names of the layers

`overlap` also stores

- **Scalars**
- **r(dyads)** --- number of pairs of nodes that are compared
- **r(union)** --- number of ties present in at least one layer
- **r(intersection)** --- number of ties present in all layers

- **Macros**
- **r(directed)** --- `true` or `false`

- **Matrices**
- **r(ties)** --- number of ties of each layer (1 x *K*)
- **r(common)** --- number of ties in both layers; the diagonal holds the ties of the layer (*K* x *K*)
- **r(jaccard)** --- Jaccard index; missing when both layers have no ties
- **r(matching)** --- simple matching coefficient

`correlate` also stores **r(dyads)** and the matrix **r(corr)**. `degree` and `neighbors` also store **r(varlist)** (the new variables) and **r(mode)** (directed layers). `flatten` also stores **r(ties)** (the number of ties of the new network) and **r(netname)**.

## References

Battiston, F., Nicosia, V., Latora, V. (2014). Structural measures for multiplex networks. *Physical Review E* 89, 032804.

Berlingerio, M., Coscia, M., Giannotti, F., Monreale, A., Pedreschi, D. (2011). Foundations of multidimensional network analysis. *International Conference on Advances in Social Networks Analysis and Mining (ASONAM)*, 485-489.

Magnani, M., Rossi, L. (2011). The ML-model for multi-layer social networks. *ASONAM*, 5-12.

## Also see

- [nwcorrelate](nwcorrelate), [nwstack](nwstack), [nwdegree](nwdegree), [nwneighbor](nwneighbor), [nwsimilar](nwsimilar)

---

*nwcommands version 3.61.2, 21 December 2026* ([check your installed version](nwversion))
