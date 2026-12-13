---
title: "nwrename"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Rename a network"
---

# `nwrename`

Rename a network

## Syntax

```stata
Rename single network
nwrename old_netname new_netname
Rename multiple networks
nwrename (old1 old2 ...) (new1 new2 ...)
```

## Description

`nwrename` changes the name of an existing network *old\_netname* to *new\_netname*; the content of the network remains unchanged.

## Network types

The command works the same for every network type (see [nwnetworktypes](nwnetworktypes)).

## Examples

```stata
. nwwebuse florentine, nwclear

(2 networks)
--------------------
        flobusiness
        flomarriage

. nwds
flobusiness    flomarriage

. nwrename flobusiness business
. nwrename flomarriage marriage

. nwds
business    marriage
```

## Also see

- [nwname](nwname), `rename`

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
