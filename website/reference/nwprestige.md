---
title: "nwprestige"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Prestige: influence domain and proximity prestige"
---

# `nwprestige`

Prestige: influence domain and proximity prestige

## Syntax

```stata
nwprestige
[netname]
,
gen:erate(newvar)
[t:ype(type)
resc:ale
replace
force
silent]
```

| | |
|---|---|
| `gen:erate`(*newvar*) | **Required.** Name of the new variable |
| `t:ype`(*type*) | **domain**, **proximity** (the default), **lin**, **indrow** or **eigrow**; see below |
| `resc:ale` | divide the scores by their sum, so that they add up to 1 |
| `replace` | replace an existing variable |
| `force` | run **type(eigrow)** although the estimated time is above the limit |
| `silent` | suppress the display of results |

## Description

`nwprestige` calculates measures of the prestige of the nodes of a directed network: how many nodes can reach a node, and how closely. The in-degree is the `indegree` prestige of `sna::prestige` and is given by [nwdegree](nwdegree); the eigenvector prestige is the eigenvector centrality of the reversed ties ([nwevcent](nwevcent)). This command adds the other measures of `sna::prestige`. A node *i* reaches node *j* if there is a directed path from *i* to *j*; the nodes that reach *j* are its influence domain. Ties from a node to itself are ignored, and a tie is present when its value is not 0.

Prestige is the family of measures of the nodes that are reached, where centrality measures what a node reaches, so that `nwprestige` does not repeat a command that exists. [nwcloseness](nwcloseness) takes the distances from the node to the nodes it reaches, over all of them; the proximity prestige takes the distances from the nodes that reach it, and counts the size of that influence domain, which closeness does not give. [nwpagerank](nwpagerank) needs a damping factor strictly below 1 (a random jump to any node); **eigrow** is the stationary distribution of the undamped walk and is refused where that is not unique. **indrow** and **eigrow** divide every row of the matrix by its sum first, which [nwdegree](nwdegree) and [nwevcent](nwevcent) do not do.

- **domain** --- the size of the influence domain: the number of other nodes that reach the node (`cmode = "domain"`)
- **proximity** --- proximity prestige as `sna::prestige` calculates it (`cmode = "domain.proximity"`): the squared size of the influence domain over the sum of the distances from the nodes of the domain to the node times *n* - 1. In `sna` a node that some other node cannot reach has the score 0; the score is positive only for a node that all other nodes can reach, and then equals (*n* - 1) over the sum of the distances to it
- **lin** --- proximity prestige of Lin (1976) as the textbook gives it: the same formula but over the influence domain only, so that a node reached by some of the nodes has a positive score and a node that nobody reaches has 0
- **indrow** --- the in-degree of the row-normalised matrix (`cmode = "indegree.rownorm"`): every row of the matrix of tie values is divided by its sum (a row of 0 stays 0), and the columns are added
- **eigrow** --- the leading eigenvector of the transposed row-normalised matrix, scaled to unit length and positive (`cmode = "eigenvector.rownorm"`), the stationary distribution of a random walk along the ties. It is defined when the eigenvalue 1 is the only eigenvalue of largest modulus; a network with a node without outgoing ties, with several strong components or with periodic structure is refused with error 459

`rescale` divides the scores by their sum. `indrow` and `eigrow` use the tie values; the other measures read the network as 0/1. Missing ties are treated as 0 and their number is shown. On an undirected network every tie is read as a tie in both directions. The type `rowcolnorm` of `sna` is not offered: it is the result of a random annealing procedure and differs from run to run.

With a [netlist](netlist) the command runs once for each network and creates *name*_*netname*, where *name* is the name given in `generate()`. A network named twice is run once. No variable is written when one of the names is already taken (without `replace`) or when the command fails for one of the networks.

## Network types

**Directed:** the direction of the ties is used. **Undirected:** every tie counts in both directions. **Valued:** `indrow` and `eigrow` use the values, the other types read a tie as present or absent. **Signed:** negative values are used as they are, which is not the meaning the measures were built for. **Two-mode:** refused with error 6088. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

With **domain**, **proximity** or **lin** the distances come from one breadth-first search from every node over the stored ties in the plugin, without a matrix of distances (10,000 nodes with 10 ties per node take about 3 seconds). A platform whose plugin lacks this kernel uses Mata and the dense matrix of the network and its distance matrix (about five *n* x *n* matrices; about 80 seconds for 10,000 nodes with 5 ties per node). **eigrow** solves a dense eigenproblem and takes about 25 seconds at 2,000 nodes; above about 5,000 nodes it stops at once with error 484 when the estimated time exceeds the limit of the suite, and option `force` runs it anyway. A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse florentine, nwclear
. nwprestige flobusiness, generate(domain) type(domain)
. nwwebuse sampson, nwclear
. nwprestige samplike, generate(prox) type(lin)
. nwprestige samplike, generate(walk) type(eigrow) rescale
. list prox walk in 1/5
```

## Stored results

`nwprestige` stores in `r()`:

- **`r(N)`** --- number of nodes
- **`r(network)`** --- name of the network
- **`r(type)`** --- the type of prestige
- **`r(generate)`** --- name of the new variable

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Lin, N. (1976). *Foundations of Social Research*. New York: McGraw-Hill.

Wasserman, S. and Faust, K. (1994). *Social Network Analysis: Methods and Applications*. Cambridge University Press.

The numbers follow `sna::prestige` in R (Butts, 2008, *Journal of Statistical Software* 24(6)); `lin` follows the definition of Lin and Wasserman and Faust.

## Also see

- [nwdegree](nwdegree), [nwevcent](nwevcent), [nwpagerank](nwpagerank), [nwhits](nwhits), [nwcloseness](nwcloseness), [nwsummarize](nwsummarize)

---

*nwcommands version 3.67.1, 2 January 2027* ([check your installed version](nwversion))
