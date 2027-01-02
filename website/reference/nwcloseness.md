---
title: "nwcloseness"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Closeness and harmonic centrality"
---

# `nwcloseness`

Closeness and harmonic centrality

## Syntax

```stata
nwcloseness 
[netlist]
,
generate(var1 var2 var3)
[unconnected(#|max)
sym
nosym
replace
silent
force
binary
twomode
onemode
legacy
harm:onic
rev:erse
stand:ardize
cut:off(#)
group(varname)]
```

| | |
|---|---|
| `unconnected(#\|max)` | defines the length of the (non-existent) path between two unconnected nodes |
| `legacy` | on an unconnected network, use (nodes - 1) / farness instead of the number of reachable nodes / farness |
| `generate`(*`var1 var2 var3`*) | **Required.** Exactly 3 variable names to save closeness, farness and nearness scores, in that order; with `harmonic` exactly 1 name |
| `sym` | on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values |
| `nosym` | the default and accepted for backward compatibility: distances follow the direction of the ties |
| `replace` | overwrite existing *var1, var2, var3*; required if they already exist |
| `silent` | Do not display the summary of the new variables |
| `force` | Run the command although its estimated time is more than 2 minutes (it stops with r(484) otherwise); also passed on to [nwgeodesic](nwgeodesic) |
| `binary` | Ignore the tie values of a valued network (by default they are used) |
| `twomode` | Two-mode network: the default; accepted as a synonym of the default (closeness is the smallest possible farness of a node of its mode divided by its farness, Borgatti and Everett 1997) |
| `onemode` | Two-mode network: the closeness of the bipartite graph read as a one-mode graph, without the normalisation of Borgatti and Everett |
| `harm:onic` | calculate harmonic centrality, the sum of 1 / distance to the other nodes, instead of closeness; `generate()` takes one name |
| `rev:erse` | directed network: the distances to the node (from the nodes that reach it) instead of the distances from it (igraph *mode = "in"*); on a valued network with `binary` |
| `stand:ardize` | `harmonic`: divide by the number of nodes minus 1 |
| `cut:off(#)` | count only the paths of at most # steps (igraph *cutoff*); 0, the default, counts all; on a valued network with `binary`; needs the native plugin |
| `group(varname)` | Centrality of sets of nodes (see Group closeness below) |

## Description

Calculates the closeness centrality (and farness and nearness score) for each node *i* in a network or network list and saves the result as Stata variables.

The closeness centrality for node *i* is defined in the following way:

- *farness\_i = sum(dist\_ik), over all k*

- *nearness\_i = 1 / farness\_i*

- *closeness\_i = nearness\_i \* (nodes - 1)*

with: *dist\_ik* being the length of the shortest path from node *i* to node *k* (see [nwgeodesic](nwgeodesic))

Closeness as defined above ((nodes - 1) / farness) is only defined for a connected network. When the network is unconnected (or, for a directed network, not strongly connected) the command prints a warning and, as in R's igraph, takes the sum of the distances over the nodes that *i* can reach and divides the *number of those nodes* by it: *closeness\_i = reach\_i / farness\_i*. This equals the formula above for a connected network and never exceeds 1. Farness and nearness are the plain sum of finite distances and its inverse. A node that reaches no other node gets a missing closeness. Option **legacy** returns (nodes - 1) / farness, which can exceed 1 on an unconnected network. Scores based on all (nodes - 1) other nodes can also be obtained when option **unconnected()** is specified. Any integer value can be choosen; **unconnected(max)** assigns non-existent paths a length based on the longest shortest path length observed in the network (plus one) (see [nwgeodesic](nwgeodesic)).

`generate()` is required and must always give exactly 3 names (*var1 var2 var3*, for closeness, farness and nearness respectively). Existing Stata variables *var1, var2, var3* require option **replace** to be overwritten. In case, closeness centrality is calculated for *z* networks at the same time (e.g.  **nwcloseness glasgow1 glasgow2, generate(clo far near)**), the command appends the number of the network to each name: *var11, var21, var31* for the first network, *var12, var22, var32* for the second, and so on (e.g. *clo1, far1, near1, clo2, far2, near2*).

## Harmonic centrality

Option `harmonic` replaces closeness, farness and nearness by one score, the harmonic centrality of Marchiori and Latora (2000) and Boldi and Vigna (2014):

- *harmonic\_i = sum(1 / dist\_ik), over all k other than i*

with 1 / infinity = 0 for a node that *i* cannot reach, so that the score is defined on a network that is not connected, where closeness needs a rule for the missing paths. The numbers equal `igraph::harmonic_centrality`. `standardize` divides by the number of nodes minus 1 (*normalized = TRUE*); a directed network follows the direction of the ties, `reverse` turns them around (igraph *mode = "in"*) and `sym` symmetrizes first. On a valued network the distance of a step is 1 / value^alpha, with `alpha(#)` as for closeness (the only *geodesic\_option* that `harmonic` takes; `binary` counts steps); this equals igraph with the weights 1 / value^alpha. A node without ties scores 0. `generate()` takes one name; for *z* networks the number of the network is appended as for closeness. The options `twomode`, `onemode`, `legacy` and `unconnected()` do not apply, and a two-mode network is refused with error 6088 (project it with [nw2project](nw2project) first). The search runs from every node in the native plugin when the platform has it (10,000 nodes with 10 ties per node take about 3 seconds); otherwise in Mata (about 5 million tie visits per second). A valued network uses a plain distance scan in Mata and is refused above 5,000 nodes unless `force` or `binary` is given.

## Group closeness

With `group(varname)` the command treats sets of nodes as units (Everett and Borgatti 1999) instead of single nodes and creates no variable. The sets are the values of *varname* (numeric or string; a node with a missing value is in no set); each value is one row of the table and of **r(table)**, with rows named **g_***value* (characters not allowed in a name become **_**; a number is added if two values would give the same name). The distance from a set to a node is the length of the shortest path from the nearest member. **farness** is the sum of these distances over the outsiders that are reached, **reached** their number and **closeness** = reached / farness (missing if none is reached), as for single nodes. In a directed network the paths lead from the set to the outsiders; with `reverse` from the outsiders to the set (NetworkX `group_closeness_centrality()`). The nodes of the other sets count as outsiders. Self-loops and tie values are not used; two-mode networks are refused. `group()` takes one network and cannot be combined with `generate()` and the options for single nodes. **r(groups)** is the number of sets, **r(nodes)** the number of nodes, **r(measure)** and **r(directed)** say what was computed.

```stata
. nwwebuse florentine, nwclear
. generate side = cond(_n <= 4, 1, cond(_n <= 8, 2, .))
. nwcloseness flomarriage, group(side)
. matrix list r(table)
```

## Valued networks of any size

On a valued network the distances are least-cost distances (cost 1/w^alpha, `alpha(#)`, default 1; `alpha(-1)` reads the values as lengths as *igraph::closeness* with weights does) and closeness is the number of nodes a node can reach divided by the sum of these distances (*igraph::closeness* with *normalized = TRUE*). A kernel of the native plugin computes them for every node without the n x n distance matrix. A valued network is never reduced to step counts silently: without the native plugin a network of more than 100 nodes stops with r(198) unless `force` or `binary` is given.

## Network types

**Directed:** distances follow the direction of the ties (distances from the node to the nodes it can reach, as igraph's `closeness(mode = "out")`); `sym` symmetrizes first (the larger of the two directions of a tie); `nosym` is the default and is accepted for backward compatibility. The output says whether the network was analysed as directed, undirected or symmetrized. **Valued:** tie values are used by default (least-cost distances of [nwgeodesic](nwgeodesic), cost 1/w); `binary` counts steps; options of [nwgeodesic](nwgeodesic) such as `alpha()` are passed on. **Two-mode:** two-mode form by default (option `onemode` for the one-mode computation), `twomode` is a synonym of the default. **Signed:** not checked. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

Without *geodesic\_options* the sums of the distances come from one breadth-first search per node over the stored ties in the plugin (no matrix of distances); a platform whose plugin lacks this kernel, or any *geodesic\_options* (`alpha()`, `unconnected()`, ...), takes the route over the matrix of [nwgeodesic](nwgeodesic), which needs much more memory. Without *geodesic\_options* the time grows with the number of nodes times the number of ties.

A network of 100,000 nodes with 10 ties per node needs about 0.6 GB. When the estimated time is more than 2 minutes (about 63,000 nodes with 10 ties per node) the command stops at once with r(484) and a message; option `force` runs it anyway.

## Examples

```stata
. nwwebuse gang, nwclear
. nwcloseness gang, generate(_closeness _farness _nearness)
. sum _closeness _farness _nearness
. nwcloseness gang, harmonic generate(_harmonic) standardize
```

## Stored results

- **Scalars**
- **r(cl\_central)** --- Freeman's closeness centralization (igraph *centr\_clo*): the sum of the differences between the largest closeness and every closeness, divided by its largest possible value; stored for the closeness (not `harmonic`, `legacy`, `cutoff()`, `twomode`, not for tie values) of the last network in a [netlist](netlist)

- The largest possible value is that of a connected network. On a network that is not connected the index is not bounded by 1
- (as in igraph); nodes without a closeness are left out of the sum.

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [Who is most important?](/play/most-important/): Point at the most important person. Then see four measures disagree. Then read [Tutorial 9: Centrality](/tutorials/09-centrality/).
<!-- try-it-first: end -->

## References

Everett, M.G. and Borgatti, S.P. (1999). The centrality of groups and classes. *Journal of Mathematical Sociology* 23(3), 181-201.

Boldi, P. and Vigna, S. (2014). Axioms for centrality. *Internet Mathematics* 10(3-4), 222-262.

Marchiori, M. and Latora, V. (2000). Harmony in the small-world. *Physica A* 285, 539-546.

## Also see

- [nwgeodesic](nwgeodesic), [nwpath](nwpath), [nwbetween](nwbetween), [nwdegree](nwdegree), [nwevcent](nwevcent), [nwkatz](nwkatz), [nwcentral](nwcentral), [nwprestige](nwprestige)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
