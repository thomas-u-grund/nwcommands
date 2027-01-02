{smcl}
{* *! version 1.0.0  08dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwtseries {hline 2}}Statistics of a temporal network in a series of time windows{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtseries}
[{it:{help netname}}]
{cmd:,}
{opt wid:th(#)}
[{opt step(#)}
{opt from(#)}
{opt to(#)}
{opt stats(statlist)}
{opt nod:es}
{opt nst:ats(nodestatlist)}
{opt agg:regate(binary|count|first|last)}
{opt rule(any|all)}
{opt cum:ulative}
{opt clear}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt wid:th(#)}}Length of each window (required){p_end}
{synopt:{opt step(#)}}Distance between the starts of two windows; default = {opt width()}, so that the windows do not overlap{p_end}
{synopt:{opt from(#)}}Start of the first window; default = the earliest time of the network{p_end}
{synopt:{opt to(#)}}No window starts at or after this time and the last window is cut off at it; default = the latest time of the network{p_end}
{synopt:{opt stats(statlist)}}Statistics per window; default = {bf:ties density meandegree components}{p_end}
{synopt:{opt nod:es}}One row per node and window instead of one row per window (long format); statistics {opt nstats()}, default {bf:degree}{p_end}
{synopt:{opt nst:ats(nodestatlist)}}Node statistics per window; implies {opt nodes}; cannot be combined with {opt stats()}{p_end}
{synopt:{opt agg:regate(string)}}As in {help nwattime}: how the observations of a tie in the window become its value{p_end}
{synopt:{opt rule(string)}}As in {help nwattime}: interval networks, {opt any} (default) or {opt all}{p_end}
{synopt:{opt cum:ulative}}Growing windows: every window starts at {opt from()} and ends where the moving window would end{p_end}
{synopt:{opt clear}}Replace the data in memory by the series (required when data are in memory){p_end}
{synoptline}
{p2colreset}{...}

{pstd}
{it:statlist} is any of {bf:ties} (number of ties; arcs if directed), {bf:density}, {bf:meandegree} (mean degree; mean outdegree if directed), {bf:maxdegree}
(largest degree; outdegree if directed), {bf:centralization} (Freeman degree centralization, as {help nwdegree}), {bf:components} (number of components, as
{help nwcomponents}; strong components if directed), {bf:lcc} (size of the largest component), {bf:communities} and {bf:modularity}
(number of communities and modularity, as {help nwcommunity} with its defaults), {bf:reciprocity} (directed networks only: the share of
the connected pairs of nodes that are tied in both directions) and {bf:transitivity}
(both as {help nwsummarize} with {opt detail}; missing in a window without ties), and {bf:avgpath} (mean length of the shortest paths, over the pairs that are
connected, as {help nwgeodesic}; missing in a window without ties).

{pstd}
Five statistics compare each window with the one before it, with the definitions of {help nwturnover}: {bf:stable} (ties in both windows), {bf:formed}
(ties only in this window), {bf:dissolved} (ties only in the window before), {bf:jaccard} = stable / (stable + formed + dissolved) and
{bf:persistence} = stable / (stable + dissolved), the share of the earlier ties that are still there. They count the presence of ties, not their values,
and are missing in the first window.


{pstd}
{it:nodestatlist} is any of {bf:degree} (degree; in plus out if directed), {bf:indegree} and {bf:outdegree} (directed networks only), {bf:closeness}
(as {help nwcloseness}, reach divided by farness; missing for a node without ties), {bf:harmonic} (harmonic centrality, as {help nwcloseness} with {opt harmonic}; 0 for a node
without ties), {bf:betweenness} (as {help nwbetween}), {bf:component} (number of the component of the node, as {help nwcomponents}; strong components if directed) and
{bf:compsize} (number of nodes of that component), {bf:evcent} (as {help nwevcent}), {bf:pagerank} (as {help nwpagerank}), {bf:clustering} (local
clustering coefficient, as {help nwclustering}), {bf:constraint} (Burt's constraint, as {help nwburt}) and {bf:jaccard} (stability of the node's own
ties compared with the window before, as {help nwturnover}; missing in the first window).


{title:Description}

{pstd}
{cmd:nwtseries} describes how a temporal network (declared with the {opt time()}, {opt interval()} or {opt eventtime()} option of {help nwset})
changes over time. It cuts the time axis into windows [{it:a}, {it:a} + {opt width()}), starting at {opt from()} and moving by {opt step()}, takes the
static view of each window exactly as {help nwattime} with {opt from()} and {opt to()} does, and computes the statistics of {opt stats()} with the
commands named above on that view. Windows that overlap ({opt step()} smaller than {opt width()}) give a moving window; windows that do not
({opt step()} equal to {opt width()}, the default) give a partition of time. A window without any tie has 0 ties, density 0 and every node a component of its own;
in such a window every degree, {bf:maxdegree} and {bf:centralization} are 0, also for a directed network. A statistic that cannot be computed for a window is missing.

{pstd}
The result replaces the data in memory: one observation per window with the variables {cmd:tfrom} (start of the window, included), {cmd:tto} (end, excluded) and one
variable per statistic, named as the statistic. The series can be listed, graphed ({cmd:twoway line density tfrom}) or analysed like any other data. The same numbers are
in the matrix {cmd:r(series)}. The temporary view of each window is removed; no network is added.

{pstd}
With {opt nodes} or {opt nstats()} the series is a node-level series in long format, with one observation for every node in every window, the nodes in
the order of the network: {cmd:tfrom}, {cmd:tto}, {cmd:node} (number of the node in the network), {cmd:label} (its name) and one variable per node statistic, named as the statistic.
Every node of the network is in every window, whether it has a tie there or not: a node without a tie has degree 0, harmonic centrality 0, betweenness 0 and a component of its own with
{bf:compsize} 1. The component numbers are those of {help nwcomponents} in each window and mean nothing across windows; {bf:compsize} does. Each statistic is that of the command named above
on the static view of the window, so the options of those commands that change the result (for instance {opt sym} for betweenness) are not available here; apply the command to a
window made with {help nwattime} for those. {cmd:r(series)} is not returned at the node level.

{pstd}
Any other command can be applied to a window without a new option: {cmd:nwattime} {it:net}{cmd:, from(}{it:a}{cmd:) to(}{it:b}{cmd:) name(w)} followed by the
command on {cmd:w} does it for one window, and the same loop over windows is what {cmd:nwtseries} does for the statistics above.

{pstd}
For example, density, the largest degree and the number of components of a contact network in windows of ten days, moved by five days:

	{cmd:. nwtseries contacts, width(10) step(5) stats(density maxdegree components) clear}
	{cmd:. twoway line density tfrom, ytitle("Density")}

{pstd}
The degree and the betweenness of every node of the same network in the same windows, then the path of one node over time:

	{cmd:. nwtseries contacts, width(10) step(5) nstats(degree betweenness) clear}
	{cmd:. twoway line betweenness tfrom if label == "ann", ytitle("Betweenness of ann")}


{pstd}
With {opt cumulative} the windows grow: window {it:k} runs from {opt from()} to {opt from()} + ({it:k} - 1) x {opt step()} + {opt width()}, so that it holds
everything observed up to its end. {opt aggregate(count)} then gives the number of observations of a tie so far.


{title:Network types}

{pstd}
{bf:Directed:} the statistics follow the commands they call (outdegree, strong components). {bf:Valued:} {opt aggregate()} sets the value of a tie in the window, as in
{help nwattime}; {bf:ties} counts ties, {bf:density} is that of {help nwsummarize}. {bf:Two-mode:} as {help nwattime}, which the windows are made by; the statistics are those of the
commands called, so check the notes there. Only temporal networks are accepted. See {help nwnetworktypes}.{p_end}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(windows)}}number of windows{p_end}
{synopt:{bf:r(nodes)}}number of nodes in each window (node level only){p_end}
{synopt:{bf:r(width)}, {bf:r(step)}}width and step{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(stats)}}the statistics computed{p_end}
{synopt:{bf:r(nstats)}}the node statistics computed (node level only){p_end}
{synopt:{bf:r(cumulative)}}{bf:cumulative} if the option was given{p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(series)}}(network level only) one row per window: start, end, then the statistics in the order of {bf:r(stats)}{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwattime}, {help nwtpath}, {help nwturnover}, {help nwsummarize}, {help nwgeodesic}, {help nwevcent}, {help nwpagerank}, {help nwclustering}, {help nwburt},
	{help nwdegree}, {help nwcloseness}, {help nwbetween}, {help nwcomponents}, {help nwcommunity}

{hline}
{pstd}{it:nwcommands version 3.68.0, 2 January 2027} ({help nwversion:check your installed version}){p_end}{* nwversion}
