---
title: "nwgenvar"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Generate variables from networks with network functions (like egen)"
---

# `nwgenvar`

Generate variables from networks with network functions (like egen)

## Syntax

```stata
nwgenvar newvar = netfcn(arguments) [, options]
nwgenvar newvar = stat(alter.srcvar) [, options]
```

## Description

`nwgenvar` generates Stata variables, one value for each node, much like `egen` does for data. A function or expression that would make a network stops with an error; to generate a network, use [nwgen](nwgen).

## Generating variables from networks

The command can be used to generate Stata variables with some function *netfcn* that takes [netname](netname) as an argument. For example, this can be used to generate centrality scores for each node in a network.

`nwgenvar` newvar `=` *netfcn*(*arguments*) [`,` *options*]

*netfcn* is one of:

- `between(netname)` [, `sym` `nosym`]<br>
  Calculate the betweenness centrality of network nodes (see [nwbetween](nwbetween)). A directed network is analysed as it is; `sym` symmetrizes it first; `nosym` is accepted and is the default.
- `closeness(netname)` [, `unconnected(integer)` `sym` `nosym`]<br>
  Calculate the closeness centrality of network nodes (see [nwcloseness](nwcloseness)). A directed network is analysed as it is; `sym` symmetrizes it first; `nosym` is accepted and is the default.
- `clustering(netname)`<br>
  Calculate the clustering coefficient of network nodes (see [nwclustering](nwclustering)).
- `components(netname)`<br>
  Return the component membership of nodes (see [nwcomponents](nwcomponents)).
- `context(netname),` `attribute`(`varname`) [`stat`([statistic](nwcontext)) `mode`([context](nwcontext)) `mat`(string) `noweight`]<br>
  Generate a context variable based on attributes of a node's neighbors (see [nwcontext](nwcontext)).
- `degree(netname)`<br>
  Calculate the degree centrality of network nodes. When the network is directed, the total degree (outdegree plus indegree) is returned (see [nwdegree](nwdegree)).
- `evcent(netname)`<br>
  Calculate the eigenvector centrality of network nodes (see [nwevcent](nwevcent)).
- `farness(netname)`<br>
  Calculate the farness of network nodes (see [nwcloseness](nwcloseness)).
- `indegree(netname)`<br>
  Return the indegree of network nodes. When the network is undirected, the degree is returned (see [nwdegree](nwdegree)).
- `isolates(netname)`<br>
  Returns the isolates of a network (see [nwdegree](nwdegree)).
- `lgc(netname)`<br>
  Calculate membership to largest component as variable (see [nwcomponents](nwcomponents)).
- `nearness(netname)`<br>
  Calculate the nearness of network nodes (see [nwcloseness](nwcloseness)).
- `outdegree(netname)`<br>
  Return the outdegree of network nodes. When the network is undirected, the degree is returned (see [nwdegree](nwdegree)).

The number of an observation `_n` in `newvar` corresponds to the [nodeid](nodeid) of a node in a network.

## Generating variables from alter/neighbor attributes

`nwgenvar` *newvar* `=` *stat*`(alter.`*srcvar*`)` generates a variable summarizing an existing Stata variable's values among each node's network neighbors (alters) - e.g. `nwgenvar exposure = mean(alter.smoking)`. *stat* is one of **mean**, **wmean**, **sum**, **min**, **max**, **sd**, **count**, **diversity**, or **proportion** (written `proportion(alter.`*srcvar*`==`*value*`)`). This is a thin shortcut for [nwaltergen](nwaltergen), which documents the full syntax, options, and missing-value/directed-network conventions.

**Which network?** The network is not part of the expression. Without an option, `nwgenvar` uses the **current network**, the one set or created most recently ([nwcurrent](nwcurrent)), and says so (*no network name given: using the current network ...*). To name the network, add `net(netname)`: `nwgenvar rich = mean(alter.wealth), net(flomarriage)`. `hop(#)` counts neighbors that many steps away and `replace` overwrites an existing variable (see [nwaltergen](nwaltergen)).

## Network types

The command works the same for every network type; what a function does with directed, valued, two-mode and signed networks is in the help of that function (see [nwnetworktypes](nwnetworktypes)).

## Examples

```stata
. nwwebuse florentine, nwclear
. nwgenvar mydeg = degree(flomarriage)
. nwgenvar mybet = between(flomarriage)
. nwgenvar rich = mean(alter.wealth), net(flomarriage)
. list mydeg mybet rich in 1/5
```

---

*nwcommands version 3.61.1, 21 December 2026* ([check your installed version](nwversion))
