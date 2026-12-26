{smcl}
{* *! version 1.0.0  14dec2026  author: Thomas U. Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.1] Import/Export}
{viewerjumpto "Syntax" "nwdraw##syntax"}{...}
{viewerjumpto "Description" "nwdraw##description"}{...}
{viewerjumpto "In the drawing window" "nwdraw##window"}{...}
{viewerjumpto "What arrives in Stata" "nwdraw##stata"}{...}
{viewerjumpto "Network maps" "nwdraw##map"}{...}
{viewerjumpto "Examples" "nwdraw##examples"}{...}
{title:Title}

{p2colset 5 17 19 2}{...}
{p2col:{cmd:nwdraw} {hline 2}}Draw a network on screen and send it to Stata{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{pstd}Draw a new network, or change one that exists{p_end}

{p 8 17 2}
{cmd:nwdraw} [{it:{help netname}}] [{cmd:,} {it:options}]

{pstd}Read a drawing that was saved as a file{p_end}

{p 8 17 2}
{cmd:nwdraw using} {it:filename} [{cmd:,} {opt name(name)} {opt replace} {opt nwclear}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt name(name)}}name of the network that is made; default: the network you opened, or {bf:drawn}{p_end}
{synopt:{opt replace}}overwrite a network of that name{p_end}
{synopt:{opt dir:ected}}a new drawing starts with directed ties (there is also a box in the window){p_end}
{synopt:{opth attr:ibutes(varlist)}}node variables of the network to show and change in the window{p_end}
{synopt:{opt map}}draw on a network map with rings around "you"{p_end}
{synopt:{opt sec:tors(words)}}the sectors of the map; default {cmd:family friends work others}{p_end}
{synopt:{opt rin:gs(# | words)}}number of rings, or one name for each from the inside out; default {cmd:3}{p_end}
{synopt:{opt kin:ds(words)}}several kinds of ties, for example {cmd:support conflict}{p_end}
{synopt:{opt col:or()}, {opt sym:bol()}, {opt si:ze()}, {opt lay:out()}, {opt lab:el()}}a network that exists is shown as {help nwplot} draws it; these are its options. See also {help nwedit}{p_end}
{synopt:{opt nwclear}}remove the networks and data in memory first; with {cmd:using}, only once the file has been read{p_end}
{synopt:{opt sch:eme(name)}}graph scheme that gives the node colours; default {cmd:s1network}, as in {help nwplot}{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:nwdraw} opens a window in which you draw a network with the mouse. When you press {bf:Send to Stata}, the
network is created in Stata, together with variables for the nodes. Stata waits while the window is open; closing
the window, or {bf:Break}, cancels. Nothing is changed unless you send.


{marker window}{...}
{title:In the drawing window}

{p2colset 8 28 30 2}{...}
{p2col:Add a node}click on empty space and type its name{p_end}
{p2col:Tie two nodes}drag from the small circle on one node to the other{p_end}
{p2col:Move}drag a node{p_end}
{p2col:Zoom and look around}pinch to zoom; drag empty space or scroll with two fingers; the buttons {bf:+}, {bf:-} and {bf:Fit}{p_end}
{p2col:Edit}click a node (name, group colour, attributes) or a tie (value){p_end}
{p2col:Delete}select a node or tie and press the Delete key{p_end}
{p2col:New attribute}type its name, for example {bf:age}, and press {bf:Add}; then fill it in node by node{p_end}
{p2col:Kinds of ties}type names such as {bf:support, conflict} and press {bf:Add}; new ties get the marked kind. Type a new name in the box below the kinds to rename the marked kind, or press
{bf:Delete}: its ties stay as ordinary ties{p_end}
{p2col:Colour of ties}under the kinds of ties, choose the colour of the marked kind (of all ties, if there are no kinds); ties are grey unless chosen. The colours appear in the picture
({bf:Save as JPEG}, {bf:Save as EPS}) but are not stored in Stata{p_end}
{p2col:Shape and colour}click a node and choose{p_end}
{p2col:Interview map}tick the box, and type the names of rings and sectors{p_end}
{p2col:Save a picture}{bf:Save as JPEG} or {bf:Save as EPS}: the drawing as it is, without the handles, cut to its size (a map with all its rings). The window stays open. In EPS, names are set in
Helvetica; letters outside Western European (Latin-1) print as ?{p_end}
{p2colreset}{...}


{marker stata}{...}
{title:What arrives in Stata}

{pstd}
The network, with the names as node names, and these variables in the rows of the nodes:

{p2colset 8 24 26 2}{...}
{p2col:{cmd:nwd_group}}the colour, 1 to 6 (the colours of {help nwplot}: red first; those of its graph scheme){p_end}
{p2col:{cmd:nwd_shape}}circle, square, triangle or diamond{p_end}
{p2col:{cmd:nwd_x}, {cmd:nwd_y}}the position, for {cmd:nwplot, nodexy(nwd_x nwd_y)}{p_end}
{p2col:{cmd:nwd_ring}, {cmd:nwd_sector}}network maps only{p_end}
{p2col:{cmd:nwd_ego}}network maps only: 1 if tied to "you"{p_end}
{p2col:attributes}one variable for each, numeric if all entries are numbers{p_end}
{p2colreset}{...}

{pstd}
With two or more kinds of ties you get one network for each, named after the network and the kind (for example
{cmd:drawn_support}), and the network itself, which holds every pair with a tie of any kind (with the largest value).
With one kind of tie there is only the network itself.
When you open the network again, the kinds are loaded from these networks.

{pstd}
When you change an existing network, it is replaced by what you send, also if it is valued or directed. Networks
of up to 300 nodes can be edited; two-mode and temporal networks cannot.


{marker map}{...}
{title:Network maps}

{pstd}
With {opt map}, the window shows the kind of network map that is used in interviews: the person asked ("you") in the
middle, rings around them, and sectors. Place the people close to or far from the middle, in the sector where they
belong, and tie those who know each other. {cmd:nwd_ring} is 1 for the innermost ring (a value one above the number
of rings means outside the last ring) and {cmd:nwd_sector} holds the name of the sector. The person in the middle is
not a node of the network; tick {bf:Tied to you} on a node (or drag from its small circle to the middle) to record a tie to you.


{marker examples}{...}
{title:Examples}

{pstd}Draw a small network and plot it where you put the nodes{p_end}
{phang2}{cmd:. nwdraw, nwclear}{p_end}
{phang2}{cmd:. nwplot drawn, nodexy(nwd_x nwd_y) label(_nwnode)}{p_end}

{pstd}Change an existing network{p_end}
{phang2}{cmd:. nwwebuse florentine, nwclear}{p_end}
{phang2}{cmd:. nwdraw flomarriage, attributes(wealth)}{p_end}

{pstd}A network map with three sectors{p_end}
{phang2}{cmd:. nwdraw, nwclear map sectors(family work friends) rings(close medium distant) kinds(support conflict) name(ego1)}{p_end}


{title:Requirements}

{pstd}
The drawing window is the one of {cmd:nwplot, interactive}. Where it is not available, the page opens in your web
browser; {bf:Send to Stata} then saves a file that {cmd:nwdraw using} reads.


{title:Also see}

{psee}
{help nwplot}, {help nwimport}, {help nwfromego}, {help nwtopical}
{p_end}

{hline}
{pstd}{it:nwcommands version 3.64.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
