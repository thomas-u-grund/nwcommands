{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 16 22 2}{...}
{p2col :nwkatz {hline 2}}Katz-style distance-decay centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwkatz} 
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:{help varname}})
[{opt alpha(real)}
{opt walks}
{opt replace}
{opt sym}
{opt nosym}
{it:{help nwgeodesic:geodesic_options}}
{opt force}
{opt bin:ary}]


{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt alpha(real)}}penalization factor for calculation of weights; default = 1 (distance-decay mode) or {bf:0.9/rho} (walk-counting mode, {opt walks}){p_end}
{synopt:{opt walks}}switch to the literature's own genuine walk-counting Katz/Bonacich centrality, {it:(I - alpha*A)^-1 * 1}, instead of this command's own default distance-decay formula (see
Description){p_end}
{synopt:{opt gen:erate}({it:{help varname}})}{bf:Required.} Variable name for Katz centrality scores; for a directed network
the variables {it:varname}{bf:_out} and {it:varname}{bf:_in} are generated{p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opt sym}}On a directed network, symmetrize first (the larger of the two directions of a tie); the {it:_in} and {it:_out} variables are then equal{p_end}
{synopt:{opt nosym}}The default, accepted for old scripts: a directed network keeps the direction of its ties{p_end}
{synopt:{it:{help nwgeodesic:geodesic_options}}}options for calculating distances (forwarded to
the internal {help nwgeodesic} call); not used when {opt walks} is specified{p_end}
{synopt:{opt force}}Run the command although its estimated time is more than 2 minutes (it stops with r(484) otherwise){p_end}
{synopt:{opt bin:ary}}With {opt walks}: ignore the tie values of a valued network (by default the walks are weighted by them); the distance-decay form always counts steps{p_end}


{title:Description}

{pstd}
Calculates a distance-decay centrality measure, inspired by Katz's (1953) attenuation idea, for
each node {it:i} in a network and saves the result as a variable. It is an extension of degree
centrality (see {help nwdegree}): degree centrality counts each node's direct neighbors; this
measure counts all other reachable nodes, but penalizes ones that are further away.

{pstd}
Formally, this command computes:

{pmore}
{it:nwkatz(i) = sum(alpha ^ dist(i,j)), over all j reachable from i}

{pmore}
where {it:dist(i,j)} is the {help nwgeodesic:geodesic (shortest-path) distance} between nodes
{it:i} and {it:j}, and unreachable pairs contribute 0.

{pstd}
{bf:The DEFAULT formula (without {opt walks}) is not the same as the Katz centrality defined in}
{bf:the literature.} Katz's (1953) original measure counts the total number of {it:walks} of every
length between two nodes, attenuated by {it:alpha} raised to the walk length, and is computed as
{it:(I - alpha*A)^-1 * 1} (a matrix-inverse, eigenvector-family measure closely related to
Bonacich power centrality) - not as a sum over {it:shortest-path distances} the way this command's
own default formula does. The two measures are related in spirit (both attenuate a node's reach by
distance/length) but are mathematically different and will generally give different node rankings,
especially on networks with many alternate paths between the same pair of nodes, since true Katz
centrality credits every walk, not just the shortest one. This note makes the choice of default
formula, and its relationship to the cited reference, explicit rather than implied by the command
name and citation alone.

{pstd}
{opt walks} switches to the genuine, literature-standard walk-counting Katz/Bonacich formula
instead: {it:x = (I - alpha*A)^-1 * 1}, solved via a linear solve (not an explicit matrix
inverse). {opt alpha()} must then satisfy {it:|alpha| * rho < 1} (rho = the network's own spectral
radius) or the implied infinite walk sum diverges - {cmd:nwkatz} checks this and errors with the
valid range if violated. Default {opt alpha()} in this mode is {bf:0.9/rho}, a conventional
"safely inside the convergent range" choice; on a network with rho = 0 (no cycles, so every walk
is finite and every {opt alpha()} is valid) the default is 1. Directed networks get separate in/out-walk variants,
the same convention the default distance-decay formula already uses.


{title:Network types}

{pstd}
{bf:Directed:} {it:_in} and {it:_out} variables; a directed network is analysed as it is in both forms ({it:_out}: distances from a node to the nodes it reaches, or walks that start at it; {it:_in}: those that arrive at it; {opt walks}
{it:_in} equals {cmd:igraph::alpha_centrality}); {opt sym} symmetrizes first, and the output says which was done. Missing ties count as no tie and the output says how many there are. {bf:Valued:} {opt walks} weights the walks by the tie
values ({opt binary} counts a
tie once); the distance-decay form counts steps (the output says so). {bf:Two-mode:} same as for the bipartite graph read as a one-mode
network. {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The distance-decay score (without {opt walks}) is summed over breadth-first searches from every node in the plugin, without a
matrix of distances, unless {it:geodesic_options} are given or the platform has no plugin (then the matrix of {help nwgeodesic} is used, which needs much more memory). {opt walks} solves a dense linear system and needs the matrix.

{pstd}
Without {opt walks} the time grows with the number of nodes times the number of ties like that of {help nwcloseness}: when the estimated time is more than 2 minutes (about 63,000 nodes with 10 ties per node) the command stops at once with r(484) and
a message; option {opt force} runs it anyway. With {opt walks} the matrix is dense and a network of more than 20,000
nodes is refused.


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwkatz flomarriage, generate(_katz)}
	{cmd:. sum _katz}


{title:References}

{pstd}
Katz, L. (1953). A New Status Index Derived from Sociometric Index. {it:Psychometrika}, 39-43.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwcloseness}, {help nwbetween}, {help nwdegree}, {help nwcloseness}, {help nwevcent}

{hline}
{pstd}{it:nwcommands version 3.44.0, 5 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
