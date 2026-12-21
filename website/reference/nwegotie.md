---
title: "nwegotie"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Egonet tie composition and valued tie composition"
---

# `nwegotie`

Egonet tie composition and valued tie composition

## Syntax

```stata
nwegotie
[netlist]
,
gen:erate(stub)
[ties(which)
op(operator)
cutoff(#)
diag:onal
val:ues
replace
silent]
```

| | |
|---|---|
| `gen:erate`(*stub*) | **Required.** Stub of the new variables (see below) |
| `ties(which)` | which ties of ego are counted: `any` (a tie in either direction, counted once; the default), `both` (ties in and out counted separately, so a reciprocated tie counts twice), `out`, `in`, `reciprocated`, or `equal` (reciprocated with the same value in both directions). With `values` the default is `out` and `any` is not allowed |
| `op(operator)` | what counts as a tie, together with `cutoff()`: the value must satisfy *value op cutoff*; one of `!=` (the default), `>`, `>=`, `==`, `<=`, `<` |
| `cutoff(#)` | the value to compare with; default 0. A value of 0 is never a tie, whatever the operator |
| `diag:onal` | count ties of a node to itself (the network must allow self-loops); the default leaves them out |
| `val:ues` | describe the *values* of the ties of one network instead of mixing over a list of networks |
| `replace` | replace existing variables |
| `silent` | suppress the display of results |

## Description

`nwegotie` describes the ties of each node (ego) in two ways.

**Tie composition** (the default). The networks of the *netlist* are different relations among the same nodes (for example advice, friendship and conflict). For each ego, `nwegotie` counts its ties in each relation and shows how the ties are spread over the relations. The number of ties of an ego in one relation is its degree (out-degree, in-degree or the union of both, according to `ties()`). Variables created (the stub is *s*, the networks are *n1*, *n2*, ...):

- ***s***\_ties**** --- the number of ties of ego over all networks
- ***s***\_f\_***n1*, *s***\_f\_***n2*, ...** --- the number of ties of ego in each network
- ***s***\_p\_***n1*, *s***\_p\_***n2*, ...** --- the share of ego's ties in each network
- ***s***\_blau**** --- the Blau index of the mix, 1 minus the sum of the squared shares
- ***s***\_iqv**** --- the Blau index divided by its largest value 1 - 1/*R* for *R* networks (the index of qualitative variation)

An ego without ties has a count of 0 and missing shares, Blau index and IQV. With one network the shares are 1, the Blau index is 0 and the IQV is missing.

**Valued tie composition** (`values`, one network). For each ego, the values of its ties: how many ties there are, and the sum, mean, standard deviation, minimum, maximum and range of their values. The standard deviation divides by the number of ties, not by one less. With `ties(both)` the values of the ties in both directions are taken together; with `reciprocated` and `equal` both values of each pair are taken. Variables created: *s***\_n**, *s***\_sum**, *s***\_mean**, *s***\_sd**, *s***\_min**, *s***\_max**, *s***\_range**. An ego without ties has *s***\_n** = 0 and missing for the others.

All networks of the list must have the same number of nodes, and they must describe the same nodes in the same order. Missing ties are not ties and their number is shown.

## Network types

**Directed:** the direction is used as `ties()` says. **Undirected:** out, in and any are the same (the degree). **Valued:** `op()` and `cutoff()` decide which values are ties; `values` describes the values. **Signed:** negative values are ties when the operator allows (the default `!=` counts them; use `op(>)` to count the positive ties only). **Two-mode:** the network is read as the bipartite graph. **Missing ties:** not ties. See [nwnetworktypes](nwnetworktypes).

## Limits

The calculation uses dense matrices of the network (a few *n* x *n* matrices at once). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

The mix of the ties of each monk over the three liking rankings of Sampson's data:

```stata
. nwwebuse sampson, nwclear
. nwegotie samplk1 samplk2 samplk3, generate(t) ties(out)
. list t_ties t_blau t_iqv in 1/5
```
The values of the ties each monk sends in the pooled liking network:

```stata
. nwegotie samplike, generate(v) values ties(out)
. sum v_n v_mean
```

## Stored results

`nwegotie` stores in `r()`: `r(N)`, the number of nodes; `r(R)`, the number of networks; `r(networks)`; `r(generate)`, the stub; `r(ties)`; `r(variables)`, the names of the new variables.

## References

The measures follow Network | Ego Networks | Egonet Tie Composition and Egonet Valued Tie Composition of UCINET (Borgatti, Everett and Freeman 2002); the numbers agree with `xucinet::xtiecomposition` and `xucinet::xvaluedtiecomposition` (Borgatti, Agneessens and Everett).

Blau, P.M. (1977). *Inequality and Heterogeneity*. Free Press.

## Also see

- [nwego](nwego), [nwegocomp](nwegocomp), [nwegosim](nwegosim), [nwegorecip](nwegorecip), [nwdegree](nwdegree), [nwaltergen](nwaltergen), [nwsummarize](nwsummarize)

---

*nwcommands version 3.61.3, 21 December 2026* ([check your installed version](nwversion))
