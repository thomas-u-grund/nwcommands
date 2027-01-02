---
title: "nwplot"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "Plot a network"
---

# `nwplot`

Plot a network

## Syntax

```stata
nwplot
[netname] 
[if]
[in]
[, node_options
label_options
edge_options
arrow_options
layout_options
other_options
export_options
twoway_options]
```

| | |
|---|---|
| `size`(*`varname`* [,*[node_sub](nwplot)*]) | size of the nodes |
| `labelopt`(*`marker_label_options`*) | options for look of node labels (e.g. size, color) |

## Description

This command plots a network. It gives a lot of flexibility to control all elements in a network plot. Furthermore, it is compatible with **schemes()** and accepts all `twoway_options`.

This example generates a random network and plots it. Because no [netname](netname) is given, the command refers to the [current network](nwcurrent).

```stata
. nwclear
. nwrandom 20, prob(.2)
. nwplot
```
One can change the layout where nodes should be plotted:

```stata
. nwplot, layout(mds)
. nwplot, layout(circle)
. nwplot, layout(grid)
. nwplot, layout(grid, columns(20))
. nwplot, layout(kk)
. nwplot, layout(hierarchy)
. nwwebuse davis, nwclear
. nwplot davis, layout(bipartite)
. nwplot, layout(bipartite, vertical)
. nwplot, layout(stress)
. nwplot, layout(arc)
. nwplot, layout(chord)
```
A hive plot needs a node variable that assigns the nodes to the axes, and `sort()` orders the nodes along each axis:

```stata
. nwwebuse florentine, nwclear
. generate wg = 1 + (wealth > 20) + (wealth > 50)
. nwplot, layout(hive, axes(wg) sort(seat)) color(wg)
```
A ribbon diagram of flows (here the number of routes between the states of the United States, grouped by census region; the nodes are the states, `region` a node variable): the segments are as wide as the total flow, the ribbons as wide as the flow, coloured by the origin.

```stata
. nwplot flows, layout(chord, ribbons group(region) outertrack) lab
. nwplot flows, layout(chord, ribbons group(region) minflow(5) ribboncolor(group) direction(arrows) sortflow) lab
```
A network plot with the nodes coloured by a node variable (here `faction`) in the Set2 colours of ColorBrewer, light grey ties and no labels (a colour written as three numbers with commas is an RGB colour):

```stata
. nwwebuse sampson, nwclear
. nwsymmetrize samplike, mode(max) generate(sym)
. nwplot sym, color(faction, colorpalette(102,194,165 252,141,98 141,160,203)) nodefactor(2.2) edgecolorpalette(gs12) edgefactor(0.4) layout(stress) legendopt(off)
```
Or obtain coordinates from layout and plot with coordinates. The option **nodexy** can be used to write your own network layout functions, return coordinates and plot a network with these coordinates. Because `generate()` and `nodexy()` are a matched pair - one exports the node coordinates a layout produced, the other forces a later plot to reuse them - this is also how to plot several different networks (e.g. the same set of people observed at several waves) at identical node positions, so the reader can compare panels directly instead of re-deriving a fresh, unrelated layout for each one:

```stata
. nwplot, gen(xcoord ycoord)
. replace xcoord = .2 if _n < 5
. nwplot, nodexy(xcoord ycoord)

. * fixed coordinates across two waves of the same network
. nwwebuse glasgow, nwclear
. nwplot glasgow1, generate(x1 y1)
. nwplot glasgow2, nodexy(x1 y1)
```
When the coordinates are longitude and latitude, `basemap()` draws a map under the network. The example data include the outlines of the US states (`usmap`); a shapefile of your own becomes such a file with `spshape2dta`. The picture takes the proportions of the map unless `aspectratio()` is given; for longitude and latitude a degree of longitude is drawn at its width at the middle latitude of the map, so that the map keeps its familiar shape. Many ties are best drawn thin and transparent, for example `lineopt(lcolor(gs6%15)) edgefactor(0.1) arrowfactor(0)`.

```stata
. nwwebuse usair, nwclear
. nwplot usair, nodexy(Lon Lat) basemap(usmap) arcstyle(straight)
. nwplot usair, nodexy(Lon Lat) basemap(usmap, lcolor(gs13) lwidth(thin))
```
The lower 48 states only (the variable **state** of `usmap` holds the postal code; the `if` of `nwplot` drops the airports of Alaska and Hawaii):

```stata
. nwplot usair if Lat < 50 & Lon > -125, nodexy(Lon Lat) basemap(usmap if !inlist(state, "AK", "HI"))
```
`nodexy()` draws any coordinates, so it also draws a layout computed elsewhere: by a program of your own, in Mata or in another software. Store the two coordinates in variables, in the order of the nodes.

`interactive` opens the plot in a browser alongside the usual static plot: drag nodes to reposition them, edit the color/shape legend (an edit applies to every node sharing that color/ shape key, not just one node - the same discrete legend model `color()`/`symbol()` already use), edit the edge color/pattern legend the same way, and adjust node-size/edge-width factors with two sliders. The graph is fitted to the window, and fitted again when the window changes size, unless you have zoomed, panned or moved something. In a small window, labels are at least 11 pixels high, nodes at least 5 pixels wide, ties at least 1 pixel wide and arrowheads at least 6 pixels long (a smaller `labelopt(mlabsize())` or arrow-size slider goes below these sizes). The **Overall size** slider makes everything that is drawn larger or smaller together (nodes, ties, arrowheads, labels and the legend) and leaves the positions as they are; it is for reading and presenting, goes into the PNG export, and is not written to the saved do-file. The legend is placed where it covers no node. A button exports the picture as it stands, legend included, as a PNG image twice the size of the graph on screen, on every display (a raster image; for a vector file, draw the figure in Stata, as below). The buttons open a save dialog in the native viewer (on Windows, macOS and Linux) and download the file in an ordinary browser tab. Two buttons in the browser save the edits as CSV files; feed them back with `importcoords()` (paired with `nodexy()`, same matched-pair idea as `generate()`/ `nodexy()` above) and `edgeimport()`:

```stata
. nwwebuse florentine, nwclear
. nwplot flomarriage, generate(x y) color(wealth) interactive
```
Drag nodes or edit the legend in the browser and save both CSV files. Then this command, with the names of your two files, draws the graph in Stata. It needs the saved files, so it does not run before that step:

```stata
nwplot flomarriage, nodexy(x y) importcoords("nodes.csv")
> edgeimport("edges.csv") color(wealth)
```
*Node borders.* `bordercolor()` and `borderwidth()` draw a ring around every node, so that two more variables can be shown besides `color()`, `size()` and `symbol()`. The ring lies outside the node: the filled part keeps its size, and ties and arrowheads end at the ring.

`bordercolor(varname)` gives every value of a categorical variable (numeric or string, at most 20 values) its own ring colour. Suboptions: `colorpalette(colorlist)` sets the colours (RGB colours are written *r,g,b*); `width(#)` sets the width of the rings, default 0.5; `legendoff` leaves out the legend keys.

`borderwidth(varname)` makes the ring wider the larger the value of a numeric variable is. The smallest and the largest value get the two ends of `range(# #)`, default 0.25 and 1.5, and the values between them are drawn in eight equal steps. Suboptions: `range(# #)`; `color(colorstyle)` sets the colour of the rings when `bordercolor()` is not given (default gs5); `legendoff`.

Widths are in the units of marker sizes and are multiplied by `nodefactor()`. A node with a missing value in either variable has no ring in `borderwidth()`; with `bordercolor()` alone it has none either, and with both it has a ring in gs5 when only the colour is missing. The two options cannot be combined with the suboptions `mlcolor()` and `mlwidth()` of `color()`, `size()` and `symbol()`, nor with `layout(chord, ribbons)`. The `interactive` view shows the rings.

```stata
. nwwebuse florentine, nwclear
. nwplot flomarriage, color(seat) size(wealth) bordercolor(seat) borderwidth(priorates)
```
- *Pictograms.* The shape drop-downs of the interactive view also offer pictograms: people (person,
- woman, man, child, senior, couple, family, group), places and organisations (house, building, factory,
- school, hospital, bank, church, shop), work and communication (briefcase, laptop, phone, envelope,
- document, book, chat), transport and symbols (car, airplane, flag, star, heart, shield, lightbulb) and
- nature (tree, paw, fish). None is assigned automatically. A pictogram takes the color of its group and
- follows `size()` and the node size slider; it is drawn somewhat larger than an ordinary shape. When
- `color()` and `symbol()` group the nodes differently, shapes and pictograms have rows of their
- own; with a single color group each of these rows has its own color picker. For example, choose
- *man* and *woman* in the page written by

```stata
. nwwebuse lazega, nwclear
. nwplot lazega_adv, color(gender) symbol(gender) interactive
```
Option `pictograms()` sets them in the command, so that nothing has to be chosen by hand. One name gives every node that pictogram. Several names are given to the groups of nodes in the order of the legend, one name per group: the groups of `symbol()` when there is more than one, otherwise those of `color()`. A full stop (**.**) leaves the nodes of a group with their ordinary shape. Another number of names, or a name that is not in the list above, stops with error 198. The nodes can still be changed on the page.

```stata
. nwwebuse lazega, nwclear
. nwplot lazega_adv, color(gender) symbol(gender) interactive pictograms(man woman)
. nwplot lazega_adv, interactive pictograms(briefcase)
```
Pictograms are shown only in the interactive view and in its PNG export, because Stata has no such marker symbols. **Save do-file** and the saved CSV files hold the ordinary shape of each node. A Stata graph has one color per group of `color()`, so colors picked separately for the pictograms of one color group are not kept in it. A choice made on the page is not stored: give `pictograms()` to have it in a new page. **Save do-file** leaves `pictograms()` out, because it writes a command for a Stata graph.

The button **Save do-file** does all of this in one step. It saves **nwedit\_plot.do**, which writes the two files (**nwedit\_nodes.csv** and **nwedit\_edges.csv**) into the working directory and then calls `nwplot` with the network, `if` / `in` and options of the call that wrote the page, completed with `nodexy()`, `importcoords()` and `edgeimport()` (the options of the page itself, of exporting and of saving coordinates are left out). Run it with the same data in memory as when the page was written:

```stata
. run nwedit_plot.do
```
How the bring-back works: node positions come from the CSV through `nodexy()`; node colors and shapes are the legend edits, matched to the nodes by row. The size slider in the view is a multiplier on the node sizes of the call that wrote the page. Without `nodefactor()`, `nwplot` uses the saved slider value as `nodefactor()` (a slider value of 1, the start, gives the default sizes; 1.85 gives `nodefactor(1.85)`). The view draws in screen pixels and the graph relative to its size, so symbols can look a little larger or smaller in the graph than on the screen; an explicit `nodefactor()` (or `edgefactor()`) always wins over the saved values. In the interactive legend, the shape drop-down of a colour group reads "mixed" when the nodes of that group have different shapes (for example when `symbol()` is a second variable); choosing a shape there sets all nodes of the group.

The view draws *y* upward, as the static plot does, for every layout and for `nodexy()` (with `nodexy(Lon Lat)` the map is upright), and the saved CSV holds the same *y*, so a saved layout comes back in the same orientation. With `edgesize()` the view maps the tie values linearly onto line widths of 1 to 8 pixels (all ties 3 pixels without `edgesize()`; the static plot uses the same 1 to 8 mapping); the edge-width slider is a multiplier on top. Arrowheads shrink with thin ties and are capped for thick ones; the arrow-size slider multiplies on top. `edgeimport()` accepts the edge file of a directed or an undirected network (the view lists an undirected tie once).

`importcoords()`/`edgeimport()` must be run against the same network, same size, as the `interactive` view they came from (row order is how nwplot matches an edit back to a node/tie, the same way `nodexy()`/`label()` already do) - re-export from `interactive` rather than reusing an old CSV after the network or an `if` / `in` restriction changes. Node size is not yet individually editable in the interactive view; the size-factor slider maps onto `nodefactor()` instead.

Arrow heads are plotted when a network is directed. Furthermore, the command notices if a dyad is mutually or asymmetrically connected (see [nwdyads](nwdyads)). By default, asymmetrically connected dyads are represented as a straight line, whereas mutually connecetd dyads are represented as two curved lines. However, one can overwrite this and show all ties as curved lines.

```stata
. nwplot, arcstyle(automatic)
. nwplot, arcstyle(straight)
. nwplot, arcstyle(curved)
. nwplot, arcbend(0.3) arcsplines(20)
```
Almost all elements in a network plot can be easily made bigger or smaller using factors:

```stata
. nwplot, nodefactor(2)
. nwplot, edgefactor(2)
. nwplot, arrowfactor(4)
. nwplot, arrowbarbfactor(.2)
```
```stata
. nwplot, nodefactor(2) edgefactor(4) arrowfactor(2) arrowbarbfactor(.2)
```
Colors, symbols and size of nodes can be changed accoring to a `varname`. Furthermore, the palettes used for display can be changed as well.

```stata
. nwwebuse glasgow, nwclear
. nwplot glasgow1, color(smoke1)
. nwplot, color(smoke1, colorpalette(red yellow cyan))

. nwplot glasgow1, symbol(sport1)
. nwplot glasgow1, symbol(sport1, symbolpalette(T S))

. nwplot glasgow1, size(alcohol1)
. nwplot, size(alcohol1, forcekeys1(1 5 10 20))

. nwplot glasgow1, size(alcohol1) color(smoke1) symbol(sport1)
```
nwcommands ships three schemes purpose-built for network plots - s1network, s2network, and s3network - each giving node fill and edge line colors that are visually distinct by default (an ordinary Stata scheme such as the default **stcolor** typically does not, since a single data series' marker and connecting line usually should match - reasonable for an ordinary statistical graph, not for a network plot). `nwplot` defaults to **s1network** unless `scheme()` is specified explicitly.

```stata
. nwplot, scheme(s1network)
. nwplot, scheme(s2network)
. nwplot, scheme(s2mono)
```
```stata
. nwplot, size(alcohol3) color(smoke3) symbol(sport3) scheme(s1network)
```
```stata
. nwplot, size(alcohol3) color(smoke3) symbol(sport3) scheme(economist)
```
This example calculates the shortest path between two nodes (medici and peruzzi) and uses this path to color the edges of the original network and change the size of the edges on this path.

```stata
. nwwebuse florentine, nwclear
. nwpath flomarriage, ego(medici) alter(peruzzi) generate(sp)
```
```stata
. nwplot flomarriage, edgecolor(sp_1, legendoff) edgesize(sp_1, legendoff) edgefactor(5)
```
Another example that changes the size and color of edges.

```stata
. nwwebuse gang, nwclear
. nwplot
. nwplot gang, edgesize(gang)
. nwgenerate blood = (gang==4)
. nwplot blood
. nwplot gang, edgesize(gang) edgecolor(blood)
```

Draw self-loops, and draw two layers of one set of nodes on one picture.

```stata
. nwset, mat((1,1,0,1\0,0,1,0\1,0,2,1\0,1,0,1)) name(withloops) directed valued selfloop
```
```stata
. nwplot withloops, selfloops
```
```stata
. nwwebuse florentine, nwclear
```
```stata
. nwplot flomarriage, layers(flobusiness)
```
This is how to control the legend of the plot. All options that can be used for twoway legends are valid.

```stata
. nwwebuse gang, nwclear
```
```stata
. nwplot gang, size(Arrests, forcekeys(5 10 20)) legendopt(on pos(3) cols(1))
```
Because nwplot uses twoway plots one can  use all general twoway options to e.g. control the title of a plot.

```stata
. nwwebuse florentine, nwclear
```
```stata
. nwplot flomarriage, edgecolor(flobusiness) title("Florentine Marriages", color(red) size(huge))
```
Here, the nodes are plotted with the node labels saved with the network:

```stata
. nwplot flobusiness, lab
```
More generally, one can use any *varname* as node labels. The next example, does the same as the previous command, but shows how one could use node labels stored elsewhere:

```stata
. nwplot flobusiness, label(wealth)
```
The look and feel of node labels is changed with labelopt():

```stata
. nwplot flobusiness, label(wealth) labelopt(mlabsize(huge) mlabcolor(red))
```
`mlabvposition(`*varname*`)` in `labelopt()` places the label of each node at the clock position stored in a numeric variable of the node data (9 left, 3 right, 12 above, 6 below, 0 on the node). In a two-mode network drawn with `layout(bipartite, vertical)`, for example, the labels of the first mode can stand to the left of their column and those of the second mode to the right:

```stata
. nwwebuse davis, nwclear
. generate byte lpos = cond(_nwmode == "1", 9, 3)
. nwplot davis, label(_nwnode) layout(bipartite, vertical) labelopt(mlabvposition(lpos))
```
The command draws on normal scatter plots to plot nodes. Once can send all sorts of options directly to these underlying scatter plots. Here, the color and symbol of nodes is overwritten.

```stata
. nwwebuse florentine, nwclear
. nwplot flomarriage, scatteropt(mfcolor(green) msymbol(D))
. nwplot flomarriage, lineopt(lwidth(10) lcolor(green))
```
The next example shows how to only plot the largest component of the network.

```stata
. nwwebuse glasgow, nwclear
. nwcomponents glasgow1, lgc generate(large)
. nwplot glasgow1 if large == 1
```
Alternative to display the largest component only:

```stata
. nwwebuse glasgow, nwclear
. nwplot glasgow1, layout(,lgc)
```
**Publication-quality vector export.** `export()` saves the plot directly to a file, inferring the format from the extension - exactly what a manual `graph export` call afterward would do, since `nwplot` produces an ordinary Stata graph and never replaces or bypasses it. SVG and PDF are both scalable vector formats: the plot stays crisp at any zoom level or print size, and both open cleanly in standard vector-graphics editors (e.g. Adobe Illustrator, Inkscape) for further touch-up - node/edge/label elements remain separate, editable objects rather than a fixed-resolution image.

```stata
. nwwebuse florentine, nwclear
. nwplot flomarriage, export("flomarriage.svg") replace
. nwplot flomarriage, export("flomarriage.pdf") replace
```
Raster formats (PNG, TIF, ...) are also supported the same way; `exportopt()` passes options straight through to the underlying `graph export` call, most commonly `width()`/`height()` to control resolution:

```stata
. nwplot flomarriage, export("flomarriage.png") replace exportopt(width(2000))
```
The graph itself is unaffected by `export()` - it remains the normal, currently active Stata graph afterward, so the Graph Editor, `graph save`, and a second `graph export` in a different format all continue to work exactly as they would without `export()`.

## Star, shell, spiral, random and spectral layouts

| Layout | Positions of the nodes |
|---|---|
| `layout(star)` | one node in the middle, all others on a circle around it; the middle node is the one with most neighbours, or the one named in `center()`, by name or number |
| `layout(shell)` | two circles: the third of the nodes with most neighbours on the inner one, the rest on the outer one |
| `layout(spiral)` | along a spiral, in their order in the network or, with `sort()`, by a node variable |
| `layout(random)` | random positions; `set seed` makes them reproducible |
| `layout(spectral)` | the eigenvectors of the graph Laplacian for its second and third smallest eigenvalue, computed for each component, which gets a field of its own. Nodes with the same neighbours can fall on one point. Up to 2,000 nodes |

Direction and tie values are ignored by `star`, `shell` and `spectral`.

```stata
. nwplot, layout(star)
. nwplot, layout(spectral) lab
```

## Tie values on the lines

`tievalue` writes the value of every tie on its line. The ties are then straight, and on a directed network the label stands nearer the receiver. `tievalueopt()` takes `format()` (default %9.3g) and marker label options such as `mlabsize()` and `mlabcolor()`. Not with curved or bundled ties, the layouts `arc`, `chord` and `hive`, `layers()` or `interactive`.

## Stress, arc, chord and hive layouts

These layouts follow the R packages `graphlayouts` and `ggraph`; where they differ, the differences are listed below.

`layout(stress)` minimises the sum over all pairs of nodes of (|x_i - x_j| - d_ij)^2 / d_ij^2, with d_ij the shortest-path distance, as `graphlayouts::layout_with_stress()` does. The start is the classical multidimensional scaling solution (pivot MDS from 100 pivots for more than 100 nodes, as `layout_with_pmds()`) plus a small jitter, and every iteration moves all nodes at once, as in `graphlayouts`; the iterations stop when the relative change of the stress is below `tol()` (default 0.0001) or after `iterations()` (default 1000, `graphlayouts`: 500). Each component is laid out separately and the components are packed from left to right, smallest first, in rows of width 30 distance units, as `graphlayouts` does; a component of one node is a point and of two nodes two points one unit apart. The distances of the network are unweighted (as `layout_with_stress()` without `weights`): tie values are ignored. `r(stress)` is the stress of the layout in distance units (the sum of the components). Deviations: the jitter is a fixed sequence, not R's random numbers, so the layout is the same at every call and the random-number stream is not used (the result is the same layout as R's up to the jitter, a rotation or a reflection; the stress agrees to about 0.01% for small networks, but the minimum reached depends on the start, so for larger networks, or for the same network with its nodes in another order, the stress can differ by one or two per cent from R's and from run to run of a permuted network); above 100 nodes the pivots of the pivot MDS start are a fixed pseudo-random sample, while `graphlayouts` draws them at random; the result is scaled to the plotting box with the proportions kept. A network with many components is laid out in rows of width 30, so it is wide and low and the nodes are small compared with the plot; `layout(stress, packing(square))` places the components in rows of about the width of a square that holds them all, which fills a plot better (the shape of every component is the same, only the packing differs; the default stays that of `graphlayouts`). Time and memory grow with the square of the number of nodes: about 8 seconds for 1,000 nodes and 30 seconds for 2,000 (a sparse random network), several minutes and over one gigabyte of memory for 5,000 nodes; above 2,500 nodes `nwplot` says so before it starts.

`layout(arc)` puts the nodes on a line in the order of `sort()` (default: the order of the nodes) and draws each tie as an arc, as `ggraph` with layout `linear` and `geom_edge_arc()`: a cubic curve whose two control points stand at half the length of the tie, at a right angle to it. A tie of an undirected network is drawn once above the line; a tie of a directed network runs above the line when it points to the right and below it when it points to the left. The line is moved to the lower (upper) edge of the picture when every arc is above (below) it; the arcs are then stretched upwards (half ellipses) so that the picture is filled, unless `aspectratio()` is given. With `label()` the labels run downward from the nodes, each ending (right-aligned) just below its node (`mlabangle(90) mlabposition(7) mlabgap(1)`), which keeps neighbouring labels apart, and the line is raised according to the length of the longest label (a label of more than 20 characters is cut at 20); `labelopt(mlabangle(0) mlabposition(12))` (or any other `mlabangle()` and `mlabposition()`) overrides this.

`layout(chord)` puts the nodes on a circle, starting at the top and going clockwise, in the order of `sort()`, and draws each tie as a curve pulled towards the centre, as `ggraph` with layout `linear` and `circular = TRUE` and `geom_edge_arc()`. Ties are not bundled and the nodes have no widths, so this is the arc-style circular network that `ggraph` calls a chord diagram; `layout(chord, ribbons)` draws the ribbon diagram with sectors (see [Ribbon diagram](nwplot)). With `label()` the labels stand outside the circle, each on the side of its node (at the clock position of its angle, as `ggraph`'s radial labels without rotation), and the picture leaves room for the longest label (up to 20 characters); `labelopt(mlabposition())` overrides this.

`layout(hive, axes(`*varname*`))` makes one axis per value of *varname*, in the order of the values, spread evenly over the circle; the first axis points up and the others follow clockwise. A node lies on its axis at the distance 0.1 + (rank - 1) / (number of nodes on the axis) from the centre; the rank follows `sort()` (default: the order of the nodes), ties by node number. Ties are cubic curves between the axes, whose control points stand at the distance of the two end points from the centre and a quarter and three quarters of the way round between the axes (`ggraph`: `layout "hive"` with `geom_edge_hive()`). The axes are drawn as grey lines. A tie between two nodes of the same axis is left out, as in `ggraph`; `layout(hive, axes(`*varname*`) sameaxis)` draws it as a straight line along the axis. The options `divide.by`, `split.axes`, `normalize = FALSE` and `axis.pos` of `ggraph` do not exist. Use `color()` to colour the nodes by the same variable. The name of every axis (the value label, else the value of *varname*) stands at its outer end. With `label()` on a crowded axis only every second, third, ... node keeps its label, so that the labels do not overlap (`alllabels` keeps all of them); the number depends on the number of nodes on the axis and the length of the labels. The picture is scaled to the drawing (axes, node labels and axis names), so a hive plot of few nodes fills its plot; this changes the range and the proportions of the plot only, never the coordinates (`generate()`).

All four layouts are computed on the symmetrised network, except that `arc` and `hive` keep the direction of the ties for the curves. `arcstyle(straight)` draws straight lines instead of curves. `generate()` stores the node coordinates, and `nodexy()` draws them again. In [nwmovie](nwmovie) the layouts work with `fixedlayout`; the ties of a movie are straight lines.

## Ribbon diagram

`layout(chord, ribbons)` draws the diagram that is known from the maps of migration flows (Abel and Sander 2014; R: `circlize::chordDiagram()`, `migest::mig_chord()`): each node is a segment of the circle whose angle is proportional to the total flow of the node (the sum of the row and the column of the node in the matrix of tie values, the diagonal left out), each tie from i to j is a ribbon that is as wide as the tie value at both ends and that is drawn as a tapering curve through the circle. The networks are drawn from their tie values; a network without values counts every tie as 1. In a sector the out-flows come first and the in-flows after them, each in descending order of the other node, as in `circlize`. The segments follow each other clockwise from the top (or from the angle in `start()`), the nodes of a group together in the order of the group variable, with the gap `gap()` between groups and `sgap()` between segments. An undirected network has every tie once (as the upper triangle), so the segment is as wide as the strength of the node.

The ribbons are the quadratic Bezier curves of `circlize` (`circos.link()`: curve height ratio 0.5, number of points by the length of the curve); on the default `direction(offset)` the origin end of a ribbon ends a little nearer to the centre than the target end (as `direction.type = "diffHeight"`), with `direction(arrows)` the target end is a point. The colours: with `group()` every group has a colour of `palette()` and the nodes of a group are shades of it, without `group()` every node has a colour of the palette. The ribbons are drawn in the order of the total value of their colour class, the largest class first, so that thin ribbons lie on top; `ribbonalpha()` makes them transparent. The labels (from `label()` or `lab`) stand outside the circle, turned along the radius and turned round on the left half so that they can be read from the left; the sizes follow the number of nodes (or `labelopt(mlabsize())`). Options that belong to the node picture (`color()`, `size()`, `symbol()`, `edgecolor()`, `arcstyle()`, `nodexy()`, `interactive`) are not used by the ribbon diagram. Every node and every colour class is a plot of the graph, which has at most 300: with `group()` and more than about 95 nodes the segments and ribbons share the colour of the group; without `group()` the limit is about 95 nodes. With `minflow()` the picture of a large flow table is thinned out.

`r(sectors)` (one row per node: group, position on the circle, width in units of the flow, start and end angle in degrees clockwise from the top, out-flow, in-flow), `r(ribbonlist)` (one row per ribbon: origin, target, value, start and end of the two ends inside their sectors in units of the flow, and their four angles), `r(scale)` (degrees per unit of flow) and `r(ribbons)` (number of ribbons) are returned.

## Automatic sizes

With many nodes the default sizes make nodes overlap and fill the plot with ink. For the layouts `stress`, `arc`, `chord` and `hive` `nwplot` therefore multiplies the sizes by a factor f that depends on the number of nodes n only: f = 1 for n up to 50 (nothing changes), and above 50 f = max(f_min, (50/n)^p) with p = 1 and f_min = 0.05 for `arc` and `chord` (the nodes share a line or a circle), and p = 0.75 and f_min = 0.07 for `stress` and `hive`. f multiplies the node sizes and the size of the arrowheads; the width of the ties is multiplied by max(0.3, sqrt(f)) and the size of the labels by max(0.4, sqrt(f)). `r(autosize)` returns f. Whatever the user sets stays as set: with `size()` or `nodefactor()` the node sizes, with `edgesize()` or `edgefactor()` the width of the ties, with `arrowfactor()` the arrowheads, with `mlabsize()` in `labelopt()` the labels. `noautosize` switches the rescaling off for these layouts; `autosize` switches it on for the other layouts, which keep their sizes by default. The picture of a network of up to 50 nodes, and of any network with a layout other than these four without `autosize`, is the same as without the rescaling.

## Edge bundling

`arcstyle(bundle)` draws every tie as a polyline that the ties attract each other into bundles, with force-directed edge bundling (Holten and van Wijk 2009), as `edge_bundle_force()` of the R package `edgebundle`. It works with every layout. `bundleopt()` takes the arguments of `edge_bundle_force()` under their names in R: `k()` (spring constant, 1), `c(#)` (number of cycles, 6), `p(#)` (initial number of subdivision points, 1), `p_rate()` (growth of the number of points per cycle, 2), `s()` (initial step size, 0.04), `i(#)` (initial iterations per cycle, 50), `i_rate()` (decay of the iterations, 2/3), `compatibility_threshold()` (0.6) and `eps()` (1e-8). `scale(#)` (default 10) is the factor by which the node coordinates, which are in the unit square, are multiplied before bundling; a larger factor weakens the attraction relative to the distances. `save(filename)` writes the bundled ties to a dataset with one row per point (tie, from, to, point, x, y). A tie of length zero (both nodes at one position) and a tie of a node without coordinates take no part in the bundling (R computes NaN for them); with `layout(arc)` all ties lie on the line of the nodes, so bundling shows nothing and nwplot says so. The time grows with the square of the number of ties (the compatibility of every pair of ties is computed, and the attraction acts between all compatible pairs). The computation runs in the compiled plugin of the core (install it with [nwinstall](nwinstall); a plugin that is older than this version of nwcommands stops with a message that says so): on a circle layout about 2 seconds for 5,000 ties and 30 seconds for 21,000 ties. Without any plugin for the platform, the same computation runs in Mata and is much slower (about 50 seconds for 5,000 ties and 15 minutes for 21,000 ties). For networks with many thousand ties bundle a subset (`if`, `in`) or raise `compatibility_threshold()`.

With the same coordinates, parameters and tie order, the points equal those of `edge_bundle_force()` (differences below 1e-6). Differences from R: the coordinates are those of the layout in the unit square, multiplied by `scale()`, while in R they are whatever the user passes; an undirected tie is bundled once; arrowheads of directed networks end at the node centres; `interactive` cannot be combined with bundling; [nwmovie](nwmovie) draws straight ties. `edge_bundle_hammer()` and `edge_bundle_stub()` are not implemented.

## Valued networks and layouts

On a valued network (one-mode, all tie values positive) the default layout `kk` and the layout `frucht` use the tie values as tie strengths, as `igraph::plot()` does for a graph with a `weight` edge attribute (`layout_with_fr(weights=)`, `layout_with_kk(weights=)`): strongly tied nodes end up close together. `frucht`: the attraction along a tie is multiplied by its value. `kk`: the ideal distance of two nodes is the shortest path between them with the edge length 1/value (igraph's `layout_with_kk()` takes its weights as edge lengths, so for tie strengths one passes 1/value). Unlike igraph, the values are first divided by their mean, so the layout does not depend on the unit of the values; a valued network whose ties all have the same value gets the unweighted layout. A tie in both directions counts with its larger value. `binary` lays the nodes out as for an unvalued network. If a tie value is not positive (a signed network) the layout ignores the values and says so in a note, as `igraph::plot()` does (`layout_with_fr()` and `layout_with_kk()` refuse non-positive weights). Two-mode networks, and the layouts `mds`, `mdsclassical`, `hierarchy`, `bipartite`, `stress`, `arc`, `chord`, `hive`, `circle` and `grid`, do not use the values. `kk` with values needs the shortest weighted paths and runs in Mata rather than in compiled code.

## Self-loops and layers

`selfloops` draws the ties of a node to itself as small loops at the node; width, colour, pattern and (for a directed network) arrowhead follow the tie value as for every other tie. Without `selfloops` loops are not drawn, as the analysis commands ignore them by default. The network must have been set with self-loops allowed (`nwset, selfloop`); not for `layout(arc)`, `chord`, `hive`, `arcstyle(bundle)` or `interactive`.

`layers(`*`netlist`*`)` draws the ties of further networks (the layers of a multiplex network, see [nwmultiplex](nwmultiplex)) on the layout of *netname*. The networks need the same nodes as *netname*. The first network is layer 1; every layer has its own colour and a legend entry. Ties of different layers between the same two nodes do not overlap: layer 1 keeps its usual shape, each further layer is curved by a larger amount than the one before. Arrowheads stand on the ties of directed layers only. Not with `edgecolor()`, `interactive`, `arcstyle(bundle)` or `layout(arc)`, `chord`, `hive`; the layout is computed from *netname* alone, and the widths follow the tie values of every layer when the first network is valued.

## Large networks

A network with more than 4,000 rows of ties (about 2,000 undirected or 4,000 directed ties) is drawn faster: every tie once, as one polyline for each class of ties, and, for a directed network in the default scheme, arrowheads drawn as lines in the data coordinates, which look like those of Stata but are not identical; combinations of size, color and symbol that no node has are left out. The picture differs from the one of the ordinary drawing only by anti-aliasing and the shape of the heads. `nofast` draws every tie as a separate segment, as for a small network.

## Missing values

A node with a missing value is still drawn, and a note says how many there are: with `color()` in grey, with `symbol()` with a symbol of its own, both with their own legend entry, and with `size()` at the smallest size.

## Network types

**Directed:** arrows; mutual dyads are curved apart (`arcstyle()`). **Valued:** edge widths and the `kk` / `frucht` layouts follow the tie values; `binary` switches this off. **Two-mode:** yes - each mode gets its own symbol and colour with a legend; `layout(bipartite)` puts the modes in two rows. **Signed:** negative ties dashed cranberry, positive solid navy (`nosign`). See [nwnetworktypes](nwnetworktypes).

## Limits

**Limits of layout(kk).** The layout needs the distance between every pair of nodes, so memory and time grow with the square of the number of nodes (about 8 bytes per pair for the matrix of the network). The distances and the iterations run in compiled code. With 10 ties drawn per node, 5,000 nodes need about 2.2 GB. Above a few thousand nodes use `layout(circle)`, `layout(grid)` or `layout(frucht)`.

Drawing needs the network as an *n*-by-*n* matrix and about 10 copies of it: above about 12,200 nodes the command stops at once with r(484) (32 GB at 20,000 nodes); option `force` runs it anyway. A picture of that many nodes is not readable: plot a part of the network ([nwsubset](nwsubset), [nwego](nwego), [nwkcore](nwkcore)).

For all commands at network sizes of 1,000 to 100,000 nodes see the web page [How large a network can I analyze?](https://nwcommands.org/nwcommands/size-limits/)

## Stored results

`nwplot` is `rclass`.

- **Macros**
- **r(export)** --- filename actually passed to `export()`, if specified
- **r(fname)** --- path of the interactive HTML page written by `interactive`
- **r(interactive)** --- same as **r(fname)**
- **r(edgewidth)** --- `values`, `edgesize` or `binary`: how the edge widths were set
- **r(scheme)** --- the scheme used for the plot (**s1network** unless `scheme()` is given)
- **r(importcoords)** --- the file given in `importcoords()`, if specified

- **Scalars**
- **r(stress)** --- with `layout(stress)`: the stress of the layout, in units of the distance between two tied nodes
- **r(scale)** --- with `layout(chord, ribbons)`: degrees of the circle per unit of flow
- **r(ribbons)** --- with `layout(chord, ribbons)`: number of ribbons drawn
- **r(canvas)** --- with `layout(chord, ribbons)`: half width of the plotting region in units of the radius of the circle
- **r(signcolor)** --- 1 if the sign colours (solid navy, dashed cranberry) were used
- **r(modesymbols)** --- 1 if the two modes of a two-mode network got their own symbols

- **Matrices**
- **r(sectors)** --- with `layout(chord, ribbons)`: one row per node (group, position on the circle, width, start angle, end angle, out-flow, in-flow)
- **r(ribbonlist)** --- with `layout(chord, ribbons)`: one row per ribbon (origin, target, value, positions of the two ends inside their sectors, four angles)

<!-- try-it-first: begin -->
## Try it first

A short exercise in the browser introduces the idea before the command (about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata.

- [Same network?](/play/same-network/): Two drawings, two different “most central” people. Or are they? Then read [Tutorial 6: Visualization](/tutorials/06-visualization/).
<!-- try-it-first: end -->

## Also see

- [nwplotmatrix](nwplotmatrix), [nwplotevents](nwplotevents), [nwegoplot](nwegoplot), [nwmovie](nwmovie), [netexample](netexample)

---

*nwcommands version 3.67.0, 2 January 2027* ([check your installed version](nwversion))
