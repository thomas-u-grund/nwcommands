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
nwtseries [netname], width(#) [step(#) from(#) to(#) stats(statlist) aggregate(binary|count|first|last) rule(any|all) clear]
```

| | |
|---|---|
| `width(#)` | Length of each window (required) |
| `step(#)` | Distance between the starts of two windows; default = `width()`, so that the windows do not overlap |
| `from(#)` | Start of the first window; default = the earliest time of the network |
| `to(#)` | No window starts at or after this time and the last window is cut off at it; default = the latest time of the network |
| `stats(statlist)` | Statistics per window; default = **ties density meandegree components** |
| `aggregate(string)` | As in [nwattime](nwattime): how the observations of a tie in the window become its value |
| `rule(string)` | As in [nwattime](nwattime): interval networks, `any` (default) or `all` |
| `clear` | Replace the data in memory by the series (required when data are in memory) |

*statlist* is any of **ties** (number of ties; arcs if directed), **density**, **meandegree** (mean degree; mean outdegree if directed), **maxdegree** (largest degree; outdegree if directed), **centralization** (Freeman degree centralization, as [nwdegree](nwdegree)), **components** (number of components, as [nwcomponents](nwcomponents); strong components if directed), **lcc** (size of the largest component), **communities** and **modularity** (number of communities and modularity, as [nwcommunity](nwcommunity) with its defaults).

## Description

`nwtseries` describes how a temporal network (declared with the `time()`, `interval()` or `eventtime()` option of [nwset](nwset)) changes over time. It cuts the time axis into windows [*a*, *a* + `width()`), starting at `from()` and moving by `step()`, takes the static view of each window exactly as [nwattime](nwattime) with `from()` and `to()` does, and computes the statistics of `stats()` with the commands named above on that view. Windows that overlap (`step()` smaller than `width()`) give a moving window; windows that do not (`step()` equal to `width()`, the default) give a partition of time. A window without any tie has 0 ties, density 0 and every node a component of its own; a statistic that cannot be computed for a window (for instance communities on a network without ties) is missing.

The result replaces the data in memory: one observation per window with the variables `tfrom` (start of the window, included), `tto` (end, excluded) and one variable per statistic, named as the statistic. The series can be listed, graphed (`twoway line density tfrom`) or analysed like any other data. The same numbers are in the matrix `r(series)`. The temporary view of each window is removed; no network is added.

Any other command can be applied to a window without a new option: `nwattime` *net*`, from(`*a*`) to(`*b*`) name(w)` followed by the command on `w` does it for one window, and the same loop over windows is what `nwtseries` does for the statistics above.

For example, density, the largest degree and the number of components of a contact network in windows of ten days, moved by five days:

```stata
. nwtseries contacts, width(10) step(5) stats(density maxdegree components) clear
. twoway line density tfrom, ytitle("Density")
```

## Network types

**Directed:** the statistics follow the commands they call (outdegree, strong components). **Valued:** `aggregate()` sets the value of a tie in the window, as in [nwattime](nwattime); **ties** counts ties, **density** is that of [nwsummarize](nwsummarize). **Two-mode:** as [nwattime](nwattime), which the windows are made by; the statistics are those of the commands called, so check the notes there. Only temporal networks are accepted. See [nwnetworktypes](nwnetworktypes).

## Stored results

- **Scalars**
- **`r(windows)`** --- number of windows
- **`r(width)`**, **`r(step)`** --- width and step
- **Macros**
- **`r(stats)`** --- the statistics computed
- **Matrices**
- **`r(series)`** --- one row per window: start, end, then the statistics in the order of **`r(stats)`**

## Also see

- [nwattime](nwattime), [nwtpath](nwtpath), [nwturnover](nwturnover), [nwsummarize](nwsummarize), [nwdegree](nwdegree), [nwcomponents](nwcomponents), [nwcommunity](nwcommunity)

---

*nwcommands version 3.52.0, 8 December 2026* ([check your installed version](nwversion))
