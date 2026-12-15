---
title: "Tutorial 3: Importing & Exporting"
parent: "nwcommands: first steps"
nav_order: 3
description: "Edgelists, UCINET, Pajek, GML, GraphML, GEXF, DOT and VNA formats, and moving networks in and out of nwcommands."
---

# Tutorial 3: Importing & Exporting

Real network data rarely arrives as an nwcommands-native object — it's a text file, a UCINET
matrix, or something a collaborator built in Pajek. This tutorial covers moving data across that
boundary in both directions.

{% include video.html key="import" %}

## Importing a plain edgelist

`nwimport` reads a range of common formats (edge lists, Pajek, UCINET, GML, GraphML, GEXF and VNA), and `filename` can be a URL — no local download
step needed:

```stata
. nwimport "https://nwcommands.org/examples/edgelist_example.txt", type(edgelist)
------------------------------
Importing successful

. nwsummarize
--------------------------------------------------
   Network name:  edgelist_example
   Network id:  1
   Directed: true
   Valued: false
   Two-mode: false
   Nodes: 4
   Selfloop: false
   Arcs: 5
   Minimum value:  0
   Maximum value:  1
   Density:  .417
   Mean outdegree:  1.25
   Temporal: false
```

The imported network is named after the file by default (`edgelist_example`) — use `name()` to
pick something else.

## Exporting to UCINET and Pajek

`nwexport` writes one network at a time, in UCINET (`.dl`) or Pajek (`.net`) format; `type(gml)` and `type(edgelist)` write a GML file or a plain-text edge list (`.gml`, `.txt`). Four more formats carry the node variables you choose with `attributes()`: `type(graphml)` (read by igraph, Gephi, yEd and Cytoscape), `type(gexf)` (Gephi), `type(dot)` (a Graphviz graph, for export only) and `type(vna)` (UCINET and NetDraw). `nwimport` reads GraphML, GEXF and VNA files back, with their node variables. Without node attributes:

```stata
. nwwebuse florentine, nwclear

. nwexport flomarriage, type(ucinet) replace
Exporting network: flomarriage
Saved as file: flomarriage.dl

. nwexport flobusiness, type(pajek) replace
Exporting network: flobusiness
Saved as file: flobusiness.net
```

By default the file lands in Stata's current working directory, named after the network; `fname()`
overrides that.

## Round-tripping through a plain edgelist

Sometimes the format you need isn't a file format at all — you just want the network as an
ordinary Stata dataset to reshape, filter, or merge with something else, then turn back into a
network. `nwtoedge` does the first half:

```stata
. nwwebuse glasgow, nwclear

. nwtoedge glasgow1

. describe

Contains data from /var/folders/hx/2zp2k5ps2y7d_6hx015fcr1h0000gn/T//S_50827.000001
 Observations:         2,500                  
    Variables:             3                  5 Sep 2026 14:21
------------------------------------------------------------------------------------------------------------------
Variable      Storage   Display    Value
    name         type    format    label      Variable label
------------------------------------------------------------------------------------------------------------------
_ego            str3    %9s                   
_alter          str3    %9s                   
glasgow1        byte    %10.0g                
------------------------------------------------------------------------------------------------------------------
Sorted by: _ego  _alter

. list in 1/5

     +--------------------------+
     | _ego   _alter   glasgow1 |
     |--------------------------|
  1. |   n1       n1          . |
  2. |   n1      n10          0 |
  3. |   n1      n11          1 |
  4. |   n1      n12          0 |
  5. |   n1      n13          0 |
     +--------------------------+
```

Note that this is every possible pair of the 50 nodes (2,500 rows = 50×50), not just the pairs
that are actually tied — the tie value itself is the column named after the network
(`glasgow1`, here `0`/`1`/missing for the diagonal). Keep only the real ties and rebuild:

```stata
. keep if glasgow1 == 1
(2,387 observations deleted)

. nwfromedge _ego _alter, name(rebuilt)

. nwsummarize rebuilt
--------------------------------------------------
   Network name:  rebuilt
   Network id:  4
   Directed: true
   Valued: false
   Two-mode: false
   Nodes: 50
   Selfloop: false
   Arcs: 113
   Minimum value:  0
   Maximum value:  1
   Density:  .0461
   Mean outdegree:  2.26
   Temporal: false
```

`rebuilt` comes back with all 50 of `glasgow1`'s original nodes, isolates included, even though an
edgelist itself has no way to represent a zero-tie node as a row of its own — three of Glasgow's 50
students have no friendship ties at all. [nwtoedge](../../reference/nwtoedge) attaches its source
network's own full node list to the edgelist dataset behind the scenes (no extra rows or variables
to see), and [nwfromedge](../../reference/nwfromedge) automatically adds back anything on that list
that the edgelist's own ties did not reproduce - no manual bookkeeping needed. This only works
because `nwtoedge` produced this particular edgelist; an edgelist typed in by hand or brought in
from another source carries no such list, so genuinely use [nwaddnodes](../../reference/nwaddnodes)
for that case, same as always.

## Drawing a network

Sometimes there is no file to import: the network is in your head, on a whiteboard or on paper.
[nwdraw](../../reference/nwdraw) lets you draw it. Type `nwdraw` and a drawing window opens (in the nwcommands viewer, or
in your web browser where the viewer is not available). Click on empty space to add a person, drag from the small circle
on a person to another person to add a tie, and press *Send to Stata*.

![The nwdraw window with a drawn network](nwdraw_window.png)

On the right you can name the person, set a group (the group colours the node), choose a shape, and add
*kinds of ties*, for example `support` and `conflict`. Each kind has its own name and colour; new ties get the kind that
is marked. Press *Save as JPEG* or *Save as EPS* for a picture of the drawing.

A drawing can also be saved and read again. `nwdraw using` reads a saved drawing, which is a plain text file. We use
a drawing of nine people with two kinds of ties:

```stata
. copy "https://nwcommands.org/examples/drawing_example.nwdraw" drawing_example.nwdraw

. nwdraw using drawing_example.nwdraw, name(drawn) nwclear
Network drawn (undirected): 9 nodes, 13 ties.
One network for each kind of tie: drawn_support drawn_conflict
Node variables: nwd_group nwd_x nwd_y nwd_shape
See it with: nwplot drawn, nodexy(nwd_x nwd_y) label(_nwnode)

. nwsummarize drawn
--------------------------------------------------
   Network name:  drawn
   Network id:  1
   Directed: false
   Valued: false
   Two-mode: false
   Nodes: 9
   Selfloop: false
   Edges: 13
   Minimum value:  0
   Maximum value:  1
   Density:  .361
   Mean degree:  2.89
   Temporal: false

. nwsummarize drawn_conflict
--------------------------------------------------
   Network name:  drawn_conflict
   Network id:  3
   Directed: false
   Valued: false
   Two-mode: false
   Nodes: 9
   Selfloop: false
   Edges: 3
   Minimum value:  0
   Maximum value:  1
   Density:  .0833
   Mean degree:  0.67
   Temporal: false

. list _nwnode nwd_group nwd_shape nwd_x nwd_y

     +-----------------------------------------------+
     | _nwnode   nwd_gr~p   nwd_sh~e   nwd_x   nwd_y |
     |-----------------------------------------------|
  1. |     Ada          1     circle    -150      70 |
  2. |      Bo          1     square     -60     130 |
  3. |      Cy          1   triangle      20      60 |
  4. |      Di          2    diamond     130     110 |
  5. |     Eli          2     circle     190      10 |
     |-----------------------------------------------|
  6. |     Fay          2     circle     120     -70 |
  7. |     Gus          3     circle      20    -110 |
  8. |     Hal          3     circle     -80     -60 |
  9. |     Ida          3     circle    -170     -40 |
     +-----------------------------------------------+
```

You get the network itself, `drawn`, with every tie of any kind, and one network for each kind of tie, `drawn_support`
and `drawn_conflict`. With a single kind there is only the network itself. The positions you drew are
stored in `nwd_x` and `nwd_y`, the groups in `nwd_group` and the shapes in `nwd_shape`, so the drawing can be shown again
with [nwplot](../../reference/nwplot):

```stata
. nwplot drawn, nodexy(nwd_x nwd_y) label(_nwnode) color(nwd_group)
```

![The drawn network, plotted with nwplot](drawn.png)

To change a drawing, open it again with `nwdraw drawn`. The people, positions, groups and kinds of ties come
back, and you can add to them and send the result to Stata again.
