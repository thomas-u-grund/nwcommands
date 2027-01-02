{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwevcent {hline 2}}Eigenvector centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwevcent}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:{help varname}})
[{opt sym}
{opt nosym}
{opt out}
{opt weighted}
{opt replace}
{opt bin:ary}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:{help varname}})}{bf:Required.} Variable name for eigenvector centrality scores{p_end}
{synopt:{opt sym}}on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values{p_end}
{synopt:{opt out}}on a directed network, the score of a node is built from the nodes it sends ties to (the out-ties) instead of the nodes that send ties to it (the default, as
{cmd:igraph::eigen_centrality(directed = TRUE)}){p_end}
{synopt:{opt nosym}}the default and accepted for backward compatibility: the ties of a directed network keep their direction{p_end}
{synopt:{opt weighted}}use the tie values of a valued network; redundant, this is the default (kept for compatibility){p_end}
{synopt:{opt replace}}replace existing {it:generate()} variable{p_end}
{synopt:{opt bin:ary}}Ignore the tie values of a valued network (by default they are used){p_end}


{title:Description}

{pstd}
Calculates eigenvector centrality for each node {it:i} in a netwwork and
saves the result as a Stata variable. It assigns relative scores to all nodes in the network
based on the concept that connections to high-scoring nodes contribute more to the score of
the node in question than equal connections to low-scoring nodes.

{pstd}
By default, a valued network is calculated on the tie values themselves, so that stronger ties
contribute proportionally more, matching the standard weighted generalization of eigenvector
centrality (Newman 2004, Bonacich power centrality). Option {bf:binary} instead dichotomizes the
network before calculation (any nonzero, non-missing tie value counts as a tie, regardless of
magnitude). {bf:weighted} is redundant and has no effect on an unvalued network (there is nothing
to weight by).

{pstd}
Eigenvector centrality is only defined for connected networks; for a directed network the (strongly) connected case is the well-defined one: if some nodes cannot be reached from the others along the
ties, the scores of the nodes outside
the dominant strongly connected part are 0 or tiny, as in igraph (which also needs a strongly connected network for a unique result).

{pstd}
With a {help netlist} the command runs once for each network and creates {it:name}_{it:netname},
where {it:name} is the name given in {opt generate()}.
A network named twice is run once. No variable is written when one of the names is already taken (without {opt replace}) or when the command fails for one of the networks.{p_end}


{title:Network types}

{pstd}
{bf:Directed:} the direction of the ties is used: the score of a node is built from the nodes that send ties to it (the in-ties, as {cmd:igraph::eigen_centrality(directed = TRUE)}; checked on the
strongly connected Lazega advice network,
1e-8), and {opt out} builds it from the nodes it sends ties to; {opt sym} symmetrizes first (the larger of the two directions of a tie); {opt nosym} is the default and is accepted for backward
compatibility. The output says whether the
network was analysed as directed, undirected or symmetrized. {bf:Valued:} the
tie values are used by default ({opt weighted} is redundant); {opt binary} ignores them. {bf:Two-mode:} same as for
the bipartite graph read as a one-mode network. {bf:Signed:} not checked. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The power iteration runs in the compiled graph plugin (the native kernel of {cmd:nwcommands}) when the plugin of your platform has it,
and in Mata otherwise; both give the same result (they differ by less than 1e-10 relative).
{p_end}
{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Examples}

	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwevcent gang, generate(_evcent)}
	{cmd:. sum _evcent}
	{cmd:. nwevcent gang, generate(_evcent_w) weighted}


{title:References}

{pstd}
Newman, M.E.J. (2004). Analysis of weighted networks. {it:Physical Review E} 70, 056131.

{pstd}
Bonacich, P. (1972). Factoring and weighting approaches to status scores and clique identification.
{it:Journal of Mathematical Sociology} 2(1), 113-120.


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(ev_central)}}Freeman's eigenvector centralization (igraph {it:centr_eigen}): the sum of the differences between the largest score and every score, scores scaled to a maximum of 1,
divided by n - 2 (undirected) or n - 1 (directed){p_end}
{p2colreset}{...}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/most-important/":Who is most important?}:
Point at the most important person. Then see four measures disagree.
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwcloseness}, {help nwbetween}, {help nwdegree}, {help nwpagerank}, {help nwkatz}, {help nwcentral}, {help nwprestige}

{hline}
{pstd}{it:nwcommands version 3.68.0, 2 January 2027} ({help nwversion:check your installed version}){p_end}{* nwversion}
