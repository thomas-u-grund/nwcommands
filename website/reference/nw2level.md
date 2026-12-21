---
title: "nw2level"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Network-level and level-specific indices of a two-mode network (after R's bipartite::networklevel)"
---

# `nw2level`

Network-level and level-specific indices of a two-mode network (after R's bipartite::networklevel)

## Syntax

```stata
nw2level [netname] [, ind:ex(list) high:er(#) bin:ary nonorm:alise ext:inct(random|degree) rep:s(#) seed(#) silent]
```

| | |
|---|---|
| `ind:ex(list)` | the indices to compute, by the keys of the table below, or `all`; the default is every index of the table except `meanlinks` |
| `high:er(#)` | the mode whose nodes form the higher level (the columns of the web), 1 or 2; default `higher(2)` |
| `bin:ary` | weight the nodes of a level equally in the level-specific means (R: `weighted = FALSE`) |
| `nonorm:alise` | raw instead of normalised C score and togetherness (R: `normalise = FALSE`) |
| `ext:inct(random\|degree)` | order of the primary extinctions for `extslope` and `robustness`; default `random` |
| `rep:s(#)` | number of random extinction sequences averaged; default 100 |
| `seed(#)` | random-number seed for the extinction sequences |
| `silent` | suppress the output |

## Description

`nw2level` computes, for a two-mode network, the indices that R's `bipartite::networklevel()` (Dormann, Fruend, Bluethgen and Gruber 2009) reports for a web: connectance, web asymmetry, links per species, compartments, nestedness, specialisation and evenness measures, H2', and, separately for the two levels, shared partners, cluster coefficients, niche overlap, togetherness, the C score, the V ratio, extinction slopes and robustness, partner diversity and generality. The network is read as a web: mode 1 nodes are the rows and mode 2 nodes the columns of the tie matrix, and the columns are R's "higher level" (HL), the rows its "lower level" (LL). Use `higher(1)` when the nodes of mode 1 are the higher level. Tie values are the interaction frequencies of the web; ties of value 0 are absent, and a negative value is refused. Empty rows and columns are dropped first, as `networklevel()` does.

The numbers equal those of `bipartite` 2.24 to 6 digits for every index except the ones listed under *Deviations from R*. Related two-mode commands: [nw2nested](nw2nested) (NODF and C-score, with the C-score of either mode), [nw2degree](nw2degree), [nw2clustering](nw2clustering), [nw2motifs](nw2motifs) (bipartite motifs), [nw2project](nw2project).

A network made with `nw2set, mat()` gets the columns of the matrix as mode 1 and the rows as mode 2. To compute for it what R computes for the same matrix as a web (rows = lower level), use `higher(1)`.

## Options

`index(list)` keys of the indices wanted (see below), separated by spaces; `index(all)` adds `meanlinks`. A key such as `clustcoef` that exists both for the network and for the levels returns both.

`higher(#)` chooses which mode is the higher level. The results with the suffix `_hl` belong to it, those with `_ll` to the other mode.

`binary` gives every node of a level the same weight in the level-specific means of the cluster coefficient, partner diversity and generality (`networklevel(weighted = FALSE)`); the ties themselves keep their values.

`nonormalise` reports the mean number of checkerboard units (C score) and the mean togetherness without division by their maximum (`networklevel(normalise = FALSE)`).

`extinct()`, `reps()` and `seed()` control the simulated extinction (`second.extinct()` of `bipartite`): the nodes of the higher level go extinct one by one, in random order or the most connected first (ties broken at random), and a node of the other level goes extinct when it has lost all its partners. `extslope` is the exponent *a* of the curve *y = 1 - x^a* fitted to the survival of the other level and `robustness` the area under that curve (Burgos et al. 2007). The default random sequence is averaged over `reps()` runs (R's `nrep`); two runs of R and of `nw2level` agree only up to the simulation error.

## Indices

Keys of `index()`, the name in R's `networklevel()`, and the stored result. Level-specific indices are stored with the suffixes `_hl` (higher level) and `_ll` (lower level).

| Key | R name; remark |
|:---|:---|
| `connectance` | connectance |
| `webasym` | web asymmetry; (columns - rows) / (columns + rows) |
| `linksper` | links per species |
| `ncompart` | number of compartments |
| `compdiv` | compartment diversity; missing with one compartment |
| `clustcoef` | cluster coefficient of `bipartite::networklevel()` (network: median over the columns; levels: weighted mean). It is not the coefficient of [nwclustering](nwclustering) on a two-mode network (Opsahl 2013, `tnet::clustering_tm`); the two measures differ |
| `nodf` | NODF, percent (the same number as [nw2nested](nw2nested)) |
| `wnodf` | weighted NODF, percent |
| `specrad` | spectral radius of the full adjacency matrix |
| `isa` | interaction strength asymmetry (Bluethgen's method) |
| `sa` | specialisation asymmetry (Bluethgen's method) |
| `linkdens` | linkage density, quantitative |
| `wconn` | weighted connectance |
| `fisher` | Fisher alpha (missing when every cell is a singleton) |
| `shannon` | Shannon diversity of the interactions |
| `interevenness` | interaction evenness |
| `alatalo` | Alatalo interaction evenness |
| `h2` | H2' (Bluethgen et al. 2006; needs integer tie values for R's integer search; other values use the real-valued form) |

- **`connectance`** --- connectance
- **`webasym`** --- web asymmetry; (columns - rows) / (columns + rows)
- **`linksper`** --- links per species
- **`ncompart`** --- number of compartments
- **`compdiv`** --- compartment diversity; missing with one compartment
- **`clustcoef`** --- cluster coefficient of `bipartite::networklevel()` (network: median over the columns; levels: weighted mean). It is not the coefficient of [nwclustering](nwclustering) on a two-mode network (Opsahl 2013, `tnet::clustering_tm`); the two measures differ
- **`nodf`** --- NODF, percent (the same number as [nw2nested](nw2nested))
- **`wnodf`** --- weighted NODF, percent
- **`specrad`** --- spectral radius of the full adjacency matrix
- **`isa`** --- interaction strength asymmetry (Bluethgen's method)
- **`sa`** --- specialisation asymmetry (Bluethgen's method)
- **`linkdens`** --- linkage density, quantitative
- **`wconn`** --- weighted connectance
- **`fisher`** --- Fisher alpha (missing when every cell is a singleton)
- **`shannon`** --- Shannon diversity of the interactions
- **`interevenness`** --- interaction evenness
- **`alatalo`** --- Alatalo interaction evenness
- **`h2`** --- H2' (Bluethgen et al. 2006; needs integer tie values for R's integer search; other values use the real-valued form)

- **`nspecies`** --- number of species of the level
- **`meanlinks`** --- mean number of links (not in R's `networklevel()` output; weighted mean of the degrees)
- **`shared`** --- mean number of shared partners
- **`wclustcoef`** --- weighted cluster coefficient (Opsahl 2013, arithmetic-mean weights)
- **`nicheoverlap`** --- niche overlap (Horn-Morisita)
- **`togetherness`** --- togetherness (Stone and Roberts)
- **`cscore`** --- C score, mean over pairs of nodes of the level
- **`vratio`** --- V ratio
- **`discrepancy`** --- discrepancy
- **`extslope`** --- extinction slope
- **`robustness`** --- robustness
- **`fc`** --- functional complementarity (total branch length of the average-linkage tree of the Euclidean distances)
- **`partnerdiv`** --- partner diversity
- **`generality`** --- generality of the higher level (`_hl`) and vulnerability of the lower level (`_ll`)

*Not computed:* modularity Q (`computeModules()` is a stochastic search), nestedness temperature, the weighted nestedness WINE and the fitted degree distributions of R.

*Deviations from R.* `fisher`: R solves with `uniroot()` and is exact to about 1e-4; `nw2level` solves to machine precision. `extslope` and `robustness`: R fits with `nls()` (convergence 1e-5) and integrates with `integrate()` (tolerance 1e-4); `nw2level` fits and integrates exactly, so the results of a sequence with no random element (`extinct(degree)` on a web without tied degrees) agree to about 1e-5, and random sequences agree up to simulation error. `h2`: R breaks ties of its integer search at random and returns one of two values on some webs; `nw2level` takes the first candidate. `wclustcoef`, `sa` and `h2` grow quickly with the number of nodes; use `index()` to leave them out for large networks.

## Examples

Setup: the Southern women (18 women, 14 events); the women are mode 1, the events the higher level

```stata
. nwwebuse davis, nwclear
```
All indices

```stata
. nw2level davis
```
Some indices

```stata
. nw2level davis, index(connectance webasym nodf cscore togetherness)
```
A weighted web as a matrix: rows are plants, columns pollinators; for a network made by `nw2set, mat()` these are mode 2 and mode 1

```stata
. nwclear
. mata: X = (5,0,2,0 \ 0,3,1,1 \ 4,0,0,6 \ 1,1,0,0)
. nw2set, mat(X) name(web)
. nw2level web, higher(1) index(shannon interevenness h2 shared robustness) seed(1)
. return list
```

## Stored results

`nw2level` stores in `r()`, for every index asked for:

- **Scalars**
- **`r(`*key*`)`** --- each network-level index
- **`r(`*key*`_hl)`, `r(`*key*`_ll)`** --- each level-specific index
- **`r(n_higher)`, `r(n_lower)`** --- number of nodes of the higher and the lower level after the empty ones are dropped
- **`r(higher)`** --- the mode chosen as higher level

- **Macros**
- **`r(netname)`** --- name of the network

## Network types

**Directed:** not applicable. **Valued:** yes, the tie values are the interaction frequencies; the binary indices read presence only. **Two-mode:** yes - the command needs a two-mode network and stops on a one-mode one. **Signed:** a negative tie is refused. See [nwnetworktypes](nwnetworktypes).

## References

Blüthgen, N., F. Menzel, and N. Blüthgen. 2006. Measuring specialization in species interaction networks. *BMC Ecology* 6: 9.

Burgos, E., H. Ceva, R. P. J. Perazzo, M. Devoto, D. Medan, M. Zimmermann, and A. M. Delbue. 2007. Why nestedness in mutualistic networks? *Journal of Theoretical Biology* 249: 307-313.

Dormann, C. F., J. Fründ, N. Blüthgen, and B. Gruber. 2009. Indices, graphs and null models: analyzing bipartite ecological networks. *The Open Ecology Journal* 2: 7-24.

Opsahl, T. 2013. Triadic closure in two-mode networks: redefining the global and local clustering coefficients. *Social Networks* 35: 159-167.

Stone, L., and A. Roberts. 1990. The checkerboard score and species distributions. *Oecologia* 85: 74-79.

## Also see

- psee
- [nw2nested](nw2nested), [nw2set](nw2set), [nw2degree](nw2degree), [nw2clustering](nw2clustering), [nw2motifs](nw2motifs), [nw2project](nw2project), [nwnetworktypes](nwnetworktypes)

---

*nwcommands version 3.61.3, 21 December 2026* ([check your installed version](nwversion))
