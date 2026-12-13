---
title: "nwbridges"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Find bridges (ties whose removal disconnects the network)"
---

# `nwbridges`

Find bridges (ties whose removal disconnects the network)

## Syntax

```stata
nwbridges
[netname]
[,
name(newnetname)
type(type)
replace]
```

| | |
|---|---|
| `name(newnetname)` | Save bridges as network; default = *\_bridges*, or the next free name when that is taken. |
| `type`(*[type](nwbridges)*) | Type of bridge; default = *global* |
| `replace` | overwrite the network named in `name()`, or the default *\_bridges* (`nwreplace` is an older spelling); see [nwoptions](nwoptions) |

## Description

A global bridge is a tie from node i to j if deleting the tie would make it impossible to reach node j from node i. A bridge is therefore essential to connect two nodes (or different parts of the network) with each other.

In contrast, a tie between nodes i and j is a local bridge if deleting the tie would increase the distance between i and j to a value strictly more than two.

The command saves all bridges as a new network *newnetname*.

## Network types

**Directed:** yes - `type()` distinguishes local/global bridges and arcs vs. edges. **Valued:** tie values are ignored and a note is printed. **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Limits

`type(global)` of an undirected network writes the bridges as ties (one depth-first search, no matrix). `type(local)`, `type(distance)` and `type(global)` of a directed network search for every tie a path between its ends without it: in the native plugin, when the platform has it, on the stored ties (10,000 nodes with 10 ties per node take about 4 seconds for `type(distance)` and `type(global)` of a directed network, 0.2 seconds for `type(local)`); otherwise in Mata on the matrix, which takes minutes beyond a few thousand nodes.

## Examples

```stata
. nwwebuse florentine, nwclear
. nwbridges flobusiness
. nwbridges flobusiness, type(local) replace
```

## Stored results

- **Macros**
- **r(name)** --- name of the source network
- **r(directed)** --- whether the source network is directed (**true**/**false**)
- **r(bridges)** --- number of bridges found
- **r(bridges\_type)** --- the `type()` used (**global**/**local**/**distance**)

## References

Burt, R. S. (1992). *Structural Holes: The Social Structure of Competition*. Cambridge: Harvard University Press.

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [The Missing Link](/play/missing-link/): Brief two students. Can the news reach all 13 by Friday? Then read [Tutorial 9: Centrality](/tutorials/09-centrality/).
<!-- try-it-first: end -->

## Also see

- [nwburt](nwburt), [nwpath](nwpath)

---

*nwcommands version 3.54.0, 11 December 2026* ([check your installed version](nwversion))
