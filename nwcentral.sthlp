{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 19 22 2}{...}
{p2col :nwcentral {hline 2}}Information, subgraph and current-flow centrality, VoteRank and trophic levels{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcentral}
[{it:{help netname}}]
{cmd:,}
{opt mea:sure}({it:measure})
{opt gen:erate}({it:{help varname}})
[{opt bin:ary}
{opt top(#)}
{opt replace}
{opt force}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mea:sure}({it:measure})}{bf:Required.} {bf:information}, {bf:subgraph}, {bf:currentflow}, {bf:voterank} or {bf:trophic}{p_end}
{synopt:{opt gen:erate}({it:{help varname}})}{bf:Required.} Variable name for the scores{p_end}
{synopt:{opt bin:ary}}ignore the tie values of a valued network: every tie that is not 0 counts as 1{p_end}
{synopt:{opt top(#)}}{bf:voterank}: the number of nodes to elect; the default is as many as receive a vote{p_end}
{synopt:{opt replace}}replace an existing {it:generate()} variable{p_end}
{synopt:{opt force}}run although the estimated time or memory is above the limit{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwcentral} calculates centrality and position measures that no other command of the package gives and saves the values of the nodes as one Stata
variable. {bf:information} and {bf:subgraph} follow the R packages {cmd:sna} and {cmd:igraph}; {bf:currentflow}, {bf:voterank} and {bf:trophic} follow Python's NetworkX. The other classic measures are
options of the commands for their
family: {bf:harmonic} centrality is an option of {help nwcloseness}, {bf:stress} and {bf:load} centrality are options of {help nwbetween}, and Bonacich power
centrality and alpha centrality are given by {help nwkatz}.

{phang}
{bf:information}. The information centrality of Stephenson and Zelen (1989), {cmd:sna::infocent}: the harmonic mean of the
information in all paths from the node, from the matrix {it:B} with {it:1 - a_ij} off the diagonal (1 where there is no tie) and 1 + the degree
on it; the score is 1 / (C_ii + (T - 2 R_i) / n) with C the inverse of {it:B}, T its trace, R_i its row sum and n the number of nodes. Nodes
without any tie score 0 (as in {cmd:sna}), and the matrix is built for the other nodes. A directed network is symmetrized first, with the larger of the two values.
The command stops with error 498 when the matrix is singular, which is the case when the network is not connected (the isolates apart): the information centrality of Stephenson and Zelen is defined
for a connected network. Both measures need a network of at least two nodes (error 198).

{phang}
{bf:subgraph}. The subgraph centrality of Estrada and Rodriguez-Velazquez (2005), {cmd:igraph::subgraph_centrality}: the number of closed
walks of every length that start and end at the node, each weighted by 1 over the factorial of its length, which is the diagonal of the matrix exponential of the
adjacency matrix. A directed network is symmetrized first. A node without ties scores 1.

{phang}
{bf:currentflow}. Current-flow (random-walk) betweenness (Newman 2005; Brandes and Fleischer 2005): the network is read as an electrical circuit in which a tie of value w is a
conductor with conductance w; for every pair of other nodes one unit of current flows from one to the other, and the score is the average current that passes through the node, so that it
also counts paths that are not the shortest. The values lie between 0 and 1 (normalized by ({it:n} - 1)({it:n} - 2)/2). A directed network is symmetrized first, with the larger of the two
values. The network must be connected (error 498 otherwise); tie values must not be negative.

{phang}
{bf:voterank}. VoteRank (Zhang et al. 2016) picks a set of spreaders one at a time. Every node starts with voting ability 1 and votes for its neighbours; the node with the most votes is
elected, its own ability is set to 0 and the ability of its neighbours is lowered by 1 over the average degree. The variable holds the order of election (1 = first) and is missing for a node
that was never elected: the election stops when no node receives a vote, or after {opt top(#)} nodes. In a directed network a node is elected by the votes of the nodes it sends ties to (as
NetworkX). Tie values are ignored. Of nodes with the same number of votes the one that comes first in the network is elected.

{phang}
{bf:trophic}. Trophic levels of a directed network (Levine 1980; Johnson et al. 2014), ties pointing from prey to predator: a basal node (no incoming ties) has level 1, every other node 1 plus
the average level of the nodes that send ties to it, weighted by the tie values. {bf:r(incoherence)} is the trophic incoherence: the standard deviation over all ties of the difference between
the level of the receiver and of the sender (0 for a perfectly layered network). Every node must be reachable from a basal node along the ties (error 498 otherwise; a network
without a basal node, such as a cycle, has no trophic levels). The network must be directed (error 198).
Self-loops are ignored by all three measures.


{title:Network types}

{pstd}
{bf:Directed:} symmetrized first, a tie in either direction counting with the larger of the two values; the output says so. {bf:Valued:} the values are used as weights
({cmd:sna::infocent} drops them when it symmetrizes a directed valued network; here the larger of the two values is used);
{bf:binary} ignores them ({cmd:igraph::subgraph_centrality} ignores weights too). {bf:Two-mode:} refused with error 6088 (project the network
with {help nw2project} first). {bf:Signed:} {bf:currentflow} and {bf:trophic} refuse negative values (error 498); the others do not check. {bf:Missing ties:} treated as 0; the output gives their
number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{bf:information}, {bf:subgraph} and {bf:currentflow} work on dense n x n matrices; the command refuses a network whose matrices would need more memory
than the limit, or that would take more than a few minutes, and says what to use instead ({help nwevcent}, {help nwpagerank}, {help nwdegree}); option {bf:force} runs it anyway. With
2,000 nodes {bf:information} takes about 3 seconds and {bf:subgraph} 18 seconds.
{bf:currentflow} takes about 0.3 seconds with 1,000 nodes and 2 seconds with 2,000 (mean degree 8; a dense network takes longer). {bf:voterank} and {bf:trophic} work on the ties and are fast at any
size. {bf:currentflow}, {bf:voterank} and {bf:trophic} need the compiled plugin.
{p_end}
{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwcentral} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of nodes{p_end}
{synopt:{cmd:r(elected)}}number of nodes elected ({bf:voterank}){p_end}
{synopt:{cmd:r(incoherence)}}trophic incoherence ({bf:trophic}){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(network)}}name of the network{p_end}
{synopt:{cmd:r(measure)}}the measure{p_end}
{synopt:{cmd:r(generate)}}name of the new variable{p_end}
{p2colreset}{...}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:Examples}

	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwcentral gang, measure(information) generate(_info)}
	{cmd:. nwcentral gang, measure(subgraph) generate(_subg)}
	{cmd:. correlate _info _subg}
	{cmd:. nwcentral gang, measure(voterank) top(5) generate(_vote)}
	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwdropnodes flomarriage, nodes(pucci)}
	{cmd:. nwcentral flomarriage, measure(currentflow) generate(_cf)}


{title:References}

{pstd}
Brandes, U. and Fleischer, D. (2005). Centrality measures based on current flow. {it:STACS 2005}, Lecture Notes in Computer Science 3404, 533-544.

{pstd}
Johnson, S., Dominguez-Garcia, V., Donetti, L. and Munoz, M.A. (2014). Trophic coherence determines food-web stability. {it:PNAS} 111, 17923-17928.

{pstd}
Levine, S. (1980). Several measures of trophic structure applicable to complex food webs. {it:Journal of Theoretical Biology} 83, 195-207.

{pstd}
Newman, M.E.J. (2005). A measure of betweenness centrality based on random walks. {it:Social Networks} 27, 39-54.

{pstd}
Zhang, J.-X., Chen, D.-B., Dong, Q. and Zhao, Z.-D. (2016). Identifying a set of influential spreaders in complex networks. {it:Scientific Reports} 6, 27823.

{pstd}
Estrada, E. and Rodriguez-Velazquez, J.A. (2005). Subgraph centrality in complex networks. {it:Physical Review E} 71, 056103.

{pstd}
Stephenson, K. and Zelen, M. (1989). Rethinking centrality: methods and examples. {it:Social Networks} 11(1), 1-37.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwdegree}, {help nwcloseness}, {help nwbetween}, {help nwevcent}, {help nwkatz}, {help nwpagerank}, {help nwpncent}, {help nwhits}, {help nwprestige}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
