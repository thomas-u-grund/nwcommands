---
title: "nwexpand"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Expand a variable to a network"
---

# `nwexpand`

Expand a variable to a network

## Syntax

```stata
nwexpand 
varname [if]
,
[mode(mode)
network(netname)
nodes(int)
name(newnetname)
keepm:issing
xvars
labs(lab1 lab2 ...)
replace
force]
```

| | |
|---|---|
| `mode`(*[mode](nwexpand)*) | mode used to expand variable; default = *same* |
| `network`(*[netname](netname)*) | apply node labels of *netname* |
| `nodes(int)` | size of the new network: the first *#* observations (of those selected by *if*); default: all of them |
| `name`(*[newnetname](newnetname)*) | name of the new random network; default = *[mode](nwexpand)_varname* |
| `keepm:issing` | in `mode(same)`, make pairs with a missing value missing ties; see [Missing values](nwexpand) |
| `xvars` | generate Stata variables for the network |
| `labs`(*lab1 lab2 ...*) | overwrite node labels |
| `replace` | if a network named *newnetname* already exists, drop it and use this name anyway (see [nwset](nwset) for the same convention) |
| `force` | Run the command although its matrices would not fit in memory (it stops with r(484) above 12 GB otherwise) |

## Description

This command generates a new network by expanding an existing variable. When option **nodes()** is unspecified, the command generates a network with one node per observation (`_N` nodes); with *if*, one node per observation that satisfies the condition, in the order of the data. The data in memory are not changed.

The value *M\_ij* of the adjacency matrix *M* of the new network is calculated from the values `varname`**[i]**, `varname`**[j]** and some function *expfcn* defined by *[mode](nwexpand)*. By default, *mode = same*.

Valid modes are: **same, dist, distinv, absdist, absdistinv, sender, receiver**

The option **network(**[netname](netname)**)** applies the node labels of *netname* when expanding the variable. Often specifying this option is needed.

An example demonstrates how this works. First, we generate a small dataset with 6 observations and the new variable  *gender*. This new variable takes the value 0 for observations 1-3 and the value 1 for observations 4-6.

```stata
. nwclear
. set obs 6
. gen gender = (_n > 3)
. list gender

   +--------+
   | gender |
   |--------|
1. |      0 |
2. |      0 |
3. |      0 |
4. |      1 |
5. |      1 |
   |--------|
6. |      1 |
   +--------+
```
Next, we use *nwexpand* to generate a new network from this variable. This generate a new network called *same\_gender*.

```stata
. nwexpand gender
```
By looking closer at the adjacency matrix *M* of this new network we see how the default *exp\_fcn = same* generated the entries *M\_ij* as:

*M\_ij = (varname[i] == varname[j])*.

```stata
. nwsummarize same_gender, matonly

     1   2   3   4   5   6
  +-------------------------+
1 |  0                      |
2 |  1   0                  |
3 |  1   1   0              |
4 |  0   0   0   0          |
5 |  0   0   0   1   0      |
6 |  0   0   0   1   1   0  |
  +-------------------------+
```
Alternatively, let us select another mode to illustrate the difference. This command generates a new network called *dist\_gender* with the following adjacency matrix:

*M\_ij = (varname[i] - varname[j])*.

```stata
. nwexpand gender, mode(dist)
. nwsummarize dist_gender, matonly

      1    2    3    4    5    6
  +-------------------------------+
1 |   0    0    0   -1   -1   -1  |
2 |   0    0    0   -1   -1   -1  |
3 |   0    0    0   -1   -1   -1  |
4 |   1    1    1    0    0    0  |
5 |   1    1    1    0    0    0  |
6 |   1    1    1    0    0    0  |
  +-------------------------------+
```
Generally, creating networks like this can be extremely useful for many purposes. For example, one can use it to plot the edgecolors of ties differently when two nodes have the same value on some attribute. This example loads the *gang* network and plots the color of ties in such a way that it shows if two gang members (who co-offend with each other) were either 1) both in prison before or 2) both not in prison before.

```stata
. nwwebuse gang, nwclear
. nwexpand Prison, network(gang)
. nwplot gang, edgecolor(same_Prison)
```
Notice how here the we need to specify the option **network(gang)**. Otherwise, **nwepxand** does not know that the labels of the gang network should be applied and it would consequently treat it is a completeley different network.

The next example loads the *glasgow* dataset and colors ties differently depending on whether the sender of a friendship tie did sport at wave1.

```stata
. nwwebuse glasgow, nwclear
. nwexpand sport1, mode(sender) network(glasgow1)
. nwplot glasgow1, edgecolor(sender_sport1)
```

## Missing values

In `mode(same)`, a pair in which a value is missing (or an empty string) counts as "not the same": it gets a 0, also when both values are missing. With option `keepmissing`, such a pair is a missing tie instead: it is not known whether the two are the same. Use it when "unknown" should not count as "different". [nwqap](nwqap) and [nwcorrelate](nwcorrelate) with `attribute()` do so by themselves, and leave these pairs out. In every other `mode()`, a pair that needs a missing value is a missing tie.

A note says for how many nodes the value is missing, and **r(nmissing\_nodes)** stores the number. Before you use the new network as a covariate, check what a command does with missing ties; some need a value for every pair.

## Network types

Builds a new one-mode network from a node attribute. **Directed:** undirected for `mode(same|absdist|absdistinv)`, directed otherwise. **Valued:** `mode(same)` gives 0/1 ties; the other modes give valued ties. **Two-mode:** not applicable. **Signed:** `mode(dist)` and `mode(distinv)` can give negative values. See [nwnetworktypes](nwnetworktypes).

## Limits

The expanded network is built row by row (one *n*-by-*n* matrix): 10,000 nodes need about 1.7 GB, 20,000 nodes 6.3 GB (the network itself is dense by nature: 3.2 GB for the matrix).

The result is a network with a tie for every pair of nodes. Above about 27,000 nodes (12 GB) the command stops at once with r(484); expand a part of the nodes (`nodes()` or `if`), or use `force`.

## Also see

- [nwcorrelate](nwcorrelate)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
