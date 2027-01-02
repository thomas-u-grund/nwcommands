{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwhits {hline 2}}Hubs and authorities{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwhits}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:stub})
[{opt bin:ary}
{opt maxone}
{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:stub})}{bf:Required.} Stub of the two new variables: {it:stub}{bf:_hub} (hub score) and {it:stub}{bf:_aut} (authority score){p_end}
{synopt:{opt bin:ary}}ignore the tie values of a valued network: every tie that is not 0 counts as 1{p_end}
{synopt:{opt maxone}}scale each set of scores so that its largest score is 1 (the default is unit length){p_end}
{synopt:{opt replace}}replace existing variables{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwhits} calculates the hub and authority scores of Kleinberg (1999) for the nodes of a directed network and
saves them as Stata variables. A good hub is a node that sends ties to good authorities, and a good authority is
a node that receives ties from good hubs. With {it:A} the matrix of the ties, the hub scores are the leading
eigenvector of {it:A A'} and the authority scores the leading eigenvector of {it:A' A}. The scores are
non-negative.

{pstd}
The scores are scaled to unit length (the squares of the scores sum to 1), as {cmd:xucinet::xhubsauthorities} in R
and UCINET do. Option {opt maxone} scales the largest score of each variable to 1 instead, as
{cmd:igraph::hits_scores(scale = TRUE)} does; the two scalings differ only by a constant factor. The two variables
are scaled separately.

{pstd}
On an undirected network the hub and the authority scores are equal, and equal to the eigenvector centrality
({help nwevcent}). A node without ties has the score 0.

{pstd}
A valued network is analysed with its tie values (a tie of 3 counts three times a tie of 1); option {opt binary}
ignores them. Missing ties are treated as 0 and their number is shown. The result is unique only when the
leading eigenvalue of {it:A A'} is a single eigenvalue (on an undirected network without negative values: the
largest eigenvalue of {it:A}, so that bipartite and two-mode networks have unique scores). When, for example, the
network consists of separate parts that are equally strong, the scores are not determined by the network and
{cmd:nwhits} says so ({cmd:r(degenerate)}).

{pstd}
With a {help netlist} the command runs once for each network and creates {it:name}_{it:netname}_hub and {it:name}_{it:netname}_aut,
where {it:name} is the name given in {opt generate()}.
A network named twice is run once. No variable is written when one of the names is already taken (without {opt replace}) or when the command fails for one of the networks.{p_end}


{title:Network types}

{pstd}
{bf:Directed:} the direction of the ties is used. {bf:Undirected:} hubs equal authorities. {bf:Valued:} the tie
values are used, {opt binary} ignores them. {bf:Signed:} negative values are used as they are, which is not the
meaning the measure was built for. {bf:Two-mode:} the network is read as the
bipartite graph. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The scores are found by power iteration on the stored ties, so the memory needed grows with the number of ties and not with
the square of the number of nodes (a directed network of 10,000 nodes with 100,000 ties takes about a second). For all
commands at network sizes of 1,000 to
100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwhits} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(N)}}number of nodes{p_end}
{synopt:{cmd:r(lambda)}}the leading eigenvalue of {it:A A'} (the square of the largest singular value of {it:A}){p_end}
{synopt:{cmd:r(degenerate)}}1 if that eigenvalue is not unique, 0 otherwise{p_end}
{synopt:{cmd:r(network)}}name of the network{p_end}
{synopt:{cmd:r(hub)}, {cmd:r(authority)}}names of the two variables{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:Examples}

	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwhits samplike, generate(h)}
	{cmd:. sum h_hub h_aut}
	{cmd:. nwhits samplike, generate(g) maxone}


{title:References}

{pstd}
Kleinberg, J.M. (1999). Authoritative sources in a hyperlinked environment. {it:Journal of the ACM} 46(5), 604-632.

{pstd}
The numbers follow {cmd:xucinet::xhubsauthorities} (Borgatti, Agneessens and Everett) and agree with
{cmd:igraph::hits_scores} after rescaling.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwevcent}, {help nwpagerank}, {help nwkatz}, {help nwdegree}, {help nwpncent}

{hline}
{pstd}{it:nwcommands version 3.67.0, 2 January 2027} ({help nwversion:check your installed version}){p_end}{* nwversion}
