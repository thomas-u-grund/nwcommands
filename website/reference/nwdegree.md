---
title: "nwdegree"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Degree centrality and distribution"
---

# `nwdegree`

Degree centrality and distribution

## Syntax

```stata
nwdegree 
[netname]
,
generate(varlist)
[alpha(real)
ties(varlist)
replace
silent
isolates
standardize
in(tabulate_opt)
out(tabulate_opt)
tabulate_opt
outputoff
onemode
raw
binary
cent:ralization(values|ties)
plot
ccdf
name(string)
saving(filename)
export(filename[, options])
group(varname)]
```

| | |
|---|---|
| `alpha` | Tuning parameter for valued networks; default = 1 (strength) on a valued network, 0 (number of ties) otherwise |
| `ties`(*varlist*) | Valued networks: variables for the number of ties (one name, or outdegree and indegree), next to the strength in `generate()` |
| `generate`(*`varlist`*) | **Required** (except with `group()`). Variable name(s) for degree (undirected) or outdegree/indegree (directed) - and, if `isolates` is also given, an extra name for the isolate indicator |
| `replace` | Overwrite existing variables *varlist* |
| `silent` | Surpress output |
| `outputoff` | Reserved/internal - has no effect on a one-mode network's own output; use `silent` instead. Only meaningful when [netname](netname) turns out to be two-mode (where it is named, along with any other one-mode-only option, in the note explaining which options have no two-mode form and were ignored) |
| `isolates` | Generate variable for network isolates |
| `standardize` | Divide degree or strength by N - 1 |
| `in`(*`tabulate_opt`*) | Options for tabulating *indegree* |
| `out`(*`tabulate_opt`*) | Options for tabulating *outdegree* |
| *`tabulate_opt`* | Options for tabulating *degree* |
| `binary` | Ignore the tie values of a valued network (by default they are used) |
| `cent:ralization(string)` | Valued networks: compute the degree centralization from the tie values (**values**, the default) or from the numbers of ties (**ties**) |
| `onemode` | Two-mode network: compute the one-mode degree of the bipartite graph instead of the two-mode degree (the default) |
| `raw` | Two-mode network: the number of ties itself, not divided by the size of the other mode (`tnet::degree_tm`) |
| `plot` | Draw the degree distribution: a histogram of the degree variable (outdegree and indegree side by side for a directed network); one one-mode network |
| `ccdf` | With `plot`: the complementary cumulative distribution P(degree >= k) on log-log axes instead of the histogram |
| `name(string)` | Name for the graph created by `plot`; default = **degree** |
| `sav:ing(filename)` | Save the graph to a `.gph` file; an existing file is replaced |
| `exp:ort(filename[, options])` | Write the graph with `graph export`; the file extension sets the format |
| `group(varname)` | Centrality of sets of nodes (see Group degree below) |

## Description

`nwdegree` calculates the generalized degree centrality of the nodes as outlined in Opsahl et al (2010) for the (un-)weighted, (un-directed) networks in [netlist](netlist). `generate()` is required: name one variable for an undirected network, or two (outdegree, indegree, in that order) for a directed one. It also tabulates the newly generated variable(s).

Following Opsahl et al. (2010) the degree centrality C_i of node i is defined as:

*C\_i = k\_i \* ( s\_i / k\_i ) ^ alpha*

where *k\_i* is the number of ties that node *i* is involved in (regardless of tie values) and *s\_i* is the sum of the tie values of these ties. When *alpha = 0* (the default for an unvalued network), this generalized degree centrality gives the number of ties that a node has. When *alpha = 1* (the default for a valued network), it gives the node strength, i.e. the sum of the tie values that a node is involved in. For unvalued networks the value of *alpha* does not matter.

Option **isolates** adds one more name to `generate()` (after the degree name(s)) for a variable indicating whether a node is an isolate (not connected to any other node) - e.g. `generate(mydeg myisolate) isolates` on an undirected network, or `generate(myout myin myisolate) isolates` on a directed one. When that extra name is not given, the variable is called *\_isolates*.

Option **standardize** divides the degree (undirected network) or the outdegree and the indegree (directed network) by N - 1, where N = number of nodes in a network. Each variable is divided once.

The stored results **r(dg\_central)** (undirected), **r(indg\_central)** and **r(outdg\_central)** (directed) are Freeman's degree centralization, computed from the raw scores whether or not **standardize** is given: sum(max - c_i) / ((N-1)*(N-2)) for an undirected network and sum(max - c_i) / ((N-1)*(N-1)) for the in- and outdegree of a directed network. On a valued network `centralization()` chooses c_i. With **values**, the default, c_i is the score that is reported (the strength, unless `alpha()` is given) and the denominator stays that of binary ties, as in `sna::centralization`, so the index can exceed 1. With **ties**, c_i is the number of ties, as in `igraph::centr_degree`, so the index lies between 0 and 1, while the node scores stay as they are. `binary` gives the numbers of ties for both the scores and the index.

`nwdegree` accepts a [netlist](netlist) (e.g. **nwdegree glasgow1 glasgow2, generate(deg)**), calculating degree centrality independently for each network in the list. When more than one network is given, `generate()`'s own name(s) get the network's own name appended (e.g. *deg\_glasgow1*, *deg\_glasgow2*); a single-network call is unaffected and keeps the plain name(s) exactly as given. **r()** results (e.g. **r(dg\_central)**) reflect whichever network was processed last, matching this package's convention for other [netlist](netlist) commands.

## Group degree

With `group(varname)` the command treats sets of nodes as units (Everett and Borgatti 1999) instead of single nodes and creates no variable. The sets are the values of *varname* (numeric or string; a node with a missing value is in no set); each value is one row of the table and of **r(table)**, with rows named **g_***value* (characters not allowed in a name become **_**; a number is added if two values would give the same name). **degree** is the number of nodes outside the set that have a tie with at least one member; **n_degree** divides it by the number of nodes outside the set. In a directed network **outdegree** counts the outsiders that a member sends a tie to and **indegree** those that send a tie to a member. The nodes of the other sets count as outsiders. Self-loops and tie values are not used; two-mode networks are refused. `group()` takes one network and cannot be combined with `generate()` and the options for single nodes. **r(groups)** is the number of sets, **r(nodes)** the number of nodes, **r(measure)** and **r(directed)** say what was computed.

```stata
. nwwebuse florentine, nwclear
. generate side = cond(_n <= 4, 1, cond(_n <= 8, 2, .))
. nwdegree flomarriage, group(side)
. matrix list r(table)
```

## Network types

**Directed:** in- and out-degree (in- and out-strength) separately. **Valued:** the strength by default, `alpha()` for Opsahl's generalized degree, `binary` for the number of ties; `ties()` stores the tie counts. **Two-mode:** two-mode form by default (option `onemode` for the one-mode computation) - ties divided by the size of the other mode, `raw` the count. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Examples

This is the example used in Opsahl et al. (2010, Table 1):

```stata
. nwclear
. mata: M = (0,4,4,0,0,0 \ 4,0,2,1,1,0 \ 4,2,0,0,0,0 \ 0,1,0,0,0,0 \ 0,1,0,0,0,7 \ 0,0,0,0,7,0)
. nwset, mat(M) undirected labs(A, B, C, D, E, F) name(opsahl)
. nwdegree opsahl, alpha(0) generate(deg0)
. nwdegree opsahl, alpha(.5) generate(deg0_5)
. nwdegree opsahl, alpha(1) generate(deg1)
. nwdegree opsahl, alpha(1.5) generate(deg1_5)
. list _nwnode deg*
```
In the following example, the degree distributions for in- and outdegree are saved in Stata matrices *matindeg* and *matoutdeg*:

```stata
. nwwebuse glasgow, nwclear
. nwdegree glasgow1, generate(_outdegree _indegree) in(matcell(matindeg)) out(matcell(matoutdeg))
. mat list matindeg
```
The next example saves the out- and indegree centrality in the variables *myout* and *myin* and the information about isolates in *myisolate*.

```stata
. nwdegree glasgow1, generate(myout myin myisolate) isolates
```

## Drawing the distribution

`plot` draws the distribution of the variable(s) just generated, over the nodes of the network: a histogram of the fraction of nodes at each degree (whole degrees get one bar each), or, with `ccdf`, the share of nodes with degree at least k on log-log axes (nodes of degree 0 are not on a log axis; their number is in the note). A directed network gives two panels, outdegree and indegree. `standardize` is respected: the variables are then the degrees divided by N - 1. `name()` names the graph in memory, `saving()` writes a `.gph` file and `export()` writes it with `graph export` (the file extension sets the format; `width()` and the other `graph export` options follow a comma). With `plot`, the options that are not listed here are options of `twoway` (of `graph combine` for a directed network) and come last; without `plot` they are the options of the table, as always, and `name()`, `saving()`, `export()` and `ccdf` give an error. `plot` needs one network: a two-mode network (use `histogram` of the variable of [nw2degree](nw2degree)), a valued network whose degree is the strength (use `binary` or `alpha(0)`) and a list of networks stop with error 198.

```stata
. nwdegree glasgow1, generate(myout myin) replace plot export(degree.png, width(1000))
. nwdegree glasgow1, generate(myout myin) replace plot ccdf name(ccdf)
```

## Stored results

- **Scalars**
- **r(alpha)** --- value of *alpha* used
- **r(centralization)** --- **values** or **ties** (macro; not with `isolates`)
- **r(mean\_ties)** --- valued network: mean number of (out-)ties
- **r(mean\_strength)** --- valued network: mean (out-)strength
- **r(dg\_central)** --- undirected network: degree centralization (not with `isolates`)
- **r(indg\_central)** --- directed network: indegree centralization (not with `isolates`)
- **r(outdg\_central)** --- directed network: outdegree centralization (not with `isolates`)

These results are those of a one-mode network; for a two-mode network see [nw2degree](nw2degree).

**r(varnames)** (macro) lists the variables the call created, and the matrix **r(nodestats)** has one row for each of them with the columns N, mean, sd, min and max.

## References

Everett, M.G. and Borgatti, S.P. (1999). The centrality of groups and classes. *Journal of Mathematical Sociology* 23(3), 181-201.

Tore Opsahl, Filip Agneessens, John Skvoretz (2010). Node centrality in weighted networks: Generalizing degree and shortest paths. *Social Networks* 32 (3), 245-251.

## Try it first

Short exercises in the browser introduce the idea before the command (about five minutes, no Stata needed). The last step of each runs the same network in Stata: [The Missing Link](https://nwcommands.org/play/missing-link/): Brief two students. Can the news reach all 13 by Friday? Then read [Tutorial 9: Centrality](https://nwcommands.org/tutorials/09-centrality/). [Who is most important?](https://nwcommands.org/play/most-important/): Point at the most important person. Then see four measures disagree. Then read [Tutorial 9: Centrality](https://nwcommands.org/tutorials/09-centrality/).

- * try-it-first: end

## Also see

- [nwbetween](nwbetween), [nwcloseness](nwcloseness), [nwclustering](nwclustering), [nwevcent](nwevcent), [nwkatz](nwkatz), [nwprestige](nwprestige)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
