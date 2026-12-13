---
title: "nwsym"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Symmetrize a network"
---

# `nwsym`

Symmetrize a network

## Syntax

```stata
nwsym
[netname]
[,
mode(mode)
check
name(newnetname)
replace]
```

| | |
|---|---|
| `mode`(*[mode](nwsym)*) | Logic for creating an undirected tie |
| `check` | Check if network is symmetric (regardless of whether is declared as directed or undirected) |
| `name`(*[newnetname](newnetname)*) | Save the symmetrized network as a new network; the original stays as it was. `generate()` is the older spelling of `name()` and still works; see [nwoptions](nwoptions) |
| `replace` | With `name()`: overwrite a network of that name if it exists. Alone: change *netname* itself, which is also what happens without `name()` |

## Missing ties

A pair with both directions observed gets the value given by `mode()`. With `max`, `sum` and `mean`, a tie (a value other than 0) observed in one direction is kept when the other direction is missing: the pair gets the observed value, and a note gives the number of such pairs. With `min` the value of such a pair is not known, and it is missing. A pair with both directions missing, or with one direction missing and the other 0, is missing. So `nwset, undirected` keeps a missing tie that an edge list declares in one row. Commands that count a missing tie as no tie then count a missing pair as no tie.

## Description

Symmetrizes a network and changes the meta-information of a network, i.e. it transforms a directed network in an undirected network. The logic for this transformation is defined by **mode()**.

By default, an undirected tie is formed when there is either a tie from node *i* to node *j* or a tie from node *j* to node *i*; **mode(max)**.

*M\_ij = max( M\_ij, M\_ji )*

Alternatively, with **mode(min)** an undirected tie is only formed when there are both ties from node *i* to node *j* and a tie from node *j* to node *i*.

*M\_ij = min( M\_ij, M\_ji )*

When not specified otherwise, the network [netname](netname) is replaced with the symmetrized network (equivalently, `replace` can be given explicitly to state this). In case `name()` is specified, the symmetrized network is saved as a new network under that name and the original network is left untouched.

Option **check** tests if the underlying adjacency matrix of the network is symmetric (but does not symmetrize the network). Notice that this is independent of any meta-information saved together with the network (see [nwname](nwname)). Hence, a network can be set as directed, but still be symmetric. In contrast, all undirected networks are by default also symmetric.

The logic for valued networks works in exactly the same way.

## Network types

**Directed:** the command makes a directed network undirected (`check` only checks). **Valued:** `mode()` sets how two different values of a pair are combined. **Two-mode:** yes - the flag, the modes and the level labels are kept (a two-mode network is undirected already). **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Examples

This loads the Glasgow data and symmetrizes the network *glasgow1*. After that the originally directed network has become undirected.

```stata
. nwwebuse glasgow, nwclear
. nwsym glasgow1

. nwsym glasgow1, check
--------------------------------------------------
   Network name:  glasgow1
   Directed: false
   Symmetric: true
```
This example only checks for symmetry, but does not change anything. Notice that by default **nwrandom** produces a directed network. However, a complete network (produced with `prob(1))`, where everybody is connected with everybody else, is also symmetric.

```stata
. nwrandom 10, prob(1)
. nwsym, check
--------------------------------------------------
   Network name:  network
   Directed: true
   Symmetric: true
```

## Stored results

With option `check`, `nwsym` stores the following in **r()**:

- **Macros**
- **r(is\_symmetric)** --- "true" or "false"
- **r(name)** --- name of the network

## Also see

- [nwsymmetrize](nwsymmetrize) (an exact alias for this command)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
