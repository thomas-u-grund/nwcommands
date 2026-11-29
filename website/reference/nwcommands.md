---
title: "nwcommands"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
---

# `nwcommands`

## Node attributes

Node attributes are ordinary Stata variables: **row i of the data belongs to node i of the network**, and the variable `_nwnode` holds the node's name. Declare the network first, then merge attributes by name, and do not rename or edit `_nwnode`. [nwattributes](nwattributes) explains this in full: the node order, what happens after `sort` and `merge`, and how several networks share the data. **Read it before analyzing your own data.**

## Installation

If you have installed only the package `nwcommands` so far, `nwinstall, all` downloads the commands, help files and dialog boxes; see [nwinstall](nwinstall). [nwversion](nwversion) shows the installed version.

## Statistical network models

The statistical models are separate packages that need this core. Install them with `nwinstall, models`.

- **[nwsaom](https://nwcommands.org/nwsaom/)** --- Stochastic actor-oriented models (SAOM): network and behavior dynamics between observed waves
- **[nwergm](https://nwcommands.org/nwergm/)** --- Exponential random graph models (ERGM) for cross-sectional networks
- **[nwdynam](https://nwcommands.org/nwdynam/)** --- Dynamic network actor models (DyNAM): choice and rate models for event sequences
- **[nwrem](https://nwcommands.org/nwrem/)** --- Relational event models (REM) for timed interaction events
- **[nwalaam](https://nwcommands.org/nwalaam/)** --- Autologistic actor attribute models (ALAAM): explaining actor outcomes from the network

## Author

Thomas U. Grund, RWTH Aachen Universitybreak [thomas.u.grund@gmail.com](mailto:thomas.u.grund@gmail.com)break browse "https://github.com/thomas-u-grund/nwcommands"

Questions and bug reports: browse "https://nwcommands.org/help/". How to cite: [[NW-1.7]](nwintro). nwcommands is free software under the GNU General Public License, version 3, as are the model packages.

---

*nwcommands version 3.40.0, 29 November 2026* ([check your installed version](nwversion))
