{smcl}
{* *! version 2.0.1  5jun2019 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_cohesion:[NW-2.6.2] Cohesion, components and subgroups}


{title:Title}

{p2colset 9 17 23 2}{...}
{p2col :nwbridges {hline 2}}Find bridges (ties whose removal disconnects the network){p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmdab: nwbridges}
[{it:{help netname}}]
[{cmd:,}
{opth name(newnetname)}
{opt type}({it:{help nwbridges##bridge_type:type}})
{opt replace}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth name(newnetname)}}Save bridges as network; default = {it:_bridges}, or the next free name when that is taken.{p_end}
{synopt:{opt type}({it:{help nwbridges##bridge_type:type}})}Type of bridge; default = {it:global}{p_end}
{synopt:{opt replace}}overwrite the network named in {opt name()}, or the default {it:_bridges} ({opt nwreplace} is an older spelling); see {help nwoptions##replace:nwoptions}{p_end}

{synoptset 20 tabbed}{...}
{marker bridge_type}{...}
{p2col:{it:type}}{p_end}
{p2line}
{p2col:{cmd: global}}Removing (i,j) makes the network fall apart.{p_end}
{p2col:{cmd: local}}Removing (i,j) increases the distance between i and j by at least 2.{p_end}
{p2col:{cmd: distance}}Removing (i,j) leads to the following distance between i and j.{p_end}


{title:Description}

{pstd}
A global bridge is a tie from node i to j if deleting the tie would 
make it impossible to reach node j from node i. A bridge is therefore essential to connect two nodes (or different parts of the network)
with each other.

{pstd} 
In contrast, a tie between nodes i and j is a local bridge if deleting the tie would increase the distance between i and j to a value strictly
more than two. 

{pstd}
The command saves all bridges as a new network {it:newnetname}.


{title:Network types}

{pstd}
{bf:Directed:} yes - {opt type()} distinguishes local/global bridges and arcs vs. edges. {bf:Valued:} tie values are
ignored and a note is printed. {bf:Two-mode:} same as for the bipartite graph read as a one-mode network. {bf:Signed:}
not applicable. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{cmd:type(global)} of an undirected network writes the bridges as ties (one depth-first search, no matrix). {cmd:type(local)}, {cmd:type(distance)} and {cmd:type(global)} of a directed network search
for every tie a path between its ends without it: in the native plugin, when the platform has it, on the stored ties (10,000 nodes with 10 ties per node take about 4 seconds for {cmd:type(distance)}
and {cmd:type(global)} of a directed network, 0.2 seconds for {cmd:type(local)}); otherwise in Mata on the matrix, which takes minutes beyond a few thousand nodes.


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwbridges flobusiness}
	{cmd:. nwbridges flobusiness, type(local) replace}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(name)}}name of the source network{p_end}
{synopt:{bf:r(directed)}}whether the source network is directed ({bf:true}/{bf:false}){p_end}
{synopt:{bf:r(bridges)}}number of bridges found{p_end}
{synopt:{bf:r(bridges_type)}}the {opt type()} used ({bf:global}/{bf:local}/{bf:distance}){p_end}


{title:References}

{pstd}
Burt, R. S. (1992). {it:Structural Holes: The Social Structure of Competition}. Cambridge: Harvard
University Press.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/missing-link/":The Missing Link}:
Brief two students. Can the news reach all 13 by Friday?
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwburt}, {help nwpath}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
