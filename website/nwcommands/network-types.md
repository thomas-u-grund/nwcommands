---
title: "Network types"
parent: "nwcommands (core)"
nav_order: 1
description: "Which network types each core command supports: binary, valued, two-mode, directed. One row per command."
permalink: /nwcommands/network-types/
---

# Which network types each command supports
{: .no_toc }

Every network carries a *valued* flag, a *two-mode* flag and a *directed* flag, and the commands treat them differently. This page lists all 162 commands of the core with what each does on a binary, a valued, a two-mode and a directed network, and how it is computed (compiled plug-in or Mata). Each command's help file says the same in its section "Supported network types". The rules are explained on the pages on [valued networks](/nwcommands/valued-networks/) and [two-mode networks](/nwcommands/two-mode/).

1. TOC
{:toc}

## A command never changes the type of your network by itself

A directed network stays directed, a valued network stays valued and a two-mode network stays two-mode. A command reads the network as it is: a directed network is analysed with the direction of its ties, a valued network with the tie values where the measure has a weighted form, a two-mode network with its two modes. A conversion happens only when you ask for it with an option, and every command prints one line that says how the network was read, for example `(directed network: shortest paths follow the direction of the ties)`, `(directed network symmetrized: the larger of the two directions of a tie)`, `(undirected network)` or `(valued network: tie values ignored, every tie counts as 1)`. A network with missing ties adds `(N missing ties treated as 0)`.

Some measures are defined for undirected networks only (cohesive subgroups such as cliques and k-plexes, the Fiedler vector, the core-periphery model). A directed network with unreciprocated ties stops these commands with error 198 until you ask for the conversion with `sym`.

| What you want | Option | Where |
|---|---|---|
| Treat a directed network as undirected (the larger of the two directions of a tie) | `sym` (also `symmetrize`) | betweenness, closeness, eigenvector centrality, Katz, assortativity, random walk, cliques, k-plexes, n-cliques, n-clans, k-components, `nwcohesion`, `nwlambda`, `nwspectral`, `nwcoreperiphery`, `nwfactions`, `nwinduced` |
| Ignore the tie values of a valued network | `binary` | the commands with a Valued column entry `V` |
| Weakly instead of strongly connected components of a directed network | `weak` | `nwcomponents`, `large()` of `nwgenerate` |
| Eigenvector centrality from the out-ties instead of the in-ties | `out` | `nwevcent` |
| Read a two-mode network as the one-mode network of its bipartite graph | `onemode` | the commands with a two-mode form (`nwdegree`, `nwbetween`, `nwcloseness`, `nwclustering`, `nwmotifs`, ...) |
| Use a signed or other symmetrizing rule of your own | `nwsym` first, with the mode of your choice | any command; `nwbalance` asks for it when two opposite ties disagree in sign |

## Symbols

| Column | Symbol | Meaning |
|---|---|---|
| Binary | `+` | works on a binary network |
| Binary | `-` | not applicable (the command reads no ties) |
| Valued | `V` | uses the tie values by default; option binary gives the presence-only result |
| Valued | `O` | uses the tie values through its own option (measure(), stat(), type(), weighted) |
| Valued | `N` | ignores the tie values (R has no weighted form) and prints a one-line note on a valued network |
| Valued | `I` | ignores the tie values (binary by definition), no note |
| Valued | `K` | carries the tie values unchanged (data handling) |
| Valued | `-` | not applicable |
| Two-mode | `N` | native: uses the two modes as R does (tnet, igraph, bipartite); where there is a one-mode form too, the two-mode form is the default and the option onemode gives the other |
| Two-mode | `G` | valid: the bipartite graph read as a one-mode graph, no mode-specific normalisation |
| Two-mode | `O` | refuses (error 6088); option onemode reads the graph as one-mode |
| Two-mode | `R` | refuses: error 6088 |
| Two-mode | `Q` | requires a two-mode network |
| Two-mode | `K` | carries the declaration, the modes and the labels unchanged (data handling) |
| Two-mode | `-` | not applicable |
| Directed | `D` | uses the direction of the ties |
| Directed | `S` | symmetrizes (by default or automatically) |
| Directed | `P` | requires the option sym (error otherwise); a directed network whose ties are all reciprocated is analysed as an undirected one |
| Directed | `U` | undirected networks only, or two-mode (undirected by construction) |
| Directed | `-` | not applicable |
| C plug-in | `●` | the command uses the compiled plug-in when it is available; without it, Mata gives the same result |
| C plug-in | `only` | plug-in only: stops with an error message when the plug-in is missing or older |
| C plug-in | blank | no plug-in |
| Mata | `●` | the computation is done in the Mata library (the only engine) |
| Mata | `○` | Mata is only the fallback for the plug-in |
| Mata | blank | no Mata computation (installer, aliases, help pages, plot drawing) |

A command with a two-mode form of the same concept (`nwdegree`, `nwclustering`, `nwmotifs`, `nwcloseness`, `nwbetween`, `nwcommunity`, `nwmodularity`, `nwsimilar`, `nwdissimilar`) uses it automatically on a two-mode network; `onemode` forces the one-mode computation. The names `nw2degree`, `nw2clustering` and `nw2motifs` are aliases.

The commands marked `N` under Valued are exactly those that print the note on a valued network, and the commands marked `R` or `O` under Two-mode are exactly those that stop on a two-mode network with error 6088.

## Where the speed comes from

Most commands are programmed in Mata, Stata's matrix language, and need nothing besides the nwcommands library. For the commands marked in the column "C plug-in", nwcommands also contains a compiled program (a plug-in) that does the heavy computation, in some cases a hundred to a thousand times faster. The plug-in is installed with the package for macOS, Linux and Windows. If it is missing, or older than the commands expect, these commands quietly use the Mata version of the same computation, which gives the same numbers but needs more time and memory on large networks. A few cases have no Mata version and stop with an error message instead; they are marked "only" (weighted Burt measures, closeness and distances of valued networks above 100 nodes, and `nw2motifs`). Plots are drawn by Stata's graphics or written as an HTML page; only the placement of nodes by the Kamada-Kawai method uses the plug-in. Short commands that copy, rename or save networks, and the help pages, do no computation of their own.

The generation of the plug-in matters, but the table does not show a minimum version per command: all compiled kernels of core 3.9.0 are in the plug-in that ships with it for macOS, Linux and Windows, and an older plug-in makes a command fall back to Mata (same results, slower) except where marked "only".

If a command is slow, update to the latest release (`nwinstall`) so that the plug-in is current, and look at the output of `nwversion`, which shows the plug-in that Stata has loaded. If the plug-in is older than the core, update again; the commands then run in the compiled code.

## Creating, importing and exporting networks

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwset` | + | K | K | D |  | ● | twomode and bipartite declare a two-mode network; valued/unvalued set the flag; the flag is set only here and in the other creating commands |
| `nw2set` | + | K | K | U |  | ● | declares a two-mode network from a rectangular matrix |
| `nwfromedge` | + | K | K | D |  | ● | a value variable makes the network valued; twomode = nw2fromedge |
| `nw2fromedge` | + | K | K | U |  | ● | ids in two columns; a value variable makes it valued |
| `nwdraw` | + | V | - | D |  | ● | draws a one-mode network or a network map on screen and sends it to Stata; a drawn tie has a value, a pair drawn in two kinds keeps the larger value; two-mode not supported |
| `nwglobe` | + | V | - | D |  | ● | draws a network on a globe (web page); the nodes need a latitude and a longitude; a tie value shows as width and opacity; a two-mode network is not supported |
| `nwedit` | + | V | - | D |  | ● | opens a network in the drawing window of nwdraw; the same limits as nwdraw |
| `nwimport` | + | K | K | D |  | ● | Pajek, UCINET, edge list, GML, GraphML, GEXF, VNA, matrix; two-mode files come back two-mode; a tie inside a mode is refused |
| `nwexport` | + | K | K | D |  | ● | Pajek *Vertices n n1, UCINET rectangular, edge list with five columns, GML, GraphML, GEXF, DOT and VNA attribute nwmode |
| `nwfromego` | + | K | R | D |  | ● | one network from the ego, alter and alter-alter tables of an egocentric survey (the layout of the R package egor); the networks of the egos are joined as separate parts |
| `nwtoedge` | + | K | K | D |  | ● | a two-mode network is written as its ties (allpairs for every pair) |
| `nw2toedge` | + | K | K | U |  | ● | ties between the modes, mode of both nodes; reads back with nw2fromedge |
| `nwsave` | + | K | K | D |  | ● | ties, modes, labels and the valued flag are saved |
| `nwuse` | + | K | K | D |  | ● | restores the flags as saved |
| `nwwebuse` | + | K | K | D |  | ● | example data sets, e.g. davis and ftdirectors_se (two-mode) |
| `nwload` | + | K | K | D |  | ● | node data to Stata variables; _nwmode for a two-mode network |
| `nwappend` | + | - | - | - |  | ● | appends node-level Stata data; reads no ties |
| `nwtomata` | + | K | K | D |  | ● | square matrix; missing cells between nodes of the same mode in a two-mode network |
| `nwtomatafast` | + | K | K | D |  | ● | pointer to the matrix |
| `nwtostata` | - | - | - | - |  | ● | copies a Mata matrix into variables; it reads no network |
| `nwnetworkdata` | + | K | K | D |  | ● | loads networks of the networkdata catalogue (directed, undirected, valued, two-mode, temporal as the original igraph object; read from the help text) |
{: .compact-table .note-table }

## Changing and deriving networks

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwdropnodes` | + | K | K | D |  | ● | keeps the flag, the modes and the level labels (as does nwkeepnodes) |
| `nwkeepnodes` | + | K | K | D |  | ● | keeps the flag, the modes and the level labels |
| `nwsubset` | + | K | K | D |  | ● | keeps the flag, the modes and the level labels |
| `nwduplicate` | + | K | K | D |  | ● | copy with all flags and labels |
| `nwaddnodes` | + | K | K | D |  | ● | on a two-mode network mode() is required |
| `nwsym` | + | K | K | D |  | ● | directed to undirected; mode() max, min, sum, mean |
| `nwsymmetrize` | + | K | K | D |  | ● | alias of nwsym |
| `nwtranspose` | + | K | K | D |  | ● | keeps the flags; the matrix of a two-mode network is symmetric |
| `nwrecode` | + | K | K | D |  | ● | keeps the valued flag of the source |
| `nwreplace` | + | K | G | D |  | ● | writes the cell of an (ego, alter) pair |
| `nwreplacemat` | + | K | K | D |  | ● | on a two-mode network a tie inside a mode is refused (error 459) |
| `nwdichotomize` | + | K | K | D |  | ● | valued to binary by a threshold; the result is binary |
| `nwcollapse` | + | K | R | D |  | ● | by a grouping variable; collapse functions act on the values |
| `nwpermute` | + | K | N | D | ● | ○ | swap exchanges the partners of two ties and keeps every degree (out- and in-degree when directed; both degree sequences of a two-mode network), tie values move along (one-mode swap: plug-in only); two-mode: labels permuted within the modes |
| `nwproject` | + | O | Q | U |  | ● | alias of nw2project |
| `nw2project` | + | O | Q | U |  | ● | stat(): count, binary, jaccard, cosine, min, max, sum, mean, minmax, newman |
| `nwpreserve` | + | K | K | D |  |  | saves the state of all networks |
| `nwrestore` | + | K | K | D |  |  | restores the state |
| `nwattime` | + | K | - | D |  | ● | temporal networks: the slice keeps the tie values and the direction; a temporal network cannot be two-mode (not yet supported as a source) |
| `nwstack` | + | K | R | D |  | ● | places one-mode networks side by side as a block-diagonal network (the groups of nwsaom); the networks must agree in direction |
| `nwspmatrix` | + | O | R | D |  | ● | spatial weighting matrix for spregress; weights(binary) is the default, weights(valued) uses the tie values; direction() reads directed ties; refuses a two-mode network |
{: .compact-table .note-table }

## Describing a network and its nodes

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwsummarize` | + | K | N | D |  | ● | shows both levels and their labels; density over the pairs between the modes; krackhardt gives the hierarchy measures of a directed network |
| `nwname` | + | K | K | D |  |  | reads and sets properties; new2mode(true) is checked (error 459) |
| `nwdyads` | + | N | N | D |  | ● | null dyads over the pairs between the modes; reciprocity n/a |
| `nwtriads` | + | N | G | D | ● | ○ | census of the bipartite graph; transitivity 0 |
| `nwmotifs` | + | N | N | S | ● | ○ | 4-node census of a one-mode network; two-mode form by default: the bipartite motifs of Simmons et al. (bmotif), onemode forces the 4-node census |
| `nwissymmetric` | + | K | G | D |  | ● |  |
| `nwtabulate` | + | N | G | D |  | ● | E-I table over ties |
| `nwmixing` | + | N | G | D |  | ● | mixing table by an attribute; index() gives the mixing indices, generate() stores them |
| `nwnode` | + | - | - | - |  | ● | node lookup |
| `nwvalue` | + | K | G | D |  | ● | one cell |
| `nwegomerge` | + | V | - | D |  | ● | merges several one-mode networks by node identity; a tie in any of them is a tie in the result, with the largest value |
| `nwego` | + | N | G | D |  | ● | ego network size and density (density among alters is 0) |
| `nwegocomp` | + | V | R | D |  | ● | composition of each ego network by a node attribute; ties() chooses the direction; the tie values weigh the alters |
| `nwegosim` | + | O | R | D |  | ● | similarity of ego and alters on an attribute (homophily of each node); categorical measures dichotomize, continuous measures use the values; ties() chooses the direction |
| `nwegotie` | + | O | G | D |  | ● | egonet tie composition; values gives the valued tie composition; op() and cutoff() decide which values are ties |
| `nwegorecip` | + | O | G | D |  | ● | reciprocity of the ties of each node; symmetric means equal values |
| `nwneighbor` | + | N | G | D |  | ● | neighbours of a node, mode(incoming/outgoing/either) |
| `nwaltergen` | + | I | G | D | ● | ○ | node attribute from the alters (out-neighbours) |
| `nwcontext` | + | V | G | D |  | ● | statistic of the neighbours attribute; mode(); the tie values weight the neighbours by default, noweight gives the presence-only result |
{: .compact-table .note-table }

## Paths, reachability and flows

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwgeodesic` | + | V | G | D | ● | ○ | valued: step cost 1/w^alpha; alpha(-1) reads values as lengths; a directed network is used as directed, sym symmetrizes it first; Valued network above 100 nodes: plug-in only (no Mata version). |
| `nwpath` | + | V | G | D |  | ● | least cost path; a directed network is used as directed, sym symmetrizes it first; r(path_cost) |
| `nwreach` | + | N | G | S | ● | ○ | reachability network |
| `nwdiffuse` | + | V | - | D |  | ● | exposure, threshold and long format from the network; simulate runs the cascade, threshold, fraction, sir and sis models; directed and valued networks are allowed, two-mode networks are not |
| `nwtpath` | + | I | - | D | only |  | time-respecting paths of a temporal network (event, snapshot or interval): reach, closeness, betweenness and tie durations; the network must be declared temporal in nwset; a two-mode network stops with error 198 |
| `nwmultiplex` | + | O | N | D |  | ● | layers held side by side: overlap, correlate, degree, neighbors and flatten; overlap, correlate and flatten also take two-mode layers, degree and neighbors stop (error 6088); on valued layers correlate and flatten rule(sum) use the values, the other measures the presence of ties |
| `nwmaxflow` | + | O | G | D |  | ● | weighted: values are capacities |
| `nwrandomwalk` | + | V | O | D |  | ● | hitting times; a directed network: the walk follows the direction of the ties (step probability w_ij / out-strength), a node from which the target is not reached with certainty has a missing hitting time; sym gives the walk on the symmetrized network |
| `nwmatching` | + | V | Q | U | ● | ○ | maximum matching between the modes; valued: largest total value |
{: .compact-table .note-table }

## Centrality, brokerage and structural holes

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwdegree` | + | V | N | D |  | ● | valued: strength; alpha(); in- and out-degree for directed; two-mode form (ties / size of the other mode, raw) by default, onemode forces the one-mode degree |
| `nw2degree` | + | V | Q | U |  | ● | alias of nwdegree on a two-mode network: degree / size of the other mode; raw gives the count |
| `nwbetween` | + | V | N | D | ● | ○ | a directed network: shortest paths follow the direction of the ties; sym gives the result for the symmetrized network (nosym is accepted and is the default); two-mode form by default: Borgatti-Everett standardisation (twomode is a synonym), onemode forces the one-mode betweenness; type(stress) and type(load) give stress and load centrality |
| `nwcloseness` | + | V | N | D | ● | ○ | a directed network: distances follow the direction of the ties; sym gives the result for the symmetrized network (nosym is accepted and is the default); two-mode form by default: Borgatti-Everett normalisation (twomode is a synonym), onemode forces the one-mode closeness; harmonic gives harmonic centrality; Valued network above 100 nodes: plug-in only (no Mata version). |
| `nwevcent` | + | V | G | D | ● | ○ | a directed network: the centrality of a node comes from the nodes that send ties to it (out gives the other direction); sym gives the symmetrized result; principal eigenvector of the bipartite adjacency matrix on a two-mode network |
| `nwpagerank` | + | V | G | D | ● | ○ |  |
| `nwkatz` | + | V | G | D | ● | ○ | a directed network: distances (or walks) follow the direction of the ties, _out and _in differ; sym gives the symmetrized result (nosym is accepted and is the default); walks option weights walks; otherwise steps; bonpow gives Bonacich power centrality |
| `nwhits` | + | V | G | D |  | ● | hubs and authorities; binary ignores the values |
| `nwcentral` | + | V | R | S |  | ● | information and subgraph centrality; a directed network is symmetrized first; binary ignores the values |
| `nwprestige` | + | O | R | D |  | ● | influence domain and proximity prestige; indrow and eigrow use the values |
| `nwpncent` | + | V | G | S |  | ● | PN centrality of signed networks; the tie values are the weights |
| `nwkcensus` | + | N | R | D |  | ● | census of the paths and cycles up to a length |
| `nwinduced` | + | V | R | D | ● | ○ | induced centrality; betweenness, closeness and evcent follow the direction as the commands do (sym symmetrizes first); measure(degree) not for directed |
| `nwassortativity` | + | V | G | D |  | ● | a directed network: one pair per tie, the value at the sender against the value at the receiver; sym gives the symmetrized result; valued: attribute is the strength; value negative by construction for a two-mode network |
| `nwbrokerage` | + | N | G | D |  | ● | Gould-Fernandez roles |
| `nwburt` | + | V | G | D | ● | ○ | values are investments; no binary mode; not symmetrized; Valued network: plug-in only (no Mata version). |
| `nwconstraint` | + | V | G | D | ● | ○ | values are investments; not symmetrized |
| `nwutility` | + | I | G | S | ● | ○ | connections model |
{: .compact-table .note-table }

## Cohesion, clustering, components and communities

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwcomponents` | + | N | G | D |  | ● | a directed network: strongly connected components (weak gives the weakly connected components) |
| `nwbridges` | + | N | G | D |  | ● | type(): local, global, arcs, edges |
| `nwclique` | + | N | G | P | ● | ○ | no clique of three or more nodes in a bipartite graph; a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwcohesion` | + | N | G | P | ● | ○ | Moody-White hierarchy; a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwkcomponents` | + | N | G | P | ● | ○ | a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwkcore` | + | N | G | S |  | ● | union of in- and out-neighbours |
| `nwkplex` | + | N | G | P | ● | ○ | a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwnclan` | + | N | G | P | ● | ○ | a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwnclique` | + | N | G | P | ● | ○ | a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwlambda` | + | I | G | P | ● | ○ | edge-disjoint paths; nwmaxflow, weighted for capacities; a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwsimmelian` | + | N | G | D | ● | ○ | needs triangles: all 0 in a bipartite graph |
| `nwshared` | + | N | G | P |  | ● | requires the option `undirected` on a directed network (error 198 otherwise) |
| `nwclustering` | + | O | N | D | ● | ○ | measure(); weighted not for directed; two-mode form (Opsahl 2013; ra: Robins-Alexander 2004) by default, onemode forces the one-mode coefficient |
| `nw2clustering` | + | O | Q | U | ● | ○ | alias of nwclustering on a two-mode network: Opsahl 2013; ra: Robins-Alexander 2004 |
| `nw2level` | + | V | Q | U |  | ● | network-level and level-specific indices of R bipartite::networklevel (connectance, NODF, H2', C score, robustness, ...); tie values are interaction frequencies; binary weights the nodes of a level equally |
| `nw2motifs` | + | N | Q | U | only |  | alias of nwmotifs on a two-mode network: bipartite motifs of Simmons et al. (bmotif): 17 motifs, 44 with sixnode, node positions; counts ties above zero; Bipartite motifs need the plug-in of core 3.9.0. |
| `nw2nested` | + | I | Q | U |  | ● | NODF and C-score |
| `nwbalance` | + | I | G | D | ● | ○ | signed networks; a bipartite graph has no triangle; only the sign of a tie value enters; a directed network: a pair is tied when there is a tie in either direction, a pair with opposite signs in the two directions is refused (error 198) |
| `nwcommunity` | + | O | N | P | ● | ○ | two-mode: Barber modularity; onemode for Newman; algorithm(dirtlpa) (Beckett 2016, two-mode, plug-in only) |
| `nwmodularity` | + | O | N | P |  | ● | two-mode: Barber modularity; onemode for Newman |
| `nwspectral` | + | O | O | P |  | ● | Fiedler vector, algebraic connectivity; a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwbackbone` | + | V | N | D |  | ● | backbone of a valued one-mode network (global, disparity, lans, mlf, noisecorrected, polya, gloss, ecm, mst, strongest, metric, ultrametric, salience, doublystochastic, hbackbone; mst, gloss and ecm for undirected networks only) or of the projection of a two-mode network (sdsm, fdsm, fixedrow, fixedcol, fixedfill); a directed network is filtered as directed |
{: .compact-table .note-table }

## Positions, similarity and equivalence

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwsimilar` | + | O | N | D | ● | ○ | two-mode: nodes compared within their own mode, other mode missing |
| `nwmds` | + | V | - | S |  | ● | classical multidimensional scaling; the tie values are the proximities; a directed network is symmetrized by averaging; a two-mode network is not supported |
| `nwca` | + | V | N | D |  | ● | correspondence analysis of the matrix: rows are the first mode, columns the second; a one-mode network is not symmetrized; negative values stop the command |
| `nwdissimilar` | + | O | N | D | ● | ○ | two-mode: nodes compared within their own mode, other mode missing |
| `nwsimindex` | + | N | G | S |  | ● | Jaccard index of the neighbour sets; between the modes 0 |
| `nwcorrelate` | + | O | R | D | ● | ○ | two networks are correlated as usual; the profiles of one network are refused on a two-mode network |
| `nwhierarchy` | + | O | R | - |  | ● | hierarchical clustering of the profiles |
| `nwdendrogram` | + | - | - | - |  |  | draws the result of nwhierarchy; it reads no network and does not stop on a two-mode network (nwhierarchy does) |
| `nwconcor` | + | O | R | D |  | ● | CONCOR blockmodel |
| `nwcoreperiphery` | + | O | R | P |  | ● | discrete core-periphery model; a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwfactions` | + | O | R | P | ● | ○ | a directed network with unreciprocated ties is refused (error 198) unless sym |
| `nwregular` | + | I | G | D |  | ● | maximal regular equivalence (CATREGE); tie values and self-loops ignored; two-mode behaviour not stated in the help |
{: .compact-table .note-table }

## Null models and statistical helpers

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwcug` | + | I | N | D | only | ● | conditional uniform graph draws; condition(degrees) keeps every degree of a one-mode or two-mode network; two-mode also mode1degree, mode2degree (the plug-in only for the degree conditions and the two-mode form; size, density and census are Mata) |
| `nwqap` | + | O | R | D |  | ● | QAP regression over the dyads |
| `nwtseries` | + | I | - | D |  | ● | statistics of a temporal network per time window (ties, density, degree, components, communities), each window cut as in nwattime; the windows are static views, so a valued network is binary unless aggregate() says otherwise; temporal networks only |
| `nwturnover` | + | N | N | D |  | ● | compares two networks of the same nodes; on a two-mode network only the ties between the modes count |
| `nwcompare` | - | - | - | - |  |  | compares the fit statistics of stored estimation results; reads no network |
{: .compact-table .note-table }

## Random and structured generators

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwrandom` | + | I | - | D | only | ● | always one-mode; undirected option; degree(), or outdegree() and indegree(), give a random network with given degrees (plug-in only for these) |
| `nwring` | + | I | - | D |  | ● | always one-mode |
| `nwlattice` | + | I | - | D |  | ● | always one-mode |
| `nwsmall` | + | I | - | D |  | ● | always one-mode |
| `nwpref` | + | I | - | D |  | ● | always one-mode |
| `nwgen` | + | I | - | D |  |  | dispatcher of the generators |
| `nwgenerate` | + | I | - | D |  |  | dispatcher of the generators |
| `nwgenvar` | + | I | - | D |  |  | variables only; passes on to `nwgen` |
| `nwhomophily` | + | I | - | D |  | ● | always one-mode |
| `nwexpand` | + | I | - | - |  | ● | network from an attribute; always one-mode; the direction is not taken from a network |
| `nwdyadprob` | + | I | - | D |  | ● | always one-mode |
{: .compact-table .note-table }

## Visualization

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwplot` | + | V | N | D | ● | ○ | layout(bipartite) puts the two modes in two rows; values set the widths and, in the layouts kk and frucht, pull strongly tied nodes together (binary); signs the colour and dash (nosign), the modes get symbols; legend; layouts also stress, arc, chord and hive (axes() assigns the axes), arcstyle(bundle) bundles the ties; layout(chord, ribbons) draws the ties as ribbons as wide as the tie values |
| `nwplotmatrix` | + | K | N | D |  |  | colour legend of the value classes (legend(off) switches off); a two-mode network is sorted by mode with a line between the modes; blockcolor() colours the cells by the blocks of a node variable, the intensity following the tie value |
| `nwplotevents` | + | - | - | D |  | ● | event networks only (nwset eventtime()); timeline or arc diagram of sender, receiver and time; the value of an event can colour it; undirected events are drawn without direction |
| `nwmovie` | + | V | - | D | ● | ○ | temporal networks; widths, layouts, sign colours and binary/nosign as nwplot; not two-mode |
| `nwmoviexy` | + | V | - | D | ● | ○ | alias of nwmovie |
| `animate` | - | - | - | - |  |  | help page |
| `nwegoplot` | + | V | G | D |  | ● | ego network of one node drawn through nwplot (ego in the centre, hop(1|2)); two-mode handling not stated in the help |
| `nwcoefplot` | - | - | - | - |  |  | plots coefficients of stored estimation results; reads no network |
{: .compact-table .note-table }

## Bookkeeping, utilities and help pages

| Command | Binary | Valued | Two‑mode | Directed | C plug‑in | Mata | Note |
|---|:-:|:-:|:-:|:-:|:-:|:-:|---|
| `nwcurrent` | - | - | - | - |  | ● | sets the current network |
| `nwdrop` | - | - | - | - |  | ● | removes networks |
| `nwkeep` | - | - | - | - |  | ● | keeps networks |
| `nwclear` | - | - | - | - |  | ● | removes all networks |
| `nwrename` | - | - | - | - |  | ● |  |
| `nwnoderename` | - | - | - | - |  | ● |  |
| `nworder` | - | - | - | - |  | ● |  |
| `nwsync` | - | - | - | - |  | ● |  |
| `nwunab` | - | - | - | - |  | ● |  |
| `nwds` | - | - | - | - |  | ● |  |
| `nwvalidate` | - | - | - | - |  | ● |  |
| `nwvalidvars` | - | - | - | - |  | ● |  |
| `nwversion` | - | - | - | - |  |  |  |
| `nwinstall` | - | - | - | - |  |  |  |
| `nwupdate` | - | - | - | - |  |  | lists the releases since your installed version; reads no network |
| `nwcompressobs` | - | - | - | - |  |  |  |
{: .compact-table .note-table }

