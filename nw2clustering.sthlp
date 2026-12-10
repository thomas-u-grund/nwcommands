{smcl}
{* *! version 1.0.0  24aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_clustering:[NW-2.6.5] Clustering, mixing and balance}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nw2clustering {hline 2}}Clustering coefficient (transitivity) of a two-mode network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nw2clustering}
[{it:{help netname}}]
{cmd:,}
{c -(}{opth generate(newvarname)} | {opt ra}{c )-}
[{opt measure(string)}
{opth level(int)}
{opt replace}
{opt ra}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt measure(binary|arithmetic|geometric|maximum|minimum)}}How to combine a 4-path's own
four tie values; {it:binary} dichotomizes every tie to presence/absence first;
{it:arithmetic}/{it:geometric}/{it:maximum}/{it:minimum} combine the four raw tie values via that
function; default = {it:arithmetic} for a valued network, {it:binary} otherwise{p_end}
{synopt:{opth level(int)}}Which mode (1 or 2) to compute clustering scores for; default = 1{p_end}
{synopt:{opth generate(newvarname)}}{bf:Required} unless {opt ra} is given. Name of the Stata variable that stores each {opt level()}-mode
node's own clustering coefficient{p_end}
{synopt:{opt replace}}Overwrite an existing {opth generate(newvarname)} variable; required if it already exists{p_end}
{synopt:{opt ra}}The global clustering coefficient of Robins and Alexander (2004), 4 C4 / L3 (C4 the number of four-cycles, L3 the number of paths of length three) of the binary network;
{opt generate()} is then optional; results in {cmd:r(ra)}, {cmd:r(C4)}, {cmd:r(L3)}{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nw2clustering} is the form of {help nwclustering} for a two-mode network: {cmd:nwclustering} uses it by default on a two-mode network (and {opt onemode} forces the one-mode coefficient). The two
names give the same result with the same options.

{pstd}
{cmd:nw2clustering} calculates the two-mode (bipartite) analogue of the ordinary clustering
coefficient (see {help nwclustering}) using the 4-path / 6-cycle definition of Opsahl (2013) and
Robins & Alexander (2004): an ordinary triangle cannot exist in a two-mode network (a tie only ever
connects the two different modes), so "closure" is instead measured on paths of length 4 - two
{opt level()}-mode nodes connected via two distinct intermediate opposite-mode alters - and a path is
{it:closed} when its two ends are ALSO both tied to some further common alter, forming a 6-cycle.
This deliberately excludes shorter 4-cycles (reusing one of the same two alters) as a form of closure,
matching the cited reference's own distinction between mere shared-affiliation redundancy and genuine
triadic-style closure.

{pstd}
Only nodes of the requested {opt level()} receive a value; nodes of the other mode are left missing.
A node with too few alters, or whose own connected component has fewer than 3 same-mode nodes, has no
possible 4-path and its own coefficient is reported missing (not spuriously 0).

{pstd}
{help nwclustering} automatically switches to this computation whenever it is called on a two-mode network
(unless {opt onemode} is given), with the same options {opt measure()}, {opt level()}, {opt generate()}, {opt replace}
and {opt ra}.


{title:Network types}

{pstd}
{bf:Directed:} not applicable. {bf:Valued:} used by default ({opt measure(arithmetic)}; also {opt geometric},
{opt maximum}, {opt minimum}: the four tie values of a 4-path combined); {opt measure(binary)} ignores them.
{bf:Two-mode:} yes - the command needs a two-mode network: the coefficient of Opsahl (2013); {opt ra} adds that of
Robins and Alexander (2004). {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The 4-paths around each node are enumerated in compiled code and the closing 6-cycle is tested with a marker array
instead of a copy of the neighbour list per path. The work grows with, for
each node, the square of its number of alters times the squares of their numbers of other egos. Memory is
proportional to the number of ties.


{title:Examples}

	{cmd:. nwclear}
	{cmd:. input str4 ego str4 alter}
	{cmd:.   a x}
	{cmd:.   b x}
	{cmd:.   b y}
	{cmd:.   c y}
	{cmd:.   c z}
	{cmd:.   a z}
	{cmd:.   d z}
	{cmd:. end}
	{cmd:. nwset ego alter, twomode name(bip)}
	{cmd:. nw2clustering bip, generate(_clustering2_lev1)}
	{cmd:. sum _clustering2_lev1}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(C_avg)}}mean of the per-node clustering coefficients (the requested {opt level()} only){p_end}
{synopt:{bf:r(C_global)}}network-level global clustering coefficient (ratio of total closed to total
potential 4-paths){p_end}
{synopt:{bf:r(ra)}}Robins-Alexander coefficient 4 C4 / L3 (only with {opt ra}){p_end}
{synopt:{bf:r(C4)}}number of four-cycles (only with {opt ra}){p_end}
{synopt:{bf:r(L3)}}number of paths of length three (only with {opt ra}){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(measure)}}the {opt measure()} actually used (only with {opt generate()}){p_end}


{title:References}

{pstd}
Opsahl, T. (2013). Triadic closure in two-mode networks: Redefining the global and local clustering
coefficients. {it:Social Networks} 35(2), 159-167.

{pstd}
Robins, G., Alexander, M. (2004). Small worlds among interlocking directors: Network structure and
distance in bipartite graphs. {it:Computational & Mathematical Organization Theory} 10(1), 69-94.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwclustering}, {help nw2project}, {help nw2degree}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
