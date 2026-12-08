---
title: "nwlattice"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Generate a lattice network"
---

# `nwlattice`

Generate a lattice network

## Syntax

```stata
nwlattice
 cols rows
,
[undirected
xwrap
ywrap
name(newnetname)
replace
vars(newvarlist)
stub(string)
labs(lab1 lab2 ...)
xvars
ntimes(int)]
```

| | |
|---|---|
| *`cols`* | number of columns in lattice; first positional argument |
| *`rows`* | number of rows in lattice; default = 1 if omitted |
| `xwrap` | wrap horizontally |
| `ywrap` | wrap vertically |
| `undirected` | generate an undirected network; default = directed |
| `name`(*[newnetname](newnetname)*) | name of the new network; default = *lattice* |
| `replace` | overwrite a network of the name given in `name()` if it exists; see [nwoptions](nwoptions) |
| `vars`(*`newvarlist`*) | new variables that are used for the network |
| `stub`(*string*) | stub of the variable names when `vars()` does not give one name per node; default = *lattice* |
| `labs`(*lab1 lab2 ...*) | node labels |
| `xvars` | generate Stata variables for the network |
| `ntimes(int)` | number of networks to be generated; default = 1 |
| `noreplace` | reserved; has no effect (a network named in `name()` is only overwritten with `replace`) |

## Description

`nwlattice` generates a lattice network. Each node is connected to maximally four other nodes. With options *xwrap* and *ywrap* each node is connected to exactly four other nodes.

## Network types

**Directed:** the default; `undirected` makes an undirected lattice. **Valued:** not applicable (the lattice is binary). **Two-mode:** not applicable (the network is one-mode). **Signed:** not applicable. See [nwnetworktypes](nwnetworktypes).

## Examples

```stata
. nwclear
. nwlattice 4 4
. nwplot, label(_nwnode)

. nwclear
. nwlattice 4 4, xwrap ywrap
. nwplot, layout(grid) label(_nwnode)
```

## Stored results

- **nwlattice** stores the following in **r()**:

- **Macros**
- **r(netlist)** --- list of new networks

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [How did it grow?](/play/growing/): Three networks, three growth rules. Which rule made which? Then read [Tutorial 7: Generating Networks](/tutorials/07-generating-networks/).
<!-- try-it-first: end -->

## Also see

- [nwpref](nwpref), [nwrandom](nwrandom), [nwring](nwring), [nwsmall](nwsmall)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
