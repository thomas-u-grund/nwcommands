---
title: "nwglobe"
parent: "Core command reference"
nav_exclude: true
search_exclude: false
description: "A network on a globe that you can turn with the mouse"
---

# `nwglobe`

A network on a globe that you can turn with the mouse

## Syntax

```stata
nwglobe
[netname]
[, options]
```

**Position**

| | |
|---|---|
| `lat:itude(varname)` | latitude of each node in degrees (-90 to 90); default: the variable `lat`, `Lat` or `latitude` |
| `lon:gitude(varname)` | longitude of each node in degrees (-180 to 180); default: the variable `lon`, `Lon`, `long`, `lng` or `longitude` |

**Nodes**

| | |
|---|---|
| `siz:e(varname)` | node size from this variable; default: the number of ties of the node |
| `col:or(varname)` | one colour for each value of this variable (eight colours in turn) |
| `lab:el(varname)` | text shown next to the large nodes and in the tooltip (string); default: the node names in `_nwnode`, as in a saved network |
| `tool:tip(varname)` | the text shown when the mouse is over a node (string) |

**Ties**

| | |
|---|---|
| `minw:eight(#)` | draw only ties whose value is at least #; makes a dense network readable |
| `edgeop:acity(#)` | how strongly ties show, 0 to 100 percent; default 60 (the page also has a slider) |
| `edgew:idth(#)` | width of the ties: 1 is the usual width, 2 twice as wide (the page also has a slider); a tie is drawn wider the larger its value |
| `str:ength(how)` | how the value of a tie shows: `both` (default: wider and less transparent the larger the value), `width`, `opacity` or `none` (all ties alike) |

**Page**

| | |
|---|---|
| `vid:eo(filename)` | also write a video of the globe turning once (MP4, for Facebook, X and presentations); needs Google Chrome and ffmpeg, macOS or Linux |
| `vidsec:onds(#)` | length of the video in seconds; default 10 |
| `vidf:ps(#)` | frames per second; default 24 |
| `vidsi:ze(#)` | width and height of the video in pixels (square); default 1080 |
| `flow(how)` | the small lights that move along the ties: `on` (default), `off`, `slow` or `fast` |
| `light` | white page with dark ties and nodes instead of the dark page; fits a white web page |
| `bord:ers` | draw the outlines of the countries (Natural Earth, 1:110 million) in addition to the coastlines |
| `tit:le(text)` | title in the corner of the page; default: the network name |
| `sav:ing(filename)` | where to write the page; default: a file in the temporary folder |
| `replace` | overwrite the files named in `saving()` and `video()` |
| `noo:pen` | write the page but do not open it |

## Description

`nwglobe` draws a network on a globe. The nodes sit at their latitude and longitude, the ties are arcs that lift off the surface, and the coastlines show where things are. The result is one web page that works without an internet connection: drag to turn the globe, scroll or pinch to zoom, hover over a node to see its ties. Use it for flights, trade, migration or collaboration between places, and for illustrations.

Like [nwplot](nwplot) with `nodexy()`, `nwglobe` reads one row of the data for each node, in the order of the nodes of the network. Put the coordinates in variables in that order. If the data name the nodes (variable **\_nwnode**), the rows may be sorted differently. A tie with a missing value is not drawn; a node with a missing `size()` value gets the smallest size. The page needs no software other than a browser.

## Remarks

The coastlines and country outlines are Natural Earth (public domain); the example network `airlines` is from OpenFlights (openflights.org/data, 2014, Open Database License). Every node needs coordinates; a node without them stops the command, so make a smaller network first with [nwsubset](nwsubset) if some places are unknown. Several thousand ties are drawn smoothly; for a very dense network use `minweight()`.

Not in this version: ties that are not between two places on the globe, two-mode layers, and arrows for directed ties (directed ties are drawn as arcs from the first to the second node without arrowheads).

## Examples

The example network `airlines`: the 700 busiest airports of 2014 and the routes between them. The airports carry their coordinates as the node variables `Lat` and `Lon`, and the node names are the airport codes

```stata
. nwwebuse airlines, nwclear
. nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55)
```
Draw only the busier routes, outline the countries, and use the white page

```stata
. nwglobe airlines, latitude(Lat) longitude(Lon) minweight(3) borders light
```
Without the moving lights, keeping the page; the tooltip shows the airport name

```stata
. nwglobe airlines, latitude(Lat) longitude(Lon) tooltip(Name) flow(off) saving(airlines.html) replace
```
Also write a video of the globe turning once, for social media

```stata
. nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55) video(airlines.mp4)
```
Your own data: an edge list of place numbers, and a data set with the coordinates of the places (one row per node, in the order of the nodes)

```stata
. import delimited edges.csv, clear
. nwfromedge u v w, name(flights) undirected
. import delimited airports.csv, clear
. nwglobe flights, latitude(lat) longitude(lon) label(iata) tooltip(name)
```

## Stored results

- **Scalars**
- **`r(nodes)`** --- number of nodes
- **`r(edges)`** --- number of ties drawn
- **Macros**
- **`r(file)`** --- the page that was written

## Also see

[nwplot](nwplot), [nwmovie](nwmovie)

---

*nwcommands version 3.64.2, 26 December 2026* ([check your installed version](nwversion))
