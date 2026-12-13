---
title: "nwbrokerage"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Gould-Fernandez brokerage roles"
---

# `nwbrokerage`

Gould-Fernandez brokerage roles

## Syntax

```stata
nwbrokerage
[netlist]
,
generate(newvarname)
group(varname)
[replace
silent]
```

| | |
|---|---|
| `group(varname)` | Existing Stata variable holding each node's group membership, numeric or string (required) |
| `generate(newvarname)` | **Required.** Stem for the 5 new Stata variables that store role counts |
| `replace` | Replace existing variables |
| `silent` | Suppress display of results |

## Description

`nwbrokerage` counts, for every node *b*, how often it plays each of the five brokerage roles defined by Gould and Fernandez (1989). For every directed two-path *a -> b -> c* (with *a* != *c*) through *b* in which *a* and *c* are not tied (no tie *a* -> *c*; two-paths that *a* could skip because it reaches *c* directly are not counted, as in Gould and Fernandez), the role is determined by comparing the group membership of *a*, *b* and *c* (from `group()`):

- **coordinator***a*, *b* and *c* all in the same group
- **gatekeeper***a* in a different group from *b*; *c* in the same group as *b*
- **representative***a* in the same group as *b*; *c* in a different group
- **consultant***a* and *c* in the same group, different from *b*'s
- **liaison***a*, *b* and *c* all in different groups

`generate()` is required and gives the stem for five new Stata variables, one per role, each holding node *b*'s count of that role (e.g. `generate(_broker)` produces *\_broker\_coordinator*, *\_broker\_gatekeeper*, *\_broker\_representative*, *\_broker\_consultant* and *\_broker\_liaison*). With more than one network in the *netlist*, a number is appended to each name (*\_broker\_coordinator1*, *\_broker\_coordinator2*, ...).

For a directed network, *a* ranges over *b*'s incoming ties and *c* over its outgoing ties - brokerage is fundamentally about *a* reaching *c* *through* *b*. For an undirected network, incoming and outgoing ties are identical, so *a* and *c* both range over *b*'s (undirected) neighbors - the same five-role classification still applies, just without the directional distinction a directed network provides.

## Network types

**Directed:** directions are used (the measure is defined for directed networks); on an undirected network the directional roles collapse. **Valued:** tie values are ignored (the command prints a note on a valued network). **Two-mode:** same as for the bipartite graph read as a one-mode network. **Signed:** negative values are not treated specially. See [nwnetworktypes](nwnetworktypes).

## Examples

```stata
. nwwebuse florentine, nwclear
. gen faction = mod(_n, 2)
. nwbrokerage flomarriage, group(faction) generate(_broker)
```

## Stored results

- **Scalars**
- **r(pairs)** --- total number of a-b-c two-paths counted, summed across all nodes and all five roles (of the last network in a *netlist*)

## References

Gould, R.V., Fernandez, R.M. (1989). Structures of mediation: A formal approach to brokerage in transaction networks. *Sociological Methodology* 19, 89-126.

## Also see

- [nwconcor](nwconcor), [nwcoreperiphery](nwcoreperiphery), [nwcommunity](nwcommunity), [nwmodularity](nwmodularity)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
