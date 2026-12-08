---
title: "nwtpath"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Time-respecting paths, reachable sets, temporal closeness and betweenness, and tie durations of a temporal network"
---

# `nwtpath`

Time-respecting paths, reachable sets, temporal closeness and betweenness, and tie durations of a temporal network

## Syntax

```stata
nwtpath
[netname]
,
gen:erate(stub)
[start(#)
end(#)
step:time(#)
from(node)
betw:eenness
dur:ation
mat:rix(name)
rep:lace]
```

| | |
|---|---|
| `gen:erate(stub)` | start of the names of the new node variables (required unless only `matrix()` is asked for) |
| `start(#)` | time at which the paths start; default = the first time of the network |
| `end(#)` | no path leaves a node at this time or later; default = no end |
| `step:time(#)` | time that passing a tie takes; default = 0 |
| `from(node)` | also give the earliest path from this node to every other node |
| `betw:eenness` | also give temporal betweenness (event and snapshot networks, needs `steptime()` > 0) |
| `dur:ation` | also give the total duration and the number of the tie spells of every node |
| `mat:rix(name)` | store the elapsed times of the earliest paths of all pairs in a Stata matrix |
| `rep:lace` | replace variables of these names |

## Description

`nwtpath` describes a temporal network (declared with `time()`, `interval()` or `eventtime()` of [nwset](nwset)) by the paths that follow the order of time: a path may use a tie only at a time at which the tie exists, and each tie of the path comes at the same time or later than the one before. The earliest path from a node reaches every other node as soon as the order of time allows. The rules are those of the earliest arrival paths of `tPath()` in the R package tsna (statnet): the results agree with it for every pair of nodes.

The times of the ties are read as follows. In an **event** network a tie exists at the time of the event only. In a **snapshot** network a tie exists at the times of the waves in which it was observed. In an **interval** network a tie exists from its start up to, but not including, its end; a missing end is open. A path leaves a node at the time it has arrived there or later, it passes a tie within `steptime()`, and it arrives at the next node at the time it left plus `steptime()`. With a step time of 0 several ties of one time may follow each other. A path may leave a node only at a time from `start()` up to, but not including, `end()`. To get the ties of a single time use [nwattime](nwattime).

The new variables hold one value per node (*stub* is the text given in `generate()`):

- p2col :*stub***_reach**number of nodes the node reaches by a path that follows time, itself included (as `tReach()` in tsna)
- p2col :*stub***_reachback**number of nodes from which a path that follows time leads to the node, itself included
- p2col :*stub***_close**temporal closeness of the node as the source of paths
- p2col :*stub***_closeback**temporal closeness of the node as the target of paths
- p2col :*stub***_betw**temporal betweenness; with `betweenness`
- p2col :*stub***_tied**, *stub***_spells**total duration and number of the tie spells of the node (undirected networks); with `duration`
- p2col :*stub***_tiedout**, *stub***_tiedin**the same for the ties sent and the ties received (directed networks); with `duration`
- p2col :*stub***_spellsout**, *stub***_spellsin**the numbers of the spells sent and received (directed networks); with `duration`
- p2col :*stub***_tdist**, *stub***_steps**elapsed time and number of steps of the earliest path from the node of `from()`; missing if not reached

In an undirected network a tie can be used in both directions.

## Options

`generate(stub)` gives the start of the names of the new variables. The variables are written into the first rows of the data, in the order of the nodes (see [nwdegree](nwdegree) for the variables of the nodes). An existing variable of the same name is an error unless `replace` is given.

`start(#)` is the time at which every path starts; a tie that ended before it is not used and a tie of an event or a snapshot before it is not used. The elapsed times are counted from this time. The default is the first time of the network.

`end(#)` limits the window: no path leaves a node at this time or later (the path may arrive later when a step time is set). The default is no limit. With `duration` the default is the last time of the network, ties that exist at that time included; with `end()` a contact at that time is not included.

`steptime(#)` is the time needed to pass a tie; the default 0 lets ties of the same time follow each other.

`from(node)` adds the earliest path from the node with this label to every node: its elapsed time (*stub***_tdist**, arrival time minus `start()`) and its number of steps (*stub***_steps**). If several paths arrive first, the one with the fewest steps is given (tsna gives the first it finds; the times are always equal).

`betweenness` gives temporal betweenness of every node: for each ordered pair of nodes the paths that arrive at the target first and, of these, have the fewest steps are collected; the betweenness is the sum over the pairs of the share of these paths on which the node lies between the ends. Two different ties between the same nodes are two paths. In an undirected network every pair is counted in both directions and the sum is halved. The paths leave a node at the earliest `steptime()` after the previous tie was used, which is why `steptime()` must be larger than 0. The definition applies to ties at single times and is not available for interval networks. The computation takes one pass over the ties for every node: networks of a few thousand nodes and some ten thousand ties take a minute or more.

`duration` adds the total duration of the tie spells of the node, as `tiedDuration()` of tsna (the duration of each spell inside the window is added; an event has duration 0; an open end counts up to the end of the window; a tie that ends before it starts is ignored) and the number of the spells. Of the ties of an undirected network each end gets the spell. The stored results give the total over the network.

`matrix(name)` stores the elapsed times of the earliest paths of all pairs (row = start node, column = target node, missing if not reached) in a Stata matrix. The network must not have more nodes than `c(matsize)`.

`replace` replaces existing variables of the generated names.

## Closeness

Temporal closeness of a node as the source of paths is (r - 1)/(n - 1) times (r - 1)/s, where n is the number of nodes, r the number of nodes it reaches (itself included) and s the sum of the elapsed times of the earliest paths to them. It is large for a node that reaches many nodes soon. The value for the node as the target of paths uses the paths that lead to it. The value is missing if the node reaches no node or if all nodes are reached at the time of the start (s = 0; a step time larger than 0 avoids this). (R: tsna has no temporal closeness; the values are computed from the elapsed times that `tPath()` gives.)

## Examples

Events, with a step time of one unit:

```stata
. clear
. input str5 a str5 b t
"A" "B" 1
"B" "C" 2
"C" "D" 2
"D" "E" 4
. end
. nwset a b, eventtime(t) name(ev) undirected
. nwtpath ev, generate(tp) steptime(0.5) betweenness from(A)
. list _nwnode tp_reach tp_close tp_betw tp_tdist tp_steps in 1/5
```
The earliest arrival times of all pairs:

```stata
. nwtpath ev, generate(tp) steptime(0.5) matrix(M) replace
. matrix list M
```

## Stored results

- **Scalars**
- **r(nodes)** --- number of nodes
- **r(contacts)** --- number of ties with a time (events, observations, intervals)
- **r(start)**, **r(end)** --- the start used and the end of the window (the last time of the network if `end()` is not given)
- **r(steptime)** --- the step time
- **r(mean_reach)** --- mean size of the forward reachable set
- **r(duration)**, **r(spells)**, **r(mean_duration)** --- total duration, number and mean duration of the tie spells (with `duration`)

## Limits

One earliest path search is run for every node, in compiled code of the plugin of the core, which has to be installed for your platform (see [nwinstall](nwinstall)). A network of 10,000 nodes and 100,000 events takes about ten seconds, with betweenness about half a minute (an interval network more than events); the time grows with the number of nodes times the number of ties. A two-mode network is refused with error 6088 (project it with [nw2project](nw2project) first).

## Differences from tsna

The backward reachable set of a node is the set of the nodes from which a path leads to it; `tReach()` of tsna with `direction = "bkwd"` does not always give this (it misses paths in which several ties of one time follow each other). `tPath()` of tsna with a step time larger than 0 compares the elapsed time with the end of a tie and so refuses short ties at small times; `nwtpath` compares the time of the departure.

Latest departure times (backward paths, `tPath()` with `direction = "bkwd"`) are not given: tsna's backward search is not the exact reverse of its forward search (it treats the end of a tie as a possible time of departure, misses ties of one time that follow each other, and handles a step time larger than 0 differently), so its numbers cannot be reproduced without giving up the rules of the forward paths. The backward reachable sets and the closeness as the target of paths (*stub***_reachback**, *stub***_closeback**) are the exact counterparts of the forward ones.

## Also see

- [nwattime](nwattime), [nwturnover](nwturnover), [nwdiffuse](nwdiffuse), [nwset](nwset), [nwpath](nwpath)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
