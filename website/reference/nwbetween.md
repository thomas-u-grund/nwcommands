---
title: "nwbetween"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Betweenness, stress and load centrality"
---

# `nwbetween`

Betweenness, stress and load centrality

## Syntax

```stata
nwbetween
[netlist]
,
generate(newvarlist)
[replace
sym
nosym
standardize
silent
weighted
alpha(real)
force
binary
twomode
onemode
type(type)
cut:off(#)
edge(name)
group(varname)]
```

| | |
|---|---|
| `generate`(*`newvarlist`*) | **Required.** Variable name for betweenness centrality |
| `replace` | allow overwriting an existing variable of the same name |
| `sym` | on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values |
| `nosym` | the default and accepted for backward compatibility: shortest paths follow the direction of the ties |
| `standardize` | standardize centrality scores |
| `silent` | suppress the summary table of the generated variable |
| `weighted` | use the tie values in the shortest paths; redundant on a valued network, where this is the default (kept for compatibility) |
| `alpha(real)` | weight-to-distance exponent used with `weighted`; default = 1 |
| `force` | Run the command although its estimated time is more than 2 minutes (it stops with r(484) otherwise) |
| `binary` | Ignore the tie values of a valued network (by default they are used) |
| `twomode` | Two-mode network: the default; accepted as a synonym of the default (betweenness divided by the largest value a node of its mode can reach, Borgatti and Everett 1997; `standardize` is this standardisation on a two-mode network) |
| `onemode` | Two-mode network: the betweenness of the bipartite graph read as a one-mode graph, not divided by the largest possible value (`standardize` then divides as for any graph) |
| `type(type)` | **betweenness** (the default), **stress** or **load**: the path-counting centrality to calculate |
| `edge(name)` | store the betweenness of the *ties* (Brandes 2001; igraph `edge_betweenness()`) as the values of a new network *name*; no `generate()`, `type()`, `standardize`, `weighted`, `twomode` or `onemode`; unvalued (or `binary`) one-mode network; `symmetrize` and `cutoff()` may be used; needs the native plugin |
| `cut:off(#)` | betweenness only: count the shortest paths of at most # steps (igraph `betweenness(cutoff=)`); 0, the default, counts all; on a valued network with `binary`; needs the native plugin |
| `group(varname)` | Centrality of sets of nodes (see Group betweenness below) |

## Description

Calculates the betweenness centrality for each node *i* in a [network](netname) or [network list](netlist) and saves the result as a Stata variable. On an unvalued network every tie counts as one step. On a valued network the command by default computes weighted betweenness on Dijkstra shortest paths (`binary` ignores the tie values instead), using `alpha()` to control the weight-to-distance conversion. This follows Opsahl, Agneessens and Skvoretz (2010) - the same generalization [nwgeodesic](nwgeodesic)'s own `alpha()` already implements for weighted distances - where edge cost is *(1/weight)^alpha*: a STRONGER tie is a SHORTER effective distance, not a longer one. `alpha(1)`, the default, uses the reciprocal of the raw tie weight directly as distance/cost; `alpha(0)` reduces to the unweighted case (every positive tie costs exactly 1, ignoring its strength). See the References section below for the full citation.

The betweenness centrality for node *i* is equal to the number of shortest paths from all vertices to all others that pass through node *i*. A node with high betweenness centrality has a large influence on the transfer of items through the network, under the assumption that item transfer follows the shortest paths.

When there is more than one shortest path from node *k* to node *l*, the betweenness scores of all nodes *i* on these paths increases proportionally.

Formally, betweenness centrality of node *i* on graph *g* is defined as:

*Between\_i(g) = sum ( sigma\_st(i) / sigma\_st )*

where, *sigma\_st* is the total number of shortest paths from node *s* to node *t* and *sigma\_st(i)* is the number of those paths that pass through node *i*.

For the standardized betweenness centrality:

Directed network: *Between\_i\_std(g) = Between\_i(g) / ((N-1)\*(N-2))*

Undirected network: *Between\_i\_std(g) = Between\_i(g) / ((N-1)\*(N-2)/2)*

The stored result **r(bw\_central)** is Freeman's betweenness centralization, computed from the raw scores whether or not `standardize` is given: sum(max - Between_i) / ((N-1)^2*(N-2)) for a directed network (raw scores count ordered pairs) and sum(max - Between_i) / ((N-1)^2*(N-2)/2) for an undirected network (raw scores count unordered pairs). It equals 1 for a star and agrees with R's sna::centralization(, betweenness). With `sym` the network is symmetrized first, so the undirected formula applies.

`generate()` is required and names the Stata variable to hold the result (pass `replace` to allow overwriting an existing variable of that name). When betweenness centrality is calculated for more than one network at the same time (e.g. **nwbetween glasgow1 glasgow2, generate(bw)**), the command generates one variable per network, named *varname\_netname* (e.g. *bw\_glasgow1*, *bw\_glasgow2*).

## Stress and load centrality

`type(stress)` and `type(load)` calculate two other centralities of the shortest paths, with the options and the variable naming of betweenness.

**stress**. The number of shortest paths between other pairs of nodes that run through the node (Shimbel 1953; `sna::stresscent`). Every shortest path counts once, so a pair of nodes with several shortest paths adds each of them; the ends of a path do not count. A directed network counts ordered pairs, an undirected network unordered pairs.

**load**. The load of Goh, Kahng and Kim (2001) as in `sna::loadcent`: every node sends one packet to every node it can reach; at each node on the way the packet divides in equal shares among the next nodes on shortest paths to its destination (in a directed network this depends on the destination), so that load, unlike stress, shares a pair of nodes with several shortest paths out in fractions. As `sna::loadcent` counts it, the packets sent and received by the node itself are included, and every node holds one packet of its own: a node without ties has load 1, and in an undirected network every pair is counted in both directions.

Both use the shortest paths of the network without tie values (as `sna` does; a valued network is read as binary and the output says so), follow the direction of the ties on a directed network (`sym` symmetrizes first), and read missing ties as 0. The options `standardize`, `weighted`, `twomode` and `onemode` belong to betweenness and are refused with `type(stress)` and `type(load)`; a two-mode network is refused with error 6088 (project it with [nw2project](nw2project) first); `r(bw_central)` is stored for betweenness only. The searches run in the native plugin when the platform has it (a network with 10,000 nodes and 10 ties per node takes about 10 seconds) and in Mata otherwise (about 3 million tie visits per second for stress and 2 million for load: a network with 2,000 nodes takes about 13 and 17 seconds); the time guard stops a longer run unless `force` is given.

## Examples

```stata
. nwwebuse gang, nwclear
. nwbetween gang, generate(_between)
. sum _between
. nwbetween gang, type(stress) generate(_stress)
. nwbetween gang, type(load) generate(_load)
```

## Group betweenness

With `group(varname)` the command treats sets of nodes as units (Everett and Borgatti 1999) instead of single nodes and creates no variable. The sets are the values of *varname* (numeric or string; a node with a missing value is in no set); each value is one row of the table and of **r(table)**, with rows named **g_***value* (characters not allowed in a name become **_**; a number is added if two values would give the same name). **betweenness** sums, over all pairs of nodes outside the set, the share of the shortest paths between them that pass through at least one member (each pair once in an undirected network, ordered pairs in a directed one); **n_betweenness** divides it by the number of these pairs. The time grows with the number of sets times the number of nodes times the number of ties; a run estimated above 2 minutes stops with error 484 unless `force` is given. The nodes of the other sets count as outsiders. Self-loops and tie values are not used; two-mode networks are refused. `group()` takes one network and cannot be combined with `generate()` and the options for single nodes. **r(groups)** is the number of sets, **r(nodes)** the number of nodes, **r(measure)** and **r(directed)** say what was computed.

```stata
. nwwebuse florentine, nwclear
. generate side = cond(_n <= 4, 1, cond(_n <= 8, 2, .))
. nwbetween flomarriage, group(side)
. matrix list r(table)
```

## Performance

The default (unweighted) mode of `nwbetween` transparently uses a compiled native (C) implementation of the same algorithm when one is available for the current platform (currently: macOS), falling back to an identical, fully-supported Mata implementation everywhere else - there is nothing to configure and no difference in the result, only in how fast it is computed. The weighted mode (valued networks) has its own native kernel (Dijkstra's search inside Brandes' algorithm) with the same result as the Mata routine; the Mata routine needs a dense work space of n x n cells for every node and is not usable above a few hundred nodes.

## Network types

**Directed:** shortest paths follow the direction of the ties (the directed betweenness of igraph and sna); `sym` symmetrizes first (the larger of the two directions of a tie); `nosym` is the default and is accepted for backward compatibility. The output says whether the network was analysed as directed, undirected or symmetrized. **Valued:** used by default (paths of least cost 1/w^alpha, `alpha(1)` by default); `binary` counts steps; `weighted` is redundant. **Two-mode:** two-mode form by default (option `onemode` for the one-mode computation). **Signed:** ties of value zero or less, including negative ties, count as absent. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

Betweenness needs one shortest-path search from every node, so the time grows with the number of nodes times the number of ties. When the estimated time is more than 2 minutes (about 36,000 nodes with 10 ties per node) the command stops at once with r(484) and a message; option `force` runs it anyway.

## Stored results

- **Scalars**
- **r(bw\_central)** --- Freeman's betweenness centralization (of the last network in a [netlist](netlist))

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Everett, M.G. and Borgatti, S.P. (1999). The centrality of groups and classes. *Journal of Mathematical Sociology* 23(3), 181-201.

Brandes, U. (2001). A faster algorithm for betweenness centrality. *Journal of Mathematical Sociology* 25, 163-177.

Goh, K.-I., Kahng, B. and Kim, D. (2001). Universal behavior of load distribution in scale-free networks. *Physical Review Letters* 87, 278701.

Shimbel, A. (1953). Structural parameters of communication networks. *Bulletin of Mathematical Biophysics* 15, 501-507.

Opsahl, T., Agneessens, F. and Skvoretz, J. (2010). Node centrality in weighted networks: Generalizing degree and shortest paths. *Social Networks* 32 (3), 245-251.

<!-- try-it-first: begin -->
## Try it first

Short exercises in the browser introduce the idea before the command (about five minutes, no Stata needed). The last step of each runs the same network in Stata.

- [The Missing Link](/play/missing-link/): Brief two students. Can the news reach all 13 by Friday? Then read [Tutorial 9: Centrality](/tutorials/09-centrality/).
- [Who is most important?](/play/most-important/): Point at the most important person. Then see four measures disagree. Then read [Tutorial 9: Centrality](/tutorials/09-centrality/).
<!-- try-it-first: end -->

## Also see

- [nwpath](nwpath), [nwgeodesic](nwgeodesic), [nwcloseness](nwcloseness), [nwkatz](nwkatz), [nwdegree](nwdegree), [nwevcent](nwevcent), [nwcentral](nwcentral), [nwprestige](nwprestige)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
