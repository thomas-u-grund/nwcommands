---
title: "Tutorial 10: Paths & Ego Networks"
parent: "nwcommands: describe networks"
nav_order: 10
description: "Geodesics, reachability, and ego-network extraction."
---

# Tutorial 10: Paths & Ego Networks

Beyond a single shortest path between two named nodes (covered in
[Visualization](../06-visualization) via `nwpath`), this tutorial covers three ways of
characterizing a network's overall path structure and each node's own local neighborhood.

{: .note }
> **Try it first.** Short exercises in the browser, about five minutes each, no Stata needed:
> - [*The Missing Link*](/play/missing-link/): Brief two students. Can the news reach all 13 by Friday?
> - [*How many handshakes?*](/play/how-far/): How many steps from one person to another, and can you get back?

{% include video.html key="reaching" %}

## Geodesics

`nwgeodesic` computes the shortest-path distance between *every* pair of nodes at once, saving
the result as a new network:

```stata
. nwwebuse florentine, nwclear

. nwgeodesic flomarriage, name(flodist) generate(ecc)
----------------------------------------
  Network name: flomarriage
  Network of shortest paths: flodist
----------------------------------------
    Nodes: 16
    Symmetrized : (already undirected)
    ------------------------------------
    Paths: 120
    Unconnected paths:  15
    Average shortest path length:  (not defined)
    Diameter:  (not defined)
    Radius:  (not defined)
    Share of pairs connected:  .875
    Average over connected pairs:  2.486
    Longest over connected pairs:  5
```

Average shortest path length, diameter, and radius all come back undefined here because
`flomarriage` has an isolated node (`pucci`, met already in
[Manipulating Networks](../07-manipulating-networks)) with no path to anyone. `nwsummarize` on the
new distance network shows every pairwise distance directly:

```stata
. nwsummarize flodist, mat
--------------------------------------------------
   Network name:  flodist
   Network id:  3
   Directed: false
   Valued: true
   Two-mode: false
   Nodes: 16
   Selfloop: false
   Edges: 105
   Minimum value:  1
   Maximum value:  5
   Density:  1
   Mean degree:  13.12
   Temporal: false
   (valued network: edges and density count every tie with a non-zero value; minimum
   and maximum are tie values)
   (15 missing ties are not counted as ties and not as pairs in the density)
[symmetric]
         1    2    3    4    5    6    7    8    9   10   11   12   13   14   15   16
     +---------------------------------------------------------------------------------+
   1 |   .                                                                             |
   2 |   2    .                                                                        |
   3 |   2    2    .                                                                   |
   4 |   4    2    3    .                                                              |
   5 |   3    3    1    2    .                                                         |
   6 |   3    1    3    3    4    .                                                    |
   7 |   3    1    3    1    3    2    .                                               |
   8 |   4    2    4    2    4    3    1    .                                          |
   9 |   1    1    1    3    2    2    2    3    .                                     |
  10 |   3    3    3    5    4    4    4    5    2    .                                |
  11 |   4    3    2    1    1    4    2    3    3    5    .                           |
  12 |   .    .    .    .    .    .    .    .    .    .    .    .                      |
  13 |   2    2    2    2    2    3    2    3    1    3    2    .    .                 |
  14 |   2    2    2    4    3    3    3    4    1    1    4    .    2    .            |
  15 |   3    3    2    1    1    4    2    3    2    4    1    .    1    3    .       |
  16 |   2    2    2    2    3    3    1    2    1    3    3    .    1    2    2    .  |
     +---------------------------------------------------------------------------------+
```

The density is 1 because unreachable pairs are missing and are left out of the calculation. It does not
mean that all pairs are connected: `nwgeodesic` reports above that the share of connected pairs is .875.

Row/column 12 (`pucci`) is entirely missing, confirming it's unreachable from everyone else.
`generate()` (optional here — `nwgeodesic`'s main output is the distance network itself) adds each
node's *eccentricity*: the length of its own single longest shortest path.

```stata
. gsort -ecc _nwnode

. list _nwnode ecc in 1/5

     +--------------------+
     |      _nwnode   ecc |
     |--------------------|
  1. |     bischeri     5 |
  2. | lamberteschi     5 |
  3. |        pazzi     5 |
  4. |      peruzzi     5 |
  5. |   acciaiuoli     4 |
     +--------------------+
```

On a valued network `nwgeodesic` and `nwpath` use the tie values as distances by default; the
option `binary` gives the number of steps instead (see [valued networks](/nwcommands/valued-networks/)).
Which network types each command accepts is tabulated on the page
[network types](/nwcommands/network-types/).

## Reachability

Sometimes the exact distance doesn't matter — only whether a path exists *at all*. `nwreach`
collapses the geodesic calculation down to a plain 0/1 network:

```stata
. nwreach flomarriage, sym name(floreach)

. nwsummarize floreach, mat
--------------------------------------------------
   Network name:  floreach
   Network id:  4
   Directed: false
   Valued: false
   Two-mode: false
   Nodes: 16
   Selfloop: false
   Edges: 105
   Minimum value:  0
   Maximum value:  1
   Density:  .875
   Mean degree:  13.12
   Temporal: false
[symmetric]
         1    2    3    4    5    6    7    8    9   10   11   12   13   14   15   16
     +---------------------------------------------------------------------------------+
   1 |   .                                                                             |
   2 |   1    .                                                                        |
   3 |   1    1    .                                                                   |
   4 |   1    1    1    .                                                              |
   5 |   1    1    1    1    .                                                         |
   6 |   1    1    1    1    1    .                                                    |
   7 |   1    1    1    1    1    1    .                                               |
   8 |   1    1    1    1    1    1    1    .                                          |
   9 |   1    1    1    1    1    1    1    1    .                                     |
  10 |   1    1    1    1    1    1    1    1    1    .                                |
  11 |   1    1    1    1    1    1    1    1    1    1    .                           |
  12 |   0    0    0    0    0    0    0    0    0    0    0    .                      |
  13 |   1    1    1    1    1    1    1    1    1    1    1    0    .                 |
  14 |   1    1    1    1    1    1    1    1    1    1    1    0    1    .            |
  15 |   1    1    1    1    1    1    1    1    1    1    1    0    1    1    .       |
  16 |   1    1    1    1    1    1    1    1    1    1    1    0    1    1    1    .  |
     +---------------------------------------------------------------------------------+
```

Node 12 (`pucci`) is the one row/column of all zeros — the reachability network makes an isolated
node visually obvious even in a network too large to eyeball directly for connectivity.

## Ego networks

Beyond size and density, further commands describe the ego network of every node: `nwegocomp` the composition of the alters by an attribute, `nwegosim` how similar ego and alters are on an attribute, `nwegotie` the composition of the ties of each ego and `nwegorecip` the reciprocity of its ties. The data of an egocentric survey (a table of respondents, a table of the alters they name and a table of ties among the alters) become one network with `nwfromego`.

`nwego` looks at each node's own local neighborhood in isolation: how many alters does it have
(`sizevar()`), and how interconnected are those alters with *each other*, independent of their
(by definition, universal) ties back to the node itself (`densvar()`). `nwego` matches its results
to the nodes by name, so it does not matter that the `gsort` above changed the order of the
observations:

```stata
. nwego flomarriage, sizevar(egosize) densvar(egodensity)
----------------------------------------
  Network name: flomarriage
    (undirected network)

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
     egosize |         16         2.5    1.505545          0          6
  egodensity |         11    .2181818    .2192734          0   .6666667

. gsort -egosize _nwnode

. list _nwnode egosize egodensity in 1/8

     +---------------------------------+
     |    _nwnode   egosize   egoden~y |
     |---------------------------------|
  1. |     medici         6   .0666667 |
  2. |   guadagni         4          0 |
  3. |    strozzi         4   .3333333 |
  4. |    albizzi         3          0 |
  5. |   bischeri         3   .3333333 |
     |---------------------------------|
  6. | castellani         3   .3333333 |
  7. |    peruzzi         3   .6666667 |
  8. |    ridolfi         3   .3333333 |
     +---------------------------------+
```

`medici` has by far the largest ego network (6 alters) but one of the *lowest* densities among
them (0.067 — its alters barely know each other) — the same brokerage pattern already visible in
[Centrality](../08-centrality)'s betweenness results, now visible directly as a size/density
trade-off. `peruzzi`, by contrast, has a smaller ego network (3 alters) that's densely
interconnected (0.667) — its contacts mostly already know each other, leaving less room for
`peruzzi` itself to broker between them.

## Network maps drawn in an interview

A common way to collect ego networks is the *network map*: the respondent ("you") sits in the middle, the
people they know are placed in rings by closeness and in sectors by role (family, friends, work). With
[nwdraw](../../reference/nwdraw) you can draw such a map yourself, or with a respondent. Tick *Network map around "you"*,
name the rings and sectors, and the window shows them.

![The nwdraw window with a network map](nwdraw_map_window.png)

Sent to Stata, the map becomes a network and node variables: `nwd_ring` and `nwd_sector` give the position of
each person on the map, `nwd_ego` is 1 for the people tied to "you" (you are not a node of the
network), and `nwd_x` and `nwd_y` hold the drawn positions. A saved map
of six people around "you":

```stata
. copy "https://nwcommands.org/examples/map_example.nwdraw" map_example.nwdraw

. nwdraw using map_example.nwdraw, name(ego1) nwclear
Network ego1 (undirected): 6 nodes, 5 ties.
One network for each kind of tie: ego1_support ego1_conflict
Node variables: nwd_group nwd_x nwd_y nwd_ring nwd_sector nwd_shape nwd_ego
See it with: nwplot ego1, nodexy(nwd_x nwd_y) label(_nwnode)

. list _nwnode nwd_ring nwd_sector nwd_ego

     +-----------------------------------------+
     | _nwnode   nwd_ring   nwd_se~r   nwd_ego |
     |-----------------------------------------|
  1. |    Anna      close     others         1 |
  2. |     Ben     medium       work         1 |
  3. |    Cleo      close     family         1 |
  4. |     Dev     medium     family         1 |
  5. |     Eva      close    friends         1 |
     |-----------------------------------------|
  6. |    Finn    distant    friends         0 |
     +-----------------------------------------+

. nwdegree ego1, generate(degree)
----------------------------------------
  Network name: ego1
----------------------------------------
    Degree distribution

     degree |      Freq.     Percent        Cum.
------------+-----------------------------------
          1 |          3       50.00       50.00
          2 |          2       33.33       83.33
          3 |          1       16.67      100.00
------------+-----------------------------------
      Total |          6      100.00

   Degree centralization: .4

. list _nwnode degree if nwd_ego == 1

     +------------------+
     | _nwnode   degree |
     |------------------|
  1. |    Anna        3 |
  2. |     Ben        1 |
  3. |    Cleo        2 |
  4. |     Dev        1 |
  5. |     Eva        2 |
     +------------------+

. tabulate nwd_sector

 nwd_sector |      Freq.     Percent        Cum.
------------+-----------------------------------
     family |          2       33.33       33.33
    friends |          2       33.33       66.67
     others |          1       16.67       83.33
       work |          1       16.67      100.00
------------+-----------------------------------
      Total |          6      100.00
```

With the ring and the sector as ordinary variables, the usual commands apply. The degree of "you" is the size of
the ego network, `tabulate` shows how many people are in each sector, and the map can be plotted with the people
coloured by ring:

```stata
. nwplot ego1, nodexy(nwd_x nwd_y) label(_nwnode) color(nwd_ring)
```

![The network map, plotted with nwplot and coloured by ring](ego1.png)
