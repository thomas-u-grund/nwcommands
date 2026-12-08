---
title: "nwexport"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Export a network as a Pajek, UCINET, GML, GraphML, GEXF, DOT, VNA or edge list file"
---

# `nwexport`

Export a network as a Pajek, UCINET, GML, GraphML, GEXF, DOT, VNA or edge list file

## Syntax

```stata
nwexport 
[netname],
type(exp_type)
[fn:ame(filename)
attr:ibutes(varlist)
replace
agg:regate]
```

| | |
|---|---|
| `type`(*[exp_type](nwexport)*) | **Required.** file format: `pajek`, `ucinet`, `gml`, `graphml`, `gexf`, `dot`, `vna` or `edgelist` |
| `fn:ame(filename)` | filename of the exported network without the file ending: default = *netname* |
| `attr:ibutes(varlist)` | node variables to write with the nodes (`graphml`, `gexf`, `dot`, `vna`) |
| `replace` | overwrite exported file |
| `agg:regate` | temporal network: export the ties aggregated over all times (see [Temporal networks](nwexport)) |

## Description

Exports a network to 1) Pajek .NET, 2) Ucinet .DL, 3) GML, 4) GraphML, 5) GEXF, 6) Graphviz DOT, 7) VNA or 8) plain-text edge list file format. Only exports one network. Node variables are written only in the formats that have a place for them (`graphml`, `gexf`, `dot` and `vna`), and only the variables named in `attributes()`. By default, the new network file is saved in the working directory. When no `fname` is specified, the program calls the new file *netname.dl* (Ucinet), *netname.net* (Pajek), *netname.gml* (GML), *netname.graphml*, *netname.gexf*, *netname.dot*, *netname.vna* or *netname.txt* (edge list). The ending of the format is added to `fname()`; when it is given already, it is not added twice.

**attributes(***varlist***)** writes the variables of the data in memory (row *i* is node *i*) with the nodes: as `data` elements of the nodes in GraphML (with a key of type `int` for variables stored as byte, int or long, `double` for other numbers, `string` for text), as `attvalue` elements in GEXF, as attributes of the node in DOT, and as columns of the `*Node data` block in VNA. Numbers are written as stored (a date as its number of days, a labelled value as its code): value labels and formats are not written. A missing number is left out (GraphML, GEXF, DOT) or written as `NA` (VNA). The node labels are the node names; the node itself is identified by its position (`n0`, `n1`, ... in GraphML, `0`, `1`, ... in GEXF), and by its name in DOT and VNA. The XML characters `& < > " '` in names and text are written as character entities. The names `label` (GraphML, GEXF) and `nwmode` cannot be node variables: the files use them for the node names and the modes (error 198). In a VNA file double quotes in names and text are written as apostrophes and line breaks and tabs as blanks.

## Network types

**Directed:** yes. **Valued:** the tie values of a valued network are written; a binary (unvalued) network is written without tie values (ego and alter only, in GML without `value`, in GraphML, GEXF and DOT without a weight; a VNA file always has the column `strength`), so that [nwimport](nwimport) reads it back as binary (a two-mode network keeps its form). In UCINET DL a label that contains a blank or a comma is written in double quotes. **Two-mode:** yes - Pajek bipartite form, UCINET rectangular matrix, edge list with the modes of both nodes, GML, GraphML, GEXF, DOT and VNA node attribute `nwmode` (1 or 2); level labels are kept in Pajek, GML, GraphML and the edge list, not in UCINET DL, GEXF, DOT or VNA. **Signed:** not checked. **Temporal:** see below. See [nwnetworktypes](nwnetworktypes).

**What a format cannot hold.** `type(edgelist)` lists ties only, so isolated nodes are not in the file. In `pajek`, `ucinet`, `gml`, `graphml`, `gexf`, `dot`, `vna` and `edgelist` files a tie with a missing value is not written, so a file read back with [nwimport](nwimport) has no tie there (the matrix of a two-mode network in UCINET DL holds 0). GraphML, GEXF and DOT declare the direction (an undirected network is written once per tie); a VNA file always lists the ties as directed, so an undirected network is written in both directions, and a network whose ties are all reciprocated is read back as undirected. A UCINET DL file and an edge list do not say whether a network is directed: when importing them, specify `forceundirected` for an undirected edge list, and `forcedirected` for a directed network in which every tie is reciprocated. Double quotes in node names are written as apostrophes. Node names read back by [nwimport](nwimport) cannot hold commas (they become blanks). [nwsave](nwsave) keeps the network as it is.

## Temporal networks

A network declared with `time()`, `interval()` or `eventtime()` in [nwset](nwset) has times that only the edge list can hold. `type(edgelist)` writes one row per event (per observation of a tie of a snapshot network, per interval of an interval network) with the times in the last column(s), tab-delimited and without a header: *ego alter* [*value*] *time* for event and snapshot networks, *ego alter* [*value*] *start end* for interval networks. The value column is there for a valued network. [nwimport](nwimport) reads such a file back with the type option `eventtime`, `time` or `interval`, and every event, time and value comes back exactly. The file does not say whether a network is directed; state `directed` or `undirected` when importing it.

The formats `pajek`, `ucinet`, `gml`, `graphml`, `gexf`, `dot` and `vna`, and the edge list of a two-mode network, cannot hold times: for a temporal network the command stops with error 198 and writes nothing. Specify `aggregate` to write the ties of the network aggregated over all times (a tie that is present at any time), as a network that is not temporal; with `type(edgelist)`, `aggregate` writes the aggregated tie list instead of the times. [nwsave](nwsave) keeps the temporal network as it is.

## Limits

Every format is written from the ties only and in blocks. Within a Pajek, UCINET, GML, GraphML, GEXF, DOT or VNA file the ties are ordered by the label of the alter, then of the ego. Numbers are written with 15 digits, with 17 where 15 do not read back exactly, and with a leading zero. In a GraphML or GEXF file the nodes are not nested and no ties are grouped; GEXF files carry no dynamics or visual attributes. A DOT file is meant to be read by Graphviz and is not read by [nwimport](nwimport).

## Examples

This example loads the [Florentine marriage data](netexample) and exports to both .DL and .NET format.

```stata
. nwwebuse florentine, nwclear
. nwexport flomarriage, type(ucinet)
. nwexport flobusiness, type(pajek)
```
Write a network with two node variables for Gephi (GEXF) and for R (GraphML, read with `igraph::read_graph(, format = "graphml")`):

```stata
. nwset, mat((0,2,0\2,0,3\0,3,0)) name(demo) undirected labs(Ann,Bo,Cy)
. generate age = 30 + 10 * _n in 1/3
. generate str1 grp = "x" in 1/3
. nwexport demo, type(gexf) attributes(age grp)
. nwexport demo, type(graphml) attributes(age grp)
```

## Stored results

`nwexport` stores no results of its own in `r()`.

## See also

- [nwimport](nwimport), [nwuse](nwuse), [nwsave](nwsave)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
