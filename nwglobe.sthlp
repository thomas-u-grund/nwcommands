{smcl}
{* *! version 1.0.0  23dec2026}{...}
{helpb nwtopical##visualization:[NW-2.8] Visualization}


{title:Title}

{p2colset 9 18 20 2}{...}
{p2col :nwglobe {hline 2}}A network on a globe that you can turn with the mouse{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab:nwglobe}
[{it:{help netname}}]
[{cmd:,} {it:{help nwglobe##options:options}}]

{synoptset 26 tabbed}{...}
{marker options}{...}
{synopthdr}
{synoptline}
{syntab:Position}
{synopt:{opth lat:itude(varname)}}latitude of each node in degrees (-90 to 90); default: the variable {cmd:lat}, {cmd:Lat} or {cmd:latitude}{p_end}
{synopt:{opth lon:gitude(varname)}}longitude of each node in degrees (-180 to 180); default: the variable {cmd:lon}, {cmd:Lon}, {cmd:long}, {cmd:lng} or {cmd:longitude}{p_end}

{syntab:Nodes}
{synopt:{opth siz:e(varname)}}node size from this variable; default: the number of ties of the node{p_end}
{synopt:{opth col:or(varname)}}one colour for each value of this variable (eight colours in turn){p_end}
{synopt:{opth lab:el(varname)}}text shown next to the large nodes and in the tooltip (string); default: the node names in {cmd:_nwnode}, as in a saved network{p_end}
{synopt:{opth tool:tip(varname)}}the text shown when the mouse is over a node (string){p_end}

{syntab:Ties}
{synopt:{opt minw:eight(#)}}draw only ties whose value is at least #; makes a dense network readable{p_end}
{synopt:{opt edgeop:acity(#)}}how strongly ties show, 0 to 100 percent; default 60 (the page also has a slider){p_end}
{synopt:{opt edgew:idth(#)}}width of the ties: 1 is the usual width, 2 twice as wide (the page also has a slider); a tie is drawn wider the larger its value{p_end}
{synopt:{opt str:ength(how)}}how the value of a tie shows: {cmd:both} (default: wider and less transparent the larger the value), {cmd:width}, {cmd:opacity} or {cmd:none} (all ties alike){p_end}

{syntab:Page}
{synopt:{opth vid:eo(filename)}}also write a video of the globe turning once (MP4, for Facebook, X and presentations); needs Google Chrome and ffmpeg, macOS or Linux{p_end}
{synopt:{opt vidsec:onds(#)}}length of the video in seconds; default 10{p_end}
{synopt:{opt vidf:ps(#)}}frames per second; default 24{p_end}
{synopt:{opt vidsi:ze(#)}}width and height of the video in pixels (square); default 1080{p_end}
{synopt:{opt flow(how)}}the small lights that move along the ties: {cmd:on} (default), {cmd:off}, {cmd:slow} or {cmd:fast}{p_end}
{synopt:{opt light}}white page with dark ties and nodes instead of the dark page; fits a white web page{p_end}
{synopt:{opt bord:ers}}draw the outlines of the countries (Natural Earth, 1:110 million) in addition to the coastlines{p_end}
{synopt:{opt tit:le(text)}}title in the corner of the page; default: the network name{p_end}
{synopt:{opt sav:ing(filename)}}where to write the page; default: a file in the temporary folder{p_end}
{synopt:{opt replace}}overwrite the files named in {opt saving()} and {opt video()}{p_end}
{synopt:{opt noo:pen}}write the page but do not open it{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwglobe} draws a network on a globe. The nodes sit at their latitude and longitude, the ties are arcs that lift off the
surface, and the coastlines show where things are. The result is one web page that works without an internet connection:
drag to turn the globe, scroll or pinch to zoom, hover over a node to see its ties. Use it for flights, trade, migration or
collaboration between places, and for illustrations.

{pstd}
Like {help nwplot} with {opt nodexy()}, {cmd:nwglobe} reads one row of the data for each node, in the order of the nodes of the
network. Put the coordinates in variables in that order. If the data name the nodes (variable {bf:_nwnode}), the rows may be sorted differently.
A tie with a missing value is not drawn; a node with a missing {opt size()} value gets the smallest size. The page needs no software other than a browser.


{title:Examples}

{pstd}The example network {cmd:airlines}: the 700 busiest airports of 2014 and the routes between them. The airports carry their
coordinates as the node variables {cmd:Lat} and {cmd:Lon}, and the node names are the airport codes{p_end}
{phang2}{cmd:. {stata "nwwebuse airlines, nwclear":nwwebuse airlines, nwclear}}{p_end}
{phang2}{cmd:. {stata "nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55)":nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55)}}{p_end}

{pstd}Draw only the busier routes, outline the countries, and use the white page{p_end}
{phang2}{cmd:. {stata "nwglobe airlines, latitude(Lat) longitude(Lon) minweight(3) borders light":nwglobe airlines, latitude(Lat) longitude(Lon) minweight(3) borders light}}{p_end}

{pstd}Without the moving lights, keeping the page; the tooltip shows the airport name{p_end}
{phang2}{cmd:. nwglobe airlines, latitude(Lat) longitude(Lon) tooltip(Name) flow(off) saving(airlines.html) replace}{p_end}

{pstd}Also write a video of the globe turning once, for social media{p_end}
{phang2}{cmd:. nwglobe airlines, latitude(Lat) longitude(Lon) edgeopacity(55) video(airlines.mp4)}{p_end}

{pstd}Your own data: an edge list of place numbers, and a data set with the coordinates of the places (one row per node, in the order of the nodes){p_end}
{phang2}{cmd:. import delimited edges.csv, clear}{p_end}
{phang2}{cmd:. nwfromedge u v w, name(flights) undirected}{p_end}
{phang2}{cmd:. import delimited airports.csv, clear}{p_end}
{phang2}{cmd:. nwglobe flights, latitude(lat) longitude(lon) label(iata) tooltip(name)}{p_end}


{title:Stored results}

{synoptset 15 tabbed}{...}
{p2col 5 15 19 2: Scalars}{p_end}
{synopt:{cmd:r(nodes)}}number of nodes{p_end}
{synopt:{cmd:r(edges)}}number of ties drawn{p_end}
{p2col 5 15 19 2: Macros}{p_end}
{synopt:{cmd:r(file)}}the page that was written{p_end}


{title:Remarks}

{pstd}
The coastlines and country outlines are Natural Earth (public domain); the example network {cmd:airlines} is from OpenFlights (openflights.org/data, 2014, Open Database License). Every node needs
coordinates; a node without them stops the command, so
make a smaller network first with {help nwsubset} if some places are unknown. Several thousand ties are drawn smoothly;
for a very dense network use {opt minweight()}.

{pstd}
Not in this version: ties that are not between two places on the globe, two-mode layers, and arrows for directed ties
(directed ties are drawn as arcs from the first to the second node without arrowheads).


{title:Also see}

{pstd}
{help nwplot}, {help nwmovie}

{hline}
{pstd}{it:nwcommands version 3.65.0, 29 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
