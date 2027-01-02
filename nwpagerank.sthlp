{smcl}
{* *! version 1.0.0  31aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwpagerank {hline 2}}PageRank centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwpagerank}
[{it:{help netname}}]
{cmd:,}
{opth gen:erate(newvarname)}
[{opt replace}
{opt damp:ing(real)}
{opt maxiter(int)}
{opt tol(real)}
{opt silent}
{opt bin:ary}
{opth pers:onalized(varname)}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth gen:erate(newvarname)}}{bf:Required.} Name of the Stata variable that stores each node's PageRank score{p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opt damp:ing(real)}}Probability of following a tie rather than jumping to a uniformly-random node; must be strictly between 0 and 1; default = 0.85 (Page and Brin's own original value){p_end}
{synopt:{opt maxiter(int)}}Maximum power-iteration sweeps; default 1000{p_end}
{synopt:{opt tol(real)}}Convergence tolerance; default 1e-10{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}
{synopt:{opt bin:ary}}Ignore the tie values of a valued network (by default they are used){p_end}
{synopt:{opth pers:onalized(varname)}}personalised PageRank (igraph {it:personalized}): the surfer jumps, and leaves a node without outgoing ties, to the nodes in proportion to this nonnegative
variable (one value per node, row {it:i} for node {it:i}) instead of uniformly{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwpagerank} computes Page and Brin's (1998) PageRank centrality: the stationary distribution
of a "random surfer" who, at each step, either follows a uniformly-random OUTGOING tie from the
current node (with probability {opt damping()}) or jumps to a uniformly-random node anywhere in the
network (with probability 1 - {opt damping()}). Every node's own score is the long-run PROPORTION
of time the surfer spends there - the {opt generate()} variable always sums to exactly 1 across all
nodes.

{pstd}
Genuinely different from {help nwevcent} (this package's own existing eigenvector centrality):
PageRank works directly on DIRECTED networks with no symmetrization, has no scale ambiguity (the
damping term guarantees a unique stationary distribution even on a network eigenvector centrality
would otherwise reject as not strongly connected - see that command's own documented limitation),
and explicitly handles "dangling" nodes (zero out-degree): a real random surfer stranded there
cannot follow any tie, so PageRank's own construction redistributes that node's own probability
mass UNIFORMLY across every node in the network on the next step (Page and Brin's own original
fix, not an approximation) - {opt generate()}'s own values still sum to exactly 1 even when such
nodes exist.

{pstd}
Computed via sparse power iteration - no dense n x n matrix is ever materialized, matching the same
scalability discipline this package's own sparse-backend commands ({help nwkcore},
{help nwevcent}) already follow.

{pstd}
With a {help netlist} the command runs once for each network and creates {it:name}_{it:netname},
where {it:name} is the name given in {opt generate()}.
A network named twice is run once. No variable is written when one of the names is already taken (without {opt replace}) or when the command fails for one of the networks.{p_end}


{title:Network types}

{pstd}
{bf:Directed:} ties are followed in their direction. {bf:Valued:} the surfer follows a tie with probability w_ij / s_i
by default; {opt binary} ignores the values. {bf:Two-mode:} same as for the bipartite graph read as a one-mode
network. {bf:Signed:} not checked. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The power iteration runs in the compiled graph plugin (the native kernel of {cmd:nwcommands}) when the plugin of your platform has it,
and in Mata otherwise; both give the same scores (to the last digits). The work is the number of ties times the number of iterations.
{p_end}
{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwpagerank flomarriage, generate(_pagerank)}
	{cmd:. gsort -_pagerank}
	{cmd:. list _nwnode _pagerank in 1/5}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(generate)}}name of the generated PageRank variable{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:References}

{pstd}
Page, L., Brin, S., Motwani, R., Winograd, T. (1998). The PageRank Citation Ranking: Bringing Order to the Web. Stanford InfoLab Technical Report.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwevcent}, {help nwrandomwalk}, {help nwbetween}, {help nwcloseness}, {help nwprestige}

{hline}
{pstd}{it:nwcommands version 3.67.0, 2 January 2027} ({help nwversion:check your installed version}){p_end}{* nwversion}
