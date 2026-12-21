---
title: "nwcommands"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
---

# `nwcommands`

## What is a network?

A **network** is a set of **nodes** and the **ties** between them. Nodes can be people, organizations, countries, genes or web pages; a tie says that two nodes are related: they are friends, they trade, they cite each other, one wrote to the other. The relations are data too: a table of pupils with age and smoking status says nothing about who is friends with whom, a network records exactly that. The words below are used on every help page. A longer version with pictures is at [https://nwcommands.org/what-is-a-network](https://nwcommands.org/what-is-a-network).

**Four questions describe any network.** [nwsummarize](nwsummarize) reports the answers.

- **Direction?** --- *undirected*: if A is tied to B, B is tied to A (marriage between families). *directed*: A can name B without B naming A (friendship nominations).
- **Strength?** --- *binary*: a tie is there or not. *valued*: each tie has a number (emails sent).
- **Kinds of nodes?** --- *one-mode*: all nodes are of one kind (pupils and pupils). *two-mode*: ties run between two kinds only (people and clubs).
- **Over time?** --- *static*: one snapshot. *temporal*: several waves, or ties with times.

A **self-loop** is a tie from a node to itself. Most networks have none; nwcommands tells you when a network does.

**Two ways to write a network.** An **edge list** has one row per tie (A B, A C, B C, C D, D E): this is how most data arrive, for example from a survey that asks for up to five friends. An **adjacency matrix** is a square table with one row and one column per node; the cell in row *i* and column *j* is 1 if *i* is tied to *j* and 0 if not (the tie value in a valued network). The diagonal is empty without self-loops; in an undirected network the matrix is symmetric, in a directed one row *i* lists whom *i* names. Most measures are computed from the matrix: the **degree** of a node (its number of ties) is its row sum, and the **density** of a network is the share of all possible ties that exist.

**How nwcommands keeps a network.** Each network is an adjacency matrix in Mata together with a few facts about it; you never need to handle the matrix yourself ([nwtomata](nwtomata) copies it out if you want it).

- **name** --- `nwwebuse florentine, nwclear` loads two networks, `flomarriage` and `flobusiness`. Several networks exist side by side and most commands take the name of the network to work on (*netname*). If you leave it out, the command uses the **current network**, the one set or created most recently ([nwcurrent](nwcurrent) shows it and changes it). [nwsummarize](nwsummarize) shows what is in memory.
- **kind** --- A network knows whether it is directed, valued, two-mode or temporal, and how many nodes and ties it has: `nwsummarize flomarriage` prints all of it.
- **nodes** --- Information about the nodes lives in ordinary Stata variables, one observation per node in the order of the matrix; `_nwnode` holds the node names (see [Node attributes](nwcommands) below). So `regress`, `tabulate` and the rest of Stata work on network data unchanged, and `nwplot, color(`*var*`)` colours nodes by a variable.

**Vocabulary.** *node* (vertex, actor): one member of the network, one observation in Stata. *tie* (edge, arc, link): a relation between two nodes; *edge* is the undirected word, *arc* the directed one. *netname*: the name of a network. See also [nwnetworktypes](nwnetworktypes) for what each command does with directed, valued and two-mode networks.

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
