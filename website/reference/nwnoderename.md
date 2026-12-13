---
title: "nwnoderename"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Rename a single node in a network"
---

# `nwnoderename`

Rename a single node in a network

## Syntax

```stata
nwnoderename 
[netname]
,
old(old_nwnode)
new(new_nwnode)
```

## Description

`nwnoderename` changes the name of a single node in a network. When a node with name *old\_nwnode* is found in *netname*, it is replaced with *new\_nwnode*. If *old\_nwnode* is not found or *new\_nwnode* is not a valid name, the command stops with an error (r(198)) and the network is not changed.

## Network types

The command works the same for every network type (see [nwnetworktypes](nwnetworktypes)).

## Examples

```stata
. nwclear
. nwrandom 4, prob(1) name(mynet)
. list _nwnode _nwinclude

   +--------------------+
   | _nwnode   _nwinc~e |
   |--------------------|
1. |      n1          1 |
2. |      n2          1 |
3. |      n3          1 |
4. |      n4          1 |
   +--------------------+

. nwnoderename mynet, old(n1) new(x1)
. list _nwnode _nwinclude

   +--------------------+
   | _nwnode   _nwinc~e |
   |--------------------|
1. |      x1          1 |
2. |      n2          1 |
3. |      n3          1 |
4. |      n4          1 |
5. |      n1          0 |
   +--------------------+
```

## Stored results

- **Scalars**
- **r(success)** --- 1 if the node was renamed, 0 if *old\_nwnode* was not found or *new\_nwnode* is not a valid name

## Also see

- [nwrename](nwrename), [nwname](nwname)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
