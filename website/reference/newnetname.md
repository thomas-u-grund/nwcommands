---
title: "newnetname"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Name of a new network"
---

# `newnetname`

Name of a new network

## Description

A *newnetname* is the name of a network that does not exist yet. A *newnetname* is a new *[netname](netname)*, such as

- `x`
- `mynet`
- `flobusiness`
- `flomarriage`
- `friendship`
- `friendship_wave2`
- `_advice`
- `_1994`

## Examples

```stata
. nwclear
. nwrandom 10, prob(.2) name(mynet)
```

## See also

- [netname](netname), [nwoptions](nwoptions) (naming results: `name()`, `generate()`, `replace`)

---

*nwcommands version 3.42.0, 30 November 2026* ([check your installed version](nwversion))
