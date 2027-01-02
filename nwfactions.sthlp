{smcl}
{* *! version 1.0.0  31aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwfactions {hline 2}}Partition nodes into a specified number of cohesive factions{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwfactions}
[{it:{help netname}}]
{cmd:,}
{opth gen:erate(newvarname)}
[{opt groups(int)}
{opt replace}
{opt measure(binary|valued)}
{opt maxiter(int)}
{opt sym}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt sym}}On a directed network, analyse the symmetrized network (a tie counts in both directions, with the larger of its two values); without it a directed network with unreciprocated ties is
refused (error 198){p_end}
{synopt:{opt groups(int)}}Number of factions to partition nodes into; must be between 2 and the number of nodes; default = 2{p_end}
{synopt:{opth gen:erate(newvarname)}}{bf:Required.} Name of the Stata variable that stores each node's faction membership (1..{opt groups()}){p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opt measure(binary|valued)}}Whether tie VALUES enter the fitness calculation, or only tie presence/absence; default follows whether the network itself is valued{p_end}
{synopt:{opt maxiter(int)}}Maximum number of full local-search sweeps; default 100{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwfactions} implements UCINET's own classical "factions" technique: partition the nodes into
exactly {opt groups()} groups so as to MAXIMIZE the correlation between the observed tie matrix and
the ideal "factions" block pattern (every pair of nodes in the SAME group is tied; every pair in
DIFFERENT groups is not). This is the assortative-block-model sibling of {help nwcoreperiphery} -
the same fitness-correlation idea, generalized from a fixed 2-group core/periphery split (where the
ideal pattern is "at least one endpoint is core") to an arbitrary number of symmetric,
equally-treated groups (where the ideal pattern is "both endpoints share a group").

{pstd}
Optimized via greedy local search, the same general shape {help nwcommunity}'s own Louvain
algorithm and {help nwcoreperiphery} both already use: seed by sorting nodes by degree (descending)
and assigning them to groups round-robin (spreading high- and low-degree nodes evenly across every
group, rather than an arbitrary block split), then repeatedly try moving each node (fixed 1..n
order, for reproducibility) to every OTHER group, keeping whichever single move most improves the
fitness correlation, until a full sweep produces no further improvement or {opt maxiter()} sweeps
are reached. This is a greedy local optimum, not a guaranteed global one - the discrete factions
problem is combinatorial, the same character of problem Louvain's own greedy search already accepts
for modularity.

{pstd}
{bf:Starting partition.} Nodes with the same degree are taken in the order of their node number, so the same call
always gives the same partition. The fitness of a candidate move is computed from the total tie
weight inside the groups and the number of same-group pairs, which takes time proportional to the node's degree plus
the number of groups, not to the square of the number of nodes; {cmd:r(fitness)} agrees with a direct computation of
the correlation to rounding error (about 1e-15).


{title:Network types}

{pstd}
{bf:Directed:} refused (error 198) when some ties are not reciprocated, because the measure is defined for an undirected network; option {opt sym} analyses the symmetrized network (a tie counts in
both directions, with the larger of its
two values) and the output says so. A directed network whose ties are all reciprocated is the same as an undirected one and is analysed as such (the output says so). {bf:Valued:} the tie values are
used by default ({opt measure(valued)});
{opt measure(binary)} uses only the presence of ties. {bf:Two-mode:} not supported (error 6088; use {help nwproject}
first). {bf:Signed:} negative values are not treated specially. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The memory needed is proportional to the number of ties; no N-by-N matrix is built.


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwfactions flomarriage, groups(3) generate(_faction)}
	{cmd:. tab _faction}

{pstd}The adjacency matrix with the nodes ordered by faction, the factions as blocks ({help nwplotmatrix}):{p_end}
	{cmd:. nwplotmatrix flomarriage, sortby(_faction) group(_faction)}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(fitness)}}correlation between the observed network and the ideal factions block pattern (1 = perfect fit){p_end}
{synopt:{bf:r(groups)}}number of groups requested{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netgenerate)}}name of the generated faction-membership variable{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created.{p_end}

{title:References}

{pstd}
Borgatti, S.P., Everett, M.G., Freeman, L.C. (2002). {it:UCINET for Windows: Software for Social Network Analysis}. Analytic Technologies. (Factions routine)


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwcoreperiphery}, {help nwcommunity}, {help nwconcor}, {help nwlambda}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
