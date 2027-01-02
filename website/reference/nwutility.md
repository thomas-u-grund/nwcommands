---
title: "nwutility"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Utility scores of Jackson and Wolinsky (1996)"
---

# `nwutility`

Utility scores of Jackson and Wolinsky (1996)

## Syntax

```stata
nwutility
[netname]
[,
b:enefit(#)
c:ost(#)
intrv:alue(netname)
intrc:ost(netname)
replace
force
geodesic_options]
```

| | |
|---|---|
| `b:enefit(#)` | benefit from connected node, between 0 and 1; default = 1 |
| `c:ost(#)` | cost of connection; default = 1 |
| `intrv:alue(netname)` | intrinsic value w_ij a node i gives to a connection with node j; default = 1 for every tied pair |
| `intrc:ost(netname)` | per-dyad cost y_ij, replacing the constant *cost* for direct connections; default = *cost* for every tied pair |
| `replace` | overwrite the variables *\_benefit*, *\_cost* and *\_util* if they exist (without it the command stops with r(110)) |
| `force` | Run the command although its matrices would not fit in memory (it stops with r(484) above about 19,300 nodes otherwise) |

## Description

`nwutility` calculates node-level utility scores according to the connections model in Jackson and Wolinsky (1996). The command generates the variables _benefit, _cost and _util. In this model of strategic network formation, each node i is assigned a utility score, which is calculated as:

U(i) = w_ii + sum_j[benefit^(d_ij) * w_ij] - sum_j_in_N(i)[cost * y_ij]

*benefit* essentially defines the decay of benefit from non-direct (but connected) network neighbors. When benefit = 1, a node i gains as much benefit from a directly connected node as from an indirectly connected node.

*cost* defines the cost of node i for maintaining a network link (hence, only direct connections are considered).

The command can also be used in more complicated ways using the intrinsic value w_ij a node i gives to a connection with node j, via `intrvalue()`, and/or a per-dyad cost y_ij (in place of the constant *cost*), via `intrcost()`. Both must be networks of the same size as the network being analyzed. For example, one could imagine that nodes only get benefit from nodes who have the same attribute. To do that one would first generate a new network that holds information on whether two nodes have the same value on an attribute (see [nwexpand](nwexpand)).

```stata
. nwclear
. nwrandom 20, prob(.2)
. gen attr = round(uniform())
. nwexpand attr, mode(same) name(same)
```
Then one can use `intrvalue()` in `nwutility`:

```stata
. nwutility random, benefit(.5) cost(.3) intrvalue(same)
```
**Important**: the w_ii term (a node's intrinsic self-value) is read from `intrvalue()`'s own network diagonal. [nwset](nwset) treats the diagonal as "no self-tie" (missing) by default for any network, `intrvalue()` included - a network built without the `selfloop` option will have a missing diagonal, and `nwutility` will report *\_benefit*/*\_util* as missing rather than silently substituting a wrong number. To supply real w_ii values, build the `intrvalue()` network with [nwset](nwset)'s own `selfloop` option so the diagonal is preserved.

## Remarks

When not specified otherwise, benefit = 1, cost = 1, w_ij = 1 (for i != j), y_ij = *cost*, and w_ii = 0 (i.e. `intrvalue()` is not given).

## Network types

**Directed:** not checked (distances from [nwgeodesic](nwgeodesic)). **Valued:** the network's tie values are not used; `intrvalue()` / `intrcost()` add per-dyad values to the utility. **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

The utility is computed from the matrix of shortest paths and holds about 4 matrices of *n*-by-*n* (10,000 nodes: 3.3 GB). Above about 19,300 nodes the command stops at once with r(484) and a message with the memory needed (12.8 GB at 20,000 nodes); option `force` runs it anyway.

## Bibliography

Jackson, M. and Wolinsky, A. (1996) A Strategic Model of Social and Economic Networks. *Journal of Economic Theory*, 71, pp. 44-74.

## Stored results

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
