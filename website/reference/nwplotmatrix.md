---
title: "nwplotmatrix"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Plot a network as sociomatrix"
---

# `nwplotmatrix`

Plot a network as sociomatrix

## Syntax

```stata
nwplotmatrix
[netname] 
[,
sortby(varname)
group(varname, [connect_options])
label_options
patch_options
twoway_options]
```

| | |
|---|---|
| `tievalue` | show tie values as text inside patches |

## Description

This command plots a network as a sociomatrix. To plot a part of a network, make it first with [nwsubset](nwsubset). It gives a lot of flexibility to control all elements in a network plot. Furthermore, it is compatible with **schemes()** and accepts all `twoway_options`.

This loads the [Florentine data](netexample) and makes a simple matrix plot.

```stata
. nwwebuse florentine, nwclear
. nwplotmatrix flomarriage, lab
```
The look and feel of the axis labels can be changed with the `twoway_options` `ylabel()` and `xlabel()`:

```stata
. nwplotmatrix flomarriage, lab ylabel(,labsize(tiny)) xlabel(,labsize(tiny))
```
The following uses the values stored in variable **wealth** as labels.

```stata
. nwplotmatrix flomarriage, label(wealth)
```
The y-axis and the x-axis can be controlled independently from each other, for example:

```stata
. nwplotmatrix flomarriage, lab ylabel(,labsize(tiny)) xlabel(,labsize(vsmall))
```
It can be useful to sort the nodes of the network before plotting a sociomatrix. This example sorts the nodes according to the values in variable *wealth*.

```stata
. nwplotmatrix flomarriage, label(wealth) sortby(wealth)
```
The command accepts all normal `twoway_options`, e.g.

```stata
. nwplotmatrix flomarriage, scheme(s1mono) title("mynet")
```
One can also overwrite the colors used for the plot:

```stata
. nwplotmatrix flomarriage, scheme(s1mono) colorpalette(black) background(yellow) lcolor(red)
```
The command also allows to display the tie values inside the patches. The look and feel of these values is controlled with  **tievalueopt()**.

```stata
. nwplotmatrix flomarriage, tievalue
. nwplotmatrix flomarriage, tievalue tievalueopt(mlabsize(tiny) mlabcolor(yellow))
```
The option `group(varname)` sorts the nodes by `varname` first and then adds lines to the sociomatrix to separate groups from each other. Within a group, the order follows `sortby()`. The example generates the variable seat, which is one when a family had some seats in the council.

```stata
. nwplotmatrix flomarriage, group(seat)
```
If the group variable has names (a string variable, or a value label), the name of each group is written beside its block, at the top and at the left, unless node labels are shown (`lab` or `label()`); `nogrouplabels` leaves the names out. A numeric group variable without a value label gets no names. The lines between the groups are drawn medium thick.

All normal `options for lines` can be applied as well.

```stata
. nwplotmatrix flomarriage, group(seat, lcolor(green))
```
`blockcolor(varname)` makes the picture of a network with groups (communities, factions, blocks): the nodes stand in blocks of the node variable (the order inside a block follows `sortby()`, else the order of the nodes), a cell between two nodes of one block has the colour of the block (the colours of `colorpalette()`, a list of colours, default the Set2 colours of ColorBrewer), a cell between two nodes of different blocks the `mixedcolor()` (grey), and the diagonal and the cells without a tie stay empty. The intensity of the colour grows with the tie value in `levels()` steps from `minintensity()` (the smallest value) to 1 (the largest value), so that the picture shows the strength of the ties; there is no legend. `grid` draws light lines at all cell borders. A colour written as three numbers with commas (102,194,165) is an RGB colour, as in [nwplot](nwplot). The axis labels (names with `lab` or `label()`) are small; `xangle()` turns the labels at the bottom and `labsize()` sets the size of the text. The option cannot be combined with `group()` (the blocks are the groups). The left panel of the figure (the same network with the nodes coloured by group) is made by [nwplot](nwplot):

```stata
. nwwebuse sampson, nwclear
. nwsymmetrize samplike, mode(max) generate(sym)
. nwplotmatrix sym, blockcolor(faction) lab grid colorpalette(102,194,165 252,141,98 141,160,203)
. nwplot sym, color(faction, colorpalette(102,194,165 252,141,98 141,160,203)) nodefactor(2.2) edgecolorpalette(gs12) edgefactor(0.4) layout(stress) legendopt(off)
```

## Network types

**Directed:** the matrix shows asymmetry directly. **Valued:** the legend names the value classes of the cells ('no tie' and 'tie' on a binary network); `tievalue` prints the values. **Two-mode:** yes - the nodes of one mode are placed together (unless `sortby()` or `group()`) and a line separates the modes. **Signed:** negative values are not treated specially. See [nwnetworktypes](nwnetworktypes).

## Limits

One box (five points) is drawn for every pair of nodes, so memory and time grow with the square of the number of nodes: 1,000 nodes need about 0.8 GB, 2,000 nodes 2.6 GB. Networks of more than 2,500 nodes are refused; plot a part of the network or use [nwplot](nwplot).

## Stored results

`nwplotmatrix` stores no results of its own in `r()`.

## Also see

- [nwplot](nwplot)

---

*nwcommands version 3.64.1, 26 December 2026* ([check your installed version](nwversion))
