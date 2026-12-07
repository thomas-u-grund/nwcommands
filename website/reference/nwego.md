---
title: "nwego"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Ego-network size and density"
---

# `nwego`

Ego-network size and density

## Syntax

```stata
nwego
[netlist]
,
sizevar(newvarname) densvar(newvarname)
[replace
silent]
```

| | |
|---|---|
| `sizevar(newvarname)` | **Required.** Name of the Stata variable that stores ego-network size |
| `densvar(newvarname)` | **Required.** Name of the Stata variable that stores ego-network density |
| `replace` | Replace existing variables |
| `silent` | Suppress display of results |

## Description

`nwego` calculates, for every node, the size and density of its ego network. A node's alters are every other node it has any tie with - for a directed network, the union of its incoming and outgoing ties (the standard "who is in ego's network at all" question; this is distinct from [nwaltergen](nwaltergen)'s own alter-aggregation convention, which deliberately keeps incoming and outgoing ties separate for a different purpose).

**Ego-network size** is simply the number of alters (equivalent to [nwdegree](nwdegree) for an undirected network; for a directed network it is the count of *distinct* nodes tied in either direction, not the sum of in- and out-degree, which could double-count a reciprocated tie).

**Ego-network density** is the proportion of possible ties actually present *among the alters themselves* - ego itself is excluded, the standard convention for reporting how interconnected an ego's contacts are with each other, independent of their (by definition, complete) ties to ego. For a directed network, ordered alter-alter pairs are counted (an alter set of size *k* has *k(k-1)* possible ties); for an undirected network, unordered pairs are counted (*k(k-1)/2* possible ties). An ego with fewer than 2 alters has no pair to assess - density is reported missing for it, not spuriously 0 or 1.

`sizevar()` and `densvar()` are both required and name the Stata variables that store ego-network size and density, respectively. With a list of several networks the variables are numbered by network: *sizevar***1** and *densvar***1** for the first network, *sizevar***2** and *densvar***2** for the second, and so on.

## Network types

**Directed:** the alters are the in- and out-neighbours; the alter-alter density counts ordered pairs. **Valued:** tie values are ignored (every tie counts as present; the command prints a note). **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Examples

```stata
. nwwebuse florentine, nwclear
. nwego flomarriage, sizevar(_egosize) densvar(_egodensity)
```

## References

Burt, R.S. (1992). *Structural Holes: The Social Structure of Competition*. Harvard University Press. (ego-network density as used in structural holes analysis - see also [nwconstraint](nwconstraint), [nwburt](nwburt))

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [How many handshakes?](/play/how-far/): How many steps from one person to another, and can you get back? Then read [Tutorial 10: Paths & Ego Networks](/tutorials/10-paths-ego-networks/).
<!-- try-it-first: end -->

## Also see

- [nwegocomp](nwegocomp), [nwegosim](nwegosim), [nwegotie](nwegotie), [nwegorecip](nwegorecip), [nwdegree](nwdegree), [nwaltergen](nwaltergen), [nwconstraint](nwconstraint), [nwburt](nwburt), [nwegoplot](nwegoplot)

---

*nwcommands version 3.45.0, 5 December 2026* ([check your installed version](nwversion))
