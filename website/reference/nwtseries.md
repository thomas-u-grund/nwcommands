---
title: "nwtseries"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Statistics of a temporal network in a series of time windows"
---

# `nwtseries`

Statistics of a temporal network in a series of time windows

## Syntax

```stata
nwtseries
[netname]
,
wid:th(#)
[step(#)
from(#)
to(#)
stats(statlist)
nod:es
nst:ats(nodestatlist)
agg:regate(binary|count|first|last)
rule(any|all)
cum:ulative
clear]
```

| | |
|---|---|
| `wid:th(#)` | Length of each window (required) |
| `step(#)` | Distance between the starts of two windows; default = `width()`, so that the windows do not overlap |
| `from(#)` | Start of the first window; default = the earliest time of the network |
| `to(#)` | No window starts at or after this time and the last window is cut off at it; default = the latest time of the network |
| `stats(statlist)` | Statistics per window; default = **ties density meandegree components** |
| `nod:es` | One row per node and window instead of one row per window (long format); statistics `nstats()`, default **degree** |
| `nst:ats(nodestatlist)` | Node statistics per window; implies `nodes`; cannot be combined with `stats()` |
| `agg:regate(string)` | As in [nwattime](nwattime): how the observations of a tie in the window become its value |
| `rule(string)` | As in [nwattime](nwattime): interval networks, `any` (default) or `all` |
| `cum:ulative` | Growing windows: every window starts at `from()` and ends where the moving window would end |
| `clear` | Replace the data in memory by the series (required when data are in memory) |

## Description

`nwtseries` describes how a temporal network (declared with the `time()`, `interval()` or `eventtime()` option of [nwset](nwset)) changes over time. It cuts the time axis into windows [*a*, *a* + `width()`), starting at `from()` and moving by `step()`, takes the static view of each window exactly as [nwattime](nwattime) with `from()` and `to()` does, and computes the statistics of `stats()` with the commands named above on that view. Windows that overlap (`step()` smaller than `width()`) give a moving window; windows that do not (`step()` equal to `width()`, the default) give a partition of time. A window without any tie has 0 ties, density 0 and every node a component of its own; in such a window every degree, **maxdegree** and **centralization** are 0, also for a directed network. A statistic that cannot be computed for a window is missing.

The result replaces the data in memory: one observation per window with the variables `tfrom` (start of the window, included), `tto` (end, excluded) and one variable per statistic, named as the statistic. The series can be listed, graphed (`twoway line density tfrom`) or analysed like any other data. The same numbers are in the matrix `r(series)`. The temporary view of each window is removed; no network is added.

With `nodes` or `nstats()` the series is a node-level series in long format, with one observation for every node in every window, the nodes in the order of the network: `tfrom`, `tto`, `node` (number of the node in the network), `label` (its name) and one variable per node statistic, named as the statistic. Every node of the network is in every window, whether it has a tie there or not: a node without a tie has degree 0, harmonic centrality 0, betweenness 0 and a component of its own with **compsize** 1. The component numbers are those of [nwcomponents](nwcomponents) in each window and mean nothing across windows; **compsize** does. Each statistic is that of the command named above on the static view of the window, so the options of those commands that change the result (for instance `sym` for betweenness) are not available here; apply the command to a window made with [nwattime](nwattime) for those. `r(series)` is not returned at the node level.

Any other command can be applied to a window without a new option: `nwattime` *net*`, from(`*a*`) to(`*b*`) name(w)` followed by the command on `w` does it for one window, and the same loop over windows is what `nwtseries` does for the statistics above.

For example, density, the largest degree and the number of components of a contact network in windows of ten days, moved by five days:

```stata
. nwtseries contacts, width(10) step(5) stats(density maxdegree components) clear
. twoway line density tfrom, ytitle("Density")
```
The degree and the betweenness of every node of the same network in the same windows, then the path of one node over time:

```stata
. nwtseries contacts, width(10) step(5) nstats(degree betweenness) clear
. twoway line betweenness tfrom if label == "ann", ytitle("Betweenness of ann")
```
With `cumulative` the windows grow: window *k* runs from `from()` to `from()` + (*k* - 1) x `step()` + `width()`, so that it holds everything observed up to its end. `aggregate(count)` then gives the number of observations of a tie so far.

## Network types

**Directed:** the statistics follow the commands they call (outdegree, strong components). **Valued:** `aggregate()` sets the value of a tie in the window, as in [nwattime](nwattime); **ties** counts ties, **density** is that of [nwsummarize](nwsummarize). **Two-mode:** as [nwattime](nwattime), which the windows are made by; the statistics are those of the commands called, so check the notes there. Only temporal networks are accepted. See [nwnetworktypes](nwnetworktypes).

## Stored results

- **Scalars**
- **r(windows)** --- number of windows
- **r(nodes)** --- number of nodes in each window (node level only)
- **r(width)**, **r(step)** --- width and step
- **Macros**
- **r(stats)** --- the statistics computed
- **r(nstats)** --- the node statistics computed (node level only)
- **r(cumulative)** --- **cumulative** if the option was given
- **Matrices**
- **r(series)** --- (network level only) one row per window: start, end, then the statistics in the order of **r(stats)**

## Also see

- [nwattime](nwattime), [nwtpath](nwtpath), [nwturnover](nwturnover), [nwsummarize](nwsummarize), [nwgeodesic](nwgeodesic), [nwevcent](nwevcent), [nwpagerank](nwpagerank), [nwclustering](nwclustering), [nwburt](nwburt),
- [nwdegree](nwdegree), [nwcloseness](nwcloseness), [nwbetween](nwbetween), [nwcomponents](nwcomponents), [nwcommunity](nwcommunity)

---

*nwcommands version 3.68.0, 2 January 2027* ([check your installed version](nwversion))
