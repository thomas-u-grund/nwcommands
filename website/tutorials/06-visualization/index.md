---
title: "Tutorial 6: Visualization"
parent: "nwcommands: first steps"
nav_order: 6
description: "Plot styling and network movies."
---

# Tutorial 6: Visualization

`nwplot` draws a network directly from the current or a named network object, with no manual
edge-list-to-coordinates plumbing required. This tutorial covers styling a static plot, exporting
publication-quality vector graphics, and building interactive and animated views of a network.

{: .note }
> **Try it first.** [*Same network?*](/play/same-network/): Two drawings, two different “most central” people. Or are they? A short exercise in the browser, about five minutes, no Stata needed.

{% include video.html key="plot" %}

## A basic plot

With no styling options, `nwplot` just shows the structure:

```stata
. nwwebuse florentine, nwclear

. nwplot flomarriage, edgeopacity(60) scheme(s1network) export("plot_basic.svg") replace
Calculating node coordinates...
Plotting network...
Exporting graph to plot_basic.svg...
file plot_basic.svg saved as SVG format
```

![Basic plot of the Florentine marriage network](plot_basic.svg)

## Layouts

`layout()` controls how nodes are positioned. `circle` places every node on a ring; `kk`
(Kamada-Kawai) is a force-directed layout that pulls connected nodes closer together:

```stata
. nwplot flomarriage, layout(circle) edgeopacity(60) scheme(s1network) export("plot_circle.svg") replace
. nwplot flomarriage, layout(kk) edgeopacity(60) scheme(s1network) export("plot_kk.svg") replace
```

| `layout(circle)` | `layout(kk)` |
|---|---|
| ![Circle layout](plot_circle.svg) | ![Kamada-Kawai force-directed layout](plot_kk.svg) |

Besides `circle` and `kk`, `layout()` offers `frucht` (Fruchterman-Reingold), `stress` (stress majorization, in which distances in the plot approximate shortest-path distances), `mds` and `mdsclassical`, `grid`, `hierarchy` for directed networks, `bipartite` for two-mode networks, `arc` (nodes on a line, ties as arcs), `chord` (nodes on a circle, ties as curves through it) and `hive` (nodes on axes by a variable named in `axes()`). The option `arcstyle(bundle)` bundles the ties of a dense network; `arcstyle(curved)` and `arcstyle(straight)` set the shape of arcs on a map. The help file of `nwplot` lists the options of each layout.

On a valued network the layouts `kk` and `frucht` use the tie values as strengths (since nwcommands 3.10.0, as `igraph::plot()` does for a graph with a `weight` attribute): strongly tied nodes lie closer together, and the edge widths show the same values. The option `binary` draws the layout from the pattern of ties only, as earlier versions did. A network with negative values keeps the layout of the pattern, and so do the layouts `circle`, `mds`, `hierarchy` and `bipartite`.

## Styling by attribute

`color()`, `symbol()`, and `size()` each take a variable and map its values onto the plot:

```stata
. nwwebuse glasgow, nwclear

. nwplot glasgow1, color(smoke1) symbol(sport1) size(alcohol1) edgeopacity(60) scheme(s1network) export("plot_styled.svg") replace
Calculating node coordinates...
Generating splines...
Plotting network...
Exporting graph to plot_styled.svg...
file plot_styled.svg saved as SVG format
```

![Glasgow friendship network styled by smoking, sport, and alcohol use](plot_styled.svg)

## Schemes

nwcommands ships three schemes purpose-built for network plots — `s1network` (used above),
`s2network`, and `s3network` — each giving node fill and edge line colors that are visually
distinct by default:

```stata
. nwplot glasgow1, color(smoke1) symbol(sport1) size(alcohol1) edgeopacity(60) scheme(s2network) export("plot_scheme2.svg") replace
. nwplot glasgow1, color(smoke1) symbol(sport1) size(alcohol1) edgeopacity(60) scheme(s3network) export("plot_scheme3.svg") replace
```

| `scheme(s2network)` | `scheme(s3network)` |
|---|---|
| ![s2network scheme](plot_scheme2.svg) | ![s3network scheme](plot_scheme3.svg) |

## Node borders: two more variables

`bordercolor()` and `borderwidth()` draw a ring around every node. The ring's colour shows a category,
its width a number, so that a plot can carry two variables more than `color()`, `size()` and `symbol()`
do. Here the size of a Florentine family's node is its wealth, the colour of the ring says whether the
family also has business ties, and the width of the ring is the number of its priorates (seats on the
civic council):

```stata
. nwwebuse florentine, nwclear

. nwdegree flobusiness, generate(bizdeg)

. generate business = bizdeg > 0

. label define business 0 "no" 1 "yes"

. label values business business

. nwplot flomarriage, size(wealth) bordercolor(business) borderwidth(priorates) label(_nwnode) edgeopacity(60) scheme(s1network) export("plot_borders.svg") replace
```

![Florentine marriage network with node rings for business ties and priorates](plot_borders.svg)

The ring lies outside the node, so the filled part keeps its size and ties end at the ring.
`bordercolor()` takes its colours from `colorpalette()`, and `borderwidth()` sets the thinnest and widest
ring with `range()`.

## Dense networks: semi-transparent ties

In a dense network the ties run into one another and hide both the structure and whatever lies
underneath. `edgeopacity()` makes them semi-transparent: the value is the opacity in percent, from 0
(invisible) to 100 (solid). Where many ties overlap the picture stays dark, so the busy corridors show
up by themselves. Here are the air routes between large US airports, placed at their coordinates on a map
of the states, first with solid ties and then with `edgeopacity(12)`:

```stata
. nwwebuse usair, nwclear

. nwplot usair if Lat < 50 & Lon > -125, nodexy(Lon Lat) basemap(usmap if !inlist(state, "AK", "HI")) arcstyle(straight) nodefactor(.6) scheme(s1network) export("plot_air_solid.png") replace exportopt(width(1400))

. nwplot usair if Lat < 50 & Lon > -125, nodexy(Lon Lat) basemap(usmap if !inlist(state, "AK", "HI")) arcstyle(straight) nodefactor(.6) edgeopacity(12) scheme(s1network) export("plot_air_opacity.png") replace exportopt(width(1400))
```

| solid ties | `edgeopacity(12)` |
|---|---|
| ![US air routes on a map, solid ties](plot_air_solid.png) | ![US air routes on a map, semi-transparent ties](plot_air_opacity.png) |

The ties keep their colours, also those of `edgecolor()`, of signed ties and of `layers()`, and the legend
keys stay solid. Values between about 10 and 30 suit dense plots; a network with few ties is usually
clearer with solid ones.

## Highlighting a path

Combining `nwpath` with `edgecolor()` highlights a specific route through the network — here,
the shortest path between two Medici-era Florentine families. `nwpath`'s `generate()` creates a
new network per shortest path found (`sp_1` here - a pair with multiple shortest paths would
also get `sp_2`, `sp_3`, ...), and that new network can be passed straight to `edgecolor()`:

```stata
. nwwebuse florentine, nwclear

. nwpath flomarriage, ego(medici) alter(peruzzi) generate(sp)

----------------------------------------
  Network: flomarriage
----------------------------------------
    Ego                  : medici
    Alter                : peruzzi
    Shortest path length : 3
----------------------------------------
  Path 1: medici <=> barbadori <=> castellani <=> peruzzi
  Path 2: medici <=> ridolfi <=> strozzi <=> peruzzi

. nwplot flomarriage, edgecolor(sp_1, legendoff) edgeopacity(60) scheme(s1network) export("plot_path.svg") replace
```

![Shortest path between medici and peruzzi highlighted](plot_path.svg)

Don't reach for `edgesize()` here to make the path stand out further - it scales edge width
*proportionally* to the variable's own value, so a 0/1 indicator like `sp_1` makes every
non-path edge exactly zero-width (invisible), leaving only the path on the plot. `edgecolor()`
alone is the right tool for a discrete highlight/no-highlight distinction like this.

## What the plot shows by default for valued, signed and two-mode networks

The networks above are binary, so every tie looks the same. Since version 3.9.0 `nwplot` shows more when the network is not binary, without any option:

- **Valued network:** the tie values set the widths of the lines (one to four units, the largest absolute value widest). `binary` draws all lines equally wide; `edgesize()` chooses the variable or the width range yourself.
- **Signed network** (a valued network with negative ties): positive ties are solid navy lines and negative ties dashed cranberry lines, with a legend; the width follows the absolute value. `nosign` switches the colours off, and an `edgecolor()` of your own replaces them.
- **Two-mode network:** the two modes get different symbols (circle, diamond) and colours, with a legend, unless `color()` or `symbol()` is given. `layout(bipartite)` puts the two modes in two rows or columns ([tutorial 16](../16-two-mode-networks/)).

`nwplotmatrix` has a legend of the value classes in the same way (`legend(off)` removes it) and, for a two-mode network, puts the nodes of one mode next to each other with a line between the modes.

## Block-coloured sociomatrix

A plain `nwplotmatrix` shows which cells of the sociomatrix hold a tie. With `blockcolor()` the cells are coloured by the blocks of a node variable: a tie between two nodes of the same group gets the colour of that group, in an intensity that grows with the tie value, and a tie between nodes of different groups is grey (`mixedcolor()` changes the grey). Sorted by the variable, the groups appear as coloured squares on the diagonal, and the grey cells off the diagonal are the ties across the groups. The picture below shows the 18 novice monks of Sampson with their liking ties (symmetrized by the larger of the two values): the network plot has the same colours as the matrix, so that the blocks of the matrix can be found in the network. Colours can be written as three RGB numbers separated by commas, here the Set2 colours of ColorBrewer; the same recipe works in `nwplot`.

```stata
. nwwebuse sampson, nwclear

. nwsymmetrize samplike, mode(max) generate(sym)

. local pal "102,194,165 252,141,98 141,160,203"

. nwplot sym, color(faction, colorpalette(`pal')) nodefactor(2.2) edgecolorpalette(gs12) edgefactor(0.4) layout(stress) legendopt(off) name(tut_net, replace)

. nwplotmatrix sym, blockcolor(faction) lab grid colorpalette(`pal') name(tut_mat, replace)

. graph combine tut_net tut_mat, cols(2) xsize(11) ysize(5) graphregion(color(white)) name(tut_panel, replace)

. graph export "plot_blockmatrix.svg", replace
file plot_blockmatrix.svg saved as SVG format
```

![Network of the monks of Sampson coloured by faction, next to the block-coloured sociomatrix](plot_blockmatrix.svg)

## Ribbon diagrams of flows

A ribbon diagram (also called a chord diagram) shows a table of flows between a few places or groups. The nodes stand on a circle as segments that are as wide as their total flow; each tie is a tapered ribbon between two segments, as wide as the tie value at both ends. `nwplot, layout(chord, ribbons)` draws it for a valued network; the style follows the functions `chordDiagram()` of the R package circlize and `mig_chord()` of the R package migest. The data are not migration data: the example uses the airline routes between US airports (`usair_full_bts`), added up to the number of routes between every pair of states, so the valued, directed network `flows` has the states (and three territories) as nodes and the number of routes as tie values. `nwcollapse (sum), by(state)` merges the airports of a state into one node and adds up their ties, `label(state)` names the new nodes by the state code, and the routes within a state (between two airports of the same state) are dropped. The census regions are the groups.

```stata
. nwwebuse usair_full_bts, nwclear

. nwcollapse (sum), by(state) label(state) name(flows)

. drop _all

. nwload flows

. generate str12 region = "Territories"

. foreach s in CT ME MA NH RI VT NJ NY PA {
  2.         replace region = "Northeast" if _nwnode == "`s'"
  3. }

(the same `foreach` loops assign the states of the Midwest, the South and the West; see example.do)

. tabulate region

      region |      Freq.     Percent        Cum.
-------------+-----------------------------------
     Midwest |         12       22.64       22.64
   Northeast |          9       16.98       39.62
       South |         16       30.19       69.81
 Territories |          3        5.66       75.47
        West |         13       24.53      100.00
-------------+-----------------------------------
       Total |         53      100.00
```

The first plot gives every region its colour with `group()`. The segments of a group stand together with a gap between the groups, the group name stands outside in the group colour, and the ribbons take the colour of their origin. `outertrack` adds a thin ring outside each segment: the dark part is the flow out of the node and the light part the flow into it, which shows the balance of every node; `sortflow` orders the ribbons within a segment by size.

```stata
. nwplot flows, layout(chord, ribbons group(region) outertrack sortflow) label(_nwnode) export("plot_ribbons_states.png") replace exportopt(width(1400))
Plotting network...
Exporting graph to plot_ribbons_states.png...
file plot_ribbons_states.png saved as PNG format
```

![Ribbon diagram of the airline routes between US states, grouped by census region](plot_ribbons_states.png)

With many nodes a ribbon diagram becomes crowded, and the weak ties hide the strong ones. `minflow(8)` leaves out all ties below 8 (the number of ribbons drawn is in `r(ribbons)`), `ribboncolor(group)` colours the ribbons by the group of the origin, `ribbonalpha()` sets their transparency, `direction(arrows)` makes the target end of each ribbon a point (the default `direction(offset)` lets the origin end lie a little nearer the centre instead), and `palette()` chooses the colours of the groups.

```stata
. nwplot flows, layout(chord, ribbons group(region) minflow(8) ribboncolor(group) direction(arrows) ribbonalpha(0.55) palette(set1)) label(_nwnode) export("plot_ribbons_thin.png") replace exportopt(width(1400))
Plotting network...
Exporting graph to plot_ribbons_thin.png...
file plot_ribbons_thin.png saved as PNG format

. display r(ribbons)
208
```

![Ribbon diagram with only the ties of at least 8 routes, pointed ribbon ends at the targets](plot_ribbons_thin.png)

Neither picture is a finding about air traffic; they show how the style handles a dense valued network. For a table of flows between a handful of places the diagram is much easier to read, and the same options apply. The help file of `nwplot` lists all options of the ribbon diagram (`start()`, `ringwidth()`, `gap()`, `nogrouplabels` and others).

## Interactive plots

`interactive` writes the plot as a self-contained web page (the drawing library is inside the file;
nothing is sent over the Internet, so you can mail the page to a colleague). In the page you drag
nodes to reposition them, click a color or shape swatch in the legend to recolor every node sharing
that value, and move two sliders for the size of the nodes and the width of the lines. The glasgow
plot below is the same view embedded live, so try it:

```stata
. nwwebuse glasgow, nwclear

. nwplot glasgow1, color(smoke1) symbol(sport1) scheme(s1network) interactive noopen fname(interactive_plot)
Calculating node coordinates...
Generating splines...
Preparing interactive view...
Interactive view written to .../interactive_plot.html
Plotting network...

. display "`r(fname)'"
.../interactive_plot.html
```

Without `noopen`, Stata opens the page in a small viewer window; with `noopen` it only writes the file.
`fname()` says where: the name you give (`.html` is added if missing; a relative name is relative to the
working directory, and an existing file is replaced). Without `fname()` the page is written to Stata's
temporary folder under a time-stamped name. Either way the path is displayed and returned in
`r(fname)`, and `r(interactive)` holds the same path.

{: .note }
Drag any node below to reposition it. Click a legend swatch to change the color assigned to that
whole group.

<iframe src="interactive_plot.html" width="100%" height="600" style="border:1px solid #d0d7de; border-radius:6px;" loading="lazy"></iframe>

### Pictograms

In the interactive view, a group of nodes can be drawn as a pictogram instead of a circle, square, triangle
or diamond. Plot the attribute with `color()` and `symbol()` as usual, then choose a pictogram for each
group in the drop-down of the panel (you can also try this in the live view above). Here are the lawyers
of the Lazega law firm, with color and pictogram by gender and size by the number of colleagues who ask
the lawyer for advice:

```stata
. nwwebuse lazega, nwclear

. quietly nwdegree lazega_adv, generate(outdeg indeg)

. set seed 42

. nwplot lazega_adv, color(gender) symbol(gender) size(indeg) edgefactor(0.4) interactive
```

![Interactive view with pictograms: man and woman pictograms in two colors, sized by indegree](interactive_pictograms.png)

The picture shows the page after choosing *man* and *woman* in the two drop-downs.

- **What there is.** People (person, woman, man, child, senior, couple, family, group), places and
  organisations (house, building, factory, school, hospital, bank, church, shop), work and communication
  (briefcase, laptop, phone, envelope, document, book, chat), transport and symbols (car, airplane, flag,
  star, heart, shield, lightbulb) and nature (tree, paw, fish). Nothing is assigned automatically: you
  decide which pictogram stands for which group.
- **Colors.** A pictogram takes the color of its group. When `color()` and `symbol()` group the nodes
  differently (say color by office and pictogram by gender), colors and pictograms have rows of their own.
  With `symbol()` alone, every pictogram row has its own color picker.
- **Sizes.** `size()` and the node size slider work as usual. Pictograms are drawn somewhat larger than
  the ordinary shapes. Small nodes are hard to tell apart, so use pictograms for networks in which the nodes
  have room.
- **Stata graphs.** Pictograms exist only in the browser view and in the PNG that its export button writes.
  Stata has no such marker symbols: *Save do-file* and `importcoords()` draw the ordinary shapes. To keep
  different colors in the Stata graph, set them by `color()` (as in the call above) and not only with the
  color pickers of the pictogram rows.

### The workflow: explore in the browser, finish in Stata

The browser is for looking at the network from several sides; the figure you publish is better made
in Stata, where it can be reproduced. The steps, with the advice network of the 71 lawyers of the Lazega
law firm (color for office, shape for practice, size for the number of colleagues who ask the lawyer for
advice):

1. **Build the page and keep the layout.** `generate(x y)` stores the coordinates that `nwplot`
   computed; `set seed` makes the starting layout repeatable.
2. **Work in the page.** Drag, recolor, move the sliders, then use *Save nodes* and *Save edges*. They
   write two small CSV files (`nwedit_nodes.csv`, `nwedit_edges.csv`). The viewer window asks where to
   save them; in a browser tab they go to the Downloads folder.
3. **Bring the edits back.** `nodexy(x y)` tells `nwplot` where the nodes were, `importcoords()` and
   `edgeimport()` read the two files.
4. **Export the static figure** with `export()`.

```stata
. nwwebuse lazega, nwclear

. quietly nwdegree lazega_adv, generate(outdeg indeg)

. set seed 42

. nwplot lazega_adv, color(office, colorpalette(navy dkorange gs12)) symbol(practice) size(indeg) label(_nwnode) edgefactor(0.4) generate(x y) interactive noopen fname(lazega_advice_interactive)
Calculating node coordinates...
Generating splines...
Preparing interactive view...
Interactive view written to .../lazega_advice_interactive.html
Plotting network...
Export coordinates...
```

The page this call writes is on its own page, [Interactive demo: the Lazega advice network](../../book/interactive/lazega/).
Two CSV files saved in such a session (one node dragged, the Providence lawyers recolored, the size
slider at 1.85) are in the folder of this tutorial. To follow along, download them into the working
directory:

```stata
copy "https://nwcommands.org/tutorials/06-visualization/lazega_saved_nodes.csv" "lazega_saved_nodes.csv"
copy "https://nwcommands.org/tutorials/06-visualization/lazega_saved_edges.csv" "lazega_saved_edges.csv"
```

They bring the edits back like this:

```stata
. nwplot lazega_adv, nodexy(x y) importcoords("lazega_saved_nodes.csv") edgeimport("lazega_saved_edges.csv") color(office, colorpalette(navy dkorange gs12)) symbol(practice) size(indeg) label(_nwnode) edgeopacity(60) scheme(s1mono) labelopt(mlabsize(tiny)) nodefactor(0.37) export("plot_lazega_bringback.svg") replace
(9 vars, 71 obs)
(4 vars, 892 obs)
Generating splines...
Plotting network...
Exporting graph to plot_lazega_bringback.svg...
file plot_lazega_bringback.svg saved as SVG format
```

![The Lazega advice network after bringing the browser edits back](plot_lazega_bringback.svg)

Things to know about the bring-back:

- **Sizes.** The size slider in the page is a multiplier on the node sizes of the call that wrote the page.
  Without `nodefactor()`, `nwplot` uses the saved slider value as `nodefactor()`: 1, where the slider starts,
  gives the default sizes. The page draws in screen pixels and the graph relative to its size, so symbols
  can look larger or smaller in the graph than on the screen. The node file here has a slider value of 1.85,
  which gives large, overlapping symbols for these 71 lawyers, so the command above sets `nodefactor(0.37)`.
  A `nodefactor()` or `edgefactor()` that you give always wins over the saved value.
- **Same network.** The edits are matched to the nodes and ties by row number, so run the bring-back on
  the same network, with the same sort order and the same `if` and `in` restrictions. A mismatch gives
  an error.
- **Shapes.** The shape drop-down in the legend belongs to a color group. When the nodes of a group have
  different shapes (here `symbol(practice)` is a second variable), it reads "mixed". Choosing a shape
  there sets all nodes of the group. Read the legend drawn on the canvas for the shapes.
- **Edge colors and patterns** can be edited the same way and come back through `edgeimport()`.

See [nwplot](../../reference/nwplot) for all options of the interactive view.

## A network on a globe

When the nodes are places on Earth, `nwglobe` draws the network on a globe. It writes one self-contained web page that you turn with the mouse; the ties are drawn as arcs above the surface, and a slider changes how strongly they show. The example network, `airlines`, holds the 700 busiest airports of 2014 and the 12,174 routes between them (value: the number of airlines on a route). The airports carry their latitude and longitude as the node variables `Lat` and `Lon`, and `latitude()` and `longitude()` name them. (If you leave the two options out, `nwglobe` looks for variables called `lat`, `Lat`, `latitude` and `lon`, `Lon`, `long`, `lng`, `longitude`, and says which ones it used.)

```
. nwwebuse airlines, nwclear
. nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55) title("Airline routes, 2014")
```

<iframe src="airlines_globe.html?cx=.5&rs=.42" width="100%" height="640" style="border:1px solid #d0d7de; border-radius:6px;" loading="lazy"></iframe>

The nodes are as large as their number of ties, and the labels of the large ones show. Use `latitude()` and `longitude()` if the variables have other names, `color()` to colour the nodes by a variable (one colour for each value), `minweight()` to leave out the weak ties, and `strength()` and `edgewidth()` to set how the tie value shows. See [nwglobe](../../reference/nwglobe) for all options.

Data: airline routes from [OpenFlights](https://openflights.org/data) (2014, Open Database License), airport coordinates likewise.

## Movies

`nwmovie` turns a sequence of waves of the same network into a single, self-contained,
browser-based timeline player — drag the slider and watch nodes and ties change wave to wave:

```stata
. nwmovie glasgow1 glasgow2 glasgow3, noopen fname(friendship_movie)
Resolving network glasgow1 (1/3)...
Resolving network glasgow2 (2/3)...
Resolving network glasgow3 (3/3)...
Wrote friendship_movie.html
```

{: .note }
Drag the timeline slider below to move between the three waves of the Glasgow friendship network.

<iframe src="friendship_movie.html" width="100%" height="600" style="border:1px solid #d0d7de; border-radius:6px;" loading="lazy"></iframe>

### Saving a movie as a video or GIF

The *Export GIF* and *Export video* buttons save the movie as it plays, with the wave readout drawn in.
To write the file from a do-file instead, give `export()`; the extension sets the format (`.mp4`,
`.webm` or `.gif`). A viewer window opens briefly, encodes the movie and closes again. Nothing else
needs to be installed, on Windows, macOS or Linux.

```stata
. nwmovie glasgow1 glasgow2 glasgow3, duration(2000) export(friendship.mp4) replace
. nwmovie glasgow1 glasgow2 glasgow3, duration(2000) export(friendship.gif) replace
```

`duration()` is the time in milliseconds for each change from one wave to the next, so it sets the
length of the video: two seconds per change give a four-second movie for three waves.
