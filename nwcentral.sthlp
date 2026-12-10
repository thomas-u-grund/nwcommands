{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 19 22 2}{...}
{p2col :nwcentral {hline 2}}Information and subgraph centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcentral}
[{it:{help netname}}]
{cmd:,}
{opt mea:sure}({it:measure})
{opt gen:erate}({it:{help varname}})
[{opt bin:ary}
{opt replace}
{opt force}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mea:sure}({it:measure})}{bf:Required.} {bf:information} or {bf:subgraph}{p_end}
{synopt:{opt gen:erate}({it:{help varname}})}{bf:Required.} Variable name for the scores{p_end}
{synopt:{opt bin:ary}}ignore the tie values of a valued network: every tie that is not 0 counts as 1{p_end}
{synopt:{opt replace}}replace an existing {it:generate()} variable{p_end}
{synopt:{opt force}}run although the estimated time or memory is above the limit{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwcentral} calculates two centrality measures that no other command of the package gives and saves the scores of the nodes as one Stata
variable. The definitions and the numbers follow the R packages {cmd:sna} and {cmd:igraph}. The other classic measures are options of the commands for their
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


{title:Network types}

{pstd}
{bf:Directed:} symmetrized first, a tie in either direction counting with the larger of the two values; the output says so. {bf:Valued:} the values are used as weights
({cmd:sna::infocent} drops them when it symmetrizes a directed valued network; here the larger of the two values is used);
{bf:binary} ignores them ({cmd:igraph::subgraph_centrality} ignores weights too). {bf:Two-mode:} refused with error 6088 (project the network
with {help nw2project} first). {bf:Signed:} not checked. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Both measures work on dense n x n matrices; the command refuses a network whose matrices would need more memory
than the limit, or that would take more than a few minutes, and says what to use instead ({help nwevcent}, {help nwpagerank}, {help nwdegree}); option {bf:force} runs it anyway. With
2,000 nodes {bf:information} takes about 3 seconds and {bf:subgraph} 18 seconds.
{p_end}
{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwcentral} stores the following in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of nodes{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(network)}}name of the network{p_end}
{synopt:{cmd:r(measure)}}the measure{p_end}
{synopt:{cmd:r(generate)}}name of the new variable{p_end}
{p2colreset}{...}


{title:Examples}

	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwcentral gang, measure(information) generate(_info)}
	{cmd:. nwcentral gang, measure(subgraph) generate(_subg)}
	{cmd:. correlate _info _subg}


{title:References}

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
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
