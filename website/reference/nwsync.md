---
title: "nwsync"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Synchronize a network with Stata variables"
---

# `nwsync`

Synchronize a network with Stata variables

## Syntax

```stata
nwsync
[netname]
[,
label
fromstata
id(varname)
byposition]
```

| | |
|---|---|
| `label` | Put the rows of the data back into the node order |
| `fromstata` | Change the direction of the sync |
| `id(varname)` | Restore removed node names from a variable |
| `byposition` | Restore removed node names: row *i* is node *i* |

## Description

Networks ultimately exist as Mata objects. However, one can also load them as Stata variables that represent the adjacency matrix of a network (see [nwload](nwload)). Normally, when a network is changed through another [nwcommand](nwcommands) the copies that [nwload](nwload) made (if they exist) are automatically synced. Other variables that have the names of the nodes, such as those a network was declared from with [nwset](nwset), are left as they are. But one can also invoke such a sync explicitly. Furthermore, [nwsync](nwsync) can be used to sync the other way around, i.e. one can change the values of the Stata variables that represent the network and sync the network (that lives in Mata).

## Options

`fromstata` Change the direction of the sync, i.e. the network is updated based on the Stata variables that represent the network.

`label` First put the rows of the data back into the node order of the network, matching each row to its node by the variable `_nwnode`; each row keeps its values. Use it after `sort` or `merge`. See [nwattributes](nwattributes). The option does not change any node name (see [nwnoderename](nwnoderename)).

`id(varname)` Use when the variable `_nwnode` was removed or renamed. *varname* holds the node name of each row; `_nwnode` is made from it and the rows are put into the node order. It does not matter how the rows are sorted. A node name in two rows is an error, and nothing is changed; values that are no node of the network are reported. A numeric *varname* also matches the names n1, n2, ... that [nwset](nwset) gives to numeric identifiers. See [nwattributes](nwattributes).

`byposition` Use when `_nwnode` was removed, no variable holds the node names, and the rows are still in node order: row *i* gets the name of node *i*. The data must have one row per node. The command cannot tell whether the rows were sorted in the meantime; if they were, attributes end up on the wrong nodes.

## Remarks

One can use [nwload](nwload) and [ nwsync, fromstata](nwsync) to replace tie values in a network. For example,

```stata
. nwwebuse florentine, nwclear
. nwload flomarriage
. replace acciaiuoli = 99 in 2
. nwsync flomarriage, fromstata
```
However, the preferred method to change the same tie value would be using [nwreplace](nwreplace) instead:

```stata
. nwwebuse florentine, nwclear
. nwreplace flomarriage[2,1] = 99
```

## Network types

The command works the same for every network type (see [nwnetworktypes](nwnetworktypes)). **Temporal:** the variables of a temporal network hold its ties aggregated over all times. `fromstata` changes these ties only; the times (events, snapshots, intervals) stay as they were and the command warns that they may no longer match the ties.

## See also

- [nwattributes](nwattributes), [nwload](nwload), [nwreplace](nwreplace), [nwname](nwname)

---

*nwcommands version 3.40.0, 29 November 2026* ([check your installed version](nwversion))
