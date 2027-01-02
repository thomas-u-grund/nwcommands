---
title: "What's new"
nav_order: 0.1
description: "The new features of nwcommands and its model packages, newest first: what each does, the command to use it and the R package it follows."
permalink: /whats-new/
parent: "Help and about"
---

# What's new
{: .no_toc }

The features added in the last releases, grouped by what you can do with them. Each entry names the command and what it follows: an R package or a Python library whose results it matches, or the publication that defines the method. Every release, with the fixes and the results that change, is on the [Release notes](../releases/) page. To see which version you have and whether there is a newer one, type `nwupdate` in Stata ([help page](../reference/nwupdate)).

Last updated 2 January 2027 (nwcommands 3.68, 3.67, 3.66, 3.65, 3.64, 3.63, 3.62, 3.61 and 3.60; nwcommands 3.58; nwcommands 3.57, 3.56 and 3.55; nwsaom 1.16 and 1.15; nwergm 1.22, nwdynam 1.14 and nwalaam 1.6; nwcommands 3.54.0; nwsaom 1.13.0 on 10 December and 1.13.1 and 1.14.0 on 11 December; new teaching slides with In class activities, nwcommands 3.53.2; redone teaching slides on 15 December; nwcommands 3.53 and nwergm 1.21, nwlsm 1.3, nwsaom 1.12, nwdynam 1.13 and nwsbm 1.4 on 9 December; nwcommands 3.52.5 and nwrem 1.9.0 on 8 December; the other model packages as released on 6 and 7 December).

## New in the core, version 3.68 (2 January 2027)

| Command | What it does | Follows |
|---|---|---|
| [`nwtseries`](../reference/nwtseries) with `stats(stable formed dissolved jaccard persistence)` | **Change from one window to the next**: ties kept, formed and dissolved | [`nwturnover`](../reference/nwturnover) |
| [`nwtseries`](../reference/nwtseries) with `stats(reciprocity transitivity avgpath)` and `nstats(evcent pagerank clustering constraint jaccard)` | **More statistics of a network over time**, for the network and for each node | the commands of the same name |
| [`nwtseries`](../reference/nwtseries) with `cumulative` | **Growing windows**: everything observed up to each point in time | |

## New in the core, version 3.67 (2 January 2027)

| Command | What it does | Follows |
|---|---|---|
| [`nwplot`](../reference/nwplot) with `layout(star)`, `shell`, `spiral`, `random`, `spectral` | **Five more layouts** | NetworkX |
| [`nwplot`](../reference/nwplot) with `tievalue` | **Tie values written on the lines** | NetworkX |
| [`nwreach`](../reference/nwreach) with `generate()` | **Ancestors and descendants**: how many nodes can reach a node, and how many it can reach | NetworkX |
| [`nwevcent`](../reference/nwevcent), [`nwkatz`](../reference/nwkatz), [`nwpagerank`](../reference/nwpagerank), [`nwhits`](../reference/nwhits), [`nwprestige`](../reference/nwprestige), [`nwpncent`](../reference/nwpncent) with a list of networks | **Several networks in one call**, one variable for each | as `nwdegree` does |
| `r(varnames)`, `r(nodestats)` of node commands | **Stored results you can reuse**: the variables a call created and their N, mean, sd, min and max | Stata's stored results |

A network command also tells you now when it adds rows for the nodes to your own data.

## New in the core, version 3.66 (30 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwdegree`](../reference/nwdegree), [`nwcloseness`](../reference/nwcloseness), [`nwbetween`](../reference/nwbetween) with `group()` | **Centrality of groups**: how central a set of nodes is as a whole | Everett and Borgatti (1999) |
| [`nwsummarize`](../reference/nwsummarize) with `efficiency`, `smallworld` | **Efficiency and small-world coefficients** sigma and omega | Latora and Marchiori (2001); Humphries and Gurney (2008); Telesford et al. (2011) |
| [`nwassortativity`](../reference/nwassortativity) with `richclub` | **Rich-club coefficient**: are the hubs tied among themselves | NetworkX |
| [`nwcommunity`](../reference/nwcommunity) with `algorithm(girvannewman)`, `algorithm(kclique)` | **Two more ways to find communities**, one of them with overlapping communities | NetworkX |
| [`nwsimindex`](../reference/nwsimindex) with `test()` or `holdout()` | **How well a score predicts ties**: AUC, precision and recall; also resource allocation and preferential attachment scores | NetworkX |
| [`nwcentral`](../reference/nwcentral) with `measure(currentflow)`, `voterank`, `trophic` | **Current-flow betweenness, VoteRank and trophic levels** | NetworkX |
| [`nwkcore`](../reference/nwkcore) with `truss()`, `onion()` | **k-truss and onion layers** of the core of a network | NetworkX |
| [`nwgeodesic`](../reference/nwgeodesic) with `resistance`, [`nwrandomwalk`](../reference/nwrandomwalk) with `kemeny` | **Resistance distances, Wiener index and Kemeny constant** | NetworkX |
| [`nwrandom`](../reference/nwrandom) with `blocks()`, `lfr` | **Random networks with communities** of known membership: planted partition, block model and LFR benchmark networks | Holland, Laskey and Leinhardt (1983); Lancichinetti, Fortunato and Radicchi (2008) |

## New in the core, version 3.65 (29 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwbackbone`](../reference/nwbackbone) with `method(noisecorrected)`, `polya`, `gloss`, `ecm` | **More significance tests for the ties of a valued network**: noise-corrected, Polya urn, GloSS and enhanced configuration model filters | Coscia and Neffke (2017); Marcaccioli and Livan (2019); Radicchi, Ramasco and Fortunato (2011); Gemmetto, Cardillo and Garlaschelli (2017) |
| [`nwbackbone`](../reference/nwbackbone) with `method(mst)`, `strongest`, `metric`, `ultrametric`, `salience`, `doublystochastic`, `hbackbone` | **Backbones by a rule**: maximum spanning tree, strongest ties of each node, distance backbones, high salience skeleton, doubly stochastic filter, h-backbone | Simas, Correia and Rocha (2021); Grady, Thiemann and Brockmann (2012); Slater (2009); Zhang, Stanley and Ye (2018) |

## New in the core, version 3.64 (26 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwtseries`](../reference/nwtseries) | **Much faster component statistics** per time window for large networks (100,000 nodes, 20 windows: 11 seconds instead of 20 minutes) | networkDynamic, sna |
| [`nwplot`](../reference/nwplot) with `arcstyle(bundle)` | **Bundled plots with many ties are faster** (a quarter to a half less time; the faster drawing not in Stata 18) | edgebundle |
| [`nw2level`](../reference/nw2level) | **Faster for larger networks** (1,000 by 500 nodes: 23 seconds instead of 59) | `bipartite::networklevel` |
| [`nwcomponents`](../reference/nwcomponents) with `countonly` | **Number of components and size of the largest only**, without the matrix of sizes | |

## New in the core, version 3.63 (26 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwqap`](../reference/nwqap) | **Much faster QAP regression**: 500 permutations of `logit` with a binary predictor on 3,000 nodes take about 10 seconds instead of 16 minutes; also `regress` and `qapspp`. Same results from the same seed | `sna::netlm`, `netlogit` |
| [`nw2level`](../reference/nw2level) | **About 9 times faster** | `bipartite::networklevel` |

## New in the core, version 3.62 (23 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwglobe`](../reference/nwglobe) | **A network on a globe**: nodes with a latitude and a longitude, ties as arcs, drawn as a web page you turn with the mouse; `video()` writes an MP4 for social media | none |
| `nwwebuse airlines` | **New example network**: 700 airports and 12,174 routes (OpenFlights, 2014), made for `nwglobe` | none |

## New in the core, version 3.61 (21 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwcollapse`](../reference/nwcollapse) with `by()` | **Merge nodes into groups on large networks**: sum, mean, max, min and count of the ties between groups come from the existing ties (5,000 nodes: 1.2 s instead of 39 s; no limit of 7,071 nodes) | none |
| [`nwhomophily`](../reference/nwhomophily) | **Seven times faster** at 5,000 nodes (82 s became 12 s), the same network for the same seed | none |

## New in the core, version 3.60 (20 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwbetween`](../reference/nwbetween), [`nwcloseness`](../reference/nwcloseness), [`nwkatz`](../reference/nwkatz), [`nwgeodesic`](../reference/nwgeodesic), [`nwreach`](../reference/nwreach) | **Several processors**: the compiled searches use as many threads as Stata may use (Stata/MP), identical results (betweenness to about 1e-14) | `igraph::betweenness`, `igraph::closeness`, `igraph::distances` |
| [`nwrandomwalk`](../reference/nwrandomwalk) | **Directed networks above 2,000 nodes** are solved on the stored ties, with no matrix of the size of the network: 100,000 nodes in about 5 seconds | `igraph::random_walk` |
| [`nwrandom`](../reference/nwrandom) with `density()`, [`nwcug`](../reference/nwcug) | **Fast between 2,001 and 5,000 nodes** (11 s became 0.06 s; the same seed gives a different network in this range) | none |

## New in the core, version 3.58 (16 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwedit`](../reference/nwedit) | **Change a network in a window**: it is shown as `nwplot` draws it; add or delete people and ties and send it back | none |
| [`nwegomerge`](../reference/nwegomerge) | **Merge ego networks** into one network: the same person in several networks becomes one node | none |
| [`nwknotly`](../tutorials/25-collecting-networks/) (companion package, part of [knotly](https://thomas-u-grund.github.io/knotly/)) | **Collect a network in the room**: people answer on their phones, the network grows on your screen and arrives in Stata | none |

## New teaching slides (15 December 2026, nwcommands 3.57)

| What | What it does |
|---|---|
| [Teaching slides](../book/teaching/outlines/) | **New, plainer layout**: all 31 decks were redone with one topic per slide, the output or picture first and a few sentences beside it; longer explanations are in the speaker notes. Section slides carry the colour of their package. New slides show [`nwdraw`](../reference/nwdraw). PowerPoint files and PDFs are on the [teaching page](../teaching/). |

## New in the core, version 3.57 (15 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwdraw`](../reference/nwdraw) | **Draw a network on screen** and send it to Stata: add people and ties with the mouse, give ties kinds and colours, draw an interview network map with rings and sectors, save a JPEG or EPS picture | none; reads and writes ordinary nwcommands networks |

## New in the core, version 3.56 (13 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwdegree`](../reference/nwdegree) with `centralization()` | **Degree centralization of valued networks**: from the tie values (default) or from the numbers of ties | `sna::centralization`, `igraph::centr_degree` |

## New in the core, version 3.55 (12 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwplot`](../reference/nwplot) with `bordercolor()` and `borderwidth()` | **Node borders**: a ring around every node whose colour shows a category and whose width shows a number, so that a plot can show two more variables ([tutorial 6](../tutorials/06-visualization/)). | |
| [`nwplot`](../reference/nwplot) with `edgeopacity()` | **Semi-transparent ties** for dense networks ([tutorial 6](../tutorials/06-visualization/)). | |

## New in the core, version 3.54 (11 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwcomponents`](../reference/nwcomponents) | **Articulation points**: `cutpoints(name)` stores a 0/1 variable and the number of biconnected components in `r(biconnected)`. | igraph `articulation_points()`, `biconnected_components()` |
| [`nwbetween`](../reference/nwbetween) | **Edge betweenness** as a network (`edge(name)`), a limit on the path length (`cutoff(#)`), and `type(stress)` and `type(load)` in the compiled plugin (10,000 nodes in seconds). | igraph `edge_betweenness()`, `betweenness(cutoff=)`; sna `stresscent`, `loadcent` |
| [`nwcommunity`](../reference/nwcommunity) | **Compare two partitions** held in variables: `compare(var1 var2)` gives the adjusted Rand index, Rand index, normalized mutual information, variation of information and split-join distance. | igraph `compare()` |
| [`nwcloseness`](../reference/nwcloseness) | `reverse` and `cutoff(#)` for closeness too; Freeman's closeness centralization in `r(cl_central)`; `harmonic` on the compiled plugin. [`nwevcent`](../reference/nwevcent) stores `r(ev_central)`. | igraph `closeness(mode, cutoff)`, `centr_clo`, `centr_eigen` |
| [`nwkcore`](../reference/nwkcore) | **In-cores and out-cores** of a directed network: `mode(all\|in\|out)`. | igraph `coreness(mode=)` |
| [`nwpagerank`](../reference/nwpagerank) | **Personalised PageRank**: `personalized(varname)` sets where the surfer jumps. | igraph `page_rank(personalized=)` |
| [`nwhits`](../reference/nwhits), [`nwpncent`](../reference/nwpncent), [`nwprestige`](../reference/nwprestige), [`nwbridges`](../reference/nwbridges) | **Much faster on large networks**: 10,000 nodes in a few seconds instead of minutes (`nwhits` and `nwpncent` have no size limit from dense matrices any more); results unchanged. | igraph `hits_scores`; sna `prestige` |
| [`nwcorrelate`](../reference/nwcorrelate), [`nwsimilar`](../reference/nwsimilar) | **Result change**: a missing correlation, as R's `cor()` gives, where the tie vector of one node (without the pair's two cells) is constant; before, such a pair got -1, +1 or 0. | R `cor()` |

## New teaching slides (10 December 2026, nwcommands 3.53.2)

| What | What it does |
|---|---|
| [Teaching slides](../book/teaching/outlines/) | **New look and In class slides**: the 31 decks carry the colours and logo of the package each slide is about, with a footer band. Most decks have *In class* slides with a QR code to the matching [Try it first](../play/) exercise and a question to discuss in pairs. Versions and outputs on the slides are up to date, and the code panels run in sequence. PowerPoint files and PDFs are on the [teaching page](../teaching/). |

## New in the core, version 3.53 (9 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwplot`](../reference/nwplot) | **Large networks plot much faster**: the interactive view (`interactive`) builds its page about 40 times faster (10,000 ties: 86 s to 1.9 s), static plots of large networks (more than 4,000 tie rows) draw 2 to 4 times faster. New option `nofast` draws as before. | |

## New in the core, version 3.52 (8 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwtseries`](../reference/nwtseries) | **Statistics of a temporal network in time windows**: moving or consecutive windows; ties, density, degree, centralization, components, communities and modularity per window, one row per window. With `nodes` a node-level series in long format (degree, closeness, harmonic, betweenness, component), one row per node and window. See [tutorial 24](../tutorials/24-events-time-windows/). | networkDynamic (`network.extract`), sna |
| [`nwattime`](../reference/nwattime) with `from()` and `to()` | **Windows of a temporal network**: events and intervals in a window, with `rule(any\|all)` and `aggregate()` for the value of a tie. `nwattime, at()` is unchanged. | networkDynamic (`network.extract`) |
| Registry | **Faster work with many stored networks**: `nwset, mat()` and `nwrandom, ntimes()` are several times faster at 1,000 stored networks; Mata functions for programmers register many networks in one call. Results are unchanged. | |

## New in the core, version 3.51 (8 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwplotevents`](../reference/nwplotevents) | **Timeline of relational events**: actors as rows, each event a vertical line from the sender to the receiver at its time; `arc` gives an arc diagram. Windows (`from()`, `to()`), the most active actors (`top()`), colour by event type, undirected and two-mode events. Use it to inspect an event log before fitting `nwrem` or `nwdynam`. | |
| [`nw2level`](../reference/nw2level) | **Network-level indices of a two-mode network read as a web**: connectance, NODF, H2', interaction evenness, robustness, niche overlap, generality and vulnerability and more, for the whole web and for each level. | bipartite (`networklevel`) |
| [`nwplot`](../reference/nwplot) with `selfloops` and `layers()` | **Self-loops and layers**: ties of a node to itself as small loops; ties of further networks (layers of a multiplex network) on the layout of the first, each layer in its own colour and curved apart. Without the options every picture is unchanged. | |
| [`nwplot`](../reference/nwplot) with `layout(frucht)` and `layout(stress)` | **Faster layouts** in compiled code: 1,000 nodes in 2.5 seconds (`frucht`) and 1.7 seconds (`stress`), 3,000 nodes with `stress` in 6 seconds instead of about a minute. | |

## New in the core, version 3.50 (8 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwcollapse`](../reference/nwcollapse) with `label()` | **Name the merged nodes by a node variable**: `nwcollapse (sum), by(state) label(state)` gives every merged node the state as its label instead of a name made from its first member. [Tutorial 6](../tutorials/06-visualization/) uses it to build the flows network of its ribbon diagram with plain Stata commands. | |

## New in the core, version 3.49 (7 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwplot`](../reference/nwplot) with `layout(chord, ribbons)` | **Ribbon diagram of flows**: nodes are segments as wide as their total flow, ties are tapered ribbons as wide as the tie value, with groups (`group()`), ribbons coloured by origin, target or group, direction by offset or arrowheads, an outer track of out- and in-flow, `minflow()` to thin out a large table and radial labels. Without `ribbons` every picture is unchanged. | circlize (`chordDiagram`), migest (`mig_chord`) |
| [`nwplotmatrix`](../reference/nwplotmatrix) with `blockcolor()` | **Block-coloured sociomatrix**: the cells coloured by the blocks of a node variable, the intensity growing with the tie value, cells between blocks in grey. Colours of `nwplot` can now be written as RGB numbers (`102,194,165`). | |

[Tutorial 6](../tutorials/06-visualization/) shows both pictures step by step.

<div class="home-figs">
  <figure>
    <a href="{{ '/reference/nwplot' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_ribbons.png' | relative_url }}" alt="Ribbon diagram of a small table of flows between six places in three groups"></a>
    <figcaption><code>layout(chord, ribbons)</code>: flows between six places</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwplotmatrix' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_blocks.png' | relative_url }}" alt="Network of the monks of Sampson next to the sociomatrix in the colours of the three factions"></a>
    <figcaption><code>nwplotmatrix, blockcolor()</code>: monks of Sampson, three factions</figcaption>
  </figure>
</div>

## New in the core, version 3.48 (7 December 2026)

| Command | What it does | Follows |
|---|---|---|
| [`nwtpath`](../reference/nwtpath) | Temporal networks (event, snapshot or interval): **time-respecting paths**, forward and backward reachable sets, temporal closeness and betweenness, the earliest path from a node, and tie durations and spells. Fast, in the native plugin. | tsna, networkDynamic |
| [`nwmultiplex`](../reference/nwmultiplex) | **Multilayer networks**: layer overlap and Jaccard index, multiplex degree and participation, exclusive neighbours, layer correlation, and the aggregated network. | multinet |
| [`nwplot`](../reference/nwplot) with `layout(stress)`, `arc`, `chord`, `hive` | **Four new layouts**: stress majorization (`packing(square)` places the components of a network that is not connected in a square), arc diagram, chord diagram and hive plot, with outside labels and axis names. Above 50 nodes the sizes shrink on their own (`autosize`). `arcstyle(bundle)` bundles the ties, in a native kernel: 5,000 ties take about 2 seconds, 21,000 ties about 30 seconds. | graphlayouts, ggraph, edgebundle |
| Import, export and centrality commands | **Edge-case testing**: GraphML, GEXF, DOT and VNA files, `nwdiffuse` SIR/SIS, `nwprestige`, `nwsummarize, krackhardt`, `nwmultiplex` and `nwtpath` were tested against independent references; errors are fixed, `nwdiffuse` SIR/SIS and `nwprestige` are much faster, and a few results change (see the [release notes](../releases/#nwcommands-3-48-0)). | igraph, sna, tsna, multinet |

<div class="home-figs">
  <figure>
    <a href="{{ '/reference/nwplot' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_stress.svg' | relative_url }}" alt="Stress layout of the marriage ties among 16 Florentine families, node size by wealth"></a>
    <figcaption><code>layout(stress)</code>: Florentine families, size by wealth</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwplot' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_arc.svg' | relative_url }}" alt="Arc diagram of the Florentine marriage network, families sorted by wealth"></a>
    <figcaption><code>layout(arc)</code>: families sorted by wealth</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwplot' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_chord.svg' | relative_url }}" alt="Chord layout of the Florentine marriage network"></a>
    <figcaption><code>layout(chord)</code></figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwplot' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_hive.svg' | relative_url }}" alt="Hive plot of the Florentine marriage network with one axis per wealth group"></a>
    <figcaption><code>layout(hive, axes(wg))</code>: one axis per wealth group</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwplot' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_bundle.png' | relative_url }}" alt="Chord layout of the karate club network with bundled ties"></a>
    <figcaption><code>arcstyle(bundle)</code>: edge bundling, karate club</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwtpath' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_tpath.svg' | relative_url }}" alt="Scatter plot of temporal closeness against the number of colleagues emailed"></a>
    <figcaption><code>nwtpath</code>: temporal closeness in an email network</figcaption>
  </figure>
  <figure>
    <a href="{{ '/reference/nwdiffuse' | relative_url }}"><img src="{{ '/assets/images/whats-new/wn_sir.svg' | relative_url }}" alt="Mean epidemic curve with percentile band of 200 SIR runs on the karate club network"></a>
    <figcaption><code>nwdiffuse simulate, model(sir)</code>: 200 runs with a percentile band</figcaption>
  </figure>
</div>

## New in the model packages, December 2026

| Package | What is new | Follows |
|---|---|---|
| [nwergm](../nwergm/) 1.22 | **Terms given more than once**, each with its own variables and suboptions (`nodematch(gender, diff) nodematch(office)`, `nodecov(age) nodecov(seniority)`), and several decays in one term (`gwesp(.3 .8)`). Estimates equal ergm 4.12.0. | ergm |
| [nwdynam](../nwdynam/) 1.14 | **Several variables in one covariate option**: `same()`, `diff()`, `sim()`, `alter()`, `ego()` and `tertius()` take a list, one effect and one coefficient per variable (`alter(gender status)`). Agrees with goldfish 1.6.12. | goldfish |
| [nwalaam](../nwalaam/) 1.6 | **Lists in every covariate term of `effects()`**: `ego(a b)` equals `ego(a) ego(b)`; also for setting networks and distance matrices. | ALAAMEE |
| [nwergm](../nwergm/) 1.21 | **Two-mode layers** in `nwergm multi, layers` (`b1dspL`, `b2dspL`, `gwb1dspL`, `gwb2dspL`): all 15 terms of ergm.multi, equal to ergm.multi 0.3.0. Two terms for two-mode networks with two kinds of affiliations (`structural(tpstarcov(...))`, `structural(tpcoloc(...))`; not in R) and **degree-preserving constraints with bounds** (`degrees + bd(...)`, `b1degrees + b2degrees + bd(...)`) on two-mode networks. 161 of the 171 documented terms of ergm, ergm.multi, tergm and ergm.count. | ergm.multi, ergm |
| [nwergm](../nwergm/) 1.18 | **Valued ERGMs** for counts and other tie values (`nwergm valued`), with a fast native sampler and parallel chains. **Temporal ERGMs**: `nwergm stergm` (separable) and `nwergm temporal` (pooled, with bootstrap). **Samples of networks and multilayer networks** (`nwergm multi`) and **exact likelihood for small networks** (`nwergm ergmito`). | ergm.count, tergm, btergm, ergm.multi, ergmito |
| [nwsaom](../nwsaom/) 1.16 | **Several groups, two-mode networks, structural zeros and ones and `nwsaom multinet` combined**: `groups()` with changing dyadic covariates, with structural zeros and ones and with a two-mode network; `ml` and `nwsaom bayes` with structural zeros and ones; in `nwsaom multinet` missing ties and composition change with two-mode and non-directed members, `estat gof` and `estat simulate` with a two-mode network, and a behavior of the events of a two-mode network | RSiena |
| [nwsaom](../nwsaom/) 1.15 | **Covariate effects on every behavior of a model with several behaviors**: `from:var`, `avxalt:var`, `avsamexalt:var`, `totxalt:var`, `totsamexalt:var` in the effect list of each behavior (`behavior(a1 a2 a3 : linear avalt from:sex | s1 s2 s3 : linear avalt from:sex avxalt:age)`), and 16 instead of 8 covariates. Agrees with RSiena 1.6.14. | RSiena |
| [nwsaom](../nwsaom/) 1.14 | **The generalized method of moments with changing covariates** (`gmm(egox:name simx:name)` with `tvcov()`, also with `groups()`, a behavior and composition change); **`ml` and `nwsaom bayes` with `groups()` and a behavior**; **missing ties in two-mode networks** and in `nwsaom multinet`, and **composition change in `nwsaom multinet`**; **a behavior of the events** of a two-mode network. 1,163 of the 1,201 effects of RSiena 1.6.6. | RSiena `siena07` (`gmm`, `maxlike`), `sienaCompositionChange()`, `sienaDependent(nodeSet = )` |
| [nwsaom](../nwsaom/) 1.13 | **`rmoptions()`**: the algorithm controls of `sienaAlgorithmCreate()` for the Method of Moments (`nsub()`, `n2start()`, `reduceg()`, `truncation()`, `doubleaveraging()`, `diagonalize()`, `standardizevar()`), also in `nwsaom multinet`. Defaults as before. | RSiena |
| [nwsaom](../nwsaom/) 1.12 | **Relational history effects** (`history`, `historygwesp()`, `historydecay()`, `historystatic`, `historybuild()`, `historysimweight()`), the **generalized method of moments for non-directed and two-mode networks** in `nwsaom multinet`, and for a non-directed network with a behavior, and **a continuous behavior** with 36 more network effects, interactions of effects and the Wiener parameter (`zeffects(wiener)`). 1,159 of the 1,201 effects of RSiena 1.6.6. **Results that change:** unconditional estimation with structural codes 10 and 11 in which some actors cannot act, and `estat gof`, `simulate` and `mems` after a fit with a changing covariate. | RSiena |
| [nwsaom](../nwsaom/) 1.11 | **Missing data, two-mode networks and several groups** in maximum likelihood and Bayesian estimation; the generalized method of moments with missing data, groups and non-directed networks; a two-mode network estimated together with a one-mode network and a behavior (`nwsaom multinet`); a continuous behavior variable. RSiena's defaults for the simulation of one-directional periods now apply. | RSiena, multiSiena |
| [nwrem](../nwrem/) 1.9 | **The statistics and estimators of remstats and remstimate**: memory and scaling, time-varying covariates, typed and undirected events, the actor-oriented model, **Bayesian estimation**, `estat residuals` and `estat simulate`. **Case-control sampling** (`sampnum()`) follows dream (unweighted controls, conditional likelihood of the sampled set) and is much faster with the two-path effects. | relevent, remstats, remstimate, dream |
| [nwdynam](../nwdynam/) 1.13 | **All 32 combinations of effect and sub-model of goldfish's DyNAMi model** in `nwdynami` (new `dyadXdiff`, `dyadXego`, `sizeXdiff`, `sizeXego`; `dyad` and `inertia` in the rate sub-model), effect names in any case, `transform(square)` and `transform(cube)`. Agrees with goldfish 1.6.12 on its RFID data. **Results that change:** rate models of `nwdynami` with `window()` split the interval between events at every window expiry, as goldfish does. | goldfish |
| [nwdynam](../nwdynam/) 1.12 | **Interaction groups, pooled sequences, simulation and preparation commands** (`nwdynami`, `nwdynampool`, `nwdynamprep`, `nwdynamsim`, `nwdynamisim`), recency and decayed-count effects, and `estat gof`, `estat residuals` and `estat simulate`. | goldfish |
| [nwalaam](../nwalaam/) 1.5 | **Exact estimation** for up to 24 actors, **Bayesian estimation**, `predict`, `estat ic` and several outcomes in one model (`nwalaam multi`). | ALAAMEE, cusna |
| [nwlsm](../nwlsm/) 1.1 | **Additive and multiplicative effects models** (`nwame`) with a Poisson family for counts, the **influence model for several networks** (`nwlsmhier`), maximum likelihood fits, two-mode networks, node covariate effects and cross-validation. | amen, latentnet |
| [nwlsm](../nwlsm/) 1.3 | **All 32 dyad-independent covariate terms of ergm and all 14 model terms of latentnet**: `mm()`, `asymmetric`, `dyadcov()` for directed networks, `density` and `meandeg`, `fixsender`, `fixreceiver`, `fixsociality`, the two-mode terms (`b1cov()`, `b2cov()`, `b1factor()`, `b2factor()`, `b1nodematch()`, `b2nodematch()`, `b1sociality`, `b2sociality`, and the node terms for two-mode networks) and **self-loop dyads** (`loops`, `loopcov()`, `loopfactor()`, `loopdyads`). | latentnet, ergm |
| [nwlsm](../nwlsm/) 1.2 | **Covariate terms of ergm** (`nodefactor()`, `nodemix()`, `absdiffcat()`, `diff()`, `smalldiff()`, `attrcov()`, `dyadcov()`, `hamming()` and more; 17 of the 32 dyad-independent terms), **squared Euclidean distance** (`euclidean2`), **cluster hyperparameters** and up to 12 clusters, and **prior mean and variance** of single coefficients (`priormean()`, `priorvar()`). 11 of the 14 model terms of latentnet 2.12.0. **Results that change:** with `clusters()`, `zvar()` and `zdf()` now act (before they were ignored). | latentnet, ergm |
| [nwsbm](../nwsbm/) 1.4 | **Node covariates of the block memberships** (`nodecovariates()`, `nodecovariates2()`, `noconstant`), **multipartite block models** (`nwsbm net1 net2 ..., groups(...)`) and **two-mode layers** in multiplex and dependent fits. ICL, memberships and parameters equal `sbm` at fixed numbers of blocks. | sbm |
| [nwsbm](../nwsbm/) 1.3 | **Dependent multiplex layers** (`dependent`: two Bernoulli layers, or any number of Gaussian layers with a covariance matrix of the layers), **block-specific Gaussian variances** in multiplex fits (`blockvar`) and **one common variance** for all layers (`commonvar`). Block models now cover 24 of the 28 model configurations of sbm 1.0.0. **Results that change:** a multiplex fit leaves the diagonal out of the data unless `selfloops` is given (as the help says; before, it was counted as observed zeros), and Gaussian multiplex layers with negative block means are no longer clamped. | sbm, blockmodels |
| [nwsbm](../nwsbm/) 1.2 | **Multiplex, dynamic and zero-inflated block models**, degree correction with covariates, exact ICL, and `estat fitted`, `simulate`, `gof` and `bootstrap` after almost every fit. | sbm, blockmodels, greed |

## New in the core, December 2026

| Command | What it does | Follows |
|---|---|---|
| [`nwupdate`](../reference/nwupdate) | Tells you which installed packages have a newer release and installs them (`nwupdate, install`). Under Utilities in the menu. | |
| [`nwfromego`](../reference/nwfromego) | Builds a network from the tables of an egocentric survey (egos, alters, alter-alter ties), so that `nwego`, `nwegocomp`, `nwegosim` and `nwburt` give ego-level statistics. | egor |
| `nwdiffuse simulate` with `sir` and `sis` | Epidemics with recovery on a network, with replications, a percentile band and a plot of the epidemic curve. | EpiModel, netdiffuseR |
| [`nwcentral`](../reference/nwcentral), [`nwprestige`](../reference/nwprestige), [`nwkcensus`](../reference/nwkcensus) | Information and subgraph centrality, influence-domain and proximity prestige, counts of paths and cycles of each length. Also harmonic closeness (`nwcloseness, harmonic`), stress and load betweenness (`nwbetween, type()`), Bonacich power (`nwkatz, bonpow`), Krackhardt's hierarchy measures (`nwsummarize, krackhardt`) and segregation indices (`nwmixing, index()`). | igraph, sna, netseg |
| `nwexport` and `nwimport` | **GraphML, GEXF, DOT and VNA** files, for Gephi, NetDraw and R. | igraph, rgexf, xucinet |
| [`nwegocomp`](../reference/nwegocomp), `nwegosim`, `nwegotie`, `nwegorecip` | How alike a node and its alters are, and the tie composition and reciprocity of each node. | xucinet |
| [`nwpncent`](../reference/nwpncent), [`nwhits`](../reference/nwhits), `nwmds`, `nwca` | PN centrality of signed networks, hubs and authorities, multidimensional scaling and correspondence analysis of a network. | xucinet |

`nwupdate` comes with nwcommands 3.47.0. If your installation is older and `nwupdate` is not found, update once with `nwinstall, all` (see [Install](../nwcommands/install/)) and restart Stata. From then on `nwupdate` tells you when a new release is out.

The numbers of every new measure were checked against the R package named in the last column.

## Earlier

The [Release notes](../releases/) page lists everything before December 2026. The [tutorials](../tutorials/) and the [videos](../videos/) are updated for the larger changes.
