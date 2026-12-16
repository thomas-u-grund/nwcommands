---
title: "nwdraw"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Draw a network on screen and send it to Stata"
---

# `nwdraw`

Draw a network on screen and send it to Stata

## Syntax

```stata
Draw a new network, or change one that exists
nwdraw [netname] [, options]
Read a drawing that was saved as a file
nwdraw using filename [, name(name) replace nwclear]
```

| | |
|---|---|
| `name(name)` | name of the network that is made; default: the network you opened, or **drawn** |
| `replace` | overwrite a network of that name |
| `dir:ected` | a new drawing starts with directed ties (there is also a box in the window) |
| `attr:ibutes(varlist)` | node variables of the network to show and change in the window |
| `map` | draw on a network map with rings around "you" |
| `sec:tors(words)` | the sectors of the map; default `family friends work others` |
| `rin:gs(# \| words)` | number of rings, or one name for each from the inside out; default `3` |
| `kin:ds(words)` | several kinds of ties, for example `support conflict` |
| `col:or()`, `sym:bol()`, `si:ze()`, `lay:out()`, `lab:el()` | a network that exists is shown as [nwplot](nwplot) draws it; these are its options. See also [nwedit](nwedit) |
| `nwclear` | remove the networks and data in memory first (new drawings) |
| `sch:eme(name)` | graph scheme that gives the node colours; default `s1network`, as in [nwplot](nwplot) |

## Description

`nwdraw` opens a window in which you draw a network with the mouse. When you press **Send to Stata**, the network is created in Stata, together with variables for the nodes. Stata waits while the window is open; closing the window, or **Break**, cancels. Nothing is changed unless you send.

## In the drawing window

- **Add a node** --- click on empty space and type its name
- **Tie two nodes** --- drag from the small circle on one node to the other
- **Move** --- drag a node
- **Zoom and look around** --- pinch to zoom; drag empty space or scroll with two fingers; the buttons **+**, **-** and **Fit**
- **Edit** --- click a node (name, group colour, attributes) or a tie (value)
- **Delete** --- select a node or tie and press the Delete key
- **New attribute** --- type its name, for example **age**, and press **Add**; then fill it in node by node
- **Kinds of ties** --- type names such as **support, conflict** and press **Add**; new ties get the marked kind. Type a new name in the box below the kinds to rename the marked kind, or press **Delete**: its ties stay as ordinary ties
- **Colour of ties** --- under the kinds of ties, choose the colour of the marked kind (of all ties, if there are no kinds); ties are grey unless chosen. The colours appear in the picture (**Save as JPEG**, **Save as EPS**) but are not stored in Stata
- **Shape and colour** --- click a node and choose
- **Interview map** --- tick the box, and type the names of rings and sectors
- **Save a picture** --- **Save as JPEG** or **Save as EPS**: the drawing as it is, without the handles, cut to its size (a map with all its rings). The window stays open. In EPS, names are set in Helvetica; letters outside Western European (Latin-1) print as ?

## What arrives in Stata

The network, with the names as node names, and these variables in the rows of the nodes:

- **`nwd_group`** --- the colour, 1 to 6 (the colours of [nwplot](nwplot): red first; those of its graph scheme)
- **`nwd_shape`** --- circle, square, triangle or diamond
- **`nwd_x`, `nwd_y`** --- the position, for `nwplot, nodexy(nwd_x nwd_y)`
- **`nwd_ring`, `nwd_sector`** --- network maps only
- **`nwd_ego`** --- network maps only: 1 if tied to "you"
- **attributes** --- one variable for each, numeric if all entries are numbers

With two or more kinds of ties you get one network for each, named after the network and the kind (for example `drawn_support`), and the network itself, which holds every pair with a tie of any kind (with the largest value). With one kind of tie there is only the network itself. When you open the network again, the kinds are loaded from these networks.

When you change an existing network, it is replaced by what you send, also if it is valued or directed. Networks of up to 300 nodes can be edited; two-mode and temporal networks cannot.

## Network maps

With `map`, the window shows the kind of network map that is used in interviews: the person asked ("you") in the middle, rings around them, and sectors. Place the people close to or far from the middle, in the sector where they belong, and tie those who know each other. `nwd_ring` is 1 for the innermost ring (a value one above the number of rings means outside the last ring) and `nwd_sector` holds the name of the sector. The person in the middle is not a node of the network; tick **Tied to you** on a node (or drag from its small circle to the middle) to record a tie to you.

## Examples

Draw a small network and plot it where you put the nodes

```stata
. nwdraw, nwclear
. nwplot drawn, nodexy(nwd_x nwd_y) label(_nwnode)
```
Change an existing network

```stata
. nwwebuse florentine, nwclear
. nwdraw flomarriage, attributes(wealth)
```
A network map with three sectors

```stata
. nwdraw, nwclear map sectors(family work friends) rings(close medium distant) kinds(support conflict) name(ego1)
```

## Requirements

The drawing window is the one of `nwplot, interactive`. Where it is not available, the page opens in your web browser; **Send to Stata** then saves a file that `nwdraw using` reads.

## Also see

- psee
- [nwplot](nwplot), [nwimport](nwimport), [nwfromego](nwfromego), [nwtopical](nwtopical)

---

*nwcommands version 3.58.0, 16 December 2026* ([check your installed version](nwversion))
