{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwbetween  {hline 2}}Betweenness, stress and load centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwbetween}
[{it:{help netlist}}]
{cmd:,}
{opt generate}({it:{help newvarlist}})
[{opt replace}
{opt sym}
{opt nosym}
{opt standardize}
{opt silent}
{opt weighted}
{opt alpha(real)}
{opt force}
{opt binary}
{opt twomode}
{opt onemode}
{opt type(type)}
{opt cut:off(#)}
{opt edge(name)}
{opt group(varname)}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt generate}({it:{help newvarlist}})}{bf:Required} (except with {opt group()}). Variable name for betweenness centrality{p_end}
{synopt:{opt replace}}allow overwriting an existing variable of the same name{p_end}
{synopt:{opt sym}}on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values{p_end}
{synopt:{opt nosym}}the default and accepted for backward compatibility: shortest paths follow the direction of the ties{p_end}
{synopt:{opt standardize}}standardize centrality scores{p_end}
{synopt:{opt silent}}suppress the summary table of the generated variable{p_end}
{synopt:{opt weighted}}use the tie values in the shortest paths; redundant on a valued network, where this is the default (kept for compatibility){p_end}
{synopt:{opt alpha(real)}}weight-to-distance exponent used with {opt weighted}; default = 1{p_end}
{synopt:{opt force}}Run the command although its estimated time is more than 2 minutes (it stops with r(484) otherwise){p_end}
{synopt:{opt binary}}Ignore the tie values of a valued network (by default they are used){p_end}
{synopt:{opt twomode}}Two-mode network: the default; accepted as a synonym of the default (betweenness divided by the largest value a node of its mode can reach, Borgatti and Everett 1997;
{opt standardize} is this standardisation on a two-mode network){p_end}
{synopt:{opt onemode}}Two-mode network: the betweenness of the bipartite graph read as a one-mode graph, not divided by the largest possible value ({opt standardize} then divides as for any
graph){p_end}
{synopt:{opt type(type)}}{bf:betweenness} (the default), {bf:stress} or {bf:load}: the path-counting centrality to calculate{p_end}
{synopt:{opth group(varname)}}Betweenness of sets of nodes (see {help nwbetween##group:below}); with {opt symmetrize}, {opt silent} and {opt force} only{p_end}
{synopt:{opt edge(name)}}store the betweenness of the {it:ties} (Brandes 2001; igraph {cmd:edge_betweenness()}) as the values of a new network {it:name}; no {opt generate()}, {opt type()},
{opt standardize}, {opt weighted}, {opt twomode} or {opt onemode}; unvalued (or {opt binary}) one-mode network; {opt symmetrize} and {opt cutoff()} may be used; needs the native plugin{p_end}
{synopt:{opt cut:off(#)}}betweenness only: count the shortest paths of at most # steps (igraph {cmd:betweenness(cutoff=)});
0, the default, counts all; on a valued network with {opt binary};
needs the native plugin{p_end}


{title:Description}

{pstd}
Calculates the betweenness centrality for each node {it:i} in a {help netname:network} or {help netlist:network list} and
saves the result as a Stata variable. On an unvalued network every tie counts as one step. On a valued
network the command by default computes weighted betweenness on Dijkstra shortest paths ({opt binary}
ignores the tie values instead), using {opt alpha()} to control the weight-to-distance conversion. This follows Opsahl, Agneessens and Skvoretz (2010) - the same
generalization {help nwgeodesic}'s own {opt alpha()} already implements for weighted distances - where
edge cost is {it:(1/weight)^alpha}: a STRONGER tie is a SHORTER effective distance, not a longer one.
{opt alpha(1)}, the default, uses the reciprocal of the raw tie weight directly as distance/cost;
{opt alpha(0)} reduces to the unweighted case (every positive tie costs exactly 1, ignoring its
strength). See the References section below for the full citation.

{pstd}
The betweenness centrality for node {it:i} is equal to the number of shortest paths from all vertices to all 
others that pass through node {it:i}. A node with high betweenness centrality has a large influence on the 
transfer of items through the network, under the assumption that item transfer follows the shortest paths. 

{pstd}
When there is more than one shortest path from node {it:k} to node {it:l}, the betweenness scores of all nodes {it:i}
on these paths increases proportionally.  

{pstd}
Formally, betweenness centrality of node {it:i} on graph {it:g} is defined as:

{pmore}
{it:Between_i(g) = sum ( sigma_st(i) / sigma_st )}

{pstd}
where, {it:sigma_st} is the total number of shortest paths from node {it:s} to node {it:t} and {it:sigma_st(i)} is the number of those 
paths that pass through node {it:i}.

{pstd}
For the standardized betweenness centrality:

{pmore}
Directed network: {it:Between_i_std(g) = Between_i(g) / ((N-1)*(N-2))}

{pmore}
Undirected network: {it:Between_i_std(g) = Between_i(g) / ((N-1)*(N-2)/2)}

{pstd}
The stored result {bf:r(bw_central)} is Freeman's betweenness centralization, computed from the raw scores whether or not {opt standardize} is given: sum(max - Between_i) / ((N-1)^2*(N-2)) for a
directed network (raw scores count ordered pairs) and sum(max - Between_i) / ((N-1)^2*(N-2)/2) for an undirected network (raw scores count unordered pairs). It equals 1 for a star and agrees with R's
sna::centralization(, betweenness). With {opt sym} the network is symmetrized first, so the undirected formula applies.

{pstd}
{opt generate()} is required and names the Stata variable to hold the result (pass {opt replace}
to allow overwriting an existing variable of that name). When betweenness centrality is calculated
for more than one network at the same time (e.g. {bf:nwbetween glasgow1 glasgow2, generate(bw)}), the command
generates one variable per network, named {it:varname_netname} (e.g. {it:bw_glasgow1},
{it:bw_glasgow2}).


{title:Stress and load centrality}

{pstd}
{opt type(stress)} and {opt type(load)} calculate two other centralities of the shortest paths, with the options and the variable naming of betweenness.

{phang}
{bf:stress}. The number of shortest paths between other pairs of nodes that run through the node (Shimbel 1953; {cmd:sna::stresscent}). Every shortest path counts once, so a pair of nodes with
several shortest paths adds each of them; the ends of a path do not count. A directed network counts ordered pairs, an undirected network unordered pairs.

{phang}
{bf:load}. The load of Goh, Kahng and Kim (2001) as in {cmd:sna::loadcent}: every node sends one packet to every node it can reach; at each node on the way the packet divides in equal shares
among the next nodes on shortest paths to its destination (in a directed network this depends on the destination), so that load, unlike stress, shares a pair of nodes with several shortest paths out
in fractions. As {cmd:sna::loadcent} counts it, the packets sent and
received by the node itself are included, and every node holds one packet of its own: a node without ties has load 1, and in an undirected network every pair is counted in both directions.

{pstd}
Both use the shortest paths of the network without tie values (as {cmd:sna} does; a valued network is read as binary and the output says so), follow the direction of the ties on a directed network
({opt sym} symmetrizes
first), and read missing ties as 0. The options {opt standardize}, {opt weighted}, {opt twomode} and {opt onemode} belong to betweenness and are refused with {opt type(stress)} and {opt type(load)}; a
two-mode network is
refused with error 6088 (project it with {help nw2project} first); {cmd:r(bw_central)} is stored for betweenness only. The searches run in the native plugin when the platform has it (a network with
10,000 nodes and 10 ties per node takes about 10 seconds) and in Mata
otherwise (about 3 million tie visits per second for stress and 2 million for load: a network with 2,000 nodes takes about 13 and 17 seconds); the time guard stops a longer run unless {opt force} is
given.


{marker group}{...}
{title:Group betweenness}

{pstd}
With {opth group(varname)} the command treats sets of nodes as units (Everett and Borgatti 1999) instead of single nodes and creates no variable. The sets are the values of
{it:varname} (numeric or string; a node with a missing value is in no set); each value is one row of the table and of {bf:r(table)}, with rows named {bf:g_}{it:value} (characters not allowed in a name
become {bf:_}; a number is added if two values would give the same name). {bf:betweenness} sums, over all
pairs of nodes outside the set, the share of the shortest paths between them that pass through at least one member (each pair once in an undirected network, ordered pairs in a directed
one); {bf:n_betweenness} divides it by the number of these pairs. The time grows with the number of sets times the number of nodes times the number of ties; a run estimated above 2 minutes stops with
error 484 unless {opt force} is given.
The nodes of the other sets count as outsiders. Self-loops and tie values are not used; two-mode networks are refused. {opt group()} takes one network and cannot be combined with
{opt generate()} and the options for single nodes. {bf:r(groups)} is the number of sets, {bf:r(nodes)} the number of nodes, {bf:r(measure)} and {bf:r(directed)} say what was computed.

{pstd}
{cmd:. nwwebuse florentine, nwclear}{break}
{cmd:. generate side = cond(_n <= 4, 1, cond(_n <= 8, 2, .))}{break}
{cmd:. nwbetween flomarriage, group(side)}{break}
{cmd:. matrix list r(table)}


{title:Performance}

{pstd}
The default (unweighted) mode of {cmd:nwbetween} transparently uses a compiled native (C)
implementation of the same algorithm when one is available for the current platform (currently:
macOS), falling back to an identical, fully-supported Mata implementation everywhere else -
there is nothing to configure and no difference in the result, only in how fast it is computed. The weighted mode (valued networks) has its own native kernel (Dijkstra's search inside Brandes'
algorithm) with the same
result as the Mata routine; the Mata routine
needs a dense work space of n x n cells for every node and is not usable above a few hundred nodes.


{title:Network types}

{pstd}
{bf:Directed:} shortest paths follow the direction of the ties (the directed betweenness of igraph and sna); {opt sym} symmetrizes first (the larger of the two directions of a tie); {opt nosym} is the
default and is accepted for backward
compatibility. The output says whether the network was analysed as directed, undirected or symmetrized. {bf:Valued:} used by default (paths of
least cost 1/w^alpha, {opt alpha(1)} by default); {opt binary} counts steps; {opt weighted} is redundant. {bf:Two-mode:}
two-mode form by default (option {opt onemode} for the one-mode computation). {bf:Signed:} ties of value zero or less,
including negative ties, count as absent. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Betweenness needs one shortest-path search from every node, so the time grows with the number of nodes times the number of ties. When the estimated time is more than 2 minutes (about 36,000 nodes with
10 ties per node) the
command stops at once with r(484) and a message; option {opt force} runs it anyway.


{title:Examples}

	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwbetween gang, generate(_between)}
	{cmd:. sum _between}
	{cmd:. nwbetween gang, type(stress) generate(_stress)}
	{cmd:. nwbetween gang, type(load) generate(_load)}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(bw_central)}}Freeman's betweenness centralization (of the last network in a {help netlist}){p_end}
{p2colreset}{...}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:References}

{pstd}
Brandes, U. (2001). A faster algorithm for betweenness centrality. {it:Journal of Mathematical Sociology} 25, 163-177.

{pstd}
Goh, K.-I., Kahng, B. and Kim, D. (2001). Universal behavior of load distribution in scale-free networks. {it:Physical Review Letters} 87, 278701.

{pstd}
Shimbel, A. (1953). Structural parameters of communication networks. {it:Bulletin of Mathematical Biophysics} 15, 501-507.

{pstd}
Opsahl, T., Agneessens, F. and Skvoretz, J. (2010). Node centrality in weighted networks:
Generalizing degree and shortest paths. {it:Social Networks} 32 (3), 245-251.


{pstd}
Everett, M.G. and Borgatti, S.P. (1999). The centrality of groups and classes. {it:Journal of Mathematical Sociology} 23(3), 181-201.

{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
Short exercises in the browser introduce the idea before the command
(about five minutes, no Stata needed). The last step of each runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/missing-link/":The Missing Link}:
Brief two students. Can the news reach all 13 by Friday?
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/most-important/":Who is most important?}:
Point at the most important person. Then see four measures disagree.
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

{p 4 4 2}{help nwpath}, {help nwgeodesic}, {help nwcloseness}, {help nwkatz}, {help nwdegree}, {help nwevcent}, {help nwcentral}, {help nwprestige}{p_end}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
