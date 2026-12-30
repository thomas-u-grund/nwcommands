<p align="center"><img src="website/assets/images/nwcommands-logo.png" alt="nwcommands" width="450"></p>

# nwcommands

**Version 3.66.0** (30 December 2026)

Network analysis for Stata — 162 commands for importing, generating, describing,
analyzing, and visualizing networks, alongside Stata's own regular
data commands.

```stata
. nwwebuse florentine, nwclear
. nwplot flomarriage, label(_nwnode)
. nwbetween flomarriage, generate(between)
```

```
    Betweenness centrality
    (undirected network)

    Variable |        Obs        Mean    Std. dev.       Min        Max
-------------+---------------------------------------------------------
     between |         16        9.75    12.30056          0       47.5
```

That is the marriage network of the Florentine families (16 families, 20 ties) and the betweenness of each family.

The core is the base of a family of seven statistical-model packages (table below), which follow established R packages.

## The nwcommands family

| Package | Models | Follows | Repository |
|---|---|---|---|
| nwcommands | core: networks, import/export, descriptives, centrality, community detection, QAP, plots | | this repository |
| nwsaom | stochastic actor-oriented models | RSiena | [nwsaom](https://github.com/thomas-u-grund/nwsaom) |
| nwergm | exponential random graph models | ergm | [nwergm](https://github.com/thomas-u-grund/nwergm) |
| nwdynam | dynamic network actor models | goldfish | [nwdynam](https://github.com/thomas-u-grund/nwdynam) |
| nwrem | relational event models | relevent | [nwrem](https://github.com/thomas-u-grund/nwrem) |
| nwalaam | autologistic actor attribute models | ALAAMEE, MPNet | [nwalaam](https://github.com/thomas-u-grund/nwalaam) |
| nwsbm | stochastic block models | sbm, blockmodels, greed | [nwsbm](https://github.com/thomas-u-grund/nwsbm) |
| nwlsm | latent space models | latentnet | [nwlsm](https://github.com/thomas-u-grund/nwlsm) |

Every model package is a separate repository with its own README, manual and tests. It needs the core, never another model package; the core needs none of them. Which package suits which question: <https://nwcommands.org/which-package/>.

## Native plugins

The core and the model packages ship compiled plugins for macOS, Linux and Windows, built by the GitHub Actions workflow `.github/workflows/build-plugins.yml`, and the C source. The C source: `net get nwcommands, from(https://nwcommands.org/net/)` (or `net get <package>` for a model package) copies it, and it is in `native/` of each repository. If a shipped plugin is missing for a platform, is older than the `.ado` files or does not load, `nwinstall, buildplugin(all)` compiles the plugins on your computer (macOS, Linux and Windows; needs a C compiler, and on Windows the free Build Tools for Visual Studio, which the command finds by itself). The Mata libraries are built with Stata 17; if one of them does not load in your Stata (r(3499), for example after a library was built by a newer Stata), `nwinstall, buildmata(all)` rebuilds them with your own Stata (fallback and repair; it clears the data and the Mata objects in memory).

## What's here

- **Import / export**: edgelists, adjacency matrices, UCINET/Pajek-style formats
  (`nwfromedge`, `nwimport`, `nwset`, `nwexport`, ...).
- **Generators**: random, small-world, preferential-attachment, lattice, and expression-based
  networks (`nwrandom`, `nwsmall`, `nwpref`, `nwlattice`, `nwgenerate`, ...).
- **Structural analysis**: centrality, components, cliques/k-plexes/k-cores, cohesive
  subgroups, community detection, structural equivalence, QAP, and more (see
  `help nwtopical` once installed for the full, organized command index).
- **No external packages.** The core commands need nothing but Stata (17 or later, see the Installation section) and this package: no SSC
  packages (`gsample`, `moremata`, `labellist` and `tabplot` are replaced by built-in code; they used to be
  installed silently on first use), no internet after installation, and nothing is written to your PLUS directory.
- **Statistical network models** live in separate packages that build on this one (all GPL-3):
  `nwergm` (exponential-family random graph models), `nwsaom` (stochastic actor-oriented
  models), `nwrem` (relational event models), `nwdynam` (Dynamic Network Actor Models), `nwalaam`
  (autologistic actor attribute models), `nwlsm` (latent space models) and `nwsbm` (stochastic block models).
  Install each with `net install <name>, from(https://raw.githubusercontent.com/thomas-u-grund/<name>/main/)` after the core.
  They are separate packages, so they are not part of the core: installing or updating `nwcommands`
  never replaces them.
- **Example data**: real networks to try the commands on, loaded with `nwwebuse` (list: `help netexample`;
  sources and licences: the website page "Data sets"). They include two two-mode
  data sets: `davis` (Davis, Gardner and Gardner 1941, the Southern women: 18 women, 14 events, 89 ties;
  no licence stated for the data) and `ftdirectors_se` (Swedish company directors, a subset of
  Evtushenko and Gastner, doi:10.5281/zenodo.3553442, CC BY 4.0: 5,092 directors, 455 companies, 5,669 ties).
  There are also three signed networks (positive and negative ties): `senate114` and `senate93` (US Senate
  co-sponsorship networks of the 114th and 93rd Congress, Neal 2020, doi:10.6084/m9.figshare.8096429, CC BY 4.0;
  the signs are inferred by a statistical model, not observed likes) and `gahuku` (Read 1954: alliances and
  enmities among 16 tribes of New Guinea; no licence stated for the data).
  The US airport networks `usair` (the 50 best connected airports) and `usair_full` (648 airports, 7,702 directed
  scheduled passenger routes in 2025) are built from tables of the US Bureau of Transportation Statistics; sources and licences are on the website page "Data sets".
- **Visualization**: static plots and network movies (`nwplot`, `nwmovie`).
- **Dialog boxes**: 148 dialogs covering nearly every command, reachable via Stata's own
  "Network analysis" menu (set up by `nwinstall, all` and `nwinstall, everything`, or later by `nwinstall, gui`; or `db <command>` directly) — for
  users who prefer point-and-click to typing syntax.

Every command works alongside ordinary Stata variables — a network can be loaded as Stata
variables when you want to (`nwload`, or the `xvars` option many generators accept), but this
is opt-in, not automatic, so building and analyzing a network never has to spend Stata's own
variable budget unless you ask it to.

## Installation

```stata
. net install nwcommands, from(https://nwcommands.org/net/) replace
. nwinstall, all
```

**Install count.** `nwinstall` sends one anonymous count (version, kind of install, first installation or update, operating system, Stata version; no IP address, no ID) when a download install has finished, because GitHub does not count these downloads. Turn it off with `nwinstall, all noping`, `global NW_NOPING 1` in your `profile.do`, or `DO_NOT_TRACK=1`; see `help nwinstall` (section Privacy). The code of the counter is in `tools/nwstats`.

**Requirements.** Stata 17 or later (Stata/BE is enough). Tested on macOS with Stata 17, 18 and 19. The Mata library is built with Stata 17, the oldest tested version, because a library built by a newer Stata is ignored by older ones; Stata 16 and older have not been tested and are not expected to work.

The first line installs just `nwinstall` itself and the landing help topics; `nwinstall,
all` then downloads everything else — every command, all help files, and all 148 dialog
boxes — and sets up a "Network analysis" menu in Stata's own User menu (one line in your
`profile.do`, written only once), so every command is reachable through a dialog box, not just
the command line. Add `nogui` to leave the menu out. `nwinstall, everything` does the same for
the core and the seven model packages (the commands `nwinstall, models` and `nwinstall, modelpkg(<name>)` add them to an installed core). See `help nwinstall` for the full option reference.

**No internet access or admin rights?** `nwinstall, localcopy` installs by copying files
directly from an nwcommands folder you already have (zip, USB drive, shared network drive) into
your own PERSONAL ado directory — no download, no admin rights needed. See the "Computers
without internet access or admin rights" section of `help nwinstall`.

Or, to track the repository directly (recommended during active development — `net install`
snapshots a point in time, an `adopath` addition always reflects the latest commit):

```stata
. adopath + "/path/to/nwcommands"
```

```sh
git clone https://github.com/thomas-u-grund/nwcommands.git
```

The repository's own top level *is* the Stata package directory — every `.ado`/`.sthlp` file
sits at the root, deliberately, matching how a plain `net install`-able Stata package is laid
out (one flat directory Stata's own `adopath` can point at directly) rather than a
`src/`-style layout. `help nwtopical` (once on your `adopath`) is the full, organized command
index; `help nwintro` covers general concepts, conventions, and — importantly — realistic
guidance on what network sizes are actually feasible for which commands.

**Branches**: `main` is the current, tested release — install/point at this by default (the
model packages nwsaom, nwergm, nwdynam, nwrem, nwalaam, nwlsm and nwsbm also use `main`). `develop` is where active work
happens and is merged into `main` once a batch of changes is regression-tested. `master` is an
exact copy of `main`, kept so that older install lines and links keep working; it is updated
automatically.

## Performance

Two backends exist for the commands where it matters, chosen automatically and transparently —
there is nothing to configure, and results are identical either way:

- **A sparse-native Mata graph representation** for the core structural commands (`nwfromedge`,
  `nwcomponents`, `nwdegree`, `nwneighbor`, `nwclustering`, and the other traversal commands listed
  in `help nwintro`), with no external dependencies. Measured end to end in Stata/BE (not MP) on a
  shared Mac, random directed network with 10 ties per node, seconds:

  | nodes / ties | `nwfromedge` | `nwdegree` | `nwcomponents` | `nwneighbor` (1 node) | `nwclustering` |
  |---|---|---|---|---|---|
  | 10,000 / 100,000 | 0.3 | 0.05 | 0.05 | 0.06 | 0.8 |
  | 25,000 / 250,000 | 0.8 | 0.13 | 0.12 | 0.13 | 2.0 |
  | 40,000 / 400,000 | 1.2 | 0.16 | 0.16 | 0.14 | 3.6 |
  | 100,000 / 1,000,000 | 3.7 | 0.5 | 0.5 | 0.4 | 16 |

  Building with automatic directed/undirected detection (no `directed` option) took 8.8 s at
  100,000 nodes, `forceundirected` 14 s. None of these builds the dense N x N matrix.
  Saving and exchanging a big network also works (same random networks, same machine, load average
  about 5, seconds; `nwtoedge, compress` and `nwsave` list only the stored ties):

  | nodes | `nwtoedge, compress` | `nwfromedge` of that list | `nwsave` (file) | `nwuse` | `nwappend` |
  |---|---|---|---|---|---|
  | 25,000 | 2.0 | 3.3 | 2.7 (30 MB) | 4.4 | 4.0 |
  | 40,000 | 2.9 | 5.6 | 6.4 (49 MB) | 10.4 | 10.4 |
  | 100,000 | 14.7 | 20.2 | 14.8 (124 MB) | 28.1 | 36.4 |

  Commands that still need the full adjacency matrix (for example the all-pairs `nwgeodesic`,
  uncompressed `nwtoedge`, `nwsimilar`, two-mode networks, most weighted-distance commands) are
  refused above 20,000 nodes (or earlier, when their matrices would not fit in 12 GB) with a
  message that names an alternative; the other commands were audited at 100,000 nodes.
- **Compiled native (C) kernels** (Stata plugins, source in `native/`) for the specific
  operations where Stata's own Mata interpreter is the actual bottleneck, not the algorithm:
  betweenness centrality. Falls back to an equivalent,
  fully-supported pure-Mata implementation on any platform without a compiled plugin for it.

`help nwintro` (section "Limitations and feasible network sizes") is the practical,
evidence-based summary of what to expect at various network sizes.

## Development

- `cscripts/` — more than 300 regression test do-files (`test_*.do`), one per command family, run in both "dev mode" (against
  the Mata source directly, `do unw_core.do`) and "production mode" (against the compiled
  `lib/lnwcommands.mlib`, mirrored under `lib/cscripts_prod/`, a gitignored build artifact).
- `native/` — C sources for the native plugin `nwgraph.c` and the `nwedit_viewer` launcher, with
  their own `Makefile`; `.github/workflows/build-plugins.yml` builds and commits all three
  platforms' binaries on push.
- `lib/build.do` — rebuilds `lib/lnwcommands.mlib` from `unw_core.do` (run from the repository root).

## Documentation

- In Stata: `help nwcommands`, `help nwtopical` (the organized command index), `help nwintro` (concepts, conventions, feasible network sizes), `help nwinstall`.
- Website: <https://nwcommands.org> with tutorials (<https://nwcommands.org/tutorials/>), a reference page for every command (<https://nwcommands.org/reference/>), the example data sets (<https://nwcommands.org/datasets/>) and the pages of every model package.

## How to cite

See `CITATION.cff` (GitHub shows a "Cite this repository" box) and <https://nwcommands.org/citing/>, which also lists the manuals of the model packages. Report the version printed by `nwversion`.

## Contributing and issues

Bug reports, questions and suggestions are welcome as [GitHub issues](https://github.com/thomas-u-grund/nwcommands/issues); please include the output of `nwversion` and a small example that reproduces the problem. Changes go to the `develop` branch.

## License and author

nwcommands is free software under the GNU General Public License, version 3 (see `LICENSE` and `NOTICE.md`). The model packages nwsaom, nwergm, nwdynam, nwrem, nwalaam, nwlsm and nwsbm are separate packages under the same license. Author: Thomas U. Grund, RWTH Aachen University, <https://www.grund.co.uk>.
