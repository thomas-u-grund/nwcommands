{smcl}
{* *! version 1.0.0  31aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwmaxflow {hline 2}}Maximum flow and minimum cut between two nodes{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwmaxflow}
[{it:{help netname}}]
{cmd:,}
{opt source(nodename)}
{opt sink(nodename)}
[{opt weight:ed}
{opth gen:erate(newvarname)}
{opt replace}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt source(nodename)}}The flow's own origin node{p_end}
{synopt:{opt sink(nodename)}}The flow's own destination node{p_end}
{synopt:{opt weight:ed}}Use tie VALUES as edge capacities instead of a uniform capacity of 1 per tie{p_end}
{synopt:{opth gen:erate(newvarname)}}Save a 0/1 variable marking which nodes are on the SOURCE side of the minimum cut{p_end}
{synopt:{opt replace}}Replace an existing variable of the same name{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwmaxflow} computes the maximum flow (and, by the max-flow/min-cut theorem, the minimum edge
cut) between {opt source()} and {opt sink()} via the standard Edmonds-Karp augmenting-path
algorithm - the same generic max-flow primitive this package's own {help nwlambda} (pairwise edge
connectivity) and {help nwkcomponents} (vertex connectivity, via a node-splitting reduction) already
build on internally. By default every existing tie has capacity 1, regardless of its own tie value
(so max-flow reduces to counting edge-disjoint paths - the same quantity {help nwlambda} computes
for every pair at once). With {opt weighted}, tie VALUES are used as capacities instead - useful
when a network's own tie strength genuinely represents a throughput/capacity (e.g. trade volume,
bandwidth, transaction size).

{pstd}
{opth gen:erate(newvarname)} marks which nodes remain reachable from {opt source()} in the FINAL
residual graph once the flow has converged - the standard max-flow/min-cut construction. Every
existing tie from a marked (1) node to an unmarked (0) node is one of the edges in the minimum cut;
{cmd:r(cutedges)} reports how many such edges exist, without requiring {opt generate()} to be given
just to see the count.

{pstd}
For a DIRECTED network, capacities are directional (a tie A->B only lets flow move A to B, matching
the underlying idea that a directed relation only "carries" one way); an undirected network's own
symmetric tie matrix already represents capacity in both directions naturally, needing no special
handling.


{title:Network types}

{pstd}
{bf:Directed:} directions are used. {bf:Valued:} each tie has capacity 1 by default and the output says so; {opt weighted} uses the tie
values as capacities (the default of {cmd:igraph::max_flow} is to use a {cmd:capacity} edge attribute when present). {bf:Two-mode:} same as for the bipartite graph read as a one-mode
network. {bf:Signed:} a
negative capacity has no meaning. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
A network held as stored ties is handled arc by arc, without {it:n}-by-{it:n} capacity and flow matrices. The result (flow value, source side of
the minimum cut, number of cut ties) is the same as that of the matrix route.


{title:Examples}

	{cmd:. nwset, mat((0,2,1,0\0,0,1,1\0,0,0,2\0,0,0,0)) name(flownet) directed valued labs(A,B,C,D)}
	{cmd:. nwmaxflow flownet, source(A) sink(D) weighted generate(cutside)}
	{cmd:. nwmaxflow flownet, source(A) sink(D)}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(maxflow)}}the maximum flow value{p_end}
{synopt:{bf:r(cutedges)}}number of edges in the minimum cut{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(source)}}the source node requested{p_end}
{synopt:{bf:r(sink)}}the sink node requested{p_end}


{title:References}

{pstd}
Ford, L.R., Fulkerson, D.R. (1956). Maximal flow through a network. {it:Canadian Journal of Mathematics} 8, 399-404.

{pstd}
Edmonds, J., Karp, R.M. (1972). Theoretical improvements in algorithmic efficiency for network flow
problems. {it:Journal of the ACM} 19(2), 248-264.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwmatching}, {help nwlambda}, {help nwkcomponents}, {help nwbridges}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
