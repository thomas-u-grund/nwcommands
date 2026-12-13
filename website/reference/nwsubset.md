---
title: "nwsubset"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Subset the nodes of a network"
---

# `nwsubset`

Subset the nodes of a network

## Syntax

```stata
nwsubset 
[netname]
[if]
[,
name(newnetname)
replace]
```

| | |
|---|---|
| `name`(*[newnetname](newnetname)*) | name of the new network |
| `replace` | replace existing network |

## Description

`nwsubset` simply subsets an existing network *netname*. By default, the subset network is called *netname\_sub*. It consists of all the nodes of the original network *netname* for which the **if** condition is true. When no `if` condition is specified, the command simply generates a duplicate.

For example, this generates a new network from the **flomarriage** network that consists of only the nodes with **wealth > 50**.

- **. nwwebuse florentine, nwclear**
- **. nwsubset flomarriage if wealth > 50**

By default, this generates a new network called *flomarriage\_sub*. Notice that something similar could be achieved with [nwgen](nwgen):

- **. nwgen flo\_sub = flomarriage if wealth > 50**

However, the last command does not copy the node labels of network *flomarriage*. This is because the `if` condition in [nwgen](nwgen) applies to a whole [network expression](netexp). Because network expressions can be very complicated, no labels are copied.

## Network types

**Directed:**, **Valued:**, **Signed:** the ties and their values are kept. **Two-mode:** yes - the flag, the modes and the level labels are kept for the remaining nodes. **Temporal:** the events, times and intervals among the remaining nodes are kept. See [nwnetworktypes](nwnetworktypes).

## Limits

A network held as stored ties keeps the ties between the remaining nodes without an *n*-by-*n* matrix. The same holds for [nwdrop](nwdrop), [nwkeep](nwkeep), [nwdropnodes](nwdropnodes) and [nwkeepnodes](nwkeepnodes).

## Also see

- [nwgenerate](nwgenerate), [nwduplicate](nwduplicate)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
