# Roadmap

## Guiding principle

Modern scalable graph algorithms, classical social network analysis, network inference, and
deep Stata integration, all on the existing `nw*` command surface. No new command prefix, no
wholesale rewrites, no silent behavior changes — extend and consolidate before adding exotic new
areas, and preserve compatibility for everything already shipped.

## Recently added

**Statistical network models** now live in their own packages (all GPL-3, each requiring this
core): `nwergm` (ERGM), `nwsaom` (stochastic actor-oriented models), `nwrem` (relational event
models), `nwdynam` (Dynamic Network Actor Models), `nwalaam` (autologistic actor attribute
models, ALAAMs), `nwlsm` (latent space models) and `nwsbm` (stochastic block models). Their roadmaps are kept in their own
repositories. The core keeps the temporal/two-mode groundwork they build on. `nwalaam` models actor outcomes given a network; `nwlsm` and `nwsbm` describe a network by latent positions and by blocks. The core has also gained `nwspmatrix`, `nwdiffuse`, `nwbackbone` and `nwcompare` and the Leiden and Infomap algorithms of `nwcommunity` (3.28.0). `nwbackbone` gained eleven further methods for valued networks (3.65.0).

**Cohesive subgroups and graph structure**: k-cores, cliques, k-plexes, n-cliques/n-clans,
k-components, and a full multi-level Moody-White cohesive-blocking hierarchy (`nwcohesion`);
lambda sets (edge connectivity, `nwlambda`); classical factions/blockmodeling (`nwfactions`,
`nwcoreperiphery`); CONCOR (`nwconcor`).

**Centrality, similarity, and inference**: common-neighbor similarity indices (Jaccard, Dice,
cosine, Adamic-Adar); walk-counting Katz/Bonacich centrality; PageRank and random-walk hitting
times; Louvain, Leiden, Infomap and label-propagation community detection; assortativity (Newman 2002); induced/endogenous/exogenous centrality decomposition
(Everett & Borgatti 2010) for degree, betweenness, closeness, and eigenvector centrality; max-flow,
minimum cuts, and bipartite matching; a 4-node undirected motif/graphlet census; spectral graph
analysis (Laplacian eigenstructure, algebraic connectivity, spectral bipartitioning); tie turnover/stability
between two waves of a network; degree-preserving null models for one-mode networks (random networks
from a degree sequence, tie-swap rewiring, degree-conditioned CUG tests).

**Stata-native integration**: alter/neighbor attribute aggregation directly in `nwgen`
(`mean(alter.x)`-style, with categorical proportions and multi-hop lagged exposure); dyadic
dataset export with ego/alter comparison variables; `nwqap`'s full `eclass` integration
(`estimates table`, `test`, `lincom`, `esttab`, double semi-partialling, `predict`).

**Visualization**: native SVG/PDF vector export for every plot element; Kamada-Kawai,
hierarchical (Sugiyama-style), bipartite, stress, arc, chord and hive layouts; self-loops, layers of several networks
in one picture, node borders and semi-transparent ties; interactive plots.

**Two-mode and temporal groundwork**: two-mode/bipartite status as a first-class, compositional
network property (a declaration that every derived network keeps, commands that use their two-mode form automatically on a two-mode network (`onemode` for the other), one shared refusal for the commands that cannot work on a
two-mode network, Barber's bipartite modularity, nestedness, the bipartite motifs and node positions of `bmotif` (`nwmotifs`), a within-mode null model, export and import in all four formats; see the page
on two-mode networks); temporal
metadata (`time()`/`interval()`/`eventtime()`) and slicing (`nwattime`) — the foundation the
relational-event and actor-oriented models above are built on.

**Performance**: a sparse (CSR/CSC) graph backend across the core structural commands, proven at
100,000 nodes / 1,000,000 edges with no external dependencies, with lazy, size-guarded dense
materialization as a compatibility fallback; a bespoke native (C) kernel for betweenness
centrality, roughly two to three orders of magnitude faster than the Mata implementation at
scale.

## Open

- **Temporal networks**: `nwattime` slices a temporal network at one time or over a window, and `nwtpath` describes
  time-respecting paths; most other commands still work on such a static slice and are not temporal-aware themselves.
- **Large plots**: the stress and Fruchterman-Reingold layouts run natively. The `hierarchy` layout is still slow
  for thousands of nodes, stress needs memory that grows with the square of the number of nodes, and beyond about
  1,000 nodes most of the time is Stata's own graph drawing.
- **Two-mode networks**: further indices of `bipartite::networklevel`.

## Known limitations, by design

- General (non-bipartite) matching is out of scope; `nwmatching` covers the bipartite case, where
  a much simpler exact algorithm applies.
- Networks are not automatically re-projected between one-mode and two-mode representations under
  any circumstance; a command that needs a one-mode network will error rather than guess.
