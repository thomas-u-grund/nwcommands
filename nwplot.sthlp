{smcl}
{* *! version 2.0.0  2april2014}{...}
{marker topic}
{helpb nwtopical##visualization:[NW-2.8] Visualization}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwplot {hline 2}}Plot a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwplot}
[{it:{help netname}}] 
[{it:{help if}}]
[{it:{help in}}]
[{cmd:,} {it:{help nwplot##node_options:node_options}}
{it:{help nwplot##label_options:label_options}}
{it:{help nwplot##edge_options:edge_options}}
{it:{help nwplot##arrow_options:arrow_options}}
{it:{help nwplot##layout_options:layout_options}}
{it:{help nwplot##other_options:other_options}}
{it:{help nwplot##export_options:export_options}}
{it:{help twoway_options}}]
	
{synoptset 20}{...}
{p2col:{it:options}}Description{p_end}
{p2line}
{p2col:{it:{help nwplot##node_options:node_options}}}change look of
       nodes (color, size, symbol, etc.){p_end}
{p2col:{it:{help nwplot##label_options:label_options}}}display and change look of
       node labels{p_end}
{p2col:{it:{help nwplot##edge_options:edge_options}}}change look of 
       edges (color, size, pattern, etc.){p_end}
{p2col:{it:{help nwplot##arrow_options:arrow_options}}}change look of
       arrows{p_end}
{p2col:{it:{help nwplot##layout_options:layout_options}}}change the layout,
	use existing coordinates, export coordinates{p_end}
{p2col:{it:{help nwplot##other_options:other_options}}}other network plot options
		{p_end}
{p2col:{it:{help nwplot##export_options:export_options}}}export the plot directly
	to a vector (SVG/PDF/EPS) or raster (PNG/TIF/...) file{p_end}
{p2col:{it:{help twoway_options}}}normal twoway options for the whole plot
		{p_end}
	

{synoptset 35 tabbed}{...}
{p2col:{it:node_options}}Description{p_end}
{marker node_options}{...}
{p2line}
{synopt:{opt size}({it:{help varname}} [,{it:{help nwplot##node_sub:node_sub}}])}size of the nodes{p_end}
{p2col:{opt color}({it:{help varname}} [,{it:{help nwplot##node_sub:node_sub}}])}color of the nodes{p_end}
{p2col:{opt symbol}({it:{help varname}} [,{it:{help nwplot##node_sub:node_sub}}])}symbol of the nodes{p_end}
{p2col:{opt borderc:olor}({it:{help varname}} [,{it:opts}])}colour of a ring around each node; see {help nwplot##borders:Node borders}{p_end}
{p2col:{opt borderw:idth}({it:{help varname}} [,{it:opts}])}width of a ring around each node{p_end}
{p2col:{opth nodefactor(float)}}multiply all node sizes by a factor (0 or larger){p_end}
{p2col:{opt autosize}}shrink nodes, ties, arrows and labels when there are more than 50 nodes (the default for layouts stress, arc, chord and hive); see {help nwplot##autosize:Automatic sizes}{p_end}
{p2col:{opt noautosize}}keep the sizes whatever the number of nodes (the default for the other layouts){p_end}


{synoptset 35 tabbed}{...}
{p2col:{it:node_sub}}Description{p_end}
{marker node_sub}{...}
{p2line}
{p2col:{opt norescale}}no automatic rescale{p_end}
{p2col:{opt legendoff}}no legend for this attribute{p_end}
{p2col:{opt forcekeys}({it:{help int}}...)}list of keys to be used in the legend{p_end}
{p2col:{opt colorpalette}({it:{help colorstyle}}...)}list with colorstyles; change colorpalette{p_end}
{p2col:{opt symbolpalette}({it:{help symbolstyle}}...)}list with symbolstyles; change symbolpalette{p_end}
{p2col:{opth foreground(int...)}}values to be plotted in the foreground{p_end}
{p2col:{opth sizebin(int)}}finetune size of nodes{p_end}
{p2col:{opth mlcolor(colorstyle)}}lcolor of nodes{p_end}
{p2col:{opth mlwidth(linewidthstyle)}}lwidth of nodes{p_end}
{p2line}

{pstd}
A node with a missing value is still drawn, and a note says how many there are: with {opt color()} in grey, with
{opt symbol()} with a symbol of its own, both with their own legend entry, and with {opt size()} at the smallest size.

{synoptset 35 tabbed}{...}
{p2col:{it:label_options}}Description{p_end}
{marker label_options}{...}
{p2line}
{p2col:{opt lab}}display node labels saved with network{p_end}
{p2col:{opth label(varname)}}display node labels from variable{p_end}
{synopt:{opt labelopt}({it:{help scatter##marker_label_options:marker_label_options}})}options for look of node labels (e.g. size, color){p_end}


{synoptset 35 tabbed}{...}
{p2col:{it:edge_options}}Description{p_end}
{marker edge_options}{...}
{p2line}
{p2col:{opt edgesize}({it:{help netname}} [,{it:{help nwplot##edge_sub:edge_sub}}])}use edge values of other network to change width of edges; network needs to have the right dimensions; the values
are mapped linearly onto line widths of 1 to 8 units (largest absolute value = 8; all ties of equal value keep the default width), see {opt edgesizeraw}{p_end}
{p2col:{opt tievalue}}write the value of every tie on its line; the ties are then straight, and on a directed network the label stands nearer the receiver.
Not with curved or bundled ties, the layouts arc, chord and hive, {opt layers()} or {opt interactive}{p_end}
{p2col:{opt tievalueopt(options)}}{opth format(%fmt)} of the values (default %9.3g) and {help marker label options} such as {opt mlabsize()} and {opt mlabcolor()}{p_end}
{p2col:{opt edgesizeraw}}with {opt edgesize()}: use the tie values themselves for the line widths instead of the 1 to 8 mapping (very large values are cut at 20){p_end}
{p2col:{opt edgecolor}({it:{help netname}} [,{it:{help nwplot##edge_sub:edge_sub}}])}use edge values of other network to change color of edges; network needs to have the right dimensions. Integer
values are categories, one color each; a continuous network (non-integer or negative values) is cut into five equal-width classes drawn with a light-to-dark blue palette (override with
{opt edgecolorpalette()}){p_end}
{p2col:{opt binary}}ignore the tie values: on a valued network the widths of the edges follow the tie values by default (1 to 4 units, the largest absolute value is the widest; all ties of equal value
keep the default width) and the layouts {cmd:kk} and {cmd:frucht} use them as strengths; {opt binary} draws all edges with the same width and lays the nodes out as for an unvalued network{p_end}
{p2col:{opt nosign}}on a signed network (valued, with negative ties) positive ties are drawn solid in navy and negative ties dashed in cranberry, with a legend (the line pattern keeps them apart in
black and white); {opt nosign} switches that off. {opt edgecolor()} given by you takes the place of the sign colours{p_end}
{p2col:{opt nofast}}a network with more than 4,000 rows of ties (about 2,000 undirected or 4,000 directed ties) is drawn faster: every tie once, as one polyline for each class of ties, and, for a
directed network in the default scheme, arrowheads drawn as lines in the data coordinates, which look like those of Stata but are not identical; combinations of size, color and symbol that no node has are left out.
With {cmd:arcstyle(bundle)}, more than 4,000 bundled ties are drawn as one polyline each.
The picture differs from the one of the ordinary drawing only by anti-aliasing and the shape of the heads. {opt nofast} draws every tie as a separate segment, as for a small network{p_end}
{p2col:{opt selfloops}}draw the ties of a node to itself as small loops at the node; width, colour, pattern and (for a directed network) arrowhead follow the tie value as for every other tie. Without
{opt selfloops} loops are not drawn, as the analysis commands ignore them by default. The network must have been set with self-loops allowed ({cmd:nwset, selfloop}); not for {cmd:layout(arc)},
{cmd:chord}, {cmd:hive}, {cmd:arcstyle(bundle)} or {opt interactive}{p_end}
{p2col:{opt layers}({it:netlist})}draw the ties of further networks (the layers of a multiplex network, see {help nwmultiplex}) on the layout of {it:netname}. The networks need the same nodes as
{it:netname}. The first network is layer 1; every layer has its own colour and a legend entry. Ties of different layers between the same two nodes do not overlap: layer 1 keeps its usual shape, each
further layer is curved by a larger amount than the one before. Arrowheads stand on the ties of directed layers only. Not with {opt edgecolor()}, {opt interactive}, {cmd:arcstyle(bundle)} or
{cmd:layout(arc)}, {cmd:chord}, {cmd:hive}; the layout is computed from {it:netname} alone, and the widths follow the tie values of every layer when the first network is valued{p_end}
{p2col:{opth edgefactor(float)}}multiply all edge sizes by a factor (0 or larger){p_end}
{p2col:{opt edgeop:acity(#)}}semi-transparent ties: opacity in percent, from 0 (invisible) to 100 (solid). It applies to every tie
and arrowhead and keeps their colours (also those of {opt edgecolor()}, signed ties and {opt layers()}); legend keys stay solid. Every tie is
drawn once, so that the value is what is seen; only the places where ties cross or coincide, and the shaft under an arrowhead, are darker.
Curved and bundled ties are made of short segments, whose joints can show on thick ties. It takes the place of an opacity written in a colour ({it:gs8%40}), and large networks are drawn as with {opt nofast}. Not with
{cmd:layout(chord, ribbons)}, which has {opt ribbonalpha()}{p_end}
{p2col:{opth edgeforeground(int...)}}top-level counterpart to the {opt foreground()} sub-option of {opt edgecolor()}/{opt edgesize()} - values to be plotted in the foreground{p_end}


{synoptset 35 tabbed}{...}
{p2col:{it:edgesub_sub}}Description{p_end}
{marker edge_sub}{...}
{p2line}
{p2col:{opt legendoff}}no legend for this attribute{p_end}
{p2col:{opt forcekeys}({it:{help int}}...)}list of keys to be used in the legend{p_end}
{p2col:{opt edgecolorpalette}({it:{help colorstyle}}...)}list with colorstyles; change edgecolorpalette{p_end}
{p2col:{opt edgepatternpalette}({it:{help linepatternstyle:pattern}}...)}list with linestyles; the same network as in edgecolor is used to display different line patterns{p_end}
{p2col:{opth foreground(int...)}}values to be plotted in the foreground{p_end}
	
{synoptset 35 tabbed}{...}
{p2col:{it:arrow_options}}Description{p_end}
{marker arrow_options}{...}
{p2line}
{p2col:{opt arcstyle}({it:{help nwplot##arcstyle:arcstyle}})}change the look of arcs (curved, straight, bundle){p_end}
{p2col:{opt bundleopt(opts)}}parameters of {cmd:arcstyle(bundle)}{p_end}
{p2col:{opth arcbend(float)}}control the degree of bend for curved arcs; default = 1{p_end}
{p2col:{opth arcsplines(int)}}resolution for curved arcs{p_end}
{p2col:{opt arrows}}force arrowheads on an otherwise-undirected network{p_end}
{p2col:{opth arrowfactor(float)}}multiply arrowhead by a factor (0 or larger){p_end}
{p2col:{opth arrowgap(float)}}control gap between arrowhead and node{p_end}
{p2col:{opth arrowbarbfactor(float)}}control look of arrow{p_end}


{synoptset 35 tabbed}{...}
{marker arcstyle}{...}
{p2col:{it:arcstyle}}{p_end}
{p2line}
{p2col:{cmd: automatic}}plots arcs as curved lines, but only when they are reciprocated; default
		{p_end}
{p2col:{cmd: curved}}plots all arcs as curved lines
		{p_end}
{p2col:{cmd: bundle}}bundles the ties with force-directed edge bundling; see {help nwplot##bundling:Edge bundling}
		{p_end}
{p2col:{cmd: straight}}plots all arcs as straight lines
		{p_end}

		
{synoptset 35 tabbed}{...}
{p2col:{it:layout_options}}Description{p_end}
{marker layout_options}{...}
{p2line}
{p2col:{cmd: layout}([{it:{help nwplot##layoutstyle:layoutstyle}}] [,{it:{help nwplot##layout_sub:layout_sub}}])}change the overall layout/arrangement of nodes{p_end}
{p2col:{opt nodexy}({it:{help varname:xvar} {help varname:yvar}})}use variables to force coordinates of nodes; in the {opt interactive} view coordinates outside the usual range (degrees, metres, ...)
are shifted and scaled uniformly (aspect ratio kept) to a canvas of 1,500 pixels, and the default node and label size follow the node density{p_end}
{p2col:}a node with a missing coordinate is not drawn, nor are its ties, in the graph and in the {opt interactive} view; a note says how many{p_end}
{p2col:{opt base:map}({it:filename} [{cmd:if} {it:exp}] [{cmd:,} {it:{help line_options}}])}with {opt nodexy()}: draw outlines, such as the borders of a map, under the network;
{it:filename} is a Stata
file with the outline coordinates in {bf:_X} and {bf:_Y} (the {bf:*_shp.dta} file that {help spshape2dta} makes from a shapefile), a web address, or the name of a map among the example data
({cmd:usmap}); {cmd:if} {it:exp} keeps part of the map, with a condition on the variables of the map file{p_end}
{p2col:{opt gen:erate}({it:{help newvarname:newxvar} {help newvarname:newyvar}})}export coordinates of nodes{p_end}
{p2col:{opt interactive}}open the plot in an interactive browser view (drag nodes, edit the color/shape
	legend, adjust size/width factors) alongside the usual static plot; combine with {opt generate()}
	to also keep the resulting coordinates{p_end}
{p2col:{opt importcoords}({it:filename})}merge node position/color/shape edits saved from an
	{opt interactive} view back in before plotting; requires {opt nodexy()}{p_end}
{p2col:{opt edgeimport}({it:filename})}merge edge color/pattern edits saved from an {opt interactive}
	view back in before plotting; optional companion to {opt importcoords()}{p_end}
{p2col:{opt picto:grams}({it:names})}with {opt interactive}: draw the nodes as pictograms, e.g. {bf:pictograms(man woman)}; see {help nwplot##pictograms:below}{p_end}
{p2col:{opt movieexport}({it:filename})}with {opt interactive}: also write the resolved node/edge
	color/shape/position data as plain JSON to {it:filename}, with no HTML page or viewer window -
	{help nwmovie} uses this internally, once per network in its own sequence, rather than
	re-deriving concrete colors from scratch{p_end}
{p2col:{opt fname}({it:filename})}with {opt interactive}: write the interactive HTML page to {it:filename}
	(".html" is added if there is no extension; a relative name is relative to the working directory;
	an existing file is replaced) instead of a time-stamped file in Stata's temporary folder. The
	path is displayed and returned in {cmd:r(fname)} in either case{p_end}
{p2col:{opt noo:pen}}with {opt interactive}: build the interactive view but do not open a viewer
	window for it (used together with {opt movieexport()} - {help nwmovie} does not want a viewer
	window popping open for every network in its own sequence){p_end}


{synoptset 35 tabbed}{...}
{p2col:{it:layout_sub}}Description{p_end}
{marker layout_sub}{...}
{p2line}
{p2col:{opt lgc}}only plot largest component{p_end}
{p2col:{opth components(int)}}control the number of components rendered (an option of {cmd:nwplot} itself, not of {opt layout()}){p_end}
{p2col:{opt ignorelgc}}used internally by {help nwmovie}{p_end}
{p2col:{opth iterations(int)}}only relevant for layout = mds/frucht/kk; maximum number of iterations in the underlying iterative procedure, default = 1000;
	can also be given as an option of {cmd:nwplot} itself, where {cmd:layout(..., iterations())} takes precedence{p_end}
{p2col:{opth columns(int)}}only relevant for layout = grid; number of columns to be plotted in grid layout {p_end}
{p2col:{opt norescale}}only relevant for layout = nodexy; do not rescale coordinates{p_end}
{p2col:{opth nodeclash(real)}}only relevant for layout = mdsclassical; separate overlapping nodes{p_end}
{p2col:{opt vertical}}only relevant for layout = bipartite; arrange the two modes as two columns instead of the default two rows{p_end}
{p2col:{opth axes(varname)}}only relevant for (and required by) layout = hive; takes one variable; the node variable that assigns each node to an axis, one axis per value{p_end}
{p2col:{opt center(node)}}only for layout = star; the node in the middle, by name or number{p_end}
{p2col:{opth sort(varname)}}only relevant for layout = arc, chord, hive and spiral; takes one variable; order the nodes along the line, the circle or the axis by this node variable (ties by node
number); default: the order of the nodes{p_end}
{p2col:{opt tol(#)}}only relevant for layout = stress; the iterations stop when the relative change of the stress is below {it:#}; default 0.0001{p_end}
{p2col:{opt packing(default|square)}}only for layout = stress; how the components of a network that is not connected are placed: {cmd:default} in rows of width 30 as {cmd:graphlayouts} (wide and low),
{cmd:square} in rows of about the
width of a square of the total area{p_end}
{p2col:{opt alllabels}}only for layout = hive with {opt label()}; keep the label of every node (default: on a crowded axis only every second, third, ... node keeps its label){p_end}
{p2col:{opt sameaxis}}only for layout = hive; draw ties between two nodes of one axis as straight lines (default: leave them out){p_end}
{p2col:{opt ribbons}}only for layout = chord; draw the ribbon diagram of flows instead of points and curves: every node an arc segment of the circle as wide as its total flow (out plus in), every tie
a ribbon as wide as the tie value at both ends, coloured by its origin; see {help nwplot##ribbons:Ribbon diagram}{p_end}
{p2col:{opth group(varname)}}only with {opt ribbons}; node variable that groups the nodes: the groups follow each other on the circle (in the order of the values, the nodes of a group by
{opt sort()}), with the larger gap {opt gap()} between groups, one colour per group, and the group names stand outside the circle{p_end}
{p2col:{opt gap(#)}}only with {opt ribbons}; gap in degrees between two groups; default 6{p_end}
{p2col:{opt sgap(#)}}only with {opt ribbons}; gap in degrees between two segments of one group; default 1{p_end}
{p2col:{opt minflow(#)}}only with {opt ribbons}; leave out ties below this value (the segments get narrower accordingly); default 0{p_end}
{p2col:{opt ribboncolor(origin|target|group)}}only with {opt ribbons}; colour a ribbon like its origin node (default), its target node or the group of its origin; {cmd:group} needs
{opt group()}{p_end}
{p2col:{opt ribbonalpha(#)}}only with {opt ribbons}; opacity of the ribbons between 0 and 1; default 0.6{p_end}
{p2col:{opt direction(offset|arrows|none)}}only with {opt ribbons}; show the direction of a tie by the origin end lying a little nearer the centre ({cmd:offset}, default), by a pointed target end
({cmd:arrows}) or not at all; an undirected network is drawn once per tie, without direction{p_end}
{p2col:{opt ringwidth(#)}}only with {opt ribbons}; width of the segments as a share of the radius (between 0 and 0.5); default 0.07{p_end}
{p2col:{opt start(#)}}only with {opt ribbons}; angle of the first segment in degrees clockwise from the top; default 0{p_end}
{p2col:{opt sortflow}}only with {opt ribbons}; order the nodes of a group by decreasing total flow instead of by {opt sort()} or the node number{p_end}
{p2col:{opt outertrack}}only with {opt ribbons}; add a thin outer ring that splits every segment into its out-flow (dark) and in-flow (light){p_end}
{p2col:{opt noshades}}only with {opt ribbons} and {opt group()}; one colour per group instead of lighter shades of it along the group{p_end}
{p2col:{opt nogrouplabels}}only with {opt ribbons} and {opt group()}; leave the group names out{p_end}
{p2col:{opt palette(abel|set1|set2|dark2|paired|tab10)}}only with {opt ribbons}; colours of the groups (or of the nodes without {opt group()}); default {cmd:abel}{p_end}


{synoptset 35 tabbed}{...}
{marker layoutstyle}{...}
{p2col:{it:layoutstyle}}{p_end}
{p2line}
{p2col:{cmd: mds}}modern multidimensional scaling{p_end}
{p2col:{cmd: mdsclassical}}classical multidimensional scaling{p_end}
{p2col:{cmd: frucht}}Fruchterman-Reingold force-directed layout; on a valued network the attraction along a tie is multiplied by the tie value (see
{help nwplot##valuedlayout:Valued networks and layouts})
		{p_end}
{p2col:{cmd: kk}}Kamada-Kawai layout (stress majorization using graph-theoretic shortest-path distances as ideal spring lengths - unlike {cmd:frucht}, pairs of nodes far apart in the network end up
proportionally far apart in the plot, not just directly-tied pairs pulled together); the default layout; on a valued network the distances follow the tie values (see
{help nwplot##valuedlayout:Valued networks and layouts}). Its own cost grows with both node count and {opt iterations()}, so whenever {opt iterations()} is left at its own default, the actual
iteration count used is scaled down as node count grows
(full 1000 iterations up to a few hundred
nodes, tapering toward a 10-iteration floor on very large networks) to keep a default {cmd:nwplot} call reasonably fast. Give an explicit {opt iterations()} to override
this scaling{p_end}
{p2col:{cmd: hierarchy}}Sugiyama-style layered/hierarchical layout - assigns nodes to top-down layers by longest path from sources and orders each layer to reduce edge crossings; meant for directed,
roughly acyclic networks (org charts, dependency/citation graphs, event sequences). An undirected network, or one with cycles, still plots (no error, no crash) but degrades to a less meaningful
ordering, since there is no edge direction to layer by{p_end}
{p2col:{cmd: bipartite}}dedicated two-mode layout - the two modes placed in two parallel rows (or two columns with the {opt vertical} sub-option), ordered to reduce crossings between them; requires a
two-mode network (see {help nwset##twomode:nwset}'s {opt bipartite}/{opt twomode}){p_end}
{p2col:{cmd: stress}}stress majorization as {cmd:graphlayouts::layout_with_stress()} (distances between nodes in the plot approximate the shortest-path distances, weights 1/distance^2, a deterministic
start);
components are laid out separately and packed, smallest first; ignores tie values; the stress is returned in {cmd:r(stress)}; see {help nwplot##layoutsR:Stress, arc, chord and hive layouts}{p_end}
{p2col:{cmd: arc}}arc diagram: the nodes on a horizontal line, each tie drawn as an arc ({cmd:ggraph} layout {cmd:linear} with {cmd:geom_edge_arc()});
see {help nwplot##layoutsR:Stress, arc, chord and hive layouts}{p_end}
{p2col:{cmd: chord}}chord diagram: the nodes on a circle, each tie drawn as a curve through the inside of the circle ({cmd:ggraph} layout {cmd:linear} with {cmd:circular = TRUE});
see {help nwplot##layoutsR:Stress, arc, chord and hive layouts}{p_end}
{p2col:{cmd: hive}}hive plot: the nodes on axes that radiate from the centre, one axis per value of {opt axes()}, ties curved between the axes ({cmd:ggraph} layout {cmd:hive});
needs {opt axes()}; see {help nwplot##layoutsR:Stress, arc, chord and hive layouts}{p_end}
{p2col:{cmd: star}}one node in the middle, all others on a circle around it; the middle node is the one with most neighbours, or the one named in
{opt center()}, by name or number{p_end}
{p2col:{cmd: shell}}two circles: the third of the nodes with most neighbours on the inner one, the rest on the outer one{p_end}
{p2col:{cmd: spiral}}the nodes along a spiral, in their order in the network or, with {opt sort()}, by a node variable{p_end}
{p2col:{cmd: random}}random positions; {help set seed} makes them reproducible{p_end}
{p2col:{cmd: spectral}}the positions are the eigenvectors of the graph Laplacian for its second and third smallest eigenvalue, computed for each component,
which gets a field of its own. Nodes with the same neighbours can fall on one point. Up to 2,000 nodes. Direction and tie values are ignored, as for
{cmd:star} and {cmd:shell}{p_end}
{p2col:{cmd: circle}}circle layout
		{p_end}
{p2col:{cmd: grid}}grid layout
		{p_end}
{p2col:{cmd: nodexy}}use coordinates given in {opt nodexy()}; only needed to send options.
		{p_end}
{p2col:{cmd: _layoutfunction}}advanced user-written layout function: option {opt _layoutfunction(fcn[, args])} names a Mata function that is called with the adjacency matrix (and {it:args}) and
returns the coordinates, one row per node.
		{p_end}


{synoptset 35 tabbed}{...}
{p2col:{it:other_options}}Description{p_end}
{marker other_options}{...}
{p2line}
{p2col:{opth aspect:ratio(float)}}height/width ratio{p_end}
{p2col:{opt lineopt}({it:{help line:options}})}send options directly to all line plots used to display arcs{p_end}
{p2col:{opt scatteropt}({it:{help scatter:options}})}send options directly to all scatter plots used to display nodes {p_end}
{p2col:{opt legendopt}({it:{help legend_options:options}})}send options directly to the legend{p_end}
{p2col:{opt force}}draw although the matrices would not fit in memory (the command stops with r(484) above about 12,200 nodes otherwise){p_end}


{synoptset 35 tabbed}{...}
{p2col:{it:export_options}}Description{p_end}
{marker export_options}{...}
{p2line}
{p2col:{opt export}({it:filename})}export the plot directly to {it:filename}; the format
	(SVG/PDF/EPS/PNG/TIF/...) is inferred from the file extension, exactly as it would be by a
	manual {help graph export} call afterward{p_end}
{p2col:{opt replace}}overwrite {it:filename} if it already exists, and the variables of {opt generate()}{p_end}
{p2col:{opt exportopt}({it:{help graph export:export_options}})}pass additional options
	straight through to the underlying {help graph export} call (e.g. {cmd:width()}/{cmd:height()}
	for raster-format resolution){p_end}


{title:Description}

{pstd}
This command plots a network. It gives a lot of flexibility to control all elements in a network plot. Furthermore, it 
is compatible with {bf:schemes()} and accepts all {help twoway_options}.

{pstd}
This example generates a random network and plots it. Because no {help netname} is given, the command refers to the
{help nwcurrent:current network}.

	{cmd:. nwclear}
	{cmd:. nwrandom 20, prob(.2)}
	{cmd:. nwplot}

{pstd}
One can change the layout where nodes should be plotted:
	
	{cmd:. nwplot, layout(mds)}
	{cmd:. nwplot, layout(circle)}
	{cmd:. nwplot, layout(grid)}
	{cmd:. nwplot, layout(grid, columns(20))}
	{cmd:. nwplot, layout(kk)}
	{cmd:. nwplot, layout(hierarchy)}
	{cmd:. nwwebuse davis, nwclear}
	{cmd:. nwplot davis, layout(bipartite)}
	{cmd:. nwplot, layout(bipartite, vertical)}
	{cmd:. nwplot, layout(stress)}
	{cmd:. nwplot, layout(arc)}
	{cmd:. nwplot, layout(chord)}

{pstd}
A hive plot needs a node variable that assigns the nodes to the axes, and {opt sort()} orders the nodes along each axis:

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. generate wg = 1 + (wealth > 20) + (wealth > 50)}
	{cmd:. nwplot, layout(hive, axes(wg) sort(seat)) color(wg)}

{pstd}
A ribbon diagram of flows (here the number of routes between the states of the United States, grouped by census region; the
nodes are the states, {cmd:region} a node variable): the segments are as wide as the total flow, the ribbons as wide as the flow, coloured by the origin.

	{cmd:. nwplot flows, layout(chord, ribbons group(region) outertrack) lab}
	{cmd:. nwplot flows, layout(chord, ribbons group(region) minflow(5) ribboncolor(group) direction(arrows) sortflow) lab}

{pstd}
A network plot with the nodes coloured by a node variable (here {cmd:faction}) in the Set2 colours of ColorBrewer, light grey ties and no labels
(a colour written as three numbers with commas is an RGB colour):

	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwsymmetrize samplike, mode(max) generate(sym)}
	{cmd:. nwplot sym, color(faction, colorpalette(102,194,165 252,141,98 141,160,203)) nodefactor(2.2) edgecolorpalette(gs12) edgefactor(0.4) layout(stress) legendopt(off)}

{pstd}
Or obtain coordinates from layout and plot with coordinates. The option {bf:nodexy} can be used to write your
own network layout functions, return coordinates and plot a network with these coordinates. Because
{opt generate()} and {opt nodexy()} are a matched pair - one exports the node coordinates a layout produced,
the other forces a later plot to reuse them - this is also how to plot several different networks (e.g. the same
set of people observed at several waves) at identical node positions, so the reader can compare panels directly
instead of re-deriving a fresh, unrelated layout for each one:

	{cmd:. nwplot, gen(xcoord ycoord)}
	{cmd:. replace xcoord = .2 if _n < 5}
	{cmd:. nwplot, nodexy(xcoord ycoord)}

	{cmd:. * fixed coordinates across two waves of the same network}
	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwplot glasgow1, generate(x1 y1)}
	{cmd:. nwplot glasgow2, nodexy(x1 y1)}

{pstd}
When the coordinates are longitude and latitude, {opt basemap()} draws a map under the network. The
example data include the outlines of the US states ({cmd:usmap}); a shapefile of your own becomes such a
file with {help spshape2dta}. The picture takes the proportions of the map unless {opt aspectratio()} is given; for
longitude and latitude a degree of longitude is drawn at its width at the middle latitude of the map, so that
the map keeps its familiar shape. Many ties are best drawn thin and transparent, for example
{cmd:lineopt(lcolor(gs6%15)) edgefactor(0.1) arrowfactor(0)}.

	{cmd:. nwwebuse usair, nwclear}
	{cmd:. nwplot usair, nodexy(Lon Lat) basemap(usmap) arcstyle(straight)}
	{cmd:. nwplot usair, nodexy(Lon Lat) basemap(usmap, lcolor(gs13) lwidth(thin))}

{pstd}
The lower 48 states only (the variable {bf:state} of {cmd:usmap} holds the postal code; the {cmd:if} of {cmd:nwplot} drops the airports of Alaska and Hawaii):

	{cmd:. nwplot usair if Lat < 50 & Lon > -125, nodexy(Lon Lat) basemap(usmap if !inlist(state, "AK", "HI"))}

{pstd}
{opt nodexy()} draws any coordinates, so it also draws a layout computed elsewhere: by a program of your own,
in Mata or in another software. Store the two coordinates in variables, in the order of the nodes.

{pstd}
{opt interactive} opens the plot in a browser alongside the usual static plot: drag nodes to
reposition them, edit the color/shape legend (an edit applies to every node sharing that color/
shape key, not just one node - the same discrete legend model {cmd:color()}/{cmd:symbol()}
already use), edit the edge color/pattern legend the same way, and adjust node-size/edge-width
factors with two sliders. The graph is fitted to the window, and fitted again when the window changes size, unless you
have zoomed, panned or moved something. In a small window, labels are at least 11 pixels high, nodes at least 5 pixels
wide, ties at least 1 pixel wide and arrowheads at least 6 pixels long (a smaller {cmd:labelopt(mlabsize())} or
arrow-size slider goes below these sizes). The {bf:Overall size} slider makes everything that is drawn larger or
smaller together (nodes, ties, arrowheads, labels and the legend) and leaves the positions as they are; it is for
reading and presenting, goes into the PNG export, and is not written to the saved do-file. The legend is placed where it covers no node. A button exports the picture as it stands, legend included, as
a PNG image
twice the size of the graph on screen, on every display (a raster image; for a vector file, draw the figure in Stata, as below).
The buttons open a save dialog in the native viewer (on Windows, macOS and Linux) and download the file in an ordinary
browser tab. Two buttons in the browser save the edits as CSV files; feed them back
with {opt importcoords()} (paired with {opt nodexy()}, same matched-pair idea as {opt generate()}/
{opt nodexy()} above) and {opt edgeimport()}:

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwplot flomarriage, generate(x y) color(wealth) interactive}

{pstd}
Drag nodes or edit the legend in the browser and save both CSV files. Then this command, with the names of your two
files, draws the graph in Stata. It needs the saved files, so it does not run before that step:{p_end}

	{cmd:nwplot flomarriage, nodexy(x y) importcoords("nodes.csv")}
	{cmd:> edgeimport("edges.csv") color(wealth)}

{pstd}
{marker borders}{...}
{pstd}
{it:Node borders.} {opt bordercolor()} and {opt borderwidth()} draw a ring around every node, so that two more
variables can be shown besides {opt color()}, {opt size()} and {opt symbol()}. The ring lies outside the node:
the filled part keeps its size, and ties and arrowheads end at the ring.

{pmore}
{opt bordercolor(varname)} gives every value of a categorical variable (numeric or string, at most 20 values) its
own ring colour. Suboptions: {opt colorpalette(colorlist)} sets the colours (RGB colours are written
{it:r,g,b}); {opt width(#)} sets the width of the rings, default 0.5; {opt legendoff} leaves out the legend keys.

{pmore}
{opt borderwidth(varname)} makes the ring wider the larger the value of a numeric variable is. The smallest and
the largest value get the two ends of {opt range(# #)}, default 0.25 and 1.5, and the values between them are
drawn in eight equal steps. Suboptions: {opt range(# #)}; {opt color(colorstyle)} sets the colour of the rings
when {opt bordercolor()} is not given (default gs5); {opt legendoff}.

{pmore}
Widths are in the units of marker sizes and are multiplied by {opt nodefactor()}. A node with a missing value in
either variable has no ring in {opt borderwidth()}; with {opt bordercolor()} alone it has none either, and with
both it has a ring in gs5 when only the colour is missing. The two options cannot be combined with the
suboptions {opt mlcolor()} and {opt mlwidth()} of {opt color()}, {opt size()} and {opt symbol()}, nor with
{cmd:layout(chord, ribbons)}. The {opt interactive} view shows the rings.

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwplot flomarriage, color(seat) size(wealth) bordercolor(seat) borderwidth(priorates)}

{marker pictograms}{...}
{it:Pictograms.} The shape drop-downs of the interactive view also offer pictograms: people (person,
woman, man, child, senior, couple, family, group), places and organisations (house, building, factory,
school, hospital, bank, church, shop), work and communication (briefcase, laptop, phone, envelope,
document, book, chat), transport and symbols (car, airplane, flag, star, heart, shield, lightbulb) and
nature (tree, paw, fish). None is assigned automatically. A pictogram takes the color of its group and
follows {opt size()} and the node size slider; it is drawn somewhat larger than an ordinary shape. When
{opt color()} and {opt symbol()} group the nodes differently, shapes and pictograms have rows of their
own; with a single color group each of these rows has its own color picker. For example, choose
{it:man} and {it:woman} in the page written by

	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwplot lazega_adv, color(gender) symbol(gender) interactive}

{pstd}
Option {opt pictograms()} sets them in the command, so that nothing has to be chosen by hand. One name gives
every node that pictogram. Several names are given to the groups of nodes in the order of the legend, one name per
group: the groups of {opt symbol()} when there is more than one, otherwise those of {opt color()}. A full stop
({bf:.}) leaves the nodes of a group with their ordinary shape. Another number of names, or a name that is not in
the list above, stops with error 198. The nodes can still be changed on the page.

	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwplot lazega_adv, color(gender) symbol(gender) interactive pictograms(man woman)}
	{cmd:. nwplot lazega_adv, interactive pictograms(briefcase)}

{pstd}
Pictograms are shown only in the interactive view and in its PNG export, because Stata has no such marker
symbols. {bf:Save do-file} and the saved CSV files hold the ordinary shape of each node. A Stata graph
has one color per group of {opt color()}, so colors picked separately for the pictograms of one color
group are not kept in it. A choice made on the page is not stored: give {opt pictograms()} to have it in a
new page. {bf:Save do-file} leaves {opt pictograms()} out, because it writes a command for a Stata graph.

{pstd}
The button {bf:Save do-file} does all of this in one step. It saves {bf:nwedit_plot.do}, which writes the two
files ({bf:nwedit_nodes.csv} and {bf:nwedit_edges.csv}) into the working directory and then calls {cmd:nwplot}
with the network, {help if} / {help in} and options of the call that wrote the page, completed with
{opt nodexy()}, {opt importcoords()} and {opt edgeimport()} (the options of the page itself, of exporting and
of saving coordinates are left out). Run it with the same data in memory as when the page was written:

	{cmd:. run nwedit_plot.do}

{pstd}
How the bring-back works: node positions come from the CSV through {opt nodexy()}; node colors and
shapes are the legend edits, matched to the nodes by row. The size slider in the view is a multiplier
on the node sizes of the call that wrote the page. Without {opt nodefactor()}, {cmd:nwplot} uses the saved
slider value as {opt nodefactor()} (a slider value of 1, the start, gives the default sizes; 1.85 gives
{cmd:nodefactor(1.85)}). The view draws in screen pixels and the graph relative to its size, so symbols can
look a little larger or smaller in the graph than on the screen; an explicit {opt nodefactor()} (or {opt edgefactor()}) always wins over
the saved values. In the interactive legend, the shape drop-down of a colour group reads "mixed" when
the nodes of that group have different shapes (for example when {opt symbol()} is a second variable);
choosing a shape there sets all nodes of the group.

{pstd}
The view draws {it:y} upward, as the static plot does, for every layout and for {opt nodexy()} (with
{cmd:nodexy(Lon Lat)} the map is upright), and the saved CSV holds the same {it:y}, so a saved layout
comes back in the same orientation. With {opt edgesize()} the view maps the tie values linearly onto line
widths of 1 to 8 pixels (all ties 3 pixels without {opt edgesize()}; the static plot uses the same 1 to 8 mapping); the edge-width slider is a
multiplier on top. Arrowheads shrink with thin ties and are capped for thick ones; the arrow-size slider
multiplies on top. {opt edgeimport()} accepts the edge file of a directed or an undirected network (the
view lists an undirected tie once).

{pstd}
{opt importcoords()}/{opt edgeimport()} must be run against the same network, same size, as the
{opt interactive} view they came from (row order is how nwplot matches an edit back to a node/tie,
the same way {opt nodexy()}/{opt label()} already do) - re-export from {opt interactive} rather
than reusing an old CSV after the network or an {help if} / {help in} restriction changes. Node size
is not yet individually editable in the interactive view; the size-factor slider maps onto
{opt nodefactor()} instead.

{pstd}
Arrow heads are plotted when a network is directed. Furthermore, the command notices if a dyad is mutually or
asymmetrically connected (see {help nwdyads}). By default, asymmetrically connected dyads are represented as a straight line, whereas
mutually connecetd dyads are represented as two curved lines. However, one can overwrite this and show all ties as 
curved lines.

	{cmd:. nwplot, arcstyle(automatic)}
	{cmd:. nwplot, arcstyle(straight)}
	{cmd:. nwplot, arcstyle(curved)}
	{cmd:. nwplot, arcbend(0.3) arcsplines(20)} 

{pstd}
Almost all elements in a network plot can be easily made bigger or smaller using factors:

	{cmd:. nwplot, nodefactor(2)}
	{cmd:. nwplot, edgefactor(2)} 
	{cmd:. nwplot, arrowfactor(4)}
	{cmd:. nwplot, arrowbarbfactor(.2)}
{phang2}	
	{cmd:. nwplot, nodefactor(2) edgefactor(4) arrowfactor(2) arrowbarbfactor(.2)}{p_end}

{pstd}
Colors, symbols and size of nodes can be changed accoring to a {help varname}. Furthermore, the palettes used for display
can be changed as well. 

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwplot glasgow1, color(smoke1)}
	{cmd:. nwplot, color(smoke1, colorpalette(red yellow cyan))}
 
	{cmd:. nwplot glasgow1, symbol(sport1)}
	{cmd:. nwplot glasgow1, symbol(sport1, symbolpalette(T S))}

	{cmd:. nwplot glasgow1, size(alcohol1)}
	{cmd:. nwplot, size(alcohol1, forcekeys1(1 5 10 20))}
 
	{cmd:. nwplot glasgow1, size(alcohol1) color(smoke1) symbol(sport1)}

{pstd}
nwcommands ships three schemes purpose-built for network plots - s1network,
s2network, and s3network - each giving node fill and edge line colors that
are visually distinct by default (an ordinary Stata scheme such as the
default {bf:stcolor} typically does not, since a single data series'
marker and connecting line usually should match - reasonable for an
ordinary statistical graph, not for a network plot). {cmd:nwplot} defaults
to {bf:s1network} unless {opt scheme()} is specified explicitly.

	{cmd:. nwplot, scheme(s1network)}
	{cmd:. nwplot, scheme(s2network)}
	{cmd:. nwplot, scheme(s2mono)}
{phang2}
	{cmd:. nwplot, size(alcohol3) color(smoke3) symbol(sport3) scheme(s1network)}{p_end}
{phang2}	
	{cmd:. nwplot, size(alcohol3) color(smoke3) symbol(sport3) scheme(economist)}{p_end}

{pstd}
This example calculates the shortest path between two nodes (medici and peruzzi) and uses this path
to color the edges of the original network and change the size of the edges on this path. 

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwpath flomarriage, ego(medici) alter(peruzzi) generate(sp)}
{phang2}	
	{cmd:. nwplot flomarriage, edgecolor(sp_1, legendoff) edgesize(sp_1, legendoff) edgefactor(5)}
	
{pstd}
Another example that changes the size and color of edges.

	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwplot}
	{cmd:. nwplot gang, edgesize(gang)} 
	{cmd:. nwgenerate blood = (gang==4)}
	{cmd:. nwplot blood}
	{cmd:. nwplot gang, edgesize(gang) edgecolor(blood)}

{pstd}
Draw self-loops, and draw two layers of one set of nodes on one picture.{p_end}

{phang2}
{cmd:. nwset, mat((1,1,0,1\0,0,1,0\1,0,2,1\0,1,0,1)) name(withloops) directed valued selfloop}{p_end}
{phang2}
{cmd:. nwplot withloops, selfloops}{p_end}
{phang2}
{cmd:. nwwebuse florentine, nwclear}{p_end}
{phang2}
{cmd:. nwplot flomarriage, layers(flobusiness)}{p_end}

{pstd}
This is how to control the legend of the plot. All options that can be used for twoway legends are valid.{p_end}
	{phang2}
	{cmd:. nwwebuse gang, nwclear}{p_end}
	{phang2}
	{cmd:. nwplot gang, size(Arrests, forcekeys(5 10 20)) legendopt(on pos(3) cols(1))}

{pstd}
Because nwplot uses twoway plots one can  use all general twoway options to e.g. control the title of a plot.

{phang2}
{cmd:. nwwebuse florentine, nwclear}{p_end}
{phang2}
{cmd:. nwplot flomarriage, edgecolor(flobusiness) title("Florentine Marriages", color(red) size(huge))}
{p_end}

{pstd}
Here, the nodes are plotted with the node labels saved with the network:
	
	{cmd:. nwplot flobusiness, lab}
	
{pstd}
More generally, one can use any {it:varname} as node labels. The next example, does the same as the previous command, 
but shows how one could use node labels stored elsewhere:

	{cmd:. nwplot flobusiness, label(wealth)}

{pstd}
The look and feel of node labels is changed with labelopt():

	{cmd:. nwplot flobusiness, label(wealth) labelopt(mlabsize(huge) mlabcolor(red))}

{pstd}
{cmd:mlabvposition(}{it:varname}{cmd:)} in {cmd:labelopt()} places the label of each node at the clock position
stored in a numeric variable of the node data (9 left, 3 right, 12 above, 6 below, 0 on the node). In a
two-mode network drawn with {cmd:layout(bipartite, vertical)}, for example, the labels of the first mode can
stand to the left of their column and those of the second mode to the right:

	{cmd:. nwwebuse davis, nwclear}
	{cmd:. generate byte lpos = cond(_nwmode == "1", 9, 3)}
	{cmd:. nwplot davis, label(_nwnode) layout(bipartite, vertical) labelopt(mlabvposition(lpos))}
	
{pstd}
The command draws on normal scatter plots to plot nodes. Once can send all sorts of options directly to these
underlying scatter plots. Here, the color and symbol of nodes is overwritten.

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwplot flomarriage, scatteropt(mfcolor(green) msymbol(D))}
	{cmd:. nwplot flomarriage, lineopt(lwidth(10) lcolor(green))}
	

{pstd}
The next example shows how to only plot the largest component of the network.	

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwcomponents glasgow1, lgc generate(large)}
	{cmd:. nwplot glasgow1 if large == 1}
	
{pstd}
Alternative to display the largest component only:

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwplot glasgow1, layout(,lgc)}

{pstd}
{bf:Publication-quality vector export.} {opt export()} saves the plot directly to a file, inferring the
format from the extension - exactly what a manual {help graph export} call afterward would do, since
{cmd:nwplot} produces an ordinary Stata graph and never replaces or bypasses it. SVG and PDF are both
scalable vector formats: the plot stays crisp at any zoom level or print size, and both open cleanly in
standard vector-graphics editors (e.g. Adobe Illustrator, Inkscape) for further touch-up - node/edge/label
elements remain separate, editable objects rather than a fixed-resolution image.

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwplot flomarriage, export("flomarriage.svg") replace}
	{cmd:. nwplot flomarriage, export("flomarriage.pdf") replace}

{pstd}
Raster formats (PNG, TIF, ...) are also supported the same way; {opt exportopt()} passes options straight
through to the underlying {help graph export} call, most commonly {cmd:width()}/{cmd:height()} to control
resolution:

	{cmd:. nwplot flomarriage, export("flomarriage.png") replace exportopt(width(2000))}

{pstd}
The graph itself is unaffected by {opt export()} - it remains the normal, currently active Stata graph
afterward, so the Graph Editor, {helpb graph_save:graph save}, and a second {help graph export} in a different format
all continue to work exactly as they would without {opt export()}.


{marker layoutsR}{...}
{title:Stress, arc, chord and hive layouts}

{pstd}
These layouts follow the R packages {cmd:graphlayouts} and {cmd:ggraph}; where they differ, the differences are listed below.

{phang}
{cmd:layout(stress)} minimises the sum over all pairs of nodes of (|x_i - x_j| - d_ij)^2 / d_ij^2, with d_ij the shortest-path distance, as
{cmd:graphlayouts::layout_with_stress()} does. The start is the classical multidimensional scaling solution (pivot MDS from 100 pivots for more than 100 nodes, as {cmd:layout_with_pmds()}) plus a
small jitter, and every iteration moves all
nodes at once, as in {cmd:graphlayouts}; the iterations stop when the relative change of the stress is below {opt tol()} (default 0.0001) or after {opt iterations()}
(default 1000, {cmd:graphlayouts}: 500). Each component is laid out separately and the components are packed from left to right, smallest first, in rows of width 30
distance units, as {cmd:graphlayouts} does; a component of one node is a point and of two nodes two points one unit apart. The distances of the network are
unweighted (as {cmd:layout_with_stress()} without {cmd:weights}): tie values are ignored. {cmd:r(stress)} is the stress of the layout in distance units (the sum of the
components). Deviations: the jitter is a fixed sequence, not R's random numbers, so the layout is the same at every call and the random-number stream is not used (the
result is the same layout as R's up to the jitter, a rotation or a reflection; the stress agrees to about 0.01% for small networks, but the minimum reached depends on the
start, so for larger networks, or for the same network with its nodes in another order, the stress can differ by one or two per cent from R's and from run to run of a permuted network); above
100 nodes the pivots of the pivot MDS start are a fixed pseudo-random sample, while {cmd:graphlayouts} draws them at random; the result is scaled to the plotting box with the proportions kept.
A network with many components is laid out in rows of width 30, so it is wide and low and the nodes are small compared with the plot; {cmd:layout(stress, packing(square))} places the components in
rows of about the width of a
square that holds them all, which fills a plot better (the shape of every component is the same, only the packing differs; the default stays that of {cmd:graphlayouts}). Time and memory grow with the
square of the number of nodes: about 8 seconds for 1,000 nodes and 30 seconds for 2,000 (a sparse random network), several minutes and over one gigabyte of memory for 5,000 nodes; above 2,500 nodes
{cmd:nwplot} says so before it starts.

{phang}
{cmd:layout(arc)} puts the nodes on a line in the order of {opt sort()} (default: the order of the nodes) and draws each tie as an arc, as {cmd:ggraph} with
layout {cmd:linear} and {cmd:geom_edge_arc()}: a cubic curve whose two control points stand at half the length of the tie, at a right angle to it. A tie of an undirected
network is drawn once above the line; a tie of a directed network runs above the line when it points to the right and below it when it points to the left. The line is
moved to the lower (upper) edge of the picture when every arc is above (below) it; the arcs are then stretched upwards (half ellipses) so that the picture is filled, unless {opt aspectratio()} is
given.
With {opt label()} the labels run downward from the nodes, each ending (right-aligned) just below its node ({cmd:mlabangle(90) mlabposition(7) mlabgap(1)}), which keeps neighbouring labels apart, and
the line is raised according to the
length of the longest label (a label of more than 20 characters is cut at 20);
{cmd:labelopt(mlabangle(0) mlabposition(12))} (or any other {cmd:mlabangle()} and {cmd:mlabposition()}) overrides this.

{phang}
{cmd:layout(chord)} puts the nodes on a circle, starting at the top and going clockwise, in the order of {opt sort()}, and draws each tie as a curve pulled towards the centre,
as {cmd:ggraph} with layout {cmd:linear} and {cmd:circular = TRUE} and {cmd:geom_edge_arc()}. Ties are not bundled and the nodes have no widths, so this is the arc-style circular
network that {cmd:ggraph} calls a chord diagram; {cmd:layout(chord, ribbons)} draws the ribbon diagram with sectors (see {help nwplot##ribbons:Ribbon diagram}). With {opt label()} the labels stand
outside the circle, each on the side of its node (at the clock position of its angle, as {cmd:ggraph}'s radial labels
without rotation), and the picture leaves room for the longest label (up to 20 characters); {opt labelopt(mlabposition())} overrides this.

{phang}
{cmd:layout(hive, axes(}{it:varname}{cmd:))} makes one axis per value of {it:varname}, in the order of the values, spread evenly over the circle; the first axis points up and
the others follow clockwise. A node lies on its axis at the distance 0.1 + (rank - 1) / (number of nodes on the axis) from the centre; the rank follows {opt sort()}
(default: the order of the nodes), ties by node number. Ties are cubic curves between the axes, whose control points stand at the distance of the two end points from the
centre and a quarter and three quarters of the way round between the axes ({cmd:ggraph}: {cmd:layout "hive"} with {cmd:geom_edge_hive()}). The axes are drawn as grey lines.
A tie between two nodes of the same axis is left out, as in {cmd:ggraph}; {cmd:layout(hive, axes(}{it:varname}{cmd:) sameaxis)} draws it as a straight line along the axis. The options {cmd:divide.by},
{cmd:split.axes},
{cmd:normalize = FALSE} and {cmd:axis.pos} of {cmd:ggraph} do not exist. Use {opt color()} to colour the nodes by the same variable. The name of every axis (the value label, else the value of
{it:varname}) stands at its outer end.
With {opt label()} on a crowded axis only every second, third, ... node keeps its label, so that the labels do not overlap ({cmd:alllabels} keeps all of them); the number depends on the number of
nodes on the axis and the length of the labels.
The picture is scaled to the drawing (axes, node labels and axis names), so a hive plot of few nodes fills its plot; this changes the range and the proportions of the plot only, never the coordinates
({opt generate()}).

{pstd}
All four layouts are computed on the symmetrised network, except that {cmd:arc} and {cmd:hive} keep the direction of the ties for the curves. {opt arcstyle(straight)} draws straight
lines instead of curves. {opt generate()} stores the node coordinates, and {opt nodexy()} draws them again. In {help nwmovie} the layouts work with {opt fixedlayout}; the ties of a
movie are straight lines.


{marker ribbons}{...}
{title:Ribbon diagram}

{pstd}
{cmd:layout(chord, ribbons)} draws the diagram that is known from the maps of migration flows (Abel and Sander 2014; R: {cmd:circlize::chordDiagram()}, {cmd:migest::mig_chord()}):
each node is a segment of the circle whose angle is proportional to the total flow of the node (the sum of the row and the column of the node in the matrix of tie values,
the diagonal left out), each tie from i to j is a ribbon that is as wide as the tie value at both ends and that is drawn as a tapering curve through the circle.
The networks are drawn from their tie values; a network without values counts every tie as 1. In a sector the out-flows come first and the in-flows after them, each
in descending order of the other node, as in {cmd:circlize}. The segments follow each other clockwise from the top (or from the angle in {opt start()}), the nodes of a group
together in the order of the group variable, with the gap {opt gap()} between groups and {opt sgap()} between segments. An undirected network
has every tie once (as the upper triangle), so the segment is as wide as the strength of the node.

{pstd}
The ribbons are the quadratic Bezier curves of {cmd:circlize} ({cmd:circos.link()}: curve height ratio 0.5, number of points by the length of the curve); on the
default {opt direction(offset)} the origin end of a ribbon ends a little nearer to the centre than the target end (as {cmd:direction.type = "diffHeight"}), with
{opt direction(arrows)} the target end is a point. The colours: with {opt group()} every group has a colour of {opt palette()} and the nodes of a group are shades of it, without
{opt group()} every node has a colour of the palette. The ribbons are drawn in the order of the total value of their colour class, the largest class first, so that thin ribbons
lie on top; {opt ribbonalpha()} makes them transparent. The labels (from {opt label()} or {opt lab}) stand outside the circle, turned along the radius and
turned round on the left half so that they can be read from the left; the sizes follow the number of nodes (or {cmd:labelopt(mlabsize())}). Options that belong to the node picture ({opt color()},
{opt size()},
{opt symbol()}, {opt edgecolor()}, {opt arcstyle()}, {opt nodexy()}, {opt interactive}) are not used by the ribbon diagram. Every node and every colour class is a plot of the
graph, which has at most 300: with {opt group()} and more than about 95 nodes the segments and ribbons share the colour of the group; without {opt group()} the limit is about 95 nodes.
With {opt minflow()} the picture of a large flow table is thinned out.

{pstd}
{cmd:r(sectors)} (one row per node: group, position on the circle, width in units of the flow, start and end angle in degrees clockwise from the top, out-flow, in-flow),
{cmd:r(ribbonlist)} (one row per ribbon: origin, target, value, start and end of the two ends inside their sectors in units of the flow, and their four angles), {cmd:r(scale)} (degrees per unit of
flow)
and {cmd:r(ribbons)} (number of ribbons) are returned.

{marker autosize}{...}
{title:Automatic sizes}

{pstd}
With many nodes the default sizes make nodes overlap and fill the plot with ink. For the layouts {cmd:stress}, {cmd:arc}, {cmd:chord} and {cmd:hive} {cmd:nwplot} therefore
multiplies the sizes by a factor f that depends on the number of nodes n only: f = 1 for n up to 50 (nothing changes), and above 50
f = max(f_min, (50/n)^p) with p = 1 and f_min = 0.05 for {cmd:arc} and {cmd:chord} (the nodes share a line or a circle), and p = 0.75 and f_min = 0.07 for {cmd:stress}
and {cmd:hive}. f multiplies the node sizes and the size of the arrowheads; the width of the ties is multiplied by max(0.3, sqrt(f)) and the size of the labels by max(0.4, sqrt(f)).
{cmd:r(autosize)} returns f. Whatever the user sets stays as set: with {opt size()} or {opt nodefactor()} the node sizes, with {opt edgesize()} or {opt edgefactor()} the width of the ties,
with {opt arrowfactor()} the arrowheads, with {cmd:mlabsize()} in {opt labelopt()} the labels. {opt noautosize} switches the rescaling off for these layouts; {opt autosize} switches it on
for the other layouts, which keep their sizes by default. The picture of a network of up to 50 nodes, and of any network with a layout other than these four without {opt autosize}, is the same as
without the rescaling.

{marker bundling}{...}
{title:Edge bundling}

{pstd}
{opt arcstyle(bundle)} draws every tie as a polyline that the ties attract each other into bundles, with force-directed edge bundling (Holten and van Wijk 2009), as
{cmd:edge_bundle_force()} of the R package {cmd:edgebundle}. It works with every layout. {opt bundleopt()} takes the arguments of {cmd:edge_bundle_force()} under
their names in R: {opt k()} (spring constant, 1), {opt c(#)} (number of cycles, 6), {opt p(#)} (initial number of subdivision points, 1), {opt p_rate()} (growth of the
number of points per cycle, 2), {opt s()} (initial step size, 0.04), {opt i(#)} (initial iterations per cycle, 50), {opt i_rate()} (decay of the iterations, 2/3),
{opt compatibility_threshold()} (0.6) and {opt eps()} (1e-8). {opt scale(#)} (default 10) is the factor by which the node coordinates, which are in the unit square, are
multiplied before bundling; a larger factor weakens the attraction relative to the distances. {opt save(filename)} writes the bundled ties to a dataset with one row per
point (tie, from, to, point, x, y). A tie of length zero (both nodes at one position) and a tie of a node without coordinates take no part in the bundling (R computes NaN for them);
with {cmd:layout(arc)} all ties lie on the line of the nodes, so bundling shows nothing and nwplot says so. The time grows with the square of the number of ties (the compatibility of
every pair of ties is computed, and the attraction acts between all compatible pairs). The computation runs in the compiled plugin of the core (install it with {help nwinstall}; a plugin that is older
than this version of nwcommands stops
with a message that says so): on a circle layout about 2 seconds for 5,000 ties and 30 seconds for 21,000 ties. Without any plugin for the platform, the same computation runs in Mata and is much
slower (about 50 seconds for 5,000 ties and
15 minutes for 21,000 ties). For networks with many thousand ties bundle a subset ({opt if}, {opt in}) or raise {cmd:compatibility_threshold()}.

{pstd}
With the same coordinates, parameters and tie order, the points equal those of {cmd:edge_bundle_force()} (differences below 1e-6). Differences from R: the coordinates are
those of the layout in the unit square, multiplied by {opt scale()}, while in R they are whatever the user passes; an undirected tie is bundled once; arrowheads of
directed networks end at the node centres; {opt interactive} cannot be combined with bundling; {help nwmovie} draws straight ties. {cmd:edge_bundle_hammer()} and
{cmd:edge_bundle_stub()} are not implemented.

{marker valuedlayout}{...}
{title:Valued networks and layouts}

{pstd}
On a valued network (one-mode, all tie values positive) the default layout {cmd:kk} and the layout {cmd:frucht} use the tie values as tie
strengths, as {cmd:igraph::plot()} does for a graph with a {cmd:weight} edge attribute ({cmd:layout_with_fr(weights=)},
{cmd:layout_with_kk(weights=)}): strongly tied nodes end up close together. {cmd:frucht}: the attraction along a tie is multiplied by
its value. {cmd:kk}: the ideal distance of two nodes is the shortest path between them with the edge length 1/value (igraph's
{cmd:layout_with_kk()} takes its weights as edge lengths, so for tie strengths one passes 1/value). Unlike igraph, the values are first divided by their mean,
so the layout does not depend on the unit of the values; a valued network whose ties all have the same value gets the unweighted layout. A tie in both
directions counts with its larger value. {opt binary} lays the nodes out as for an unvalued network. If a tie value is not positive (a signed network) the layout ignores the values and says so in a
note, as {cmd:igraph::plot()} does ({cmd:layout_with_fr()} and
{cmd:layout_with_kk()} refuse non-positive weights). Two-mode networks, and the layouts {cmd:mds}, {cmd:mdsclassical},
{cmd:hierarchy}, {cmd:bipartite}, {cmd:stress}, {cmd:arc}, {cmd:chord}, {cmd:hive}, {cmd:circle} and {cmd:grid}, do not use the values. {cmd:kk} with values needs the
shortest weighted paths and runs in Mata rather than in compiled code.


{title:Network types}

{pstd}
{bf:Directed:} arrows; mutual dyads are curved apart ({opt arcstyle()}). {bf:Valued:} edge widths and the {cmd:kk} /
{cmd:frucht} layouts follow the tie values; {opt binary} switches this off. {bf:Two-mode:} yes - each mode gets its
own symbol and colour with a legend; {opt layout(bipartite)} puts the modes in two rows. {bf:Signed:} negative ties
dashed cranberry, positive solid navy ({opt nosign}). See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{bf:Limits of layout(kk).} The layout needs the distance between every pair of nodes, so memory and time grow with the
square of the number of nodes (about 8 bytes per pair for the matrix of the network). The distances and the iterations run
in compiled code. With 10 ties drawn per node, 5,000 nodes need about 2.2 GB. Above a few thousand nodes
use {opt layout(circle)}, {opt layout(grid)} or {opt layout(frucht)}.

{pstd}
Drawing needs the network as an {it:n}-by-{it:n} matrix and about 10 copies of it: above about 12,200 nodes the command stops at once
with r(484) (32 GB at 20,000 nodes); option {opt force} runs it anyway. A picture of that many nodes is not readable: plot a part of
the network ({help nwsubset}, {help nwego}, {help nwkcore}).

{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwplot} is {cmd:rclass}.

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(export)}}filename actually passed to {opt export()}, if specified{p_end}
{synopt:{bf:r(fname)}}path of the interactive HTML page written by {opt interactive}{p_end}
{synopt:{bf:r(interactive)}}same as {bf:r(fname)}{p_end}
{synopt:{bf:r(edgewidth)}}{cmd:values}, {cmd:edgesize} or {cmd:binary}: how the edge widths were set{p_end}
{synopt:{bf:r(scheme)}}the scheme used for the plot ({bf:s1network} unless {opt scheme()} is given){p_end}
{synopt:{bf:r(importcoords)}}the file given in {opt importcoords()}, if specified{p_end}

{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(stress)}}with {cmd:layout(stress)}: the stress of the layout, in units of the distance between two tied nodes{p_end}
{synopt:{bf:r(scale)}}with {cmd:layout(chord, ribbons)}: degrees of the circle per unit of flow{p_end}
{synopt:{bf:r(ribbons)}}with {cmd:layout(chord, ribbons)}: number of ribbons drawn{p_end}
{synopt:{bf:r(canvas)}}with {cmd:layout(chord, ribbons)}: half width of the plotting region in units of the radius of the circle{p_end}
{synopt:{bf:r(signcolor)}}1 if the sign colours (solid navy, dashed cranberry) were used{p_end}
{synopt:{bf:r(modesymbols)}}1 if the two modes of a two-mode network got their own symbols{p_end}


{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(sectors)}}with {cmd:layout(chord, ribbons)}: one row per node (group, position on the circle, width, start angle, end angle, out-flow, in-flow){p_end}
{synopt:{bf:r(ribbonlist)}}with {cmd:layout(chord, ribbons)}: one row per ribbon (origin, target, value, positions of the two ends inside their sectors, four angles){p_end}

{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/same-network/":Same network?}:
Two drawings, two different “most central” people. Or are they?
Then read {browse "https://nwcommands.org/tutorials/06-visualization/":Tutorial 6: Visualization}.{p_end}

{* try-it-first: end}{...}

{title:Also see}
		{help nwplotmatrix}, {help nwplotevents}, {help nwegoplot}, {help nwmovie}, {help netexample}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
