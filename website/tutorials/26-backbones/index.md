---
title: "Tutorial 26: Backbones"
parent: "nwcommands: more topics"
nav_order: 26
description: "Network backbones in Stata: reduce a dense, valued network to the ties that matter with nwbackbone, using a threshold, spanning tree, metric backbone, salience, the disparity filter and more."
---

# Tutorial 26: Backbones, or Keeping the Ties That Matter

Many networks are too dense to read. Almost everything is connected to something, a few ties carry most of the
weight, and a plot shows a grey cloud. A **backbone** is a smaller network that keeps the same nodes and only those
ties that matter by a stated rule. This tutorial uses `nwbackbone`. The script is [`example.do`](example.do) and
the complete output [`example.log`](example.log).

## The data: US flights

The core comes with the US domestic passenger network of 2025 (source: Bureau of Transportation Statistics, see
[data sets](../../datasets/)). The tie value is the number of passengers. We add up both directions, because most
of the methods below need an undirected network:

```stata
. nwwebuse usair_full_bts, nwclear

. nwsymmetrize usair_full_passengers, mode(sum) generate(flights)

. nwsummarize flights
--------------------------------------------------
   Network name:  flights
   Network id:  4
   Directed: false
   Valued: true
   Two-mode: false
   Nodes: 648
   Selfloop: false
   Edges: 3879
   Minimum value:  0
   Maximum value:  2912378
   Density:  .0185
   Mean degree:  11.97
   Temporal: false
   (valued network: edges and density count every tie with a non-zero value; minimum and maximum
   are tie values)
```

648 airports and 3,879 connections; the busiest one carries about 2.9 million passengers. On a map of the continental United States:

![All connections of the US passenger network](map_flights.png)

## One cutoff for all

The obvious idea is to keep only the connections above some number of passengers:

```stata
. nwbackbone flights, method(global) threshold(100000) name(cut)
----------------------------------------
  Network name: flights
  Backbone network: cut (648 nodes)
  Method: global, threshold 100000
  Ties tested: 3879; kept: 1833 (52.7% removed)
  Kept: 91.2% of the tie weight, 36.6% of the nodes with a tie
```

The ties that remain carry 91% of all passengers, but only 37% of the airports still have a connection. A single
cutoff treats a small regional airport like a large hub, so the small ones disappear. The other methods avoid this
in different ways.

## Rules about the structure

```stata
. nwbackbone flights, method(mst) name(tree)
----------------------------------------
  Network name: flights
  Backbone network: tree (648 nodes)
  Method: mst
  Ties tested: 3879; kept: 642 (83.4% removed)
  Kept: 18.6% of the tie weight, 100.0% of the nodes with a tie

. nwbackbone flights, method(strongest) top(1) name(best)
----------------------------------------
  Network name: flights
  Backbone network: best (648 nodes)
  Method: strongest, top 1
  Ties tested: 3879; kept: 630 (83.8% removed)
  Kept: 17.7% of the tie weight, 100.0% of the nodes with a tie

. nwbackbone flights, method(metric) name(metric)
----------------------------------------
  Network name: flights
  Backbone network: metric (648 nodes)
  Method: metric
  Ties tested: 3879; kept: 1016 (73.8% removed)
  Kept: 50.0% of the tie weight, 100.0% of the nodes with a tie

. nwbackbone flights, method(salience) name(salient)
----------------------------------------
  Network name: flights
  Backbone network: salient (648 nodes)
  Method: salience, threshold .5
  Ties tested: 3879; kept: 600 (84.5% removed)
  Kept: 13.3% of the tie weight, 95.5% of the nodes with a tie
```

- **`mst`**, the maximum spanning tree, keeps the fewest ties that leave connected airports connected, choosing those
  with the most passengers. The network has six separate parts, hence 642 ties for 648 airports.
- **`strongest`** with `top(1)` keeps the busiest connection of every airport.
- **`metric`** keeps a connection if no detour over other airports is "shorter", where a step counts 1/passengers,
  so busy connections are short.
- **`salience`** asks how many airports use a connection on their shortest paths to all others, and keeps those
  used by more than half.

The spanning tree shows the hubs and their spokes:

![Maximum spanning tree](map_tree.png)

The metric backbone keeps more: a quarter of the connections and half of the passengers, with every airport still
connected:

![Metric backbone](map_metric.png)

## Statistical tests

These methods ask whether a tie is larger than one would expect by chance, given the airports at its ends. The
**disparity filter** (Serrano, Boguñá and Vespignani 2009) compares each tie with an even split of an airport's
passengers over its connections:

```stata
. nwbackbone flights, method(disparity) name(disparity)
----------------------------------------
  Network name: flights
  Backbone network: disparity (648 nodes)
  Method: disparity, alpha .05, multiple-testing correction none
  Ties tested: 3879; kept: 392 (89.9% removed)
  Kept: 41.2% of the tie weight, 28.1% of the nodes with a tie

. nwbackbone flights, method(disparity) alpha(.01) name(strict)
----------------------------------------
  Network name: flights
  Backbone network: strict (648 nodes)
  Method: disparity, alpha .01, multiple-testing correction none
  Ties tested: 3879; kept: 120 (96.9% removed)
  Kept: 16.8% of the tie weight, 13.7% of the nodes with a tie

. nwbackbone flights, method(noisecorrected) name(noise)
----------------------------------------
  Network name: flights
  Backbone network: noise (648 nodes)
  Method: noisecorrected, alpha .05, multiple-testing correction none
  Ties tested: 3879; kept: 3035 (21.8% removed)
  Kept: 78.5% of the tie weight, 100.0% of the nodes with a tie
```

![Disparity filter backbone](map_disparity.png)

The disparity filter at .05 keeps 392 connections, and at .01 only 120. It does not promise to keep every airport:
here 28% of the airports still have a connection. The noise-corrected method (Coscia and Neffke 2017) uses another
null model and keeps far more, 3,035 connections. "Significant" always means significant **against a particular null
model**, so name the method and the level when you report a backbone.

With many ties you test many times; `mtc(bonferroni)` or `mtc(BH)` corrects for this. With small values or few
nodes, a test may keep nothing at all. That is a result, not an error.

## Two-mode networks

In the projection of a two-mode network, people are linked if they attended the same events, and popular events link
nearly everybody. Here the question is which pairs share more events than expected from how much each person
attends and how popular each event is. `method(sdsm)`, the stochastic degree sequence model, starts from the
two-mode network itself (the Southern women data of [Tutorial 16](../16-two-mode-networks/)):

```stata
. nwwebuse davis, nwclear

. nwbackbone davis, method(sdsm) project(1) alpha(0.2) name(sigwomen)
----------------------------------------
  Network name: davis
  Backbone network: sigwomen (18 nodes)
  Projection of mode: 1
  Method: sdsm, alpha .2, multiple-testing correction none
  Ties tested: 139; kept: 6 (95.7% removed)
  Kept:  8.4% of the tie weight, 61.1% of the nodes with a tie

.
```

Of the 139 ties of the projection, 6 remain. The network is small, so the example uses a lenient level,
`alpha(0.2)`; at .05 no tie remains.

## Which method when?

| You want | Method |
|---|---|
| Simply the large values, and you can defend the cutoff | `global` |
| As few ties as possible that keep everything connected | `mst` |
| Every node to keep its most important partners | `strongest` |
| To keep all shortest distances | `metric` |
| The ties that many shortest paths rely on | `salience` |
| Ties that are large for the nodes involved, tested | `disparity`, `noisecorrected` |
| A projection of a two-mode network | `sdsm`, `fdsm` |

The new network is binary: add `keepvalues` to keep the tie values. `nwbackbone` has further methods, all
described on its [reference page](../../reference/nwbackbone). Whichever you choose, the backbone is a choice of
yours. Report it, and check whether your conclusions change with another one.

**References.**
- Coscia, M., and F. M. H. Neffke. 2017. Network backboning with noisy data. *IEEE 33rd International Conference on Data Engineering*, 425-436.
- Serrano, M. Á., M. Boguñá, and A. Vespignani. 2009. Extracting the multiscale backbone of complex weighted networks. *PNAS* 106(16): 6483-6488.
