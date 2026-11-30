---
title: "nwkeepnodes"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Keep nodes of a network"
---

# `nwkeepnodes`

Keep nodes of a network

## Syntax

```stata
nwkeepnodes
[netname],
nodes(nodeid1... or nodelab1...)
[
attributes(varlist)
name(newnetname)
replace
netonly
xvars]
nwkeepnodes
[netname],
keepmat(matamatrix)
[
attributes(varlist)
name(newnetname)
replace
netonly
xvars]
```

| | |
|---|---|
| `nodes`(*`nodeid1...`*) | `numlist` of [nodeid's](nodeid) to be kept |
| `nodes`(*[nodelab1...](nodeid)*) | List of [nodelab's](nodeid) to be kept |
| `keepmat`(*matamatrix*) | Mata *nodes* x 1 matrix; 0 = drop, 1 = keep |
| `attributes(varlist)` | Attribute variables that are included in the drop |
| `name(newnetname)` | Make a new network and keep the original as it was. `generate()` is the older spelling of `name()` and still works; see [nwoptions](nwoptions) |
| `replace` | with `name()`: overwrite a network of that name if it exists |
| `netonly` | Only update the network, but keep the Stata variables as they were |
| `xvars` | Generate Stata variables for the network |

## Description

Keeps nodes of a network. The nodes that are to be kept can be either specifified by their [nodeid](nodeid) or by their [nodelab](nodeid) in option **nodes()**. Alternatively, one can also keep nodes based on a mata matrix.

By default, the command overwrites the original network. This cannot be undone. Hence, it is recommended to specify option **name()**, which makes a new network instead and keeps the original network as it was.

The command mirrors [nwdropnodes](nwdropnodes).

Keep the first seven nodes of network *flomarriage* and save it as network *flomarriage_reduced*:

```stata
. nwwebuse florentine, nwclear
```
```stata
. nwkeepnodes flomarriage, nodes(1/7) name(flomarriage_reduced)
```
Keep the nodes "medici" and "pucci":

```stata
. nwwebuse florentine, nwclear
```
```stata
. nwkeepnodes flomarriage, nodes(medici pucci)
```
Alternatively, one can also keep nodes based on a mata matrix. This drops the first node:

```stata
. nwwebuse florentine, nwclear
```
```stata
. mata: k = (0\1\1\1\1\1\1\1\1\1\1\1\1\1\1\1)
```
```stata
. nwkeepnodes flomarriage, keepmat(k)
```
Everything this command does can also be achieved with [nwkeep](nwkeep) using the **if** condition. For example, the following command also keeps the first seven nodes:

```stata
. nwwebuse florentine, nwclear
```
```stata
. nwkeep flomarriage if _n <= 7
```
Note the opposite default polarity between the two interfaces: [nwkeep](nwkeep) leaves Stata dataset rows alone unless **clean** is specified, while `nwkeepnodes` rebuilds the Stata dataset by default unless **netonly** is specified.

## Network types

**Directed:** yes. **Valued:** yes, the ties of the remaining nodes and their values are untouched. **Two-mode:** yes - the flag, the modes of the remaining nodes and the level labels are kept. **Signed:** yes, as valued. **Temporal:** the events, times and intervals among the remaining nodes are kept. See [nwnetworktypes](nwnetworktypes).

## Limits

`nwkeepnodes` works through [nwdropnodes](nwdropnodes): a network held as stored ties stays so.

## See also

- [nwdropnodes](nwdropnodes), [nwkeep](nwkeep), [nwdrop](nwdrop), [nwclear](nwclear)

---

*nwcommands version 3.42.0, 30 November 2026* ([check your installed version](nwversion))
