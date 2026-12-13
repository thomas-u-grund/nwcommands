---
title: "nwpath"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Paths between nodes"
---

# `nwpath`

Paths between nodes

## Syntax

```stata
nwpath 
[netname],
ego(nodename) | egoid(nodeid)
alter(nodename) | alterid(nodeid)
[name(newnetnamestub)
sym
replace
nopaths
bin:ary
alpha(real)]
```

**Main**

| | |
|---|---|
| `ego(nodename)` | Name of start node |
| `alter(nodename)` | Name of destination node |
| `egoid(nodeid)` | Nodeid of start node |
| `alterid(nodeid)` | Nodeid of destination node |
| `name(newnetnamestub)` | Save paths as networks beginning with *newnetnamestub*. `generate()` is the older spelling of `name()` and still works; see [nwoptions](nwoptions) |
| `sym` | Symmetrize network for calculation; cannot be combined with `name()` |
| `replace` | Overwrite networks with *newnetnamestub* (`nwreplace` is an older spelling) |
| `nopaths` | Do not print the list of paths; the results in `r()` are still returned |
| `bin:ary` | Ignore the tie values of a valued network (by default they are used) |
| `alpha(real)` | Cost of a step along a tie of value w: 1/w^alpha (default 1 on a valued network; accepted on any network) |

## Description

` nwpath` calculates the shortest paths between node *ego* and node *alter*, i.e. ways how the nodes are connected with each other. When *ego* and *alter* are the same node, the path is the node itself, of length 0 (as in igraph).

With option `name(newnetname)` the command produces one new network for each valid path that is found. For example, if three paths are found between nodes *ego* and *alter*, the networks *newnetnamestub\_1, newnetnamestub\_2, newnetnamestub\_3* are produced. On an undirected network each tie of a path network is undirected (stored in both directions).

Errors: a node that does not exist, or an id out of range, stops the command with **r(485)**; a path network that already exists without `replace` with **r(483)**; a missing or invalid option with **r(198)** (see [nwerrorcodes](nwerrorcodes)).

## Options

- **`ego(nodename)`** --- Must be specified and indicates the startpoint of a path.

- **`alter(nodename)`** --- Must be specified and indicates the endpoint of a path.

- **`sym`** --- Calculates everything on the symmetrized network.

- **`name(newnetnamestub)`** --- Save the paths as networks. This can be used to display paths using nwplot, see example.

## Remarks

It can be a good idea to save the paths between two nodes by specifying `name(newnetname)` for plotting. For example,

```stata
. nwwebuse florentine, nwclear
. nwpath flobusiness, ego(medici) alter(peruzzi) name(medici_peruzzi)
```
There is exactly one shortest path between *medici* and *peruzzi*, so a single network, *medici\_peruzzi\_1*, is generated (`name()` is a stub - one network per shortest path found, numbered *\_1*, *\_2*, ... - so a pair of nodes with multiple shortest paths would instead produce *medici\_peruzzi\_1*, *medici\_peruzzi\_2*, and so on). One can now use this new network to represent the edgecolor when plotting the original network.

```stata
. nwplot flobusiness, edgecolor(medici_peruzzi_1) scheme(s2network)
```

## Network types

**Directed:** used as directed; `sym` symmetrizes the network first. **Valued:** tie values are used by default: the path of least cost, a tie of value w costing 1/w^alpha (`alpha(1)` by default, `alpha(-1)`: values are lengths; `r(path_cost)`, `r(path_length)` = steps); `binary` finds the fewest steps. **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

The paths are enumerated from the stored ties and `name()` writes each path as a network of its ties; neither builds a matrix. The number of walks examined grows with the degree to the power of the path length.

## Examples

```stata
. nwwebuse florentine, nwclear
. nwpath flobusiness, ego(medici) alter(peruzzi)

----------------------------------------
  Network: flobusiness
----------------------------------------
    Ego                  : medici
    Alter                : peruzzi
    Shortest path length : 3
----------------------------------------

  Path 1:  medici => barbadori => castellani => peruzzi
  Path 2:  medici => ridolfi => strozzi => peruzzi
```

## Stored results

- **Scalars**
- **r(paths)** --- number of shortest paths found (0 if *ego* and *alter* are not connected)
- **r(path\_length)** --- length of the shortest path (-1 if not connected)
- **r(path\_shortest)** --- same as **r(path\_length)**; this command currently only ever finds shortest paths, there is no **length()** option to select a longer one
- **r(path\_cost)** --- cost of the path on a valued network (sum of 1/value^alpha)
- **r(ego)** --- nodeid of ego
- **r(alter)** --- nodeid of alter

- **Matrices**
- **r(paths\_matrix)** --- one row per path found, node ids along the path; only set when **r(paths)** > 0

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [How many handshakes?](/play/how-far/): How many steps from one person to another, and can you get back? Then read [Tutorial 10: Paths & Ego Networks](/tutorials/10-paths-ego-networks/).
<!-- try-it-first: end -->

## Also see

- [nwgeodesic](nwgeodesic)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
