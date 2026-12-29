---
title: "nwtopical"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
---

# `nwtopical`

## Contents

- [NW-2.1] [Concepts](#concepts)
- [NW-2.1] [Import/Export](#importexport)
- [NW-2.2] [Import/Export](#importexport)
- [NW-2.3] [Generators](#generators)
- [NW-2.4] [Information](#information)
- [NW-2.5] [Manipulation](#manipulation)
- [NW-2.6] [Analysis](#analysis)
- [NW-2.6.1] [Centrality](#centrality)
- [NW-2.6.2] [Cohesion, components and subgroups](#cohesion-components-and-subgroups)
- [NW-2.6.3] [Communities](#communities)
- [NW-2.6.3] [Paths, flows and ego networks](#paths-flows-and-ego-networks)
- [NW-2.6.4] [Positions, roles and similarity](#positions-roles-and-similarity)
- [NW-2.6.5] [Clustering, mixing and balance](#clustering-mixing-and-balance)
- [NW-2.6.6] [Paths, flows and ego networks](#paths-flows-and-ego-networks)
- [NW-2.6.7] [Statistical tests](#statistical-tests)
- [NW-2.6.8] [Other analysis tools](#other-analysis-tools)
- [NW-2.7] [Utilities](#utilities)
- [NW-2.8] [Visualization](#visualization)
- [NW-2.9] [Programming](#programming)
- [NW-2.10] [Statistical models (separate packages)](#statistical-models-separate-packages)

### Concepts

- **[netexample](netexample)** --- Example network data sets
- **[netexp](netexp)** --- Network expression and function
- **[netlist](netlist)** --- List of existing networks
- **[netname](netname)** --- Name of an existing network
- **[newnetname](newnetname)** --- Name of a new network
- **[nodeid](nodeid)** --- Identification of nodes

### Import/Export

- **[nwdraw](nwdraw)** --- Draw a network on screen and send it to Stata
- **[nwedit](nwedit)** --- Change a network in a window

### Import/Export

- **[nw2fromedge](nw2fromedge)** --- Import two-mode network data from an edge list
- **[nw2set](nw2set)** --- Declare data to be two-mode network data
- **[nw2toedge](nw2toedge)** --- Convert a two-mode network to an edge list
- **[nwappend](nwappend)** --- Append a network dataset
- **[nwexport](nwexport)** --- Export a network as a Pajek, UCINET, GML, GraphML, GEXF, DOT, VNA or edge list file
- **[nwfromedge](nwfromedge)** --- Import network data from an edge list
- **[nwfromego](nwfromego)** --- Network of egocentric survey data: ego, alter and alter-alter tables
- **[nwimport](nwimport)** --- Import a network from a Pajek, UCINET, GML, GraphML, GEXF, VNA or edge list file
- **[nwnetworkdata](nwnetworkdata)** --- Import the networks of the networkdata collection (R package by David Schoch) from GitHub
- **[nwsave](nwsave)** --- Save network data in a file
- **[nwset](nwset)** --- Declare data to be network data
- **[nwtoedge](nwtoedge)** --- Convert a network to an edge list
- **[nwuse](nwuse)** --- Load a Stata network dataset
- **[nwwebuse](nwwebuse)** --- Load network data over the web

### Generators

- **[nwduplicate](nwduplicate)** --- Duplicate a network
- **[nwdyadprob](nwdyadprob)** --- Generate a network based on tie probabilities
- **[nwexpand](nwexpand)** --- Expand a variable to a network
- **[nwgen](nwgen)** --- Generate variables or networks with network functions (like egen)
- **[nwgenerate](nwgenerate)** --- Generate a network from a function or a network expression
- **[nwgenvar](nwgenvar)** --- Generate variables from networks with network functions (like egen)
- **[nwhomophily](nwhomophily)** --- Generate a homophily network
- **[nwlattice](nwlattice)** --- Generate a lattice network
- **[nwpermute](nwpermute)** --- Generate a permutation of a network
- **[nwpref](nwpref)** --- Generate a preferential-attachment network
- **[nwrandom](nwrandom)** --- Generate a random network
- **[nwring](nwring)** --- Generate a ring-lattice network
- **[nwsmall](nwsmall)** --- Generate a small-world network

### Information

- **[nwds](nwds)** --- List the networks in memory (like ds)
- **[nwdyads](nwdyads)** --- Dyad census
- **[nwissymmetric](nwissymmetric)** --- Check whether a network is symmetric
- **[nwmotifs](nwmotifs)** --- 4-node undirected motif/graphlet census
- **[nwname](nwname)** --- Obtain and change meta-information of a network
- **[nwsummarize](nwsummarize)** --- Summarize a network
- **[nwtabulate](nwtabulate)** --- One-way table of dyads
- **[nwtriads](nwtriads)** --- Triad census of a network

### Manipulation

- **[nw2project](nw2project)** --- One-mode projection of a two-mode network
- **[nwaddnodes](nwaddnodes)** --- Add nodes to network
- **[nwattime](nwattime)** --- Static graph view of a temporal network at a given time
- **[nwattributes](nwattributes)** --- Node attributes: how the rows of the data belong to the nodes
- **[nwbackbone](nwbackbone)** --- Backbone extraction for valued networks and two-mode projections
- **[nwcollapse](nwcollapse)** --- Collapse a network
- **[nwdichotomize](nwdichotomize)** --- Dichotomize a network at a threshold
- **[nwdrop](nwdrop)** --- Drop networks or nodes
- **[nwdropnodes](nwdropnodes)** --- Drop nodes from a network
- **[nwegomerge](nwegomerge)** --- Merge ego networks into one network
- **[nwkeep](nwkeep)** --- Keep networks or nodes
- **[nwkeepnodes](nwkeepnodes)** --- Keep nodes of a network
- **[nwnoderename](nwnoderename)** --- Rename a single node in a network
- **[nwoptions](nwoptions)** --- Options that many commands share
- **[nwpreserve](nwpreserve)** --- Preserve and restore network data
- **[nwproject](nwproject)** --- One-mode projection of a two-mode network (alias for nw2project)
- **[nwrecode](nwrecode)** --- Recode a network
- **[nwrename](nwrename)** --- Rename a network
- **[nwreplace](nwreplace)** --- Replace a network
- **[nwreplacemat](nwreplacemat)** --- Replace network with Stata or Mata matrix
- **[nwrestore](nwrestore)** --- Restore network data previously preserved
- **[nwstack](nwstack)** --- Stack several networks into one block-diagonal network
- **[nwsubset](nwsubset)** --- Subset the nodes of a network
- **[nwsym](nwsym)** --- Symmetrize a network
- **[nwsymmetrize](nwsymmetrize)** --- Symmetrize a network (alias for nwsym)
- **[nwtranspose](nwtranspose)** --- Transpose a network

### Analysis

#### Centrality

- **[nw2degree](nw2degree)** --- Two-mode (bipartite) degree centrality
- **[nwbetween](nwbetween)** --- Betweenness, stress and load centrality
- **[nwcentral](nwcentral)** --- Information, subgraph and current-flow centrality, VoteRank and trophic levels
- **[nwcentrality](nwcentrality)** --- Node centrality measures
- **[nwcloseness](nwcloseness)** --- Closeness and harmonic centrality
- **[nwdegree](nwdegree)** --- Degree centrality and distribution
- **[nwevcent](nwevcent)** --- Eigenvector centrality
- **[nwhits](nwhits)** --- Hubs and authorities
- **[nwinduced](nwinduced)** --- Induced, endogenous and exogenous centrality
- **[nwkatz](nwkatz)** --- Katz and Bonacich power centrality
- **[nwpagerank](nwpagerank)** --- PageRank centrality
- **[nwpncent](nwpncent)** --- PN centrality of signed networks
- **[nwprestige](nwprestige)** --- Prestige: influence domain and proximity prestige

#### Cohesion, components and subgroups

- **[nwbridges](nwbridges)** --- Find bridges (ties whose removal disconnects the network)
- **[nwclique](nwclique)** --- Maximal clique enumeration
- **[nwcohesion](nwcohesion)** --- Moody-White structural cohesion hierarchy
- **[nwcomponents](nwcomponents)** --- Network components and the largest component
- **[nwkcomponents](nwkcomponents)** --- Maximal k-component enumeration
- **[nwkcore](nwkcore)** --- k-core, onion and k-truss decomposition
- **[nwkplex](nwkplex)** --- Maximal k-plex enumeration
- **[nwnclan](nwnclan)** --- Maximal n-clan enumeration
- **[nwnclique](nwnclique)** --- Maximal n-clique enumeration
- **[nwsimmelian](nwsimmelian)** --- Simmelian ties

#### Communities

- **[nwcommunity](nwcommunity)** --- Detect communities: Louvain, Leiden, Infomap, label propagation
- **[nwmodularity](nwmodularity)** --- Score an existing node partition using Newman's modularity
- **[nwspectral](nwspectral)** --- Graph Laplacian spectral analysis

#### Paths, flows and ego networks

- **[nwkcensus](nwkcensus)** --- Census of the paths and cycles up to a length

#### Positions, roles and similarity

- **[nwbrokerage](nwbrokerage)** --- Gould-Fernandez brokerage roles
- **[nwburt](nwburt)** --- Burt's structural-hole measures
- **[nwca](nwca)** --- Correspondence analysis of the matrix of a network
- **[nwconcor](nwconcor)** --- CONCOR structural-equivalence blockmodel
- **[nwconstraint](nwconstraint)** --- Burt's constraint
- **[nwcoreperiphery](nwcoreperiphery)** --- Discrete core-periphery detection
- **[nwdissimilar](nwdissimilar)** --- Generate node dissimilarities
- **[nwfactions](nwfactions)** --- Partition nodes into a specified number of cohesive factions
- **[nwhierarchy](nwhierarchy)** --- Hierarchical clustering of nodes (role/position analysis)
- **[nwmds](nwmds)** --- Classical multidimensional scaling of the matrix of a network
- **[nwregular](nwregular)** --- Classes of regularly equivalent nodes
- **[nwshared](nwshared)** --- Number of shared neighbors of all pairs of nodes, as a network
- **[nwsimilar](nwsimilar)** --- Generate node similarities
- **[nwsimindex](nwsimindex)** --- Similarity indices between all node pairs and link prediction

#### Clustering, mixing and balance

- **[nw2clustering](nw2clustering)** --- Clustering coefficient (transitivity) of a two-mode network
- **[nw2level](nw2level)** --- Network-level and level-specific indices of a two-mode network (after R's bipartite::networklevel)
- **[nw2motifs](nw2motifs)** --- Bipartite motifs of a two-mode network
- **[nw2nested](nw2nested)** --- Nestedness of a two-mode network: NODF and C-score
- **[nwassortativity](nwassortativity)** --- Newman's assortativity coefficient
- **[nwbalance](nwbalance)** --- Structural balance of a signed network
- **[nwclustering](nwclustering)** --- Clustering coefficient (transitivity) of a network
- **[nwmixing](nwmixing)** --- E-I index and mixing table for a categorical node attribute

#### Paths, flows and ego networks

- **[nwaltergen](nwaltergen)** --- Generate a variable from alter/neighbor attributes
- **[nwego](nwego)** --- Ego-network size and density
- **[nwegocomp](nwegocomp)** --- Composition of the ego networks by a node attribute
- **[nwegorecip](nwegorecip)** --- Reciprocity of the ties of each node
- **[nwegosim](nwegosim)** --- Similarity of ego and alters on a node attribute (homophily of each node)
- **[nwegotie](nwegotie)** --- Egonet tie composition and valued tie composition
- **[nwgeodesic](nwgeodesic)** --- Calculate shortest paths between nodes
- **[nwlambda](nwlambda)** --- Edge (line) connectivity matrix between all node pairs
- **[nwmatching](nwmatching)** --- Maximum-cardinality bipartite matching
- **[nwmaxflow](nwmaxflow)** --- Maximum flow and minimum cut between two nodes
- **[nwneighbor](nwneighbor)** --- Extract the network neighbors of a node
- **[nwpath](nwpath)** --- Paths between nodes
- **[nwrandomwalk](nwrandomwalk)** --- Random-walk hitting times and the Kemeny constant
- **[nwreach](nwreach)** --- Reachability network
- **[nwtpath](nwtpath)** --- Time-respecting paths, reachable sets, temporal closeness and betweenness, and tie durations of a temporal network
- **[nwtseries](nwtseries)** --- Statistics of a temporal network in a series of time windows

#### Statistical tests

- **[nwcoefplot](nwcoefplot)** --- Coefficient plot of network model results
- **[nwcompare](nwcompare)** --- Compare the fit statistics of stored network models
- **[nwcorrelate](nwcorrelate)** --- Correlate networks and variables
- **[nwcug](nwcug)** --- Conditional Uniform Graph (CUG) test
- **[nwqap](nwqap)** --- Multivariate QAP regression
- **[nwspmatrix](nwspmatrix)** --- Spatial weighting matrix from a network, for `spregress`
- **[nwutility](nwutility)** --- Utility scores of Jackson and Wolinsky (1996)

#### Other analysis tools

- **[nwcontext](nwcontext)** --- Create a context variable
- **[nwdiffuse](nwdiffuse)** --- Diffusion and contagion on a network: exposure, thresholds, adoption curve, hazard data, simulation of diffusion and SIR/SIS epidemics
- **[nwmultiplex](nwmultiplex)** --- Multilayer (multiplex) networks: layer overlap, correlation, multiplex degree, neighbours and flattening
- **[nwnode](nwnode)** --- Check whether a node exists in a network
- **[nwturnover](nwturnover)** --- Tie turnover/stability between two waves of the same network
- **[nwvalue](nwvalue)** --- Return a tie value

### Utilities

- **[nwapi](nwapi)** --- Mata functions to read networks
- **[nwclear](nwclear)** --- Clear all networks and variables from memory
- **[nwcurrent](nwcurrent)** --- Report and set current network
- **[nwerrorcodes](nwerrorcodes)** --- Return codes of nwcommands
- **[nwinstall](nwinstall)** --- Install the dialogs, menus and the model packages
- **[nwload](nwload)** --- Load a network as Stata variables
- **[nwnetworktypes](nwnetworktypes)** --- How commands classify binary/directed/weighted/signed/two-mode networks
- **[nworder](nworder)** --- Reorder the networks in memory
- **[nwupdate](nwupdate)** --- What has been released since your installed version
- **[nwversion](nwversion)** --- Version of nwcommands and of the installed model packages

### Visualization

- **[animate](animate)** --- Animate graphs
- **[nwdendrogram](nwdendrogram)** --- Plot a wheel dendrogram
- **[nwegoplot](nwegoplot)** --- Draw the ego network of one node, ego in the center
- **[nwmovie](nwmovie)** --- Interactive, animated network movie (panel waves or a relational-event timeline)
- **[nwglobe](nwglobe)** --- A network on a globe you can turn with the mouse (nodes need latitude and longitude)
- **[nwmoviexy](nwmoviexy)** --- Animate a sequence of networks (alias for nwmovie)
- **[nwplot](nwplot)** --- Plot a network
- **[nwplotevents](nwplotevents)** --- Plot the sequence of relational events
- **[nwplotmatrix](nwplotmatrix)** --- Plot a network as sociomatrix

### Programming

- **[nwcompressobs](nwcompressobs)** --- Drop observations that no network needs
- **[nwsync](nwsync)** --- Synchronize a network with Stata variables
- **[nwtomata](nwtomata)** --- Return the adjacency matrix of a network
- **[nwtomatafast](nwtomatafast)** --- Return a link to the adjacency matrix of a network
- **[nwtostata](nwtostata)** --- Copy a Mata matrix into Stata variables
- **[nwunab](nwunab)** --- Unabbreviate network list
- **[nwvalidate](nwvalidate)** --- Validate a network name
- **[nwvalidvars](nwvalidvars)** --- Validate Stata variables for a network

### Statistical models (separate packages)

The statistical network models are separate packages that need the core. Install them with `nwinstall, models` (see [nwinstall](nwinstall); [nwversion](nwversion) shows which are installed). Which package do you need? See [https://nwcommands.org/which-package/](https://nwcommands.org/which-package/).

- **[nwsaom](https://nwcommands.org/nwsaom/)** --- Stochastic actor-oriented models (SAOM): network and behavior dynamics between observed waves
- **[nwergm](https://nwcommands.org/nwergm/)** --- Exponential random graph models (ERGM) for cross-sectional networks
- **[nwdynam](https://nwcommands.org/nwdynam/)** --- Dynamic network actor models (DyNAM): choice and rate models for event sequences
- **[nwrem](https://nwcommands.org/nwrem/)** --- Relational event models (REM) for timed interaction events
- **[nwalaam](https://nwcommands.org/nwalaam/)** --- Autologistic actor attribute models (ALAAM): explaining actor outcomes from the network
- **[nwsbm](https://nwcommands.org/nwsbm/)** --- Stochastic block models (SBM, latent block models) for one-mode and two-mode networks
- **[nwlsm](https://nwcommands.org/nwlsm/)** --- Latent space models for networks (Hoff, Raftery and Handcock)

Live data collection: [nwknotly](https://thomas-u-grund.github.io/knotly/) collects networks in class or in a survey; `nwinstall, all` installs it with the core.

---

*nwcommands version 3.64.1, 26 December 2026* ([check your installed version](nwversion))
