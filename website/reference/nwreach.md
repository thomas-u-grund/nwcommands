---
title: "nwreach"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Reachability network"
---

# `nwreach`

Reachability network

## Syntax

```stata
nwreach 
[netname]
[,
sym
name(newnetname)
gen:erate(name)
xvars
replace
force]
```

| | |
|---|---|
| `sym` | Symmetrize network before calculation of reachability |
| `name(newnetname)` | Name of the new network; default = *\_reach*, or the next free name, such as *\_reach\_1*, when that is taken |
| `gen:erate(name)` | add the variables *name*_ancestors and *name*_descendants |
| `xvars` | Generate Stata variables for the network |
| `replace` | overwrite the network named in `name()`, or the default *\_reach* (`nwreplace` is an older spelling); see [nwoptions](nwoptions) |
| `force` | Run the command although its matrices would not fit in memory (it stops with r(484) above 12 GB otherwise) |

## Description

`nwreach` calculates the reachability network. The dyads *x\_ij* in the reachibility network take value 1 when there is at least one path between *nodes i* and *j* in the original network [netname](netname), and 0 if there is no such path.

`generate(name)` adds two node variables: *name*_ancestors, the number of other nodes from which the node can be reached, and *name*_descendants, the number of other nodes it can reach. In an undirected network (or with `sym`) the two are equal. With `replace` existing variables of these names are overwritten. **r(varnames)** lists the two variables and the matrix **r(nodestats)** has their N, mean, sd, min and max.

## Network types

**Directed:** reachability follows the direction of the ties; `sym` symmetrizes. **Valued:** tie values are ignored and a note is printed. **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Limits

The reachability network is one n-by-n matrix, made from the distances in place. At 20,000 nodes it needs about 6.4 GB.

Reachability of all pairs of nodes is an *n*-by-*n* matrix; two matrices are held at once. Above about 27,000 nodes (12 GB) the command stops at once with r(484), and `force` runs it anyway. For connectedness use [nwcomponents](nwcomponents), for one pair [nwpath](nwpath).

## Examples

```stata
. nwclear
. nwrandom 10, prob(.1)
. nwreach random, sym
. nwsummarize _reach, matonly

      1    2    3    4    5    6    7    8    9   10
   +---------------------------------------------------+
 1 |   0                                               |
 2 |   1    0                                          |
 3 |   1    1    0                                     |
 4 |   1    1    1    0                                |
 5 |   1    1    1    1    0                           |
 6 |   1    1    1    1    1    0                      |
 7 |   1    1    1    1    1    1    0                 |
 8 |   0    0    0    0    0    0    0    0            |
 9 |   1    1    1    1    1    1    1    0    0       |
10 |   1    1    1    1    1    1    1    0    1    0  |
   +---------------------------------------------------+
```
In this example, there is basically one isolate node (node 8) who is unconnected from everybody else.

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [How many handshakes?](/play/how-far/): How many steps from one person to another, and can you get back? Then read [Tutorial 10: Paths & Ego Networks](/tutorials/10-paths-ego-networks/).
<!-- try-it-first: end -->

## Also see

- [nwgeodesic](nwgeodesic), [nwpath](nwpath)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
