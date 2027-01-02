{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_cohesion:[NW-2.6.2] Cohesion, components and subgroups}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwkcore {hline 2}}k-core, onion and k-truss decomposition{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwkcore}
[{it:{help netlist}}]
{cmd:,}
{opth gen:erate(newvarname)}
[{opt replace}
{opt silent}
{opt mode(all|in|out)}
{opth on:ion(newvarname)}
{opth tr:uss(newnetname)}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth gen:erate(newvarname)}}Name of the Stata variable that stores each node's coreness (required unless {opt onion()} or {opt truss()} is given){p_end}
{synopt:{opth on:ion(newvarname)}}Variable for the onion layer of each node{p_end}
{synopt:{opth tr:uss(newnetname)}}New network with the same ties whose values are the truss numbers{p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}
{synopt:{opt mode(all|in|out)}}directed network: {bf:all}, the default, uses the in- and out-neighbours together; {bf:in} the in-cores (every node has in-degree at least {it:k} within the core),
{bf:out} the out-cores; as igraph {cmd:coreness(mode=)}; no effect on an undirected network{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwkcore} computes the k-core decomposition (Seidman 1983) of a network or a list of networks. A
node's {it:coreness} is the largest {it:k} such that the node belongs to a {it:k-core}: a maximal
subgraph in which every node has degree at least {it:k} within that subgraph. Nodes with high
coreness sit in the network's densely interconnected "core"; nodes with low coreness (e.g. degree-1
pendants) sit on the periphery. Coreness is a common building block for identifying cohesive
subgroups and for network visualization (e.g. sizing/coloring nodes by coreness, or restricting a
plot to the k-core for some threshold {it:k}).

{pstd}
All calculations are performed on the undirected version of the network: for directed networks, a
node's neighbor set is the union of its out- and in-neighbors, matching how {help nwcomponents}
treats directed networks for the same kind of undirected-sense structural question.

{pstd}
{opt generate()} names the new variable which stores each node's coreness. With a list of
several networks the variables are numbered by network ({it:newvarname}{bf:1}, {it:newvarname}{bf:2}, ...), and the
stored results are those of the last network.


{title:Onion layers and k-truss}

{pstd}
{opt onion()} gives the onion decomposition (Hebert-Dufresne, Grochow and Allard 2016), a finer version of the k-core decomposition: in the peeling that gives the cores, all nodes that are
removed in the same round form one layer. Layer 1 is removed first; isolates are a layer of their own.

{pstd}
The {it:k}-truss of a network (Cohen 2008) is the largest subnetwork in which every tie is part of at least {it:k} - 2 triangles within it. {opt truss()} saves an undirected network with the
ties of the network and, as the value of each tie, its {it:truss number}, the largest {it:k} for which the tie is in the {it:k}-truss (2 for a tie in no triangle). The {it:k}-truss is made of
the ties with a value of {it:k} or more. {bf:r(maxtruss)} is the largest truss number.

{pstd}
Both work on the undirected network (a tie in either direction) and ignore self-loops and tie values; {opt mode()} applies to the coreness only. {bf:onion()} follows NetworkX
{cmd:onion_layers}, {bf:truss()} the truss numbers of NetworkX {cmd:k_truss}. Both need the compiled plugin. A network of 100,000 nodes with 1 million ties takes about 1 second for the onion layers
and 4 seconds for the truss numbers.


{title:Network types}

{pstd}
{bf:Directed:} a node's neighbours are its out- and in-neighbours together (a mutual pair is one tie); {opt mode(in)} and {opt mode(out)} use the in-degree and the out-degree. {bf:Valued:} tie values
are ignored (the
command prints a note on a valued network). {bf:Two-mode:} same as for the bipartite graph read as a one-mode network.
{bf:Signed:} not applicable. See {help nwnetworktypes}.{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwkcore flomarriage, generate(_kcore)}
	{cmd:. tab _kcore}
	{cmd:. nwkcore flomarriage, onion(_layer) truss(flotruss)}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(maxcore)}}maximum coreness found (the network's degeneracy){p_end}
{synopt:{bf:r(maxonion)}}number of onion layers (with {opt onion()}){p_end}
{synopt:{bf:r(maxtruss)}}largest truss number (with {opt truss()}){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(truss)}}name of the truss network (with {opt truss()}){p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(core_sizeid)}}distribution over coreness levels: one row per level, columns {bf:size} (number of nodes), {bf:coreid} (coreness) and {bf:share} (share of nodes), sorted by size{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:References}

{pstd}
Cohen, J. (2008). {it:Trusses: cohesive subgraphs for social network analysis}. National Security Agency technical report.

{pstd}
Hebert-Dufresne, L., Grochow, J.A. and Allard, A. (2016). Multi-scale structure and topological anomaly detection via a new network statistic: the onion decomposition. {it:Scientific Reports} 6,
31708.

{pstd}
Seidman, S.B. (1983). Network structure and minimum degree. {it:Social Networks} 5(3), 269-287.

{pstd}
Batagelj, V., Zaversnik, M. (2003). An O(m) Algorithm for Cores Decomposition of Networks.
arXiv:cs/0310049.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/draw-the-groups/":Draw the groups}:
Circle the groups you see. Does the algorithm agree?
Then read {browse "https://nwcommands.org/tutorials/11-cohesion-subgroups/":Tutorial 11: Cohesion & Subgroups}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwcomponents}, {help nwcommunity}, {help nwdegree}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
