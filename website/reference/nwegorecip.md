---
title: "nwegorecip"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Reciprocity of the ties of each node"
---

# `nwegorecip`

Reciprocity of the ties of each node

## Syntax

```stata
nwegorecip
[netname]
,
gen:erate(stub)
[replace
silent]
```

| | |
|---|---|
| `gen:erate`(*stub*) | **Required.** Stub of the six new variables (see below) |
| `replace` | replace existing variables |
| `silent` | suppress the display of results |

## Description

`nwegorecip` describes, for every node (ego), how symmetric its ties are. The contacts of ego are the nodes with which it has a tie in at least one direction. A tie counts when its value is greater than 0. A pair of ego and a contact is *symmetric* when the value of the tie from ego to the contact equals the value of the tie back, so that on a binary network a symmetric pair is a reciprocated tie; on a valued network a tie of 3 that is answered by a tie of 2 is not symmetric, although a count of reciprocated ties would call it reciprocated. A missing tie is read as 0.

Six variables are created, all proportions:

- ***stub***\_sym**** --- symmetric pairs, as a share of ego's contacts
- ***stub***\_asym**** --- non-symmetric pairs, as a share of ego's contacts (1 minus **\_sym**)
- ***stub***\_outasym**** --- of the non-symmetric pairs, the share in which ego has a tie to the contact
- ***stub***\_inasym**** --- of the non-symmetric pairs, the share in which the contact has a tie to ego
- ***stub***\_symout**** --- of ego's out-ties, the share that are symmetric
- ***stub***\_symin**** --- of ego's in-ties, the share that are symmetric

A proportion is missing when its denominator is 0: a node without ties has all six missing, a node without non-symmetric pairs has **\_outasym** and **\_inasym** missing. On an undirected network every tie is symmetric. On a valued network a pair with ties in both directions and different values counts in both **\_outasym** and **\_inasym**, so the two can add to more than 1.

## Network types

**Directed:** the point of the command. **Undirected:** every contact is symmetric. **Valued:** symmetric means equal values. **Signed:** a negative value is not a tie, but is compared as a value. **Two-mode:** the network is read as the bipartite graph. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

The calculation uses the dense matrix of the network (a few *n* x *n* matrices at once). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 22,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse sampson, nwclear
. nwegorecip samplike, generate(rc)
. sum rc_sym rc_symout rc_symin
```

## Stored results

`nwegorecip` stores in `r()`: `r(N)`, the number of nodes; `r(network)`; `r(generate)`, the stub; `r(variables)`, the six variable names.

## References

The measures follow Network | Ego Networks | Egonet Reciprocity of UCINET (Borgatti, Everett and Freeman 2002); the numbers agree with `xucinet::xegoreciprocity` (Borgatti, Agneessens and Everett).

## Also see

- [nwego](nwego), [nwegocomp](nwegocomp), [nwegosim](nwegosim), [nwegotie](nwegotie), [nwdegree](nwdegree), [nwsymmetrize](nwsymmetrize)

---

*nwcommands version 3.61.1, 21 December 2026* ([check your installed version](nwversion))
