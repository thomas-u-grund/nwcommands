---
title: "nwdyads"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Dyad census"
---

# `nwdyads`

Dyad census

## Syntax

```stata
nwdyads 
[netname]
[,
plot
name(string)
saving(filename)
export(filename[, options])
twoway_options]
```

| | |
|---|---|
| `plot` | Draw the dyad types as small pictures with their counts |
| `name(string)` | Name for the graph created by `plot`; default = **dyads** |
| `sav:ing(filename)` | Save the graph to a `.gph` file; an existing file is replaced |
| `exp:ort(filename[, options])` | Write the graph with `graph export`; the file extension sets the format |
| *twoway\_options* | Other options of `twoway`, applied last; without `plot`, `saving()`, `export()` and these options give an error |

## Description

Returns the dyad census of a network (or a list of networks). This is a way to characterize a network based on its dyads.

In directed networks, each dyad (pair of nodes *i* and *j*) can be one of the following:

1) M: mutually connected: *M\_ij = M\_ji = 1*

2) A: asymmetrically connected: *M\_ij = 1*, but *M\_ji = 0*

3) N: not connected at all: *M\_ij = M\_ji = 0*

In undirected network, each dyad (pair of nodes *i* and *j*) can be one of the following:

1) M: connected: *M\_ij = M\_ji = 1*

2) N: unconnected:  *M\_ij = M\_ji = 0*

The command also returns the reciprocity of the network.

*reciprocity = M / (M + A)*

## Network types

**Directed:** mutual, asymmetric and null dyads; an undirected network has mutual and null dyads only. **Valued:** tie values are ignored (every tie counts as present; the command prints a note). **Two-mode:** yes - the null dyads are counted over the pairs of nodes from different modes; reciprocity is shown as n/a. **Signed:** not applicable. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

A network held as stored ties is counted from its ties (each tie is matched with its reverse): 20,000 nodes need about 0.2 GB.

## Examples

```stata
. nwwebuse florentine, nwclear
. nwdyads flomarriage

    Dyad census:  flomarriage

    Mutual |      Null
-----------+-----------
        20 |       100

. nwdyads flomarriage, plot

. nwwebuse glasgow, nwclear
. nwdyads glasgow3

    Dyad census:  glasgow3

    Mutual |      Asym |      Null
-----------+-----------+-----------
        45 |        32 |      1148
```

## Saving and exporting the graph

`name()` names the graph in memory, `saving()` writes it to a `.gph` file and `export()` writes it with `graph export`: the file extension sets the format, and `width()` and the other `graph export` options follow a comma. A graph or file of the same name is replaced; a trailing `, replace` is accepted and ignored. Other options go to `twoway` and come last, so they replace the defaults.

```stata
. nwwebuse florentine, nwclear
. nwdyads flomarriage, plot export(dyads.png, width(1200))
```

## Stored results

- **Scalars**
- **r(\_100)** --- mutual dyads
- **r(\_010)** --- asymmetric dyads
- **r(\_001)** --- null dyads
- **r(reciprocity)** --- M / (M + A)

- **Macros**
- **r(name)** --- name of network
- **r(netname)** --- name of network (same as **r(name)**)

## Also see

- [nwtriads](nwtriads)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
