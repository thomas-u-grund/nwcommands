---
title: "nwmovie"
parent: "Core command reference"
grand_parent: "Packages and reference"
nav_exclude: true
search_exclude: false
description: "Interactive, animated network movie (panel waves or a relational-event timeline)"
---

# `nwmovie`

Interactive, animated network movie (panel waves or a relational-event timeline)

## Syntax

```stata
Panel mode - 2 or more already-built networks of the same size, in sequence:
nwmovie
netname netname [netname ...]
[, options]
Event mode - one network built via nwset's eventtime() option (the same event-type temporal network nwrem consumes):
nwmovie
netname
[, options]
Which mode applies is detected automatically from how many network names are given and whether the single name (if only one is given) is an event-type
temporal network - there is no separate option to choose between them.
```

| | |
|---|---|
| `fname(string)` | base name of the page *fname***.html**; default **movie**; see [Output files](nwmovie) |
| `noo:pen` | build the .html file but do not open it in a viewer |
| `exp:ort`(*filename*) | write the movie as a video or GIF file without opening the interactive view; the format follows the extension: **.mp4** (H.264 video), **.webm** or **.gif**; see [Remarks](nwmovie) |
| `replace` | overwrite an existing `export()` file; also write over an `fname()` page that `nwmovie` did not write |
| `time:out(int)` | with `export()`: seconds to wait for the file; default 600 |
| `layout`(*[layout](nwplot)*) | **panel mode**: layout algorithm - see [nwplot](nwplot)'s own `layout()`; any value other than the **kk** default disables the per-wave transitioning below and falls back to `fixedlayout`'s one-shared-layout behavior, since only **kk** has a "warm start" to relax from. With the layouts **stress**, **arc**, **chord** and **hive** the movie takes the node positions only: its ties are always straight lines, never arcs, curves or bundles |
| `fixedlayout` | **panel mode**: compute one node layout, on the first network only, and reuse it unchanged for every wave, instead of the default per-wave transitioning layout (see Description below) |
| `binary` | **panel mode**: passed on to [nwplot](nwplot): ignore the tie values (no value widths, and the layouts of valued networks are those of unvalued networks) |
| `nosign` | **panel mode**: passed on to [nwplot](nwplot): no sign colours on signed networks |
| `iterations(int)` | iterations for the layout algorithm; default 500 |
| `color`(*`varname`*) | color nodes by this variable (broadcast to every network/the cumulative event-mode layout network) |
| `symbol`(*`varname`*) | shape nodes by this variable (broadcast to every network) |
| `size`(*`varname`*) | size nodes by this variable (broadcast to every network) |
| `edgecolor`(*[netname](netname)*) | color edges by this other network's own tie values, matching [nwplot](nwplot)'s identical `edgecolor()` (broadcast to every network; panel mode only) |
| `edgesize`(*[netname](netname)*) | width edges by this other network's own tie values (broadcast to every network; panel mode only) |
| `colors`(*`varlist`*) | **panel mode**: one variable PER WAVE (same order as the network list, one per network) instead of `color()`'s single broadcast variable - color genuinely tweens wave to wave, not just position |
| `symbols`(*`varlist`*) | **panel mode**: one variable per wave instead of `symbol()`'s single broadcast variable - shape switches instantly at each wave boundary (not tweened - see Description below) |
| `sizes`(*`varlist`*) | **panel mode**: one variable per wave instead of `size()`'s single broadcast variable - size genuinely tweens wave to wave |
| `edgecolors`(*[netname](netname)* *[netname](netname)* ...) | **panel mode**: one network per wave instead of `edgecolor()`'s single broadcast network - edge color tweens wave to wave for any edge that persists across the transition |
| `edgesizes`(*[netname](netname)* *[netname](netname)* ...) | **panel mode**: one network per wave instead of `edgesize()`'s single broadcast network - edge width tweens wave to wave for any edge that persists across the transition |
| `titles`("*title1*" "*title2*" ...) | **panel mode**: one double-quoted display title per wave, overriding the movie's own displayed wave title/counter (toolbar text and the on-canvas readout box - see Description below); default is each wave's own [`newtitle()`](nwname), if one was ever set, else its bare network name |
| `label`(*`varname`*) | node labels |
| `colorpalette`(*string*) | see [nwplot](nwplot) |
| `edgecolorpalette`(*string*) | see [nwplot](nwplot) |
| `symbolpalette`(*string*) | see [nwplot](nwplot) |
| `scheme`(*string*) | see [nwplot](nwplot) |
| `duration(int)` | **panel mode**: milliseconds per wave-to-wave transition; default 800 |
| `easing`(*string*) | **panel mode**: how a transition speeds up and slows down; default **ease-in-out-cubic**; see [below](nwmovie) |
| `window(real)` | **event mode**: a tie fades out *window* time units (same units as `eventtime()`'s own variable) after its most recent event, and is removed once fully faded; omitted means ties accumulate permanently (a "growth" movie) rather than decaying |
| `speed(real)` | **event mode**: simulated event-time units per real second during playback; default 1 |

## Description

**nwmovie** opens a live, interactive, animated view of a network changing over time, rendered with Cytoscape.js in a chromeless native viewer window (the same one [nwplot](nwplot)'s own `interactive` option uses - falls back to an ordinary browser tab when that native binary isn't available for the current platform). No external program is needed, and the result is a real, scrubbable, playable view - not just a fixed-frame-rate GIF - and the movie can be saved from within that view as a GIF or a video file (the **Export GIF** and **Export video** buttons; the file is written through a save dialog in the native viewer on Windows, macOS and Linux, or as an ordinary download in a browser tab), or written directly from Stata with `export()`.

**Panel mode** takes 2 or more already-built networks in sequence, all with the same number of nodes in the same node order (the standard "waves of the same actors" convention this package's other panel-data commands already assume, e.g. `nwsaom`'s own `wave1()`/`wave2()`). By default, each wave gets its own **kk** (Kamada-Kawai) layout, warm-started from the PREVIOUS wave's own final node positions, so consecutive waves relax into nearby layouts - a real, visible transition as ties change - rather than each wave's layout being computed completely independently. Node identity stays visually trackable across the movie (nodes move smoothly, not in unrelated jumps), while still letting the layout itself resettle as the network's structure changes wave to wave. Specify `fixedlayout` for one node layout instead, computed once on the first network only and reused unchanged for every wave - the layout itself never moves, at the cost of never reflecting how the network's own structure is changing. An explicit `layout()` other than **kk** also falls back to this one-shared-layout behavior (see `layout()` above), since the per-wave transition relies on **kk**'s own warm-start. On valued networks every wave's layout uses the tie values as strengths (strongly tied nodes close together), exactly as in [nwplot](nwplot); `binary` switches that off.

**Event mode** takes exactly one network declared via [nwset](nwset)'s `eventtime()` option - a stream of timestamped (sender, receiver, time) events, not persistent ties (see [nwset](nwset)'s own account of the distinction, and `nwrem`, which consumes the identical input). Node positions are static (one layout, computed once over the union of every sender/receiver pair that ever occurs); the movie is a scrubbable timeline over real event time, replaying ties as they occur. With `window()`, a tie fades and disappears if no new event on that same pair occurs within the window; without it, ties accumulate and never disappear (useful for showing how a network was built up over time).

Both modes reuse [nwplot](nwplot)'s own color/shape/position resolution - `color()`/`symbol()`/`size()`/`edgecolor()`/`edgesize()`/ `label()` here work exactly like their [nwplot](nwplot) counterparts, applied identically across every panel network (or once, to the event-mode cumulative layout network).

**Panel mode** can also vary node/edge styling BY wave: `colors()`/`symbols()`/`sizes()`/`edgecolors()`/`edgesizes()` each take one value PER WAVE (in the same order as the network list) instead of their singular counterparts' single broadcast value. Color and size (node AND edge) genuinely transition continuously as the movie plays - Cytoscape.js tweens node color/size natively as part of the same `duration()`/`easing()` animation that already moves node position, and edges (which are always fully rebuilt at every transition, not kept alive across it) get an equivalent hand-rolled tween for any edge that persists across the transition. Shape stays a hard switch at each wave boundary, not a continuous morph - asking Cytoscape's own animation to interpolate shape (circle into square, say) is not a meaningful blend. A brand-new tie that did not exist in the previous wave pops in at its final style directly, with no fade-in - only persisting ties (present in both waves) tween their own width/color change.

The network is fitted to the window, and fitted again when the window changes size, unless you have zoomed, panned or moved a node. In a small window, labels are at least 11 pixels high, nodes at least 5 pixels wide, ties at least 1 pixel wide and arrowheads at least 6 pixels long. The toolbar's **Size** slider makes everything that is drawn larger or smaller together (nodes, ties, arrowheads, labels and the time readout); it applies to the exports made with the buttons, not to `export()`, which runs without the viewer's controls.

The toolbar's speed slider (0.1x-5x) scales playback speed for both modes - a single wave-to-wave `duration()` or the whole event-time range `speed()` would otherwise take, divided by the live slider value, re-read on every transition/frame so changing it mid-playback takes effect immediately - and also scales the timing of the exported GIF and video to match. The Loop checkbox restarts playback from the beginning once it reaches the end instead of stopping there (panel mode: back to wave 1; event mode: back to *eventtime()*'s own minimum); an exported GIF loops when Loop is checked at the time of export (a video file never loops by itself).

The current wave's title/counter (or, in event mode, the active-tie count/time readout) is ALSO shown as its own small box drawn directly on the canvas, not just in the toolbar - draggable by its own handle and resizable via its own bottom-right resize handle, the same way [nwplot](nwplot)'s own `interactive` view lets you reposition/resize its legend. Unlike the toolbar text, this on-canvas box gets baked into exported GIF and video files, at its own current on-screen position and size, so an exported movie still shows what wave/time each frame is at once it's outside the interactive viewer. Its own "**x**" button removes it for the rest of that viewing session (and stops it being baked into any file exported after that); there is no way to bring it back short of reopening the movie. Its own font size only ever changes from manually resizing its box - it never changes on its own between waves, regardless of how long each wave's own title text happens to be.

**Output files.** `fname()` writes *fname***.html** in the current directory; a name that already ends in **.html** is used as it is. With `export()` and no `fname()`, the page is a temporary file and no **movie.html** is written. An earlier movie page of the same name is written over; any other file only with `replace`.

**easing()** takes **linear**, **ease**, **ease-in**, **ease-out** or **ease-in-out**; the last three may be followed by **-sine**, **-quad**, **-cubic**, **-quart**, **-quint**, **-expo** or **-circ**. Also **spring()** and **cubic-bezier()**. `duration()`, `speed()` and `window()` must be positive.

## Remarks

**Exporting a movie file.** `export(filename)` writes the movie to a file instead of leaving it open for viewing. The format follows the file's extension:

- **.mp4** --- H.264 video, which plays in presentation software, on web pages and in every common video player
- **.webm** --- VP9 or VP8 video, for web pages
- **.gif** --- an animated image, which needs no video player at all, at the cost of a larger file and fewer colors

`nwmovie` builds the movie, opens it in the native viewer, which renders and encodes it and closes again, and waits until the file is written (at most `timeout()` seconds). The viewer window appears briefly while it works; do not close it. On macOS `nwmovie` first checks that the screen is not locked, because the viewer cannot draw while it is, and stops with r(498) if it is. If the file is not written within `timeout()` seconds, or the export fails, `nwmovie` stops the viewer it started. Nothing beyond `nwcommands` itself needs to be installed on macOS and Windows: the encoding is done by the web engine the viewer uses, the one that comes with the operating system (WebKit on macOS, WebView2 on Windows); on Linux, **.mp4** and **.webm** need `ffmpeg` (below), and a **.gif** file needs nothing on any system. A video has 25 frames per second, and its length follows `duration()` (panel mode) or `speed()` (event mode): three waves with the default `duration(800)` give a movie of 1.6 seconds, so give a larger `duration()` for a slower one. The size of an exported file does not depend on the screen: with `export()` a video is 1920 x 1200 pixels and a **.gif** 1280 x 800, so the same command gives the same picture on every computer. An export started with the buttons of the viewer keeps the framing that is on screen; the video is 1920 pixels wide, the GIF 1280.

`export()` needs the native viewer, which is part of the package for all three platforms. If the web engine of a computer cannot encode the requested format (an older WebKitGTK on Linux, for example, may not encode MP4), `nwmovie` stops with a message saying so; export a **.gif** file instead, which every engine can write. On Linux the viewer's web engine cannot encode video reliably, so `export()` draws a GIF and `ffmpeg` makes the **.mp4** or **.webm** from it (25 frames per second); `ffmpeg` with the libx264 (MP4) or libvpx-vp9 (WebM) encoder must be installed, otherwise `nwmovie` stops with r(498) before anything is launched; a **.gif** file needs nothing. If a Windows or macOS engine can record only WebM, an **.mp4** request is converted with `ffmpeg` when that is installed and otherwise written as **.webm** next to the requested name, with a message. On Linux the viewer needs a graphical display; without one `nwmovie` stops with r(498). If the viewer closes or stops responding, `nwmovie` stops with r(498) instead of waiting for `timeout()`. `nwmovie` removes the temporary files it made. The **Export video** button in the interactive view writes MP4 where the engine can and WebM otherwise.

**Installing ffmpeg on Linux.** The web engine of the viewer on Linux (WebKitGTK) cannot encode video, so `export()` draws a GIF and `ffmpeg` converts it to **.mp4** or **.webm**. What to install, by system:

- **Debian, Ubuntu** --- `sudo apt install ffmpeg`
- **Fedora** --- `sudo dnf install ffmpeg`, with the RPM Fusion repository enabled (the `ffmpeg-free` package of Fedora has no H.264 encoder)
- **Windows, macOS** --- nothing, for **.mp4**, **.webm** and **.gif**
- **any system** --- nothing, for **.gif**

The `ffmpeg` of these packages has the libx264 (MP4) and libvpx-vp9 (WebM) encoders that `nwmovie` looks for. Because the video is made from a 256-colour GIF, its colours are those of a GIF: fine for network pictures, but not photographs. If `ffmpeg` is missing, or lacks the encoder, `nwmovie` stops with r(498) before anything is launched and prints these instructions.

## Network types

Panel mode: **Directed:**, **Valued:**, **Signed:** as [nwplot](nwplot) (tie values set the line widths, negative ties dashed in a second colour; `binary` and `nosign` are passed on). **Two-mode:** yes - a symbol and a colour per mode; the layout is the one of `layout()`. Event mode needs a one-mode network with `eventtime()`, as `nwrem`. See [nwnetworktypes](nwnetworktypes).

## Examples

**Panel mode**, using the three-wave [Glasgow](netexample) friendship data (*glasgow1*/*glasgow2*/*glasgow3*, one wave per school year) already used elsewhere in this package:

```stata
. nwwebuse glasgow, nwclear
. nwmovie glasgow1 glasgow2 glasgow3, duration(600) color(sport1)
```
Same data, but coloring each wave by ITS OWN *sport* value (one variable per wave, via `colors()` instead of `color()`) - node color genuinely tweens as a pupil's own reported sporting activity changes wave to wave:

```stata
. nwwebuse glasgow, nwclear
. nwmovie glasgow1 glasgow2 glasgow3, duration(600) colors(sport1 sport2 sport3)
```
Same data again, with a custom display title per wave (default, without `titles()`, would just be each bare network name - *glasgow1*, *glasgow2*, *glasgow3*):

```stata
. nwwebuse glasgow, nwclear
. nwmovie glasgow1 glasgow2 glasgow3, duration(600) titles("Year 1 (1995)" "Year 2 (1996)" "Year 3 (1997)")
```
The same movie written to a video file and to an animated GIF, two seconds per transition:

```stata
. nwwebuse glasgow, nwclear
. nwmovie glasgow1 glasgow2 glasgow3, duration(2000) export(glasgow.mp4) replace
. nwmovie glasgow1 glasgow2 glasgow3, duration(2000) export(glasgow.gif) replace
```
**Event mode**, on the same small inline event log `nwrem`'s own example uses:

```stata
. clear
. input sender receiver t
. 1 2 1
. 1 3 2
. 2 1 3
. 1 2 4
. 3 2 5
. 2 3 6
. 1 3 7
. 3 1 8
. 2 1 9
. 1 3 10
. end
. nwset sender receiver, eventtime(t) name(chatlog)
. nwmovie chatlog, window(5) speed(2)
```

## Also see

- [nwplot](nwplot)
- `nwrem`
- [nwset](nwset)

---

*nwcommands version 3.51.0, 8 December 2026* ([check your installed version](nwversion))
