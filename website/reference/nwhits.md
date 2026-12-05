---
title: "nwhits"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Hubs and authorities"
---

# `nwhits`

Hubs and authorities

## Syntax

```stata
nwhits
[netname]
,
gen:erate(stub)
[bin:ary
maxone
replace
silent]
```

| | |
|---|---|
| `gen:erate`(*stub*) | **Required.** Stub of the two new variables: *stub***_hub** (hub score) and *stub***_aut** (authority score) |
| `bin:ary` | ignore the tie values of a valued network: every tie that is not 0 counts as 1 |
| `maxone` | scale each set of scores so that its largest score is 1 (the default is unit length) |
| `replace` | replace existing variables |
| `silent` | suppress the display of results |

## Description

`nwhits` calculates the hub and authority scores of Kleinberg (1999) for the nodes of a directed network and saves them as Stata variables. A good hub is a node that sends ties to good authorities, and a good authority is a node that receives ties from good hubs. With *A* the matrix of the ties, the hub scores are the leading eigenvector of *A A'* and the authority scores the leading eigenvector of *A' A*. The scores are non-negative.

The scores are scaled to unit length (the squares of the scores sum to 1), as `xucinet::xhubsauthorities` in R and UCINET do. Option `maxone` scales the largest score of each variable to 1 instead, as `igraph::hits_scores(scale = TRUE)` does; the two scalings differ only by a constant factor. The two variables are scaled separately.

On an undirected network the hub and the authority scores are equal, and equal to the eigenvector centrality ([nwevcent](nwevcent)). A node without ties has the score 0.

A valued network is analysed with its tie values (a tie of 3 counts three times a tie of 1); option `binary` ignores them. Missing ties are treated as 0 and their number is shown. The result is unique only when the leading eigenvalue of *A A'* is a single eigenvalue: when, for example, the network consists of separate parts that are equally strong, the scores are not determined by the network and `nwhits` says so (`r(degenerate)`).

## Network types

**Directed:** the direction of the ties is used. **Undirected:** hubs equal authorities. **Valued:** the tie values are used, `binary` ignores them. **Signed:** negative values are used as they are, which is not the meaning the measure was built for. **Two-mode:** the network is read as the bipartite graph. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

The calculation uses the dense matrix of the network (a few *n* x *n* matrices at once). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484; for the leading eigenvector of a large sparse network use [nwevcent](nwevcent). For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse sampson, nwclear
. nwhits samplike, generate(h)
. sum h_hub h_aut
. nwhits samplike, generate(g) maxone
```

## Stored results

`nwhits` stores in `r()`:

- **`r(N)`** --- number of nodes
- **`r(lambda)`** --- the leading eigenvalue of *A A'* (the square of the largest singular value of *A*)
- **`r(degenerate)`** --- 1 if that eigenvalue is not unique, 0 otherwise
- **`r(network)`** --- name of the network
- **`r(hub)`, `r(authority)`** --- names of the two variables

## References

Kleinberg, J.M. (1999). Authoritative sources in a hyperlinked environment. *Journal of the ACM* 46(5), 604-632.

The numbers follow `xucinet::xhubsauthorities` (Borgatti, Agneessens and Everett) and agree with `igraph::hits_scores` after rescaling.

## Also see

- [nwevcent](nwevcent), [nwpagerank](nwpagerank), [nwkatz](nwkatz), [nwdegree](nwdegree), [nwpncent](nwpncent)

---

*nwcommands version 3.44.0, 5 December 2026* ([check your installed version](nwversion))
