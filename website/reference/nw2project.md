---
title: "nw2project"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "One-mode projection of a two-mode network"
---

# `nw2project`

One-mode projection of a two-mode network

## Syntax

```stata
nw2project
[netname]
,
project(1|2)
[name(newnetname)
stat(string)
xvars
replace]
```

| | |
|---|---|
| `project(1\|2)` | Mode/level to collapse to |
| `name(newnetname)` | Name of the new one-mode network; default = *project* |
| `stat(min\|max\|minmax\|sum\|mean\|count\|binary\|jaccard\|cosine\|newman)` | How to combine tie values (or, for the last 5, how to score shared-neighbor structure directly; *newman* is the collaboration weight of Newman 2001, the sum over the shared nodes of the other mode of 1/(k - 1) with k the number of ties of the shared node, the weight of `tnet::projecting_tm`; for tie values the mean of tnet's two directions); default = *minmax* |
| `xvars` | Generate Stata variables for the new network |
| `replace` | overwrite a network of the name given in `name()` if it exists; without it a name in use is an error |

## Description

Sometimes one wants to collapse a two-mode network to a one-mode network. This is called a one-mode projection. Such a projection is a simplification of the network to nodes of one level only. The level to which one wants to collapse is specified in option **project()**.

For example, this loads a two-mode network and projects it onto level 1:

```stata
. nwwebuse davis, nwclear
. nw2project davis, project(1) name(myproject1)
```
By default, a one-mode projection on one level generates ties between nodes (on this level) when they have at least one network neighbor on the other level in common.

When the source network is **unvalued**, the tie value in the projection is simply the number of shared neighbors on the other level (e.g. the number of institutions two people share).

When the source network is **valued**, option **stat()** controls how the tie values of the two original ties (ego-to-shared-neighbor and alter-to-shared-neighbor) are combined, for every shared neighbor, into a single projected tie value:

- **stat(min)**
- the overall minimum across all ego/alter-to-shared-neighbor tie values
- **stat(max)**
- the overall maximum across all ego/alter-to-shared-neighbor tie values
- **stat(sum)**
- the sum across all ego/alter-to-shared-neighbor tie values
- **stat(mean)**
- the mean across all ego/alter-to-shared-neighbor tie values
- **stat(minmax)** (default)
- for each shared neighbor, take the minimum of the ego/alter tie values to that
- neighbor, then take the maximum of those minima across all shared neighbors -
- substantively, the strongest shared bond

The remaining five options score the **shared-neighbor structure itself** rather than combining tie values. They are available for valued and unvalued source networks alike (unlike the five above, which require a valued one). `count`, `binary`, `jaccard` and `cosine` ignore tie values; `newman` uses them:

- **stat(count)**
- the number of shared neighbors - identical to the default on an
- unvalued source network; on a valued one it ignores
- tie strength entirely
- **stat(binary)**
- 1 whenever at least one shared neighbor exists, 0 (no tie) otherwise - a
- plain co-affiliation indicator
- **stat(jaccard)**
- the Jaccard similarity of the two nodes' neighbor sets: shared neighbors
- divided by the size of the union of their neighbor sets
- **stat(cosine)**
- the cosine similarity of the two nodes' neighbor sets: shared neighbors
- divided by the geometric mean of their two degrees
- **stat(newman)**
- the collaboration weight of Newman (2001): the sum over the shared neighbors of
- 1/(k - 1), with k the number of ties of the shared neighbor. On a valued network each term is
- multiplied by the mean of the two tie values to the shared neighbor

For example, suppose Peter and Thomas are both affiliated with Oxford (Peter: 7 years, Thomas: 5 years) and LiU (Peter: 1 year, Thomas: 1 year). Then:

```stata
+---------------------+
| stat      | value  |
|---------------------|
| min       |   1    |
| max       |   7    |
| sum       |  14    |
| mean      | 3.5    |
| minmax    |   5    |
+---------------------+
```
The projected network's provenance (which network and mode it was projected from, and with which `stat()`) is recorded on the new network itself, not just printed - see **r(provenance)** via [nwname](nwname), and [nwsummarize](nwsummarize), which displays it.

## Network types

**Directed:** the projection is undirected. **Valued:** on a valued network `stat()` combines the tie values (default `minmax`); on an unvalued network the weight is the number of shared nodes; `count`, `binary`, `jaccard` and `cosine` ignore the values, `newman` uses them. **Two-mode:** yes - the projection onto one mode. **Signed:** not treated specially. See [nwnetworktypes](nwnetworktypes).

## Stored results

- **Scalars**
- **r(nodes)** --- number of nodes in the projected network
- **r(ties)** --- number of edges in the projected (undirected) network, each pair counted once

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [Shared clubs](/play/clubs/): Two students never met but share three clubs. Are they connected? Then read [Tutorial 16: Two-Mode Networks](/tutorials/16-two-mode-networks/).
<!-- try-it-first: end -->

## Also see

- [nwproject](nwproject) (an exact alias for this command), [nw2set](nw2set), [nw2fromedge](nw2fromedge), [nw2toedge](nw2toedge), [nw2clustering](nw2clustering)

---

*nwcommands version 3.43.1, 1 December 2026* ([check your installed version](nwversion))
