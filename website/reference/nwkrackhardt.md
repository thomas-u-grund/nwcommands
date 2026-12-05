---
title: "nwkrackhardt"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Krackhardt's measures of hierarchy"
---

# `nwkrackhardt`

Krackhardt's measures of hierarchy

## Syntax

```stata
nwkrackhardt
[netname]
[,
silent]
```

| | |
|---|---|
| `silent` | suppress the display of results |

## Description

`nwkrackhardt` calculates the four measures with which Krackhardt (1994) describes how far the ties of a directed network form a hierarchy. Each measure runs from 0 to 1.

**Connectedness** is the share of the pairs of nodes that are joined by a path when the direction of the ties is ignored: the sum over the weak components of *c*(*c* - 1)/2, divided by *n*(*n* - 1)/2. It is 1 when the network is in one piece.

**Hierarchy** is 1 minus the share of mutual pairs among the pairs of nodes of which at least one can reach the other along a directed path. It is 1 when whoever can reach another node cannot be reached by it, as in a tree of command that points away from the top. The result is not defined (shown as .) when no node can reach another.

**Efficiency** is 1 minus the surplus of ties over the minimum that keeps every component in one piece: 1 - (number of ties - sum of (*c* - 1)) / sum of (*c* - 1)^2. It is 1 when the network has no more ties than a tree needs. Ties from a node to itself are ignored.

**LUBness** (least upper bound) is 1 minus the share of the pairs of nodes in a weak component of at least three nodes that have no least upper bound: of all the nodes from which both can be reached, one that can reach every other. It is 1 when every two nodes have a common superior that stands under all other common superiors.

The command also stores a second measure of hierarchy that `sna::hierarchy` gives by default, `r(hierarchy_recip)`: 1 minus the share of the pairs of nodes in which the two nodes are tied in both directions or not at all, that is, the share of the pairs with exactly one tie.

A tie counts as present when its value is not 0, so the values of a valued network are ignored; missing ties are treated as 0 and their number is shown. The measures are defined for directed networks. On an undirected network every tie is read as a tie in both directions, which is also what `sna` does with a symmetric matrix: hierarchy is then 0.

## Network types

**Directed:** the direction of the ties is used. **Undirected:** every tie counts in both directions. **Valued:** a tie is present or absent. **Signed:** a negative value is a tie, which is not the meaning the measures were built for. **Two-mode:** refused with error 6088. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

The calculation uses the dense matrix of the network and its reachability matrix (about five *n* x *n* matrices), and the search for least upper bounds takes time of the order of *n*^4 in the worst case. A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse sampson, nwclear
. nwkrackhardt samplike
. nwwebuse lazega, nwclear
. nwkrackhardt lazega_adv
. display r(efficiency)
```

## Stored results

`nwkrackhardt` stores in `r()`:

- **`r(N)`** --- number of nodes
- **`r(connectedness)`** --- connectedness
- **`r(hierarchy)`** --- hierarchy (reachability); missing if not defined
- **`r(hierarchy_recip)`** --- 1 minus the dyadic reciprocity
- **`r(efficiency)`** --- efficiency; missing if not defined
- **`r(lubness)`** --- LUBness; missing if no component has three nodes
- **`r(network)`** --- name of the network

## References

Krackhardt, D. (1994). Graph theoretical dimensions of informal organizations. In K.M. Carley and M.J. Prietula (eds.), *Computational Organization Theory*, 89-111. Hillsdale, NJ: Lawrence Erlbaum.

The numbers follow `sna::connectedness`, `sna::hierarchy`, `sna::efficiency` and `sna::lubness` in R (Butts, 2008, *Journal of Statistical Software* 24(6)).

## Also see

- [nwdyads](nwdyads), [nwtriads](nwtriads), [nwcohesion](nwcohesion), [nwkcensus](nwkcensus), [nwprestige](nwprestige)

---

*nwcommands version 3.45.0, 5 December 2026* ([check your installed version](nwversion))
