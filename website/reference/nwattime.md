---
title: "nwattime"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Static graph view of a temporal network at a given time"
---

# `nwattime`

Static graph view of a temporal network at a given time

## Syntax

```stata
nwattime
[netname]
,
at(#) | from(#) to(#)
[agg:regate(binary|count|first|last)
rule(any|all)
name(newnetname)
xvars
replace]
```

| | |
|---|---|
| `at(#)` | The timepoint to slice at |
| `from(#)` `to(#)` | Slice a window of time, from <= time < to, instead of one timepoint; either end may be left out (open window) |
| `agg:regate(string)` | How the observations of a tie in the window become its value: `binary` (default), `count`, `first` or `last`; with a window only |
| `rule(string)` | Interval networks, with a window: `any` (default; active at some moment of the window) or `all` (active throughout) |
| `name(newnetname)` | Name of the new static network; default = *atview* |
| `xvars` | Generate Stata variables for the new network |
| `replace` | overwrite a network of the name given in `name()` if it exists; without it a name in use is an error |

## Description

`nwattime` takes a temporal network (declared via [nwset](nwset)'s **time()**, **interval()**, or **eventtime()** options) and produces an ordinary, static one-mode network containing only the ties active at the requested timepoint - the "temporal network -> select edges active at t -> static graph view -> ordinary nw algorithm" model: the resulting network is a completely normal network, usable with any existing **nw\*** command exactly as if it had never been temporal at all. This is deliberate groundwork, not a full temporal-network modelling system - see [nwset](nwset)'s own temporal section for what is and is not supported yet.

The slicing rule depends on the source network's own temporal semantics:

- **snapshot**
- a tie is active at *t* when one of its recorded times equals *t* exactly (a pair
- listed at several times is active at each of them)
- **interval**
- a tie is active at *t* when *start* <= *t* < *end* - the documented convention.
- A tie with a missing *end* (an ongoing tie with no recorded end date) is treated as open-ended
- and stays active for every *t* from its *start* onward. A missing *start* is not specially
- handled and excludes that row. A pair with several rows is active in each of its periods
- **event**
- an exact-timestamp match: every event recorded at precisely *t* becomes a binary tie in
- the static view. This is the one place an event network is allowed to become a persistent graph in
- this package, and only because *t* was explicitly requested - no windowing or aggregation across a
- range of timestamps is done with `at()`; use `from()` and `to()` for a window

For example, a network declared with `nwset ego alter, time(wave)` can be sliced to the ties that existed in wave 2:

```stata
. clear
. input ego alter wave
1 2 1
2 3 1
1 3 2
2 3 2
3 4 3
. end
. nwset ego alter, time(wave) name(mynet)
. nwattime mynet, at(2) name(wave2)
```

## Windows

With `from(#)` and `to(#)` the static view holds the ties observed in the window [*from*, *to*): *from* included, *to* excluded. A window needs *from* < *to*; leaving out one option opens that end of the window. `at()` cannot be combined with a window; without a window the command works as described above. Every observation in the window (an event, a wave of a snapshot network, an interval of an interval network) is counted; `r(nobs)` holds their number. An observation belongs to the window as follows:

- **event**
- *from* <= time < *to*
- **snapshot**
- the wave lies in the window: *from* <= wave < *to*
- **interval**
- with `rule(any)` (the default) the interval overlaps the window: *start* < *to* and *end* > *from*,
- that is, the tie is active at some moment of the window. With `rule(all)` the interval covers the window: *start* <= *from*
- and *end* >= *to*, the tie is active throughout. A missing *end* is open-ended. `rule()` applies to interval networks only

`aggregate()` sets the value of a tie that has observations in the window. `binary` (the default) gives every such tie the value 1. `count` gives the number of its observations (events, waves or intervals). `first` and `last` give the value of its earliest or latest observation (by time, for intervals by start); the value is the one declared with the time variable, 1 without a value variable, and for a snapshot or interval network without values the value of the tie itself. A tie whose chosen value is 0 or missing is not in the view. In an undirected network the events of a pair in either direction count for the same tie. These results agree with `network.extract(onset=, terminus=, rule="any"/"all")` of the R package networkDynamic.

For example, the ties of the first three time units of an event network, with the number of events per pair as the tie value:

```stata
. nwattime events, from(0) to(3) aggregate(count) name(early)
```

## Network types

**Directed:** kept from the source network. **Valued:** in a snapshot or interval network the ties of the slice have the values declared for that time or period (1 without a value variable; a tie whose value there is 0 or missing is not in the slice). In an event network every event pair at *t* has the value 1. **Two-mode:** a temporal two-mode network ([nwset](nwset) with `twomode` and `time()`, `interval()` or `eventtime()`) gives a two-mode slice with the same modes and level labels. **Signed:** negative values are not treated specially. See [nwnetworktypes](nwnetworktypes).

## Limits

The ties at the time point are taken from the stored ties and the matrix of tie times; `nwset, time()`/`interval()`/`eventtime()` find the node of every label in a hash. The matrix of tie times itself is dense, 3.2 GB at 20,000 nodes.

For a temporal network of more than 2,000 nodes the times (or the starts and ends) of the ties are kept as a list of the ties that have one, not as *n*-by-*n* matrices (80 GB each at 100,000 nodes).

## Stored results

- **Scalars**
- **r(ties)** --- number of rows in the tie list of the static view (an undirected tie is stored as two rows, so this is twice the number of ties in the printed *Ties* line)
- **r(at)** --- the timepoint sliced at (without a window)
- **r(from)**, **r(to)** --- the window; missing for an end that was left open (with a window)
- **r(nobs)** --- number of observations (events, waves or intervals) in the window (with a window)

## Also see

- [nwset](nwset), [nwsummarize](nwsummarize)

---

*nwcommands version 3.61.3, 21 December 2026* ([check your installed version](nwversion))
