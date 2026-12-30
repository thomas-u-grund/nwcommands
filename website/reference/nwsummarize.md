---
title: "nwsummarize"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Summarize a network"
---

# `nwsummarize`

Summarize a network

## Syntax

```stata
nwsummarize 
[netlist]
[,
mat
matonly
detail
krack:hardt
eff:iciency
small:world
reps(#)
niter(#)
seed(#)
save(filename[, replace])
force
silent
]
```

| | |
|---|---|
| `mat` | Display adjacency matrix of the network |
| `matonly` | Only display adjacency matrix of the network |
| `detail` | Calculate additional network measures: reciprocity, transitivity and the centralization measures (their `r()` results are only filled with `detail`); reciprocity is displayed as n/a for an undirected network (the stored `r(reciprocity)` is unchanged) |
| `krack:hardt` | Calculate Krackhardt's measures of hierarchy: connectedness, hierarchy, efficiency and LUBness (directed network; see below) |
| `save(`*filename*[`, replace`]`)` | Save the network measures in a Stata data set, one observation per network; an existing file is replaced (with or without `replace`) |
| `force` | With `krackhardt`: run although the estimated time is above the limit |
| `silent` | Compute and return results without displaying anything |
| `efficiency` | Global and local efficiency |
| `smallworld` | Small-world coefficients sigma and omega |
| `reps(#)` | `smallworld`: number of random graphs and lattice references; default 10 |
| `niter(#)` | `smallworld`: tie swaps attempted per tie; default 10 |
| `seed(#)` | `smallworld`: random-number seed |

## Description

`nwsummarize` calculates and displays a variety of network summary statistics. If no netlist is specified, summary statistics are calculated for the current network.

**Missing ties.** To test whether a network has missing ties, do not test **r(missing\_edges)** > 0: the count includes the diagonal cells of a network without self-loops, so it equals the number of nodes for a network without any missing tie. Use **r(missing\_edges)** - **r(nodes)** > 0 for a one-mode network without self-loops (see the stored results).

## Krackhardt's measures of hierarchy

With `krackhardt`, `nwsummarize` also calculates the four measures with which Krackhardt (1994) describes how far the ties of a directed network form a hierarchy. Each measure runs from 0 to 1.

**Connectedness** is the share of the pairs of nodes that are joined by a path when the direction of the ties is ignored: the sum over the weak components of *c*(*c* - 1)/2, divided by *n*(*n* - 1)/2. It is 1 when the network is in one piece.

**Hierarchy** is 1 minus the share of mutual pairs among the pairs of nodes of which at least one can reach the other along a directed path. It is 1 when whoever can reach another node cannot be reached by it, as in a tree of command that points away from the top. The result is not defined (shown as .) when no node can reach another.

**Efficiency** is 1 minus the surplus of ties over the minimum that keeps every component in one piece: 1 - (number of ties - sum of (*c* - 1)) / sum of (*c* - 1)^2. It is 1 when the network has no more ties than a tree needs. Ties from a node to itself are ignored.

**LUBness** (least upper bound) is 1 minus the share of the pairs of nodes in a weak component of at least three nodes that have no least upper bound: of all the nodes from which both can be reached, one that can reach every other. It is 1 when every two nodes have a common superior that stands under all other common superiors.

It also stores a second measure of hierarchy that `sna::hierarchy` gives by default, `r(hierarchy_recip)`: 1 minus the share of the pairs of nodes in which the two nodes are tied in both directions or not at all, that is, the share of the pairs with exactly one tie.

A tie counts as present when its value is not 0, so the values of a valued network are ignored; missing ties are treated as 0 and their number is shown. The measures need the reachability of every pair of nodes, which is why they are only calculated when asked for. They are defined for directed networks. On an undirected network every tie is read as a tie in both directions, which is also what `sna` does with a symmetric matrix: hierarchy is then 0.

## Efficiency

With `efficiency` (Latora and Marchiori 2001), **r(global_efficiency)** is the mean of 1/*d* over all ordered pairs of different nodes, *d* the number of steps of the shortest path (0 for a pair without a path), so that disconnected networks are handled. **r(local_efficiency)** is the mean over all nodes of the global efficiency of the network among the neighbours of the node, without the node itself (0 for a node with fewer than two neighbours). In a directed network paths follow the ties and the neighbours of a node are those tied to it in either direction. Tie values and self-loops are not used; two-mode networks are refused. The values agree with NetworkX `global_efficiency()` and `local_efficiency()`; `igraph::local_efficiency()` lets the paths between neighbours run through the whole network and therefore gives other numbers.

## Small-world coefficients

With `smallworld`, `nwsummarize` compares a network with random graphs and lattices that have the same degrees. A directed network is symmetrized, tie values are not used, and the computation uses the largest component (**r(sw_nodes)** nodes; the coefficients are missing below 4 nodes).

**sigma** = (*C*/*C_r*) / (*L*/*L_r*) (Humphries and Gurney 2008), with *C* the transitivity, *L* the average path length and *C_r*, *L_r* their means over `reps()` random graphs. A network is often called a small world when sigma is above 1.

**omega** = *L_r*/*L* - *C*/*C_l* (Telesford et al. 2011), with *C* the average local clustering coefficient and *C_l* the larger of *C* and the average clustering of the lattices. Values near 0 indicate a small world, negative values a lattice-like and positive values a random-like network.

The random graphs are made by degree-preserving tie swaps (`niter()` attempts per tie) that keep the network connected. The lattices are made by swaps that do not lengthen the ties when the nodes are placed on a ring in random order (a new order for every lattice), with ten times as many attempts. Both coefficients are random: set `seed()` to repeat a result, and raise `reps()` to reduce the noise. The formulas are those of NetworkX `sigma()` and `omega()`. Sigma agrees with it up to sampling noise. Omega can differ clearly from it: NetworkX decides which swaps make a lattice by another rule, and the clustering that the lattices reach, and with it omega, depends on that rule.

The time grows with (`reps()` + 1) times the number of nodes times the number of ties (5,000 nodes with 10 ties per node: about 5 seconds); a run estimated above 2 minutes stops with error 484 unless `force` is given. `efficiency` has the same kind of guard.

## Network types

**Directed:**, **Valued:** the summaries reflect direction and tie values. **Two-mode:** yes - shows the two levels with sizes and labels; the density is the ties over the pairs from different modes. **Signed:** negative values are not treated specially. The output says that edges and density count every tie with a non-zero value on a valued network, and how many missing ties there are: they are not counted as ties and not as pairs in the density (the measures of `detail` treat them as 0). With `krackhardt`: the network must be one-mode (a two-mode network is refused with error 6088), a tie is present or absent, and a negative value is a tie. See [nwnetworktypes](nwnetworktypes).

## Limits

Counts, minimum, maximum and density of a network held as stored ties are read from the ties: 20,000 nodes need about 0.2 GB.

`krackhardt` uses the dense matrix of the network and its reachability matrix (about five *n* x *n* matrices), and the search for least upper bounds takes time of the order of *n*^4 in the worst case, when almost no two nodes reach each other (a pure hierarchy of several thousand nodes); a network of 2,000 nodes with 10 ties per node takes about 5 seconds, one of 5,000 nodes about 30 seconds and one of 10,000 nodes with 5 ties per node about 80 seconds. A sparse directed network has many groups of nodes that reach each other and takes much longer (1,000 nodes with 2 ties per node: 70 seconds, 2,000 nodes: about 20 minutes); the command estimates the time and stops at once with error 484 when it is more than 2 minutes, and option `force` runs it anyway. A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse florentine, nwclear
. nwsummarize flomarriage
--------------------------------------------------
   Network name:  flomarriage
   Network id:  2
   Nodes: 16
   Directed: false
   Valued:  false
   Two-mode: false
   Selfloop: false
   Edges: 20
   Minimum value:  0
   Maximum value:  1
   Density:  .167
   Mean degree:  2.50

. nwclear
. nwrandom 5, prob(.2) name(mynet)
. nwsummarize mynet, mat
--------------------------------------------------
   Network name:  mynet
   Network id:  1
   Nodes: 5
   Directed: true
   Valued:  false
   Two-mode: false
   Selfloop: false
   Arcs: 5
   Minimum value:  0
   Maximum value:  1
   Density:  .25
   Mean outdegree:  1.00

     1   2   3   4   5
  +---------------------+
1 |  0   0   0   0   1  |
2 |  0   0   0   0   0  |
3 |  0   0   0   0   1  |
4 |  0   0   0   0   0  |
5 |  1   1   0   1   0  |
  +---------------------+

. nwwebuse sampson, nwclear
. nwsummarize samplike, krackhardt silent
. display r(efficiency)
```

## Stored results

- **nwsummarize** stores the following in **r()**:

- **Scalars**
- **r(id)** --- internal ID of the network
- **r(nodes)** --- number of nodes in the network
- **r(minval)** --- minimum of tie values
- **r(maxval)** --- maximum of tie values
- **r(edges)** --- number of edges (undirected network)
- **r(arcs)** --- number of arcs (directed network)
- **r(edges\_sum)** --- sum of edge values (undirected network)
- **r(arcs\_value)** --- sum of arc values (directed network)
- **r(density)** --- network density (two-mode network: ties over the pairs between the two modes)
- **r(meandegree)** --- mean degree: twice the edges per node (undirected network) or arcs per node, the mean outdegree, which equals the mean indegree (directed network); not for two-mode networks
- **r(reciprocity)** --- network reciprocity
- **r(transitivity)** --- network transitivity
- **r(connectedness)** --- Krackhardt connectedness (with `krackhardt`)
- **r(hierarchy)** --- Krackhardt hierarchy, by reachability; missing if not defined (with `krackhardt`)
- **r(hierarchy\_recip)** --- 1 minus the dyadic reciprocity (with `krackhardt`)
- **r(efficiency)** --- Krackhardt efficiency; missing if not defined (with `krackhardt`)
- **r(lubness)** --- LUBness; missing if no component has three nodes (with `krackhardt`)
- **r(dg\_central)** --- degree centralization (undirected network, with `detail`)
- **r(indg\_central)** --- indegree centralization (directed network, with `detail`)
- **r(outdg\_central)** --- outdegree centralization (directed network, with `detail`)
- **r(missing\_edges)** --- number of cells of the adjacency matrix without a value (missing), including the *n* diagonal cells of a network without self-loops (**r(selfloop)** is **false**) and the pairs within a mode of a two-mode network; it is therefore *n* and not 0 for a network without any missing tie. In an undirected network a missing tie fills two cells. The number of missing off-diagonal cells of a one-mode network without self-loops is **r(missing\_edges)** - **r(nodes)**
- **r(selfloops)** --- number of self-loops
- **r(nodes1)** --- number of mode-1 nodes (two-mode networks only)
- **r(nodes2)** --- number of mode-2 nodes (two-mode networks only)

- **Macros**
- **r(directed)** --- if network is directed or not (undirected)
- **r(valued)** --- if network is declared as valued or not
- **r(mode2)** --- if network two-mode or not
- **r(name)** --- name of the network (alias: **r(netname)**)
- **r(labs)** --- comma-separated node labels
- **r(vars)** --- Stata variable names used to represent the network
- **r(selfloop)** --- if the network permits self-loops
- **r(provenance)** --- provenance/source note, if set (see [nwname](nwname))
- **r(temporal)** --- if the network is temporal
- **r(temporaltype)** --- temporal storage type, if **r(temporal)** is true
- **r(mode1\_desc)** --- description of mode 1 (two-mode networks only)
- **r(mode2\_desc)** --- description of mode 2 (two-mode networks only)

With a *netlist*, the results are those of the last network. The other results of [nwname](nwname) (for example **r(title)**, **r(modes)**, **r(mode1desc)**) are also left in **r()**; see its **Stored results**.

## References

Krackhardt, D. (1994). Graph theoretical dimensions of informal organizations. In K.M. Carley and M.J. Prietula (eds.), *Computational Organization Theory*, 89-111. Hillsdale, NJ: Lawrence Erlbaum.

The numbers of `krackhardt` follow `sna::connectedness`, `sna::hierarchy`, `sna::efficiency` and `sna::lubness` in R (Butts, 2008, *Journal of Statistical Software* 24(6)).

## Also see

- [nwname](nwname), [nwdyads](nwdyads), [nwtriads](nwtriads), [nwkcensus](nwkcensus), [nwcohesion](nwcohesion)

---

*nwcommands version 3.61.3, 21 December 2026* ([check your installed version](nwversion))
