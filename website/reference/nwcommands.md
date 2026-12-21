---
title: "nwcommands"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
---

# `nwcommands`

## Node attributes

Node attributes are ordinary Stata variables: **row i of the data belongs to node i of the network**, and the variable `_nwnode` holds the node's name. Declare the network first, then merge attributes by name, and do not rename or edit `_nwnode`. [nwattributes](nwattributes) explains this in full: the node order, what happens after `sort` and `merge`, and how several networks share the data. **Read it before analyzing your own data.**

## Installation

If you have installed only the package `nwcommands` so far, `nwinstall, all` downloads the commands, help files and dialog boxes; see [nwinstall](nwinstall). [nwversion](nwversion) shows the installed version.

The same command installs the companion package [nwknotly](https://thomas-u-grund.github.io/knotly/), which collects network data live in class or in a survey.

## Statistical network models

The statistical models are separate packages that need this core. Install them with `nwinstall, models`.

- **[nwsaom](https://nwcommands.org/nwsaom/)** --- Stochastic actor-oriented models (SAOM): network and behavior dynamics between observed waves
- **[nwergm](https://nwcommands.org/nwergm/)** --- Exponential random graph models (ERGM) for cross-sectional networks
- **[nwdynam](https://nwcommands.org/nwdynam/)** --- Dynamic network actor models (DyNAM): choice and rate models for event sequences
- **[nwrem](https://nwcommands.org/nwrem/)** --- Relational event models (REM) for timed interaction events
- **[nwalaam](https://nwcommands.org/nwalaam/)** --- Autologistic actor attribute models (ALAAM): explaining actor outcomes from the network
- **[nwsbm](https://nwcommands.org/nwsbm/)** --- Stochastic block models (SBM) for network ties, fitted by variational EM
- **[nwlsm](https://nwcommands.org/nwlsm/)** --- Latent space models for network ties and social influence, fitted by MCMC

## Manual

The core is documented by these help files and at [https://nwcommands.org](https://nwcommands.org). Each model package has a user manual of its own, archived at Zenodo; its help file gives the address.

## Version

[nwversion](nwversion) shows the installed version of the core and of every installed model package. Quote it when reporting an analysis.

## Author

Thomas U. Grund, RWTH Aachen University  
 [thomas.u.grund@gmail.com](mailto:thomas.u.grund@gmail.com)  
[https://github.com/thomas-u-grund/nwcommands](https://github.com/thomas-u-grund/nwcommands)

Questions and bug reports: [https://nwcommands.org/help/](https://nwcommands.org/help/). How to cite: [[NW-1.7]](nwintro). nwcommands is free software under the GNU General Public License, version 3, as are the model packages.

## Also see

[nwintro](nwintro), [nwtopical](nwtopical), [nwinstall](nwinstall), [nwversion](nwversion)

---

*nwcommands version 3.61.1, 21 December 2026* ([check your installed version](nwversion))
