---
title: "nwkcore"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "k-core, onion and k-truss decomposition"
---

# `nwkcore`

k-core, onion and k-truss decomposition

## Syntax

```stata
nwkcore
[netlist]
,
gen:erate(newvarname)
[replace
silent
mode(all|in|out)
on:ion(newvarname)
tr:uss(newnetname)]
```

| | |
|---|---|
| `gen:erate(newvarname)` | Name of the Stata variable that stores each node's coreness (required unless `onion()` or `truss()` is given) |
| `on:ion(newvarname)` | Variable for the onion layer of each node |
| `tr:uss(newnetname)` | New network with the same ties whose values are the truss numbers |
| `replace` | Replace existing variable |
| `silent` | Suppress display of results |
| `mode(all\|in\|out)` | directed network: **all**, the default, uses the in- and out-neighbours together; **in** the in-cores (every node has in-degree at least *k* within the core), **out** the out-cores; as igraph `coreness(mode=)`; no effect on an undirected network |

## Description

`nwkcore` computes the k-core, onion and k-truss decomposition (Seidman 1983) of a network or a list of networks. A node's *coreness* is the largest *k* such that the node belongs to a *k-core*: a maximal subgraph in which every node has degree at least *k* within that subgraph. Nodes with high coreness sit in the network's densely interconnected "core"; nodes with low coreness (e.g. degree-1 pendants) sit on the periphery. Coreness is a common building block for identifying cohesive subgroups and for network visualization (e.g. sizing/coloring nodes by coreness, or restricting a plot to the k-core for some threshold *k*).

All calculations are performed on the undirected version of the network: for directed networks, a node's neighbor set is the union of its out- and in-neighbors, matching how [nwcomponents](nwcomponents) treats directed networks for the same kind of undirected-sense structural question.

`generate()` names the new variable which stores each node's coreness. With a list of several networks the variables are numbered by network (*newvarname***1**, *newvarname***2**, ...), and the stored results are those of the last network.

## Onion layers and k-truss

`onion()` gives the onion decomposition (Hebert-Dufresne, Grochow and Allard 2016), a finer version of the k-core decomposition: in the peeling that gives the cores, all nodes that are removed in the same round form one layer. Layer 1 is removed first; isolates are a layer of their own.

The *k*-truss of a network (Cohen 2008) is the largest subnetwork in which every tie is part of at least *k* - 2 triangles within it. `truss()` saves an undirected network with the ties of the network and, as the value of each tie, its *truss number*, the largest *k* for which the tie is in the *k*-truss (2 for a tie in no triangle). The *k*-truss is made of the ties with a value of *k* or more. **r(maxtruss)** is the largest truss number.

Both work on the undirected network (a tie in either direction) and ignore self-loops and tie values; `mode()` applies to the coreness only. **onion()** follows NetworkX `onion_layers`, **truss()** the truss numbers of NetworkX `k_truss`. Both need the compiled plugin. A network of 100,000 nodes with 1 million ties takes TIMEKT.

## Network types

**Directed:** a node's neighbours are its out- and in-neighbours together (a mutual pair is one tie); `mode(in)` and `mode(out)` use the in-degree and the out-degree. **Valued:** tie values are ignored (the command prints a note on a valued network). **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Examples

```stata
. nwwebuse florentine, nwclear
. nwkcore flomarriage, generate(_kcore)
. tab _kcore
. nwkcore flomarriage, onion(_layer) truss(flotruss)
```

## Stored results

- **Scalars**
- **r(maxcore)** --- maximum coreness found (the network's degeneracy)
- **r(maxonion)** --- number of onion layers (with `onion()`)
- **r(maxtruss)** --- largest truss number (with `truss()`)

- **Macros**
- **r(truss)** --- name of the truss network (with `truss()`)

- **Matrices**
- **r(core\_sizeid)** --- distribution over coreness levels: one row per level, columns **size** (number of nodes), **coreid** (coreness) and **share** (share of nodes), sorted by size

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Cohen, J. (2008). *Trusses: cohesive subgraphs for social network analysis*. National Security Agency technical report.

Hebert-Dufresne, L., Grochow, J.A. and Allard, A. (2016). Multi-scale structure and topological anomaly detection via a new network statistic: the onion decomposition. *Scientific Reports* 6, 31708.

Seidman, S.B. (1983). Network structure and minimum degree. *Social Networks* 5(3), 269-287.

Batagelj, V., Zaversnik, M. (2003). An O(m) Algorithm for Cores Decomposition of Networks. arXiv:cs/0310049.

## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata: [Draw the groups](https://nwcommands.org/play/draw-the-groups/): Circle the groups you see. Does the algorithm agree? Then read [Tutorial 11: Cohesion & Subgroups](https://nwcommands.org/tutorials/11-cohesion-subgroups/).

- * try-it-first: end

## Also see

- [nwcomponents](nwcomponents), [nwcommunity](nwcommunity), [nwdegree](nwdegree)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
