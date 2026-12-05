{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 19 22 2}{...}
{p2col :nwcentral {hline 2}}Harmonic, stress, load, information, subgraph, alpha and Bonacich power centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcentral}
[{it:{help netname}}]
{cmd:,}
{opt mea:sure}({it:measure})
{opt gen:erate}({it:{help varname}})
[{opt be:ta(#)}
{opt al:pha(#)}
{opt exo(varname)}
{opt rev:erse}
{opt sym:metrize}
{opt bin:ary}
{opt stand:ardize}
{opt replace}
{opt force}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mea:sure}({it:measure})}{bf:Required.} One of {bf:harmonic}, {bf:stress}, {bf:load}, {bf:information}, {bf:subgraph}, {bf:alpha}, {bf:bonpow}{p_end}
{synopt:{opt gen:erate}({it:{help varname}})}{bf:Required.} Variable name for the scores{p_end}
{synopt:{opt be:ta(#)}}{bf:alpha} and {bf:bonpow}: the attenuation factor of the walks, default 1 (it may be negative){p_end}
{synopt:{opt al:pha(#)}}{bf:harmonic} on a valued network: the step cost of a tie is 1 / value^alpha, default 1{p_end}
{synopt:{opt exo(varname)}}{bf:alpha}: numeric variable with the exogenous source of each node (in node order), default 1 for every node{p_end}
{synopt:{opt rev:erse}}on a directed network, turn the ties around: {bf:harmonic} counts the distances to the node, {bf:alpha} and {bf:bonpow} the walks in the other direction{p_end}
{synopt:{opt sym:metrize}}on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values{p_end}
{synopt:{opt bin:ary}}ignore the tie values of a valued network: every tie that is not 0 counts as 1{p_end}
{synopt:{opt stand:ardize}}{bf:harmonic}: divide by the number of nodes minus 1{p_end}
{synopt:{opt replace}}replace an existing {it:generate()} variable{p_end}
{synopt:{opt force}}run although the estimated time or memory is above the limit{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwcentral} calculates seven centrality measures that are not covered by {help nwdegree}, {help nwcloseness},
{help nwbetween}, {help nwevcent} and {help nwpagerank} and saves the scores of the nodes as one Stata variable. The
definitions and the numbers follow the R packages {cmd:igraph} and {cmd:sna}.

{phang}
{bf:harmonic}. The sum of the inverse distances from the node to all other nodes, {it:sum_j 1 / d(i,j)}, with 1 / infinity = 0
for nodes that cannot be reached (Marchiori and Latora 2000; Boldi and Vigna 2014; {cmd:igraph::harmonic_centrality}). Unlike
closeness it is defined on a network that is not connected. Option {bf:standardize} divides by the number of nodes minus 1.

{phang}
{bf:stress}. The number of shortest paths between other pairs of nodes that run through the node (Shimbel 1953;
{cmd:sna::stresscent}). Every shortest path counts once, so a pair of nodes with several shortest paths adds each of them; the ends of a path do not
count. A directed network counts ordered pairs, an undirected network unordered pairs.

{phang}
{bf:load}. The load of Goh, Kahng and Kim (2001) as in {cmd:sna::loadcent}: every node sends one packet to every node it can reach; at each
node on the way the packets split in equal shares among the predecessors on shortest paths, so that load, unlike stress, shares a pair of
nodes with several shortest paths out in fractions. As {cmd:sna::loadcent} counts it, the packets sent and received by the node itself are
included, and every node holds one packet of its own: a node without ties has load 1, and in an undirected network every pair is counted in
both directions.

{phang}
{bf:information}. The information centrality of Stephenson and Zelen (1989), {cmd:sna::infocent}: the harmonic mean of the
information in all paths from the node, from the matrix {it:B} with {it:1 - a_ij} off the diagonal (1 where there is no tie) and 1 + the degree
on it; the score is 1 / (C_ii + (T - 2 R_i) / n) with C the inverse of {it:B}, T its trace, R_i its row sum and n the number of nodes. Nodes
without any tie score 0 (as in {cmd:sna}), and the matrix is built for the other nodes. A directed network is symmetrized first, with the larger of the two values.

{phang}
{bf:subgraph}. The subgraph centrality of Estrada and Rodriguez-Velazquez (2005), {cmd:igraph::subgraph_centrality}: the number of closed
walks of every length that start and end at the node, each weighted by 1 over the factorial of its length, which is the diagonal of the matrix exponential of the
adjacency matrix. A directed network is symmetrized first. A node without ties scores 1.

{phang}
{bf:alpha}. The alpha centrality of Bonacich and Lloyd (2001), {cmd:igraph::alpha_centrality}: {it:x = (I - beta A') x0}, the sum over walks that
end at the node of the exogenous source of the start node, each step attenuated by {it:beta}. The source {it:x0} is 1 for every node unless
{bf:exo()} gives another variable. {cmd:nwkatz} with option {bf:walks} gives the same numbers.

{phang}
{bf:bonpow}. The power centrality of Bonacich (1987), {cmd:sna::bonpow} and {cmd:igraph::power_centrality} (without rescaling): {it:(I - beta A)^-1 A 1}, scaled
so that the squares of the scores add up to the number of nodes. The attenuation factor {bf:beta()} can be negative: with a negative {bf:beta()} a node gains from the ties
to nodes that have few ties of their own (a position of power in exchange networks), with a positive one from ties to well-connected nodes. The score is built from
the ties the node sends; {bf:reverse} builds it from the ties it receives. {cmd:nwkatz} with option {bf:walks} gives {it:(I - beta A)^-1 1}, which is 1 + {it:beta} times the
unscaled score: the same ranking for a positive {bf:beta()}, the reverse ranking for a negative one, but not the numbers of {cmd:sna} or {cmd:igraph}.

{pstd}
{bf:alpha} and {bf:bonpow} need the matrix {it:I - beta A} to be invertible; the command stops with error 498 otherwise. The walk sum converges for
|{it:beta}| smaller than 1 over the largest absolute eigenvalue of the network; outside this range the values
are what the matrix expression gives, as in {cmd:igraph} and {cmd:sna}, and mean nothing as a count of walks.


{title:Network types}

{pstd}
{bf:Directed:} {bf:harmonic} follows the direction of the ties and measures the distances from the node ({bf:reverse}: to the node);
{bf:stress} and {bf:load} send along the direction of the ties; {bf:alpha} counts the walks that arrive at the node, {bf:bonpow} the walks that
start at it; {bf:information} and {bf:subgraph} symmetrize first; {bf:symmetrize} symmetrizes before every measure. The output states how the network was
analysed. {bf:Valued:} {bf:harmonic} uses the values as the strength of a tie, the distance of a step being 1 / value^{bf:alpha()} (as {help nwcloseness}; the result equals
{cmd:igraph::harmonic_centrality} with weights 1 / value^alpha); {bf:information}, {bf:subgraph}, {bf:alpha} and {bf:bonpow} use the values as weights; {bf:stress} and {bf:load} use the shortest paths of
the network without values (as {cmd:sna} does); {bf:binary} ignores the values everywhere. {bf:Two-mode:} refused with error 6088 (project the network
with {help nw2project} first). {bf:Signed:} not checked. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{bf:harmonic}, {bf:stress} and {bf:load} search from every node (Mata; about 3 million tie visits per second): a network with 2,000 nodes and
10 ties per node takes about 7, 13 and 17 seconds. The valued {bf:harmonic} searches with a plain distance scan and is refused above 5,000 nodes.
{bf:information}, {bf:subgraph}, {bf:alpha} and {bf:bonpow} work on dense n x n matrices; the command refuses a network whose matrices would need more memory
than the limit, or that would take more than a few minutes, and says what to use instead ({help nwevcent}, {help nwpagerank}, {help nwdegree}); option {bf:force} runs it anyway. With
2,000 nodes {bf:information} takes about 3 seconds, {bf:subgraph} 18 seconds and {bf:alpha} and {bf:bonpow} under 1 second.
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
	{cmd:. nwcentral gang, measure(harmonic) generate(_harm) standardize}
	{cmd:. nwcentral gang, measure(stress) generate(_stress)}
	{cmd:. nwcentral gang, measure(load) generate(_load)}
	{cmd:. nwcentral gang, measure(information) generate(_info)}
	{cmd:. nwcentral gang, measure(subgraph) generate(_subg)}
	{cmd:. nwcentral gang, measure(alpha) beta(0.05) generate(_alpha)}
	{cmd:. nwcentral gang, measure(bonpow) beta(-0.05) generate(_bonpow)}
	{cmd:. nwcentral gang, measure(bonpow) beta(0.05) generate(_bonpow2)}
	{cmd:. correlate _bonpow _bonpow2 _harm _info}


{title:References}

{pstd}
Bonacich, P. (1987). Power and centrality: a family of measures. {it:American Journal of Sociology} 92(5), 1170-1182.

{pstd}
Bonacich, P. and Lloyd, P. (2001). Eigenvector-like measures of centrality for asymmetric relations. {it:Social Networks} 23(3), 191-201.

{pstd}
Boldi, P. and Vigna, S. (2014). Axioms for centrality. {it:Internet Mathematics} 10(3-4), 222-262.

{pstd}
Estrada, E. and Rodriguez-Velazquez, J.A. (2005). Subgraph centrality in complex networks. {it:Physical Review E} 71, 056103.

{pstd}
Goh, K.-I., Kahng, B. and Kim, D. (2001). Universal behavior of load distribution in scale-free networks. {it:Physical Review Letters} 87, 278701.

{pstd}
Marchiori, M. and Latora, V. (2000). Harmony in the small-world. {it:Physica A} 285, 539-546.

{pstd}
Shimbel, A. (1953). Structural parameters of communication networks. {it:Bulletin of Mathematical Biophysics} 15, 501-507.

{pstd}
Stephenson, K. and Zelen, M. (1989). Rethinking centrality: methods and examples. {it:Social Networks} 11(1), 1-37.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwdegree}, {help nwcloseness}, {help nwbetween}, {help nwevcent}, {help nwkatz}, {help nwpagerank}, {help nwpncent}, {help nwhits}

{hline}
{pstd}{it:nwcommands version 3.44.0, 5 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
