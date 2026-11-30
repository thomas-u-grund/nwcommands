---
title: "nwaddnodes"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Add nodes to network"
---

# `nwaddnodes`

Add nodes to network

## Syntax

```stata
nwaddnodes
[netname],
nodenames(n1, n2, ...)
[mode(numlist)
name(newnetname)
replace
xvars]
```

| | |
|---|---|
| `nodenames`(*n1, n2, ...*) | Node identifiers separated by commas; an identifier may contain spaces (`nodenames(Thomas Grund, Peter)` adds two nodes) |
| `mode(numlist)` | Two-mode (bipartite) networks only: the mode (1 or 2) each new node belongs to. Either a SINGLE value (applied to every new node) or one value per node listed in `nodenames()`, in the same order. Required when [netname](netname) is two-mode and omitted only for a one-mode network, where it would be meaningless |
| `name`(*[newnetname](newnetname)*) | Save as a new network and keep the original as it was. `generate()` is the older spelling of `name()` and still works; see [nwoptions](nwoptions) |
| `replace` | with `name()`: overwrite a network of that name if it exists |
| `xvars` | Generate Stata variables for the network |

## Description

Add isolate nodes to an existing networks. By default, [netname](netname) is replaced, unless **name()** is specified.

An isolate node added this way has no ties to any existing node. A network built from an edgelist ([nwset](nwset), [nwfromedge](nwfromedge), [nw2fromedge](nw2fromedge)) only has the nodes that appear in the edgelist (an isolate needs a row of its own with the other identifier missing, see [nwfromedge](nwfromedge)). Call `nwaddnodes` afterward to add any isolates the source data itself did not hold.

## Network types

**Directed:** yes. **Valued:** yes, existing ties and their values are untouched. **Two-mode:** yes - `mode()` is required and says to which mode each new node belongs. **Signed:** yes, as valued. See [nwnetworktypes](nwnetworktypes).

## Limits

The added nodes have no ties, so a network held as stored ties only gets longer row pointers.

## Examples

This example adds three new nodes (isolates) to a random network with 5 nodes.

```stata
. nwclear
. nwrandom 5, prob(.1)
. nwaddnodes, nodenames(Thomas, Peter, Mathilde)
```
This example adds two isolate nodes to a two-mode network - one to each mode (a mode-1 "person" with no memberships, and a mode-2 "institution" with no members):

```stata
. nwclear
. input str8 person str8 institution
.   Anna Church
.   Ben Church
.   Ben Club
. end
. nw2fromedge person institution, name(mynet)
. nwaddnodes mynet, nodenames(NewPerson, NewInstitution) mode(1 2)
```

---

*nwcommands version 3.42.0, 30 November 2026* ([check your installed version](nwversion))
