---
title: "nwegomerge"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Merge ego networks into one network"
---

# `nwegomerge`

Merge ego networks into one network

## Syntax

```stata
nwegomerge [netlist] [, options]
```

| | |
|---|---|
| `name(newnetname)` | the merged network; default **merged** |
| `replace` | replace a network of that name |
| `id(varname)` | variable that says who a node is; default: the node name |
| `ego(varname)` | variable with the name of the ego of each network: the ego is added and tied to the nodes |
| `egot:ie(varname)` | with `ego()`: tie the ego only to nodes where this variable is not 0 |
| `loose` | ignore capitals, accents and punctuation when comparing names |
| `keepa:part(regex)` | names that match are never joined, for example `keepapart("mum\|boss")` |
| `same("a = b" ...)` | treat two spellings as one person |

## Description

`nwegomerge` makes one network from several: nodes with the same identity are one node, and a tie in any of the networks is a tie in the result (the largest value, if it differs). Without *netlist* all networks are merged. The networks can come from anywhere. They are kept.

The variable `isego` marks the egos, and `mentions` counts the networks that name a node (not counting its own). Positions and other attributes of single networks are not carried over, since they can differ between them.

People with the same name are joined, and one person written in two ways is not. Where names are all that identifies people, check the result.

## Examples

```stata
. nwegomerge ego1 ego2 ego3
. nwegomerge, id(person) ego(participant) loose keepapart("mum|dad|boss") replace
. nwplot merged, label(_nwnode)
```

## See also

[nwfromego](nwfromego), [nwstack](nwstack), [nwcollapse](nwcollapse)

---

*nwcommands version 3.58.0, 16 December 2026* ([check your installed version](nwversion))
