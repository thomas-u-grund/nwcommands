---
title: "nwgen"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Generate variables or networks with network functions (like egen)"
---

# `nwgen`

Generate variables or networks with network functions (like egen)

## Syntax

```stata
nwgen newvar = netfcn1(arguments) [, options]
nwgen newnetname = netfcn2(arguments) [, options]
nwgen newnetname = netexp [if] [, options]
		
where the options are also fcn dependent.
```

## Description

These are network extensions to `generate`. The command is very similar to `egen` and allows producing either variables or networks. There are basically three ways to use this command: 1) produce Stata variables with some function **\*netfcn1\***, 2) produce networks with some function **\*netfcn2\***, 3) produce networks with an expression **\*netexp\***. A network expression is very similar to normal expressions in Stata.

## Generating variables from networks

The command can be used to generate Stata variables with some function *netfcn1* that takes [netname](netname) as an argument. For example, this can be used to generate centrality scores for each node in a network.

`nwgen` newvar `=` *netfcn1*(*arguments*) [`,` *options*]

*netfcn1* is one of:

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

`nwgen` *newvar* `=` *stat*`(alter.`*srcvar*`)` generates a variable summarizing an existing Stata variable's values among each node's network neighbors (alters) - e.g. `nwgen exposure = mean(alter.smoking)`. *stat* is one of **mean**, **wmean**, **sum**, **min**, **max**, **sd**, **count**, **diversity**, or **proportion** (written `proportion(alter.`*srcvar*`==`*value*`)`). This is a thin shortcut for [nwaltergen](nwaltergen), which documents the full syntax, options, and missing-value/directed-network conventions.

## Generating networks

The command can also be used to generate networks. There are two ways to do this:

`nwgen` *[newnetname](newnetname)* `=` *netfcn2*(*arguments*) [`,` *options*]

`nwgen` *[newnetname](newnetname)* `=` *[netexp](netexp)* [`,` *options*]

*netfcn2* is one of:

- `duplicate(netname)`<br>
  Duplicate a network (see [nwduplicate](nwduplicate)).
- `dyadprob(netname)` , `density(float)` [`undirected` `xvars`]<br>
  Generate a network based on tie probabilities (see [nwdyadprob](nwdyadprob)).
- `geodesic(netname)` [`,` `unconnected(integer)` `sym` `xvars`]<br>
  Generate a network of shortest paths between nodes (see [nwgeodesic](nwgeodesic)).
- `homophily(varname)`, `homophily(float)` `density(float)` [...]<br>
  Generate a homophily network (see [nwhomophily](nwhomophily)).
- `lattice`(*`rows cols`*) [, `undirected` `xwrap` `ywrap` `xvars`]<br>
  Generate a lattice network (see [nwlattice](nwlattice)).
- `large(netname)`<br>
  Extract the largest component as a network.
- `path(netname)`, `ego(nodeid)` `alter(nodeid)` [`length(int)` `sym` `xvars`]<br>
  Not currently implemented as a shortcut - [nwpath](nwpath) can produce zero, one, or several output networks (one per shortest path found), which does not fit this command's own "exactly one network per call" form. Use [nwpath](nwpath) directly - its own `generate()` option names one network per path found.
- `permute(netname)` [, `xvars`]<br>
  Random permutation of a network (see [nwpermute](nwpermute)).
- `pref`(`nodes`) [, `m0(int)` `m(int)` `prob(float)` `undirected` `xvars`]<br>
  Generate a preferential attachment network (see [nwpref](nwpref)).
- `random`(`nodes`) [, `prob(float)` `density(float)` `undirected` `xvars`]<br>
  Generate a random network (see [nwrandom](nwrandom)).
- `reach(netname)` [, `sym` `xvars`]<br>
  Generate a reachability network (see [nwreach](nwreach)).
- `ring`(`nodes`) , `k(int)` [`undirected` `xvars`]<br>
  Generate a ring lattice (see [nwring](nwring)).
- `small`(`nodes`) , `k(int)` [`prob(float)` `shortcuts(int)` `undirected` `xvars`]<br>
  Generate a small-world network (see [nwsmall](nwsmall)).
- `transpose(netname)`<br>
  Transpose a network (see [nwtranspose](nwtranspose)).

## Memory

A network expression is evaluated for every pair of nodes and holds about five *n*-by-*n* matrices. Above about 17,000 nodes (12 GB) the command stops at once with r(484). Option `force` runs it anyway (a network of more than 20,000 nodes is never turned into a matrix). To change single ties of a large network use [nwrecode](nwrecode), [nwdichotomize](nwdichotomize), [nwfromedge](nwfromedge) or [nwset](nwset), or work on a part of it ([nwsubset](nwsubset)).

## Network types

The command works the same for every network type; what a function does with directed, valued, two-mode and signed networks is in the help of that function (see [nwnetworktypes](nwnetworktypes)).

## Examples

Generate a per-node variable with a network function:

```stata
. nwwebuse florentine, nwclear
. nwgen mydeg = degree(flomarriage)
. list mydeg in 1/5
```
Generate a new network with a network function:

```stata
. nwgen newnet = random(10), prob(.3)
. nwsummarize newnet
```
Generate a new network with a network expression:

```stata
. nwgen bus_marr = flomarriage * flobusiness
. nwsummarize bus_marr, matonly
```

---

*nwcommands version 3.64.2, 26 December 2026* ([check your installed version](nwversion))
