---
title: "How large a network?"
parent: "Core command reference"
nav_order: 2
description: "Which core commands are comfortable, workable or refused at which network size, from measured run times."
permalink: /nwcommands/size-limits/
no_rail: true
---

# How large a network can I analyze?
{: .no_toc }

Short answer: **the core can build, save and describe a network of 100,000 nodes and a million ties.** What you can
*compute* on it depends on the command. Some commands finish in seconds at that size, some need minutes, and some
are stopped at once because their answer cannot fit into memory or would take hours. This page tells you which is
which, so that you do not find out by waiting.

1. TOC
{:toc}

## What "size" means here

All numbers on this page are measured, not promised. They come from running 150 commands (181 recipes) on random
networks of 1,000, 5,000, 10,000, 20,000 and 100,000 nodes, with about **10 ties per node** (999,945 ties at
100,000 nodes), with **nwcommands 3.64.2** in **Stata/MP 19.5 (8 cores)** on a **Linux PC** (Intel Core i7-12700K,
128 GB of memory), on 26 and 27 December 2026. Each run had a limit of 60 seconds at 1,000 nodes and 180 seconds above
(300 seconds for the slowest commands) and a memory cap of 12 GB; one run at a time. Seconds are wall-clock times of
the command alone, after the network was built. The results of 173 of the 181 recipes were checked against the known
structure of the generated network (number of nodes and ties, degrees, components, distances and similar); no wrong
result was found. Five others (`nwtpath`, `nwtseries`, `nwplotevents`, `nwfromego`, `nwtostata`) work on event or ego
data or only create variables, and have no such reference; three (`nwdendrogram`, `nwnclique`, `nwkplex`) stopped at
every size before they gave a result. Two-mode networks have N nodes in the first mode and N/2 in the second. All rows
of the table come from this run, with these exceptions: the two rows of note 1 come from a separate run (the valued
searches with nwcommands 3.61.1 on 21 December 2026, as the table of processors below); the forced `nwhomophily` runs
at 14,000 and 20,000 nodes were made with nwcommands 3.61.2; `nwdendrogram` was measured on its own (note 2); and the
`nwqap` row on a Mac (note 3).

Betweenness, closeness, Katz centrality and the all-pairs distances (`nwgeodesic`, `nwreach`), also on tie values, use all the processors
Stata may use (`c(processors)`; 1 in Stata/BE and /SE). How much that helps is shown below the table.

- **Size is the number of nodes**, but the number of ties matters too. A network with 30 ties per node is
  slower than one with 10, in some commands much slower.
- **Stata/MP** (several cores) or a computer with less memory will give different numbers. The refusal
  thresholds below depend on the memory limit built into the commands (12 GB for an n-by-n result, 2 minutes for
  the estimated run time), not on your computer, so they stay the same; the times do not.
- **Real networks are not random networks.** Hubs, dense cores and heavy tails can make a command slower, and
  produce far more cliques, than a random network of the same size. Treat the "comfortable" column as a lower
  bound on the trouble you may meet, not a guarantee. Nothing here was tested on real networks of this size.

## The table

*Comfortable* means a few seconds; *workable* means seconds to minutes. "Refused" means the command stops at once with
a message (error code 484) and does nothing. Sizes are numbers of nodes. "Over 12 GB" means the run was stopped by the
memory cap of the test, not by the command.

| What you want to do | Comfortable | Workable | Refused at / why | What to do instead |
|---|---|---|---|---|
| Build, import, export, save and load a network (`nwfromedge`, `nwset`, `nwimport`, `nwexport`, `nwsave`, `nwuse`, `nwappend`, `nwtoedge, compress`, `nwfromego`) | 20,000 nodes: 0.2 to 2.8 s | 100,000 nodes: 1 to 16 s each, up to 2.2 GB | Not tried beyond 100,000 nodes | |
| Degrees, dyads, summary, components, k-core, PageRank, HITS (`nwhits`), `nwpncent`, assortativity, bridges, brokerage, paths and neighbors, networks at a point in time (`nwattime`), recode, dichotomize, symmetrize, transpose, permute, drop, keep, subset, add or drop nodes, maximum flow | 100,000 nodes: 0.002 to 8.0 s | | Not tried beyond 100,000 nodes | |
| Clustering, community detection, ego networks, eigenvector centrality, shared neighbors, mixing, motifs, factions, core-periphery, `nwcug` (5 repetitions) | 20,000 nodes: up to 2.6 s (`nwshared` 8 s) | 100,000 nodes: 0.3 to 19 s; `nwshared` 50 s | Not tried beyond 100,000 nodes | |
| Heavier counting: `nwtriads`, `nwburt`, `nwsimmelian`, `nwclique` | 5,000 nodes: 0.03 to 0.13 s; 20,000 nodes: 0.09 to 1.5 s | 100,000 nodes: `nwburt` 0.4 s, `nwsimmelian` 0.6 s, `nwtriads` 0.9 s, `nwclique` 41 s and 3.2 GB (most of it storing the result matrix) | Not tried beyond 100,000 nodes | `nwclique, nomatrix` does not build the matrix (not measured in this run) |
| `nwconstraint` | 20,000 nodes: 1.9 s | 100,000 nodes: 9.7 s, 4.4 GB | Not tried beyond 100,000 nodes | |
| `nwcollapse` (`by()` with `max`; `sum`, `mean`, `min` and `count` work the same way, from the existing ties; other statistics see below) | 20,000 nodes: 2.3 s | 100,000 nodes: 12 s, 1.0 GB | Not tried beyond 100,000 nodes; with other statistics or more than 2,000 groups the list of all pairs is built and the limit is 7,071 nodes | `nwtoedge, compress` and Stata's `collapse` |
| `nwcloseness`, `nwkatz` | 20,000 nodes: 1.1 s (`nwcloseness`), 2.4 s (`nwkatz`) | 100,000 nodes: 35 s (`nwcloseness`), 75 s (`nwkatz`) | Not tried beyond 100,000 nodes | |
| `nwbetween` | 10,000 nodes: 0.9 s; 20,000 nodes: 3.5 s | | 100,000 nodes: refused by the time guard (estimate about 6 minutes with 8 processors; run with `force` it took 5.8 minutes and 0.4 GB; limit 2 minutes) | `nwdegree`, `nwpagerank`, `nwevcent`, or run on a part of the network (`nwsubset`) |
| Valued networks (tie values used): `nwbetween`, `nwcloseness` (see note 1) | 5,000 nodes: 0.6 s each; 10,000 nodes: 2.4 s (`nwbetween`), 2.2 s (`nwcloseness`), with 3 ties drawn per node | | Not tried beyond 10,000 nodes | `binary` gives the hop count |
| Two-mode networks with tie values or in a community search: `nwcommunity`, `nwmatching` (valued), `nwpermute, swap` (see note 1) | The 5,092 + 455 directors: `nwcommunity` (30 starts) 0.22 s, `nwmatching` 0.11 s, `nwpermute, swap` with 100,000 attempts 0.30 s | | | |
| `nwkcomponents` with `k(2)` | 5,000 nodes: 0.1 s; 20,000 nodes: 1.2 s | | 100,000 nodes: estimated 43 minutes, refused (`force` not tried) | `nwcomponents`, `nwkcore`, or a part of the network |
| `nwcohesion` | 5,000 nodes: 2.2 s | 10,000 nodes: 9 s; 20,000 nodes: 35 s | 100,000 nodes: estimated 13 minutes, refused | `nwcomponents`, `nwkcore`, or a part of the network |
| Results with one value per pair of nodes: `nwgeodesic`, `nwreach`, `nwlambda`, `nwexpand`, `nwcontext`, `nwreplace` | 10,000 nodes: 1.1 to 9.3 s | 20,000 nodes: 3.9 to 39 s, up to 12 GB (`nwexpand`, `nwlambda`) | 100,000 nodes: 2 or 3 matrices of 8 bytes times n times n (160 to 240 GB) | `nwcloseness`, `nwcomponents`, `nwpath`, `nwaltergen`, or a part of the network |
| Similarity and correlation of pairs: `nwsimilar`, `nwdissimilar`, `nwsimindex`, `nwcorrelate`, `nwutility` | 5,000 nodes: 0.5 to 7.6 s | 10,000 nodes: 1.2 to 32 s | 20,000 nodes: 4 to 9 n-by-n matrices at once (13 to 29 GB) | `nwsubset`, `nwego`, or `nwtoedge, compress` |
| `nwqap`, 500 permutations, one binary predictor (see note 3) | 1,000 nodes: 0.5 s (`regress`), 4 s (`logit`) | 5,000 nodes: 6 s and 20 s; 10,000 nodes: 19 s and 75 s, about 15 GB | 20,000 nodes: 15 matrices at once (48 GB) | A sample of the nodes; fewer permutations do not lift the memory limit. Continuous predictors with `logit` take far longer (every permutation refits all dyads) |
| Ego and neighbourhood measures with node attributes: `nwegocomp`, `nwegosim`, `nwegorecip`, `nwegotie`, `nwdiffuse` (exposure), `nwspmatrix`, `nwbackbone` | 10,000 nodes: 2.2 to 8.3 s | 20,000 nodes: `nwegocomp` 8.9 s, `nwdiffuse` 9.0 s, `nwegosim` 9.5 s, `nwegorecip` 13 s; `nwspmatrix` and `nwbackbone` over 12 GB | `nwegotie` at 20,000 nodes (4 dense matrices); `nwegocomp`, `nwegosim`, `nwegorecip` and `nwdiffuse` at 100,000 nodes (dense matrices of 75 to 240 GB) | A part of the network |
| Cubic methods: `nwspectral`, `nwconcor`, `nwhierarchy` | 1,000 nodes: 0.1 to 1.7 s | 5,000 nodes: `nwspectral` 7.7 s, `nwhierarchy` 32 s; `nwconcor` did not finish in 3 minutes | Above 6,000 nodes (estimated 28 to 35 minutes at 10,000) | A sample, or a subset of nodes |
| `nwdendrogram` (the plot of `nwhierarchy`; see note 2) | 100 nodes: 2.9 s | 300 nodes: 10 s; 1,000 nodes: about 2 minutes | | Plot a subset of nodes |
| Correspondence analysis, scaling and regular equivalence: `nwca`, `nwmds`, `nwregular` | 1,000 nodes: 0.03 to 0.2 s; 5,000 nodes: `nwregular` 0.6 s | 5,000 nodes: `nwmds` 8.6 s, `nwca` 19 s; 10,000 nodes: `nwregular` 2.4 s, `nwmds` 63 s, `nwca` 134 s (8.9 GB) | 20,000 nodes: `nwca`, `nwmds` and `nwregular` over 12 GB | A sample, or a subset of nodes |
| Random walks: `nwrandomwalk` (hitting times along the ties) | 100,000 nodes: 1.2 s | | Not tried beyond 100,000 nodes | |
| Dense matrices: `nwtomata`, `nwreplacemat`, `nwdyadprob` | 10,000 nodes: 0.4 to 1.9 s | 20,000 nodes: `nwtomata` 1.6 s, 6.1 GB; `nwreplacemat` 1.9 s, 12 GB | `nwtomata` and `nwreplacemat` at 100,000 nodes (75 GB); `nwdyadprob` over 12 GB at 20,000 nodes | `nwtomatafast` and the sparse commands |
| One row per pair: `nwtoedge` without `compress`, `nwhomophily` | 1,000 nodes: 0.4 s each | 5,000 nodes: 15 s (`nwhomophily`), 17 s (`nwtoedge`) | `nwhomophily`: 10,000 nodes 71 s and 8.3 GB; with `force`, 14,000 nodes 149 s and 17 GB, 20,000 nodes 347 s and 35 GB (about 86 bytes per dyad). Refused above 10,000 nodes since 3.61.3. `nwtoedge` without `compress`: above 7,071 nodes (more than 50,000,000 rows) | `nwtoedge, compress` lists only the existing ties |
| Network expressions with `nwgen` (since 3.64.2; not timed here) | | | Above about 17,000 nodes (about five n-by-n matrices, more than 12 GB) | `nwrecode`, `nwdichotomize`, `nwfromedge` or `nwset`, or a part of the network |
| `nwtabulate` of two networks, or the permutation test of a two-mode network (since 3.64.2; not timed here) | | | Two networks: above about 9,000 to 10,000 nodes. Two-mode test: above about 14,000 nodes (more than 12 GB) | `permutations(1)` gives the two-mode table and E-I index without the test; or a part of the network |
| Maximal subgroups: `nwnclique`, `nwnclan`, `nwkplex` | `nwnclan` with `n(2)`, 1,000 nodes: 3.0 s | | `nwnclique` with `n(2)` and `nwkplex` with `k(2)` stop at 1,000 nodes (more than 100,000 maximal sets); `nwnclan` at 5,000 nodes (result matrix too large) | `countonly`, `maxcliques()`; see below |
| Two-mode networks (`nw2fromedge`, `nw2set`, `nw2degree`, `nw2project`, `nwproject`, `nwmatching`, `nw2clustering`, `nw2toedge`, `nw2motifs`, `nw2nested`) | 5,000 + 2,500 nodes: 0.4 to 7.0 s | 10,000 + 5,000 nodes: 1.4 to 11 s, up to 3.8 GB (`nw2nested` 47 s) | Above 20,000 nodes in both modes together (20,000 + 10,000 was refused) | Project onto one mode from the edge list, or analyze a part |
| `nw2level` (two-mode network indices) | 100 + 50 nodes: 0.4 s; 300 + 150 nodes: 2.4 s | 1,000 + 500 nodes: 25 s | 5,000 + 2,500 nodes: over 3 minutes; 20,000 + 10,000 nodes: refused (the two-mode limit) | A smaller network |
| Prestige and other centralities: `nwprestige`, `nwcentral` | `nwprestige` with `domain`, `proximity` or `lin`, 10,000 nodes: 2.8 s; `indrow` 1.6 s | `domain`, `proximity`, `lin`, 20,000 nodes: 12 s; 100,000 nodes did not finish in 3 minutes. `nwcentral, measure(information)`, 5,000 nodes: 7.6 s | `indrow` at 20,000 nodes (5 dense matrices, 16 GB); `eigrow` (2.4 s at 1,000) at 5,000 nodes, `nwcentral` `subgraph` at 5,000 and `information` at 10,000 nodes (estimated 5 to 7 minutes) | For the leading eigenvector of a large sparse network use `nwevcent` |
| Paths by length: `nwkcensus` (`maxlen(3)`) | 5,000 nodes: 3.7 s | 10,000 nodes: 8.2 s; 20,000 nodes: 19 s | 100,000 nodes: 3 dense matrices (240 GB) | Keep the default `maxlen(3)` |
| Several layers: `nwmultiplex` (2 layers), `nwstack` | 5,000 nodes: 0.9 to 2.7 s | | `nwmultiplex` at 10,000 nodes (16 dense matrices, 12.8 GB); `nwstack` over 12 GB at 10,000 nodes | A part of the network |
| Temporal networks (events with times): `nwtpath`, `nwtseries`, `nwplotevents` | 10,000 nodes and 100,000 events: `nwtpath` 2.0 s, `nwplotevents` 0.3 s | 20,000 nodes: `nwtpath` 6.2 s, `nwtseries` (20 windows) 2.7 s; 100,000 nodes: `nwtpath` 103 s, `nwtseries` 9.3 s | Not tried beyond 100,000 nodes | Fewer windows (`width()`, `step()`) |
| Plots: `nwplot` | Circle or grid layout, 10,000 nodes: 4.8 s (but unreadable); force-directed (`layout(kk)`), 5,000 nodes: 4.9 s | `layout(stress)`, 5,000 nodes: 9.6 s; `layout(frucht)`, 5,000 nodes: 56 s (10,000 nodes: over 3 minutes); `arcstyle(bundle)`, 1,000 nodes (about 10,000 ties): 3.6 s, 5,000 nodes: 85 s | 20,000 nodes: about 10 dense matrices (32 GB) | Plot a part (`nwsubset`, `nwego`, `nwkcore`) or export with `nwexport` |
| Other plots: `nwegoplot`, `nwplotmatrix`, `nwmovie`, `nwmoviexy` (two waves) | `nwegoplot`, 10,000 nodes: 5.5 s; `nwplotmatrix`, 1,000 nodes: 2.5 s; `nwmovie`, 1,000 nodes: 6.1 s | `nwmovie` and `nwmoviexy`, 5,000 nodes: 114 s | `nwplotmatrix` at 5,000 nodes (15 GB); `nwegoplot` over 12 GB at 20,000 nodes; `nwmovie` over 5 minutes at 10,000 and refused at 20,000 | Plot a part |
| Generate random networks: `nwrandom`, `nwring`, `nwlattice`, `nwpref`, `nwsmall` | 100,000 nodes: 0.06 to 6.6 s | `nwrandom` with `prob()`, 100,000 nodes: 115 s | | |
| `nwload`, `nwtostata`, `nwvalidvars` | | | Stata's own limits: number of variables in your Stata (`nwtostata` refused at 5,000 nodes in Stata/MP with `maxvar` 5,000; `nwload` loads only the node labels above 1,000 nodes without `force`), and the length of a macro (`nwvalidvars` at 100,000 nodes) | Do not load a large network as variables; the commands work without |

1. These two rows come from a separate run on the same computer, in Stata/MP 19.5 (8 cores), on random valued undirected networks with 3 ties drawn per node (values 1 to 9) and on the Swedish directors (5,092 + 455 nodes, 5,669 ties); medians of 3 runs.
2. Measured on its own, outside the audit (which stopped it after 60 seconds at 1,000 nodes); almost all the time is the drawing: `nwhierarchy` itself takes 0.8 s at 1,000 nodes.
3. These figures were measured with nwcommands 3.63.0 in Stata/BE 17 on a Mac (Apple silicon), not on the Linux PC of the rest of the table, on random networks with 10 ties per node. The audit itself runs `nwqap` with 5 permutations only (`regress`: 0.25 s at 1,000 nodes, 4.7 s at 5,000, 18 s and 10.6 GB at 10,000, refused at 20,000).
Not measured, because their time does not depend on the size of a network: `nwdraw` and `nwedit` (interactive),
`nwnetworkdata`, `nwwebuse` and `nwupdate` (they download), `nwversion`, `nwcoefplot` and `nwcompare` (they work on
stored estimates), and `nwegomerge` (it merges separate ego networks).

### Several processors

Seconds on the same directed random networks (10 ties per node), with `set processors` 1 and 8, Stata/MP 19.5, nwcommands 3.61.1. The results on 8 processors equal those on 1 (betweenness up to about 3e-14 relative, from the order of summation).

| Command | 5,000 nodes, 1 / 8 processors | 10,000 nodes, 1 / 8 | 20,000 nodes, 1 / 8 | Speedup at 20,000 |
|---|---|---|---|---|
| `nwbetween` | 0.99 / 0.34 | 4.8 / 0.89 | 20.7 / 4.0 | 5.2 |
| `nwcloseness` | 0.35 / 0.13 | 1.45 / 0.37 | 6.6 / 1.1 | 6.0 |
| `nwkatz` | 0.79 / 0.25 | 3.3 / 0.77 | 15.1 / 2.4 | 6.2 |
| `nwgeodesic` | 1.42 / 0.72 | 5.6 / 2.9 | 28.4 / 13.8 | 2.1 |
| `nwreach` | 1.51 / 0.80 | 6.1 / 3.0 | 24.6 / 12.0 | 2.1 |
| `nwbetween`, tie values (3 ties per node, undirected) | 3.9 / 0.64 | 17.2 / 2.4 | | 7.2 (at 10,000) |
| `nwcloseness`, tie values | 3.7 / 0.63 | 15.9 / 2.2 | | 7.1 (at 10,000) |

## Why a command is limited: three reasons

1. **The answer is a table with one cell per pair of nodes.** Distances between all pairs, reachability, similarity of
   all pairs, a QAP regression on all pairs: the result alone has n times n numbers. At 8 bytes each, 20,000
   nodes already mean 3.2 GB for *one* such matrix, and 100,000 nodes mean 80 GB. No clever programming changes
   that; only a smaller network does.
2. **The work grows with the square or the cube of the nodes.** Betweenness, closeness and the k-component and cohesion
   searches start a search from every node. Doubling the nodes makes them about four times slower (k-components:
   about six times). Spectral decomposition, CONCOR and hierarchical clustering grow with the cube: doubling the nodes
   makes them eight times slower.
3. **The number of results explodes.** Counting every maximal clique, n-clique, n-clan or k-plex produces more sets
   than there is memory for, even in modest networks. In a random network with 10 ties per node, `nwnclique` with `n(2)` and `nwkplex` with `k(2)` stop at 1,000 nodes, `nwnclan` with `n(2)` at 5,000 nodes, and `nwclique` takes 41 s at 100,000 nodes, most of it storing the matrix. Whether these commands work depends on how clustered the network is, not on its size alone.

## Notes on single commands

Every command above is in the table with measured values. Every refusal is error 484, and the option `force` runs the command anyway. `nwprestige, type(eigrow)`, `nwkcensus`, `nwsummarize, krackhardt` and `nwkatz` (`walks`, `bonpow`) estimate their run time and stop at once when it is above two minutes. For many nodes `nwplot` shrinks the sizes of nodes, ties and labels on its own (`autosize`, from 50 nodes on, for the layouts stress, arc, chord and hive; `noautosize` switches it off), and `layout(stress)` says so before it starts above 2,500 nodes.

## Compared with R's igraph

R's igraph is the usual yardstick for network software, so this section compares the two. It is based on one
benchmark run, so read it as what that run shows and no more.

**Setup.** Random directed networks of 1,000, 5,000, 20,000 and 100,000 nodes, every node drawing 10 distinct targets
(10,000 to 1,000,000 ties), the same edge list read by both programs; the undirected variant is the same list with
reciprocal pairs merged. nwcommands 3.64.2 in Stata/MP 19.5 with 8 processors, timed on 27 December 2026; R 4.6.0 with
igraph 2.3.4 (from CRAN), whose times are those of the run of 20 December 2026 on the same computer, reused because
igraph and the computer are unchanged. Linux, Intel Core i7-12700K, 128 GB. Medians of 3 repetitions up to 20,000 nodes, one run at 100,000.
At 100,000 nodes nwcommands refuses betweenness unless option `force` is given; the table shows the forced run, and
igraph's betweenness and closeness were run to the end. The computer was otherwise idle, and Stata and R never ran at
the same time. The nwcommands times include the command's own overhead and writing the result into the data set; the
igraph times are the R function call and nothing else, so the comparison favors igraph by a few milliseconds and by the
cost of writing results.

**Processors.** nwcommands computes betweenness, closeness and all-pairs distances on all the processors Stata may use
(here 8); igraph 2.3.4 computes them on one. The times below are what a user of each program gets on this computer, not
a comparison per processor. On one processor (`set processors 1`, or Stata/BE and Stata/SE) nwcommands 3.61 took the
times of the earlier run of this comparison (nwcommands 3.59.1, within 3%; not measured again for 3.64.2): betweenness 0.6 to 0.9 times igraph's time
from 1,000 nodes on, closeness 0.8 from 5,000 nodes on, all-pairs distances 1.0 to 1.3.

**Same numbers.** On the measures compared, nwcommands gives the same numbers as igraph (checked per node at all sizes,
for betweenness and closeness at all four sizes, for distances at 1,000 to 20,000 nodes):

- degree, number of components, the 16 counts of the triad census, mean distance and diameter of all-pairs geodesics:
  identical;
- betweenness (undirected and directed) and closeness: the same values up to about 1e-13 relative error; the closeness
  is igraph's normalized closeness. A directed network is analysed with the direction of its ties, as igraph does
  (option `sym` symmetrizes it first);
- PageRank (damping .85): largest difference 3e-11; local clustering: equal to 3e-9 or better; global transitivity:
  identical to 14 digits;
- coreness (k-core): `nwkcore` counts every neighbour of a node once, whether the tie is sent, received or both. This
  is igraph's `coreness()` of the network with the directions ignored (identical at all sizes); igraph's
  `coreness(mode = "all")` on the directed network counts a reciprocated tie twice and gives different values;
- eigenvector centrality: the same values up to a constant factor (correlation 1), so compare ranks or rescale;
- Louvain communities cannot be compared value for value (the method is randomized). Scored by the same modularity
  function, the partitions were of the same quality within the run-to-run variation (for example 0.1818 against 0.1830 at
  20,000 nodes, 0.1595 against 0.1603 at 100,000), on random networks that have no real community structure.

**Speed, seconds (nwcommands 3.64.2 on 8 processors / igraph 2.3.4).**

| Measure | 1,000 nodes | 5,000 nodes | 20,000 nodes | 100,000 nodes |
|---|---|---|---|---|
| Betweenness (undirected) | 0.028 / 0.084 | 0.41 / 2.62 | 5.6 / 48.1 | 512 with `force` (refused without) / 2,591 |
| Betweenness (directed) | 0.019 / 0.059 | 0.31 / 1.52 | 3.7 / 31.6 | 347 with `force` (refused without) / 1,471 |
| Closeness (undirected) | 0.023 / 0.028 | 0.21 / 0.74 | 1.8 / 14.7 | 60 / 657 |
| All-pairs geodesics (directed) | 0.038 / 0.025 | 0.79 / 0.75 | 11.6 / 14.6 | refused / not run (an 80 GB matrix) |
| Louvain communities | 0.019 / 0.018 | 0.15 / 0.17 | 0.65 / 0.61 | 6.7 / 21.4 (one run each) |
| Build the network from an edge list | 0.021 / 0.003 | 0.086 / 0.019 | 0.21 / 0.084 | 0.82 / 0.58 |
| Degree | 0.009 / under 0.001 | 0.021 / under 0.001 | 0.083 / 0.001 | 0.37 / 0.005 |
| Components | 0.013 / under 0.001 | 0.033 / 0.001 | 0.13 / 0.007 | 0.56 / 0.039 |
| Coreness (k-core) | 0.022 / under 0.001 | 0.062 / 0.001 | 0.24 / 0.004 | 1.08 / 0.038 |
| PageRank | 0.011 / 0.001 | 0.024 / 0.005 | 0.069 / 0.021 | 0.24 / 0.12 |
| Clustering | 0.013 / 0.001 | 0.022 / 0.004 | 0.077 / 0.015 | 0.35 / 0.098 |
| Eigenvector centrality | 0.012 / 0.001 | 0.024 / 0.005 | 0.075 / 0.021 | 0.42 / 0.13 |
| Triad census | 0.019 / 0.009 | 0.045 / 0.047 | 0.19 / 0.21 | 0.93 / 1.32 |

**What this shows.**

- For the measures that start a search from every node, nwcommands on 8 processors took a tenth to a third of igraph's
  time for betweenness from 1,000 nodes on, and for closeness from 5,000 nodes on (0.8 at 1,000 nodes). At 100,000 nodes
  betweenness took 8.5 minutes (undirected) and 5.8 minutes (directed) against 43 and 25 minutes for igraph, and
  closeness one minute against 11. All-pairs distances took the same time as igraph's at 5,000 nodes and 0.8 of it at
  20,000; they gain less from several processors (about 2 times on 8). At 1,000 nodes the fixed cost
  of a Stata command shows in distances (1.5).
- At 100,000 nodes nwcommands refuses betweenness without `force`, because it would take longer than two minutes. The
  forced runs needed 1.3 GB of memory for both networks and all three measures together; igraph needed 0.3 GB for each measure.
- The triad census was as fast as igraph's or faster (0.7 at 100,000 nodes), and Louvain was as fast up to 20,000 nodes
  and three times faster at 100,000.
- PageRank, clustering, eigenvector centrality and building the network were slower, by factors of 1.4 to 3.5 at
  100,000 nodes and more at small sizes, where a Stata command's fixed cost of about 10 milliseconds dominates. Their
  times are within a few percent of the previous run.
- Degree, components and coreness were slower by factors of about 14 to 80, but in absolute terms they take under a
  second at a million ties. Most of it is Stata overhead and writing results, which R's functions do not do here.
- igraph can compute distances from a sample of source nodes (0.54 s for 100 sources at 100,000 nodes in an earlier run);
  nwcommands has no such option.

**What we claim, and what we do not.** We claim that the commands above give the same results as igraph on these
measures (with the conventions noted for coreness and eigenvector centrality), and that in this benchmark, on 8
processors, nwcommands was faster than igraph for betweenness and closeness, as fast or faster for the triad census and
Louvain, and about as fast for all-pairs distances. We do not claim that nwcommands is as fast as R in general: it was
slower on the linear-time measures, as the table shows. Not tested: weighted networks, undirected networks for most
measures, other computers (this run is one Linux PC), Windows and macOS in this version, Stata/BE and /SE (one-processor
times are from the previous run), R packages that use several cores, other software (NetworkX, graph-tool and so on)
and anything beyond the measures listed.

## What the refusal means

A refusal looks like this: the command says what it would have to hold in memory or how long it would run, gives an
alternative, and stops with error **r(484)**, usually in a fraction of a second. Nothing has been changed.

Many of these commands have an option **`force`** that runs the command anyway. Use it with care. For the commands with
a time guard (`nwbetween`, `nwcloseness`, `nwkatz`, `nwkcomponents`, `nwcohesion`), `force` means waiting for
minutes, or hours (and `nwcohesion` needed 2.3 GB at 20,000 nodes, so far more at 100,000). For the commands with a memory guard, **`force` can exhaust your computer's
memory**: Stata may be killed by the operating system and everything unsaved in the session is lost. Save your work first,
and do not use `force` on a computer you share.

## What to do when a command is refused

- **Work on a sample or on a part.** `nwsubset`, `nwego`, `nwkeepnodes` and `nwdropnodes` cut a large network down (at
  100,000 nodes in under a second to 3 seconds; `nwego` 13 s), and often the largest component is what you want to measure anyway (`nwcomponents`
  finds it).
- **Use a cheaper measure for the same idea.** Degree, PageRank, components and k-cores are linear in the number of ties
  and finish within seconds at 100,000 nodes.
- **For subgroups, count first.** `countonly` counts the sets without storing them; `maxcliques()` and `maxtime()` set
  your own stopping point. In a random network of 5,000 nodes, maximal 2-plexes can be counted in 2 seconds, but the
  matrix of the sets cannot be built.
- **Keep ties as a list, not as a table.** `nwtoedge, compress` lists only the existing ties; the dense forms (one row
  per pair of nodes) do not work above about 7,000 nodes.
- **Two-mode networks:** the whole network is stored as one matrix over both modes, so the limit is on the number of
  nodes of both modes together (20,000). For larger data, project onto one mode before importing.

## What was tested, and what was not

- **Networks:** random directed networks with about 10 ties per node (undirected ones: 10 ties drawn per node;
  two-mode: N and N/2 nodes). No real networks of this size.
- **Procedure:** each command was run on networks of 1,000, 5,000, 10,000, 20,000 and 100,000 nodes with a limit of
  60 seconds at 1,000 nodes and 180 to 300 seconds above, and a memory cap of 12 GB, in Stata/MP 19.5 on one Linux PC
  with nwcommands 3.64.2 (see the setup at the top). Results were compared with the known structure of the generated
  network where that was possible; no wrong result was found.
- **Not measured:** networks above 100,000 nodes; commands marked "not tried"; denser networks than 10 ties per node;
  Stata/BE and /SE (apart from the `nwqap` row, note 3); Windows and macOS; real networks. Where this page
  gives an estimated time (for example, 43 minutes for `nwkcomponents` at 100,000 nodes), it is the command's own estimate
  from smaller runs, not a measurement.
- **Small timings are noisy.** Differences of a few seconds between neighboring sizes should not be read as a trend (some
  1,000-node runs were slower than the same command at 5,000 nodes).

The limits of each command are also in its help file, and `help nwintro` has the same numbers in the section on
network size.

## The model packages

The model packages have their own limits, which depend on the number of nodes, waves and effects and not only
on size. They are not covered here; see [nwsaom](../../nwsaom/), [nwergm](../../nwergm/),
[nwdynam](../../nwdynam/), [nwrem](../../nwrem/), [nwalaam](../../nwalaam/), [nwsbm](../../nwsbm/) and
[nwlsm](../../nwlsm/) for what each says about size.
