---
title: "nwshared"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Number of shared neighbors of all pairs of nodes, as a network"
---

# `nwshared`

Number of shared neighbors of all pairs of nodes, as a network

## Syntax

```stata
nwshared 
[netname]
[,
name(newnetname)
undirected
replace]
```

| | |
|---|---|
| `name(newnetname)` | Save as new network; default *\_shared*, or the next free name when that is taken |
| `undirected` | Treat all ties as undirected for calculation |
| `replace` | overwrite the network named in `name()`, or the default *\_shared* (`nwreplace` is an older spelling); see [nwoptions](nwoptions) |

## Description

This command calculates for each connected pair of nodes (i,j) the number of nodes k that both i and j have as shared neighbors.

## Network types

**Directed:** needs `undirected` (symmetrizes first); without it the command stops with an error. **Valued:** tie values are ignored (the command prints a note on a valued network). **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Limits

The two-step paths i -> k -> j are listed from the stored ties (the sum over k of in-degree times out-degree) and counted on the ties; no matrix is built.

## Examples

```stata
. nwwebuse florentine, nwclear
. nwshared flomarriage, name(shared)
. nwplot flomarriage, edgecolor(shared) edgesize(shared) edgefactor(3)
```

## Also see

- [nwsimmelian](nwsimmelian)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
