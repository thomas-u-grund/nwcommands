---
title: "nwcollapse"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Collapse a network"
---

# `nwcollapse`

Collapse a network

## Syntax

```stata
nwcollapse 
[(stat)]
[netname]
,
by(varname) [
label(varname) 
name(newnetname) 
replace
options]
```

## Description

This command collapses a network, i.e. it merges network nodes. It works very similar as `collapse`. With option `by(varname)` one specifies which nodes should be merged. The rule for collapsing two nodes are specified with *stat*, by default *stat* = **max** (`see here for possible values`). For example, when nodes A and B are collapsed to node Z, Z inherits all the ties from node A and B. A merged node takes the first label (in alphabetical order) of the nodes of its group, with the prefix **new\_** (e.g. *new\_A*); a node that is alone in its group keeps its label. `by()` is required.

Option `label(varname)` says which node variable gives the label of a merged node. The merged node gets the value of *varname*; with `label(`*byvar*`)`, the variable of `by()` itself, the merged nodes are named by their group (for example the states of a network of airports). If *varname* differs within a group, the value of the first node of the group (in the order of the nodes of the network) is used. A numeric variable gives its value label, or the number if it has none. Every group gets its label from *varname*, a group that is alone included; a group whose first node has an empty value keeps the default label described above. Two groups must not end up with the same label (this includes a default label such as *new\_A*): the command stops with r(198) and lists the repeated labels, and nothing is changed. Blanks and punctuation in the labels are kept. `label()` needs `by()`.

The new network has the new labels as its only node data: the node variables of the original network are not carried over (the variable of `by()` is not kept as a node variable). With `label()` set to the `by()` variable, the labels are the values of that variable, so `nwload` the new network and generate what you need from `_nwnode` (see the example). Ties inside a group (a node's tie to another node of the same group, or to itself) do not appear in the collapsed network: the diagonal of the collapsed network is empty, also with *stat* such as **sum**. The collapsed network keeps the directedness of the original network; in an undirected network each pair of nodes counts once.

By default, an existing network is replaced, unless option `name(newnetname)` is specified; with `name()`, an existing network of that name is overwritten only with `replace`. `generate()` is the older spelling of `name()` and still works; see [nwoptions](nwoptions).

## Network types

**Directed:** yes. **Valued:** the collapse function *stat* works on the tie values. **Two-mode:** not supported (error 6088; use [nwproject](nwproject) first). **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

With the statistics **sum**, **mean**, **max**, **min** and **count** and option `by()` (up to 2,000 groups) the statistic of each pair of groups is computed from the existing ties and the number of dyads of the pair, so no list of all dyads is built and the number of nodes is not limited (the next version; 100,000 nodes with 40 ties per node and 20 groups took about 80 seconds in Stata/BE on a Mac). The result is the one the other way gives; a mean is no longer rounded to seven digits. Any other statistic, options for `collapse`, or more than 2,000 groups use the list of all dyads of the network (see [nwtoedge](nwtoedge)), so the time and the memory grow with the square of the number of nodes: 5,000 nodes need about 4.5 GB, and above 7,071 nodes (50,000,000 dyads) the command stops at once with r(484), a message that says why and what to do instead.

## Examples

This collapses the first and the second node of a random network. The collapsed node will have all ties that the original nodes had.

```stata
. nwrandom 20, prob(.1) name(mynet)
. gen att = _n
. replace att = 1 in 2
. nwcollapse mynet, by(att)
```
Airline routes between US airports (648 airports, each with its *state*) added up to the number of routes between the states. The nodes of `flows` are the 53 states and territories, labelled with their codes; the number of routes within a state is dropped.

```stata
. nwwebuse usair_full_bts, nwclear
. nwcollapse (sum), by(state) label(state) name(flows)
. nwload flows
. generate str12 region = "West" if inlist(_nwnode, "CA", "OR", "WA")
```

## Also see

- `collapse`

---

*nwcommands version 3.64.1, 26 December 2026* ([check your installed version](nwversion))
