---
title: "nwmixing"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "E-I index and mixing table for a categorical node attribute"
---

# `nwmixing`

E-I index and mixing table for a categorical node attribute

## Syntax

```stata
nwmixing
[netname]
,
attribute(varname)
[eiplot
eiplotoptions(string)
plot
plotoptions(string)
name(string)
saving(filename)
export(filename[, options])
permutations(int)
save(filename)
ind:ex(indices)
gen:erate(newvar)
replace
tab_options]
```

| | |
|---|---|
| `attribute(varname)` | Categorical (string or numeric) node attribute to cross-tabulate ties by |
| `eiplot` | Plot the null (QAP-permutation) distribution of the E-I index, with the observed value marked |
| `eiplotoptions(string)` | Additional options forwarded to the `eiplot`'s own `kdensity` |
| `plot` | Plot the ego/alter mixing table as a bar plot in the style of `tabplot` (built in; see Remarks on plot) |
| `plotoptions(string)` | Additional options forwarded to `twoway` for `plot` |
| `name(string)` | Name of the graphs in memory: *name***\_plot** and *name***\_eiplot**; the graphs are unnamed when `name()`, `saving()` and `export()` are all absent |
| `sav:ing(filename)` | Save the graph; with both plots, the graph name is put before the extension to a `.gph` file; an existing file is replaced |
| `exp:ort(filename[, options])` | Write the graph(s) with `graph export`; the file extension sets the format |
| `permutations(int)` | Number of QAP permutations for the E-I index's own null distribution and p-value; default = 100. Set to 1 to skip the permutation test entirely (only the observed table/index are reported) |
| `save(filename)` | Save the QAP permutation draws (variable *EI\_simulated*) and the observed value (variable *EI\_observed*) to a dataset (an existing file is replaced); only when `permutations()` > 1 |
| `ind:ex(indices)` | Also calculate segregation indices: any of **freeman**, **gamix**, **orwg**, **smi**, **coleman**, or **all** for every index that applies to the network (see below) |
| `gen:erate(newvar)` | Undirected network: new variable with the spectral segregation index of each node |
| `replace` | Replace an existing variable of `generate()` |
| *tab\_options* | Any other option is forwarded to the underlying `tab` call that builds the mixing table (e.g. `row`, `column`, `cell`) |

## Description

`nwmixing` cross-tabulates every tie in the network by the `attribute()` value of its ego and alter (a "mixing table" or "mixing matrix"), and computes Krackhardt & Stern's (1988) E-I index: the number of ties *external* to an attribute category minus the number *internal* to it, divided by their sum. The index ranges from -1 (every tie stays within its own category - maximal homophily/segregation) to +1 (every tie crosses categories - maximal heterophily/integration); 0 indicates ties are split between internal and external exactly as the network's overall tie count would suggest.

Ties are treated as unvalued (presence/absence only) throughout - tie strength does not affect the mixing table or the E-I index.

With `permutations()` greater than 1 (the default, 100), `nwmixing` also runs a QAP permutation test: the attribute assignment is held fixed while the network itself is repeatedly randomly permuted, building a null distribution of the E-I index under "no association between this attribute and tie placement", and reports a two-sided p-value.

## Segregation indices: index() and generate()

With `index()` or `generate()`, `nwmixing` also calculates indices of the segregation of a network by the attribute that the *E-I* index and the mixing table do not give, and [nwassortativity](nwassortativity) does not either. The indices are those of the R package `netseg`. The E-I index, the table and the QAP test are shown and stored as before. Nodes with a missing value of the attribute are left out of the groups, and so are their ties; the groups are the distinct values of the attribute, in order.

**freeman** (undirected networks) is Freeman's (1972) segregation index: (expected - observed) / expected number of ties between nodes of different groups, if the ties were spread at random over all pairs of nodes. It is 0 when the ties are spread at random, 1 when no tie crosses a group boundary, and negative when ties cross more often than expected.

**gamix** is the mixing index of Gupta, Anderson and May (1989) as `netseg` calculates it: the table of the number of ties from the group of the row to the group of the column (for an undirected network, of the ties between the groups, each tie once; for a directed network the upper triangle of the table, as `netseg` does) is made symmetric, each row is divided by its sum, and the index is (trace - 1) / (number of groups - 1). It is 1 when all ties are within groups and 0 when a node's ties are spread over the groups in the same way whatever its group. It is not defined (.) when a group has no ties at all.

**orwg** is the odds ratio of ties within groups: the odds that a pair of nodes of the same group is tied over the odds for a pair of nodes of different groups. It is 1 without segregation and larger than 1 with it, and not defined (.) when no tie or every tie is within groups.

**smi** (directed network, two groups) is the segregation matrix index of Bojanowski and Corten (2014): for each group, the density of the ties within the group over the density of the ties from group 1 to group 2, rescaled as (ratio - 1)/(ratio + 1) to run from -1 to 1. As in `netseg` the density from group 1 to group 2 is the reference for both groups. `r(smi_ratio)` holds the ratios.

**coleman** (directed network) is Coleman's (1958) homophily index of each group: (ties within the group - expected) / (ties sent by the group - expected), where the expected number of ties within the group is the ties it sends times (group size - 1)/(number of nodes - 1); a group that sends fewer than the expected number of ties within the group has the index (ties within - expected) / expected. It runs from -1 to 1. It is not defined (.) when it divides by 0.

`generate()` (undirected network) saves the spectral segregation index of Echenique and Fryer (2007): for each group, the subgraph of the nodes of the group is split into connected parts; within a part the ties are weighted by 1 over the degree of the sending node in the whole network, and the index of a node is the leading eigenvalue of this matrix times the node's share of the leading eigenvector, scaled to a mean of 1 within the part. A node with no tie to a node of its group has the index 0; a node with a missing attribute has a missing index.

Ties are present or absent; the values of a valued network are ignored. Missing ties are treated as 0 and their number is shown. Ties from a node to itself are ignored. The indices **freeman**, **gamix** and **orwg** on a directed network count the ties by direction, as `netseg` does. `index()` and `generate()` need an attribute with at least two groups among the nodes (error 198). A network without any tie between nodes with a non-missing attribute has no mixing table and no E-I index and is refused with error 2000.

## Saving and exporting the graph

`name()` names the graph in memory, `saving()` writes it to a `.gph` file and `export()` writes it with `graph export`: the file extension sets the format, and `width()` and the other `graph export` options follow a comma. A graph or file of the same name is replaced; a trailing `, replace` is accepted and ignored. `plotoptions()` and `eiplotoptions()` remain the way to pass options to the two graphs (`twoway_options` cannot be used here: other options go to `tabulate`).

```stata
. nwwebuse florentine, nwclear
. nwmixing flomarriage, attribute(priorates) plot eiplot name(mix) export(mix.png, width(1200))
```

## Remarks on plot

The `plot` option draws the table with a built-in bar plot (the same plot the user-written `tabplot` draws; `tabplot` itself is not needed, and is not used even if it is installed). Any further options in `plotoptions()` are passed to `twoway`. The built-in plot follows the idea and the look of Nick Cox's `tabplot` (SSC); thanks to N. J. Cox.

## Missing values

Ties with a node whose attribute is missing are left out of the table and of the E-I index, and a note says how many entries of the tie list that is. The permutations leave them out too: in each draw, the ties that then have a node without a value. Two missing values do not count as the same group.

## Network types

**Directed:** the mixing table is directional (ego to alter); on an undirected network every tie is counted from both ends, as the output notes. **Valued:** tie values are ignored (every tie counts as present; the command prints a note). **Missing ties:** count as no tie; the output gives their number. **Two-mode:** same as for the bipartite graph read as a one-mode network; `index()` and `generate()` refuse a two-mode network with error 6088. **Signed:** not checked. See [nwnetworktypes](nwnetworktypes).

## Limits

The segregation indices (`index()`, `generate()`) use the dense matrix of the network and the matrix of the group memberships (about four *n* x *n* matrices). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

The mixing table counts ties, so only the ties are listed (not all dyads). The significance test (`permutations()`) permutes the attribute on the dense adjacency matrix.

The permutations of `permutations()` act on the stored ties of a network that is held that way (a tie (u,v) lands in the cell (inv u, inv v) of the permuted matrix, O(ties) per draw).

## Examples

```stata
. nwwebuse florentine, nwclear
. nwmixing flomarriage, attribute(priorates)
. generate rich = wealth > 40 if !missing(wealth)
. nwmixing flomarriage, attribute(rich) index(all) generate(ssi) permutations(1)
. nwwebuse lazega, nwclear
. nwmixing lazega_adv, attribute(gender) index(smi coleman) permutations(1)
. matrix list r(coleman)
```

## Stored results

- **Scalars**
- **r(EI\_index)** --- the observed E-I index
- **r(EI\_pvalue)** --- two-sided QAP permutation p-value with the plus-one Monte Carlo correction, 2(1 + k)/(permutations + 1) with k the number of draws in the smaller tail, so that it is never 0 (only when `permutations()` > 1)

- **r(groups)** --- number of groups (with `index()` or `generate()`)
- **r(N\_index)** --- number of nodes in a group (with `index()` or `generate()`)
- **r(freeman)**, **r(gamix)**, **r(orwg)** --- the indices asked for in `index()`; missing if not defined

- **Macros**
- **r(levels)** --- the values of the attribute, in the order of the groups (with `index()` or `generate()`)
- **r(generate)** --- name of the new variable
- **r(netname)** --- the network name
- **r(attribute)** --- the `attribute()` variable name

- **Matrices**
- **r(table)** --- the mixing table's own tie counts
- **r(col)** --- the mixing table's column category values
- **r(row)** --- the mixing table's row category values
- **r(smi)**, **r(smi\_ratio)** --- 1 x 2 matrices for the two groups (with `index(smi)`)
- **r(coleman)** --- 1 x *G* matrix, one entry for each group (with `index(coleman)`)
- **r(size)** --- 1 x *G* matrix of the group sizes (with `index()` or `generate()`)

## References

Krackhardt, D., Stern, R.N. (1988). Informal networks and organizational crises: An experimental simulation. *Social Psychology Quarterly* 51(2), 123-140.

Bojanowski, M. and Corten, R. (2014). Measuring segregation in social networks. *Social Networks* 39, 14-32.

Coleman, J.S. (1958). Relational analysis: the study of social organization with survey methods. *Human Organization* 17, 28-36.

Echenique, F. and Fryer, R.G. (2007). A measure of segregation based on social interactions. *Quarterly Journal of Economics* 122(2), 441-485.

Freeman, L.C. (1972). Segregation in social networks. *Sociological Methods and Research* 6, 411-429.

Gupta, S., Anderson, R.M. and May, R.M. (1989). Networks of sexual contacts: implications for the pattern of spread of HIV. *AIDS* 3, 807-817.

The numbers of `index()` and `generate()` follow `freeman`, `gamix`, `orwg`, `smi`, `coleman` and `ssi` of the R package `netseg` (Bojanowski, 2019).

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [Like with like](/play/like-with-like/): Do people mostly stay inside their own group? Then read [Tutorial 15: Homophily, Assortativity & Mixing](/tutorials/15-homophily-mixing/).
<!-- try-it-first: end -->

## Also see

- [nwassortativity](nwassortativity), [nwqap](nwqap), [nwcorrelate](nwcorrelate), [nwegocomp](nwegocomp), [nwclustering](nwclustering), [nwcommunity](nwcommunity)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
