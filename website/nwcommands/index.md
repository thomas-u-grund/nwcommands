---
title: "nwcommands (core)"
nav_order: 4
has_children: true
description: "The nwcommands core package: network import, generation, description, analysis and visualization in Stata."
permalink: /nwcommands/
parent: "Packages and reference"
---

<h1 class="pkg-logo no_toc"><img src="{{ '/assets/images/packages/nwcommands.png' | relative_url }}" alt="nwcommands" width="346" height="76"></h1>

The core package, version 3.59.1, handles networks in Stata: it imports and exports them, generates
them, describes and analyzes them, and plots them. It is the base for the model packages
([nwsaom](../nwsaom/), [nwergm](../nwergm/), [nwdynam](../nwdynam/), [nwrem](../nwrem/), [nwalaam](../nwalaam/), [nwlsm](../nwlsm/), [nwsbm](../nwsbm/)), which need
it but are installed separately.
{: .fs-6 .fw-300 }

[Install](#install){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Tutorials](../tutorials/nwcommands-first-steps/){: .btn .fs-5 .mb-4 .mb-md-0 .mr-2 }
[Command reference](../reference/){: .btn .fs-5 .mb-4 .mb-md-0 }

## Install

```stata
. net install nwcommands, from(https://nwcommands.org/net/) replace
. nwinstall, everything
```

`nwinstall, everything` installs the core (every command, all help files and every dialog box) and the seven model
packages. `nwinstall, all` installs the core and the live data collection `nwknotly`; `nwinstall, models` adds the model packages later. Add
`nwinstall, gui` for a "Network Analysis" menu in Stata. Requires Stata 17 or later (tested on macOS with Stata 17, 18 and 19 and on Windows with Stata 19;
Stata BE is enough).
`nwversion` shows the core version and which model packages are installed. See the
[Installation & Setup](../tutorials/01-installation-setup/) tutorial for details.

## Where to go

- **Tutorials** for the core, in three groups: [first steps](../tutorials/nwcommands-first-steps/),
  [describing networks](../tutorials/nwcommands-describing/) and [more topics](../tutorials/nwcommands-more/).
- **Command reference** ([all commands](../reference/)): every command with its syntax and options.
- **Size limits** ([how large a network can be](size-limits/)): which commands finish in seconds, which need
  minutes and which are refused at which number of nodes.
- **Speed** ([the model packages against R](speed/)): run times of the model packages against their R counterparts, such as ergm,
  RSiena and goldfish, and the cases where they are not faster.
- **Valued networks** ([which commands use tie values](valued-networks/)): when a network is valued, which commands
  use the values by default, which ignore them, and the option `binary`.
- **Two-mode networks** ([what the commands do with a two-mode network](two-mode/)): how a two-mode network is declared
  and kept, which commands use the two modes, which accept the bipartite graph as it is and which stop.
- **Network types** ([the table of all commands](network-types/)): for every command, what it does with binary, valued,
  two-mode and directed networks.
- **Model packages**: the statistical models have their own pages: [nwsaom](../nwsaom/)
  (stochastic actor-oriented models), [nwergm](../nwergm/) (exponential random graph models),
  [nwdynam](../nwdynam/) (dynamic network actor models), [nwrem](../nwrem/) (relational event models),
  [nwalaam](../nwalaam/) (autologistic actor attribute models), [nwlsm](../nwlsm/) (latent space models) and
  [nwsbm](../nwsbm/) (stochastic block models).

## What the core contains

- **Import / export**: edge lists, adjacency matrices, Pajek, UCINET, GML, GraphML, GEXF and VNA files (DOT for export), and the tables of an egocentric survey (`nwfromego`).
- **Generators**: random, small-world, preferential-attachment, lattice and expression-based networks.
- **Structural analysis**: centrality (degree, closeness and harmonic, betweenness, stress and load, eigenvector,
  Katz and Bonacich power, PageRank, hubs and authorities, information and subgraph, prestige, PN centrality of signed
  networks), components, cliques, k-cores, cohesive subgroups, community detection, structural equivalence, QAP and more.
- **Ego networks**: size and density, composition by an attribute, similarity of ego and alters, tie composition and
  reciprocity of each node.
- **Positions and scaling**: multidimensional scaling and correspondence analysis of the matrix of a network.
- **Networks over time and layers**: time-respecting paths, reach and temporal closeness and betweenness
  (`nwtpath`), diffusion models including epidemics (`nwdiffuse simulate`), and multilayer (multiplex) networks
  (`nwmultiplex`).
- **Visualization**: static plots with force-directed, stress, arc, chord and hive layouts, and network movies.
- **Dialog boxes**: 148 dialogs for nearly every command.
- **Staying current**: `nwupdate` lists what has been released since your installed version.

Every command works alongside ordinary Stata variables. Two backends, a sparse native Mata
representation and compiled C kernels, are chosen automatically.

## Version and license

The core is version 3.59.1 (18 December 2026). It is free software under the GNU General Public License,
version 3; the source is on [GitHub](https://github.com/thomas-u-grund/nwcommands). The model packages
are separate packages under the same license.
