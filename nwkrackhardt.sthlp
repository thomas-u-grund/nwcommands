{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_cohesion:[NW-2.6.2] Cohesion, components and subgroups}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwkrackhardt {hline 2}}Krackhardt's measures of hierarchy{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwkrackhardt}
[{it:{help netname}}]
[{cmd:,}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwkrackhardt} calculates the four measures with which Krackhardt (1994) describes how far the ties of a directed
network form a hierarchy. Each measure runs from 0 to 1.

{phang2}
{bf:Connectedness} is the share of the pairs of nodes that are joined by a path when the direction of the ties is
ignored: the sum over the weak components of {it:c}({it:c} - 1)/2, divided by {it:n}({it:n} - 1)/2. It is 1 when the
network is in one piece.

{phang2}
{bf:Hierarchy} is 1 minus the share of mutual pairs among the pairs of nodes of which at least one can reach the other
along a directed path. It is 1 when whoever can reach another node cannot be reached by it, as in a tree of command
that points away from the top. The result is not defined (shown as .) when no node can reach another.

{phang2}
{bf:Efficiency} is 1 minus the surplus of ties over the minimum that keeps every component in one piece:
1 - (number of ties - sum of ({it:c} - 1)) / sum of ({it:c} - 1)^2. It is 1 when the network has no more ties than a
tree needs. Ties from a node to itself are ignored.

{phang2}
{bf:LUBness} (least upper bound) is 1 minus the share of the pairs of nodes in a weak component of at least three nodes
that have no least upper bound: of all the nodes from which both can be reached, one that can reach every other. It is 1
when every two nodes have a common superior that stands under all other common superiors.

{pstd}
The command also stores a second measure of hierarchy that {cmd:sna::hierarchy} gives by default,
{cmd:r(hierarchy_recip)}: 1 minus the share of the pairs of nodes in which the two nodes are tied in both
directions or not at all, that is, the share of the pairs with exactly one tie.

{pstd}
A tie counts as present when its value is not 0, so the values of a valued network are ignored; missing ties are treated
as 0 and their number is shown. The measures are defined for directed networks. On an undirected network every tie is read
as a tie in both directions, which is also what {cmd:sna} does with a symmetric matrix: hierarchy is then 0.


{title:Network types}

{pstd}
{bf:Directed:} the direction of the ties is used. {bf:Undirected:} every tie counts in both directions. {bf:Valued:}
a tie is present or absent. {bf:Signed:} a negative value is a tie, which is not the meaning the measures were
built for. {bf:Two-mode:} refused with error 6088. {bf:Missing ties:} treated as 0; the output gives their number.
See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The calculation uses the dense matrix of the network and its reachability matrix (about five {it:n} x {it:n} matrices),
and the search for least upper bounds takes time of the order of {it:n}^4 in the worst case. A network whose dense
matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwkrackhardt} stores in {cmd:r()}:

{synoptset 22 tabbed}{...}
{synopt:{cmd:r(N)}}number of nodes{p_end}
{synopt:{cmd:r(connectedness)}}connectedness{p_end}
{synopt:{cmd:r(hierarchy)}}hierarchy (reachability); missing if not defined{p_end}
{synopt:{cmd:r(hierarchy_recip)}}1 minus the dyadic reciprocity{p_end}
{synopt:{cmd:r(efficiency)}}efficiency; missing if not defined{p_end}
{synopt:{cmd:r(lubness)}}LUBness; missing if no component has three nodes{p_end}
{synopt:{cmd:r(network)}}name of the network{p_end}


{title:Examples}

	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwkrackhardt samplike}
	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwkrackhardt lazega_adv}
	{cmd:. display r(efficiency)}


{title:References}

{pstd}
Krackhardt, D. (1994). Graph theoretical dimensions of informal organizations. In K.M. Carley and M.J. Prietula (eds.),
{it:Computational Organization Theory}, 89-111. Hillsdale, NJ: Lawrence Erlbaum.

{pstd}
The numbers follow {cmd:sna::connectedness}, {cmd:sna::hierarchy}, {cmd:sna::efficiency} and {cmd:sna::lubness} in R
(Butts, 2008, {it:Journal of Statistical Software} 24(6)).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwdyads}, {help nwtriads}, {help nwcohesion}, {help nwkcensus}, {help nwprestige}

{hline}
{pstd}{it:nwcommands version 3.44.0, 5 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
