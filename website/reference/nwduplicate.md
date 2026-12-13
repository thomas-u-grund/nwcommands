---
title: "nwduplicate"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Duplicate a network"
---

# `nwduplicate`

Duplicate a network

## Syntax

```stata
nwduplicate
[netname]
[,
name(newnetname)
replace]
```

| | |
|---|---|
| `name`(*[newnetname](newnetname)*) | name of the new network |
| `replace` | if a network named *newnetname* already exists, drop it and use this name anyway (see [nwset](nwset) for the same convention) |

## Description

`nwduplicate` simply duplicates an existing network *netname*. By default, the duplicated network is called *netname\_copy*. It also duplicates the node labels of the original network.

For example:

- **. nwwebuse florentine, nwclear**
- **. nwduplicate flomarriage**
- **. nwname flomarriage\_copy**
- **. return list**

## Network types

The command works the same for every network type (see [nwnetworktypes](nwnetworktypes)). **Temporal:** the copy of a temporal network is temporal: events, times, intervals, the temporal type and the names of the time variables are copied.

## Also see

- [nwgenerate](nwgenerate), [nwsubset](nwsubset)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
