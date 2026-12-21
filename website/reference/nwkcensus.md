---
title: "nwkcensus"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Census of the paths and cycles up to a length"
---

# `nwkcensus`

Census of the paths and cycles up to a length

## Syntax

```stata
nwkcensus
[netname]
,
gen:erate(stub)
[t:ype(type)
max:len(#)
replace
force
silent]
```

| | |
|---|---|
| `gen:erate`(*stub*) | **Required.** Stub of the new variables: *stub***\_***k* for each length *k* |
| `t:ype`(*type*) | **path** (the default) or **cycle** |
| `max:len`(#) | longest length to count; default 3 (at least 1 for paths, 2 for cycles; at most 100) |
| `replace` | replace existing variables |
| `force` | run although the estimated time is above the limit |
| `silent` | suppress the display of results |

## Description

`nwkcensus` counts the paths or the cycles of each length up to `maxlen()`, in the whole network and through each node, as `sna::kpath.census` and `sna::kcycle.census` do. A path of length *k* runs along *k* ties through *k* + 1 different nodes; a cycle of length *k* runs along *k* ties and back to its first node through *k* different nodes.

In a directed network the ties are followed in their direction and each directed path or cycle is counted once. A mutual pair of ties is a cycle of length 2. In an undirected network each path and each cycle is counted once, whichever way it is walked; cycles have at least three nodes, so there is no cycle of length 2. A path of length 1 is a tie, a cycle of length 3 a triangle.

For each length *k* the command creates the variable *stub***\_***k* holding the number of paths (cycles) of that length that contain the node as one of their nodes (as the end, or inside the path). The total number of paths (cycles) of each length is stored in `r(count)`.

Ties are present or absent; the values of a valued network are ignored. Missing ties are treated as 0 and their number is shown. Ties from a node to itself are ignored.

## Network types

**Directed:** the direction of the ties is used. **Undirected:** paths and cycles are counted without direction. **Valued:** a tie is present or absent. **Signed:** a negative value is a tie. **Two-mode:** refused with error 6088. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

The number of paths grows quickly with the length and the density of the network: the command lists them one by one, so that a long `maxlen()` on a large dense network takes very long: a network of 60 nodes with 18 ties per node takes 4 seconds with `maxlen(4)`, a minute with `maxlen(5)` and about 20 minutes with `maxlen(6)`. The command estimates the time from the number of walks of each length and stops at once with error 484 when it is more than 2 minutes; option `force` runs it anyway. Start with the default of 3. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse sampson, nwclear
. nwkcensus samplike, generate(pa) maxlen(4)
. matrix list r(count)
. nwkcensus samplike, generate(cy) type(cycle) maxlen(5)
. sum cy_*
```

## Stored results

`nwkcensus` stores in `r()`:

- **`r(N)`** --- number of nodes
- **`r(maxlen)`** --- the longest length counted
- **`r(count)`** --- matrix with one row for each length: the number of paths (cycles) in the network
- **`r(network)`** --- name of the network
- **`r(type)`** --- **path** or **cycle**
- **`r(generate)`** --- the stub of the new variables

## References

The numbers follow `sna::kpath.census` and `sna::kcycle.census` in R (Butts, 2008, *Journal of Statistical Software* 24(6)); the census of the cycles builds on Butts (2006), *Sociological Methodology* 36, 253-293.

## Also see

- [nwtriads](nwtriads), [nwdyads](nwdyads), [nwpath](nwpath), [nwkcore](nwkcore), [nwsummarize](nwsummarize)

---

*nwcommands version 3.61.2, 21 December 2026* ([check your installed version](nwversion))
