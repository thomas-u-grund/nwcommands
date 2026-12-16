---
title: "nwedit"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Change a network in a window"
---

# `nwedit`

Change a network in a window

## Syntax

```stata
nwedit netname [, options]
```

## Description

`nwedit` opens a network in the drawing window of [nwdraw](nwdraw): add or delete people and ties, change attributes, and send it back to Stata. It is shown as [nwplot](nwplot) draws it, and takes `color()`, `symbol()`, `size()`, `layout()` and `label()` as there. The look is only shown; it is not written into your data. All options are those of [nwdraw](nwdraw).

To change how a graph *looks*, use `nwplot ..., interactive`.

## Examples

```stata
. webnwuse florentine, nwclear
. nwedit flomarriage
. nwedit flomarriage, color(wealth) size(priorates) name(mine)
```

---

*nwcommands version 3.58.0, 16 December 2026* ([check your installed version](nwversion))
