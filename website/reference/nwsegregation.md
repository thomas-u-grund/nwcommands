---
title: "nwsegregation"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Segregation and homophily indices by group"
---

# `nwsegregation`

Segregation and homophily indices by group

## Syntax

```stata
nwsegregation
[netname]
,
attr:ibute(varname)
[ind:ex(indices)
gen:erate(newvar)
replace
silent]
```

| | |
|---|---|
| `attr:ibute`(*varname*) | **Required.** Variable that assigns each node to a group; numbers or text |
| `ind:ex`(*indices*) | any of **freeman**, **gamix**, **orwg**, **smi**, **coleman**; default: all that apply to the network |
| `gen:erate`(*newvar*) | undirected network: new variable with the spectral segregation index of each node |
| `replace` | replace an existing variable |
| `silent` | suppress the display of results |

## Description

`nwsegregation` calculates indices of the segregation of a network by a group variable that [nwmixing](nwmixing) (*E-I* index and mixing table) and [nwassortativity](nwassortativity) do not give. The indices are those of the R package `netseg`. Nodes with a missing value of the attribute are left out of the groups, and so are their ties; the groups are the distinct values of the attribute, in order.

**freeman** (undirected networks) is Freeman's (1972) segregation index: (expected - observed) / expected number of ties between nodes of different groups, if the ties were spread at random over all pairs of nodes. It is 0 when the ties are spread at random, 1 when no tie crosses a group boundary, and negative when ties cross more often than expected.

**gamix** is the mixing index of Gupta, Anderson and May (1989) as `netseg` calculates it: the table of the number of ties from the group of the row to the group of the column (for an undirected network, of the ties between the groups, each tie once; for a directed network the upper triangle of the table, as `netseg` does) is made symmetric, each row is divided by its sum, and the index is (trace - 1) / (number of groups - 1). It is 1 when all ties are within groups and 0 when a node's ties are spread over the groups in the same way whatever its group. It is not defined (.) when a group has no ties at all.

**orwg** is the odds ratio of ties within groups: the odds that a pair of nodes of the same group is tied over the odds for a pair of nodes of different groups. It is 1 without segregation and larger than 1 with it, and not defined (.) when no tie or every tie is within groups.

**smi** (directed network, two groups) is the segregation matrix index of Bojanowski and Corten (2014): for each group, the density of the ties within the group over the density of the ties from group 1 to group 2, rescaled as (ratio - 1)/(ratio + 1) to run from -1 to 1. As in `netseg` the density from group 1 to group 2 is the reference for both groups. `r(smi_ratio)` holds the ratios.

**coleman** (directed network) is Coleman's (1958) homophily index of each group: (ties within the group - expected) / (ties sent by the group - expected), where the expected number of ties within the group is the ties it sends times (group size - 1)/(number of nodes - 1); a group that sends fewer than the expected number of ties within the group has the index (ties within - expected) / expected. It runs from -1 to 1. It is not defined (.) when it divides by 0.

**generate()** (undirected network) saves the spectral segregation index of Echenique and Fryer (2007): for each group, the subgraph of the nodes of the group is split into connected parts; within a part the ties are weighted by 1 over the degree of the sending node in the whole network, and the index of a node is the leading eigenvalue of this matrix times the node's share of the leading eigenvector, scaled to a mean of 1 within the part. A node with no tie to a node of its group has the index 0; a node with a missing attribute has a missing index.

Ties are present or absent; the values of a valued network are ignored. Missing ties are treated as 0 and their number is shown. Ties from a node to itself are ignored. The indices **freeman**, **gamix** and **orwg** on a directed network count the ties by direction, as `netseg` does.

## Network types

**Directed:** **gamix**, **orwg**, **coleman** and, with two groups, **smi**. **Undirected:** **freeman**, **gamix**, **orwg** and the spectral index. **Valued:** a tie is present or absent. **Signed:** a negative value is a tie. **Two-mode:** refused with error 6088. **Missing ties:** treated as 0; the output gives their number. See [nwnetworktypes](nwnetworktypes).

## Limits

The calculation uses the dense matrix of the network and the matrix of the group memberships (about four *n* x *n* matrices). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Examples

```stata
. nwwebuse florentine, nwclear
. generate rich = wealth > 40 if !missing(wealth)
. nwsegregation flomarriage, attribute(rich) generate(ssi)
. nwwebuse lazega, nwclear
. nwsegregation lazega_adv, attribute(office)
. nwsegregation lazega_adv, attribute(gender) index(smi coleman)
. matrix list r(coleman)
```

## Stored results

`nwsegregation` stores in `r()`:

- **`r(N)`** --- number of nodes in a group
- **`r(groups)`** --- number of groups
- **`r(freeman)`, `r(gamix)`, `r(orwg)`** --- the indices, if asked for or applicable; missing if not defined
- **`r(smi)`, `r(smi_ratio)`** --- 1 x 2 matrices for the two groups
- **`r(coleman)`** --- 1 x *G* matrix, one entry for each group
- **`r(size)`** --- 1 x *G* matrix of the group sizes
- **`r(levels)`** --- the values of the attribute, in the order of the groups
- **`r(network)`, `r(attribute)`** --- names of the network and the attribute
- **`r(generate)`** --- name of the new variable

## References

Bojanowski, M. and Corten, R. (2014). Measuring segregation in social networks. *Social Networks* 39, 14-32.

Coleman, J.S. (1958). Relational analysis: the study of social organization with survey methods. *Human Organization* 17, 28-36.

Echenique, F. and Fryer, R.G. (2007). A measure of segregation based on social interactions. *Quarterly Journal of Economics* 122(2), 441-485.

Freeman, L.C. (1972). Segregation in social networks. *Sociological Methods and Research* 6, 411-429.

Gupta, S., Anderson, R.M. and May, R.M. (1989). Networks of sexual contacts: implications for the pattern of spread of HIV. *AIDS* 3, 807-817.

The numbers follow `freeman`, `gamix`, `orwg`, `smi`, `coleman` and `ssi` of the R package `netseg` (Bojanowski, 2019).

## Also see

- [nwmixing](nwmixing), [nwassortativity](nwassortativity), [nwegocomp](nwegocomp), [nwclustering](nwclustering), [nwcommunity](nwcommunity)

---

*nwcommands version 3.45.0, 5 December 2026* ([check your installed version](nwversion))
