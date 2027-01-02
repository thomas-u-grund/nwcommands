{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 18 23 2}{...}
{p2col :nwpncent {hline 2}}PN centrality of signed networks{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwpncent}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:{help varname}})
[{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:{help varname}})}{bf:Required.} Name of the new variable that stores the PN centrality{p_end}
{synopt:{opt replace}}replace an existing variable{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwpncent} calculates the positive-negative (PN) centrality of Everett and Borgatti (2014) for a network with
positive and negative ties (liking and disliking, alliance and conflict, trust and distrust) and saves it as a Stata
variable. Positive and negative ties are read from the signs of the tie values.

{pstd}
With {it:A} the symmetrized tie matrix, in which every negative tie counts twice as much as its value, and
beta = -1 / (2 ({it:n} - 1)), the scores are the row sums of the inverse of ({it:I} + beta {it:A}), that is the
solution {it:c} of ({it:I} + beta {it:A}) {it:c} = 1. A node with many positive ties and few negative ties has a high
score; the negative ties of its neighbours, and of their neighbours, lower it. The values of the scores depend on
the size of the network and have no natural scale: compare them within one network. A node without ties has the
score 1.

{pstd}
The measure is defined for symmetric data. A directed network is symmetrized by the larger of the two values of
every pair, as in UCINET: a negative tie then counts only when the tie in the other direction is also negative, and
a negative tie that is answered by no tie at all is lost. The output says so. A network without any negative tie
gives scores that are well defined but not what PN centrality was built for; the output says so as well.
The network must have at least two nodes. If the matrix cannot be inverted the command stops with error 498.

{pstd}
Missing ties are treated as 0 before the network is symmetrized, and their number is shown. (xucinet's
{cmd:xpncentrality} in R symmetrizes first and turns a pair with a missing value in one direction into 0; the two
agree whenever no pair has a missing tie in only one direction.)

{pstd}
The {it:degree} of the negative ties of a node is not a separate command: build the network of the negative ties and
use {help nwdegree} on it, see the example.

{pstd}
With a {help netlist} the command runs once for each network and creates {it:name}_{it:netname},
where {it:name} is the name given in {opt generate()}.
A network named twice is run once. No variable is written when one of the names is already taken (without {opt replace}) or when the command fails for one of the networks.{p_end}


{title:Network types}

{pstd}
{bf:Signed:} this is the command for them. {bf:Directed:} symmetrized by the larger value. {bf:Undirected:} used as it
is. {bf:Valued:} the tie values are the weights; negative values are doubled. {bf:Two-mode:} the network is read as the
bipartite graph. {bf:Missing ties:} treated as 0. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The system of {it:n} equations is solved by iteration on the stored ties (10,000 nodes with 10 ties per node take under a second). Only a network whose
ties are so strong that the iteration cannot converge is solved with the dense matrix; if its dense matrices would need more memory
than the limit of the suite (12 GB, about 22,000 nodes) it is refused with error 484. For all commands at network sizes
of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwpncent} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(N)}}number of nodes{p_end}
{synopt:{cmd:r(beta)}}beta, -1/(2(n-1)){p_end}
{synopt:{cmd:r(negweight)}}the weight of the negative ties, 2{p_end}
{synopt:{cmd:r(npos)}, {cmd:r(nneg)}}number of positive and of negative tie pairs after symmetrization{p_end}
{synopt:{cmd:r(network)}, {cmd:r(generate)}}name of the network and of the new variable{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:Examples}

{pstd}
A small signed network and its PN centrality:

	{cmd:. nwset, mat((0,1,-1,0\1,0,1,-1\-1,1,0,1\0,-1,1,0)) name(sg) undirected labs(A,B,C,D)}
	{cmd:. nwpncent sg, generate(pn)}

{pstd}
The degree of the negative ties, with {cmd:nwgenerate} building the network of the negative ties:

	{cmd:. nwgenerate neg = (sg < 0)}
	{cmd:. nwdegree neg, generate(negdeg)}


{title:References}

{pstd}
Everett, M.G. and Borgatti, S.P. (2014). Networks containing negative ties. {it:Social Networks} 38, 111-120.

{pstd}
The numbers agree with {cmd:xucinet::xpncentrality} (Borgatti, Agneessens and Everett), which follows UCINET.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwdegree}, {help nwevcent}, {help nwkatz}, {help nwbalance}, {help nwhits}

{hline}
{pstd}{it:nwcommands version 3.68.0, 2 January 2027} ({help nwversion:check your installed version}){p_end}{* nwversion}
