{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwconcor {hline 2}}CONCOR structural-equivalence blockmodel{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwconcor}
[{it:{help netlist}}]
{cmd:,}
{opth generate(newvarname)}
[{opt replace}
{opth splits(int)}
{opt measure(string)}
{opth maxiter(int)}
{opt silent}
{opt force}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth generate(newvarname)}}{bf:Required.} Name of the Stata variable that stores block membership{p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opth splits(int)}}Number of recursive bisections; final number of blocks is up to 2^{it:splits}; default = 1{p_end}
{synopt:{opt measure(binary|valued)}}Whether to use tie values ({it:valued}) or only presence/absence of ties ({it:binary}); default = {it:valued} for valued networks, {it:binary} otherwise{p_end}
{synopt:{opth maxiter(int)}}Maximum number of correlation iterations per split before giving up on convergence; default = 25{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}
{synopt:{opt force}}Run a network with more than 6,000 nodes{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwconcor} partitions the nodes of a network into structurally equivalent blocks using CONCOR
(CONvergence of iterated CORrelations - Breiger, Boorman and Arabie 1975). Each node's tie profile
(its outgoing ties stacked on its incoming ties, excluding the tie to itself) is correlated against
every other node's profile; this correlation matrix is then repeatedly re-correlated with itself.
For well-separated block structure this process converges to a matrix of exactly +1/-1 entries, from
which nodes are split into two groups based on the sign of their correlation with a reference node.
Unlike methods that require an undirected network (e.g. {help nwcommunity}), CONCOR is defined
directly for directed data, since a node's profile already keeps its outgoing and incoming ties
separate.

{pstd}
With {opt splits(1)} (the default) {cmd:nwconcor} performs a single bisection, producing 2 blocks.
With {opt splits(k)}, each resulting block from the previous level is independently re-split using
only the ties among its own members, producing up to 2^{it:k} blocks in total - this is the
classical recursive CONCOR procedure, not merely applying a single bisection {it:k} times to the
whole network. A block that cannot be split further (all of its members end up on the same side of
its own bisection, or all of its members only tie to nodes {it:outside} the block, leaving no
internal structure to split on) simply stays as one block rather than being forced apart -
{cmd:nwconcor} may therefore return fewer than 2^{it:splits} blocks; {bf:r(blocks)} always reports
the actual number found.

{pstd}
{opt generate()} is required and names the new variable that stores, for each node, the id
of the block it was assigned to. With more than one network in the {it:netlist}, a number is appended to the
name ({it:newvarname}{bf:1}, {it:newvarname}{bf:2}, ...) and the stored results are those of the last network.

{pstd}
A node with no ties at all (in any direction) has no tie profile to compare against anyone else's,
so {cmd:nwconcor} requires every node to have at least one tie; remove isolates first (see
{help nwdropnodes}) if your network has any.


{title:Network types}

{pstd}
{bf:Directed:} directions are used (a node's profile stacks its outgoing and incoming ties). {bf:Valued:} the tie
values are used by default ({opt measure(valued)}); {opt measure(binary)} uses only the presence of ties.
{bf:Two-mode:} not supported (error 6088; use {help nwproject} first). {bf:Signed:} negative values are not treated
specially. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Every iteration correlates the complete node-by-node matrix, so the work grows with the cube of the number of nodes in each
iteration. Above 2,000 nodes the command prints a note; above 6,000
nodes it stops with r(484) unless {opt force} is given. The correlation matrix is dense after the first iteration, so there
is no sparse form of the method.


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. * pucci is an isolate in this network - CONCOR requires every node to have a tie}
	{cmd:. nwdropnodes flomarriage, nodes(pucci) generate(flomarriage2)}
	{cmd:. nwconcor flomarriage2, generate(_concor)}

{pstd}The adjacency matrix with the nodes ordered by block ({help nwplotmatrix}):{p_end}
	{cmd:. nwplotmatrix flomarriage2, sortby(_concor) group(_concor)}

	{cmd:. nwconcor flomarriage2, splits(2) generate(_concor) replace}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(blocks)}}number of blocks actually found (up to 2^{it:splits}){p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(block_sizeid)}}distribution over blocks: one row per block with the columns size, blockid and share{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created.{p_end}

{title:References}

{pstd}
Breiger, R.L., Boorman, S.A., Arabie, P. (1975). An algorithm for clustering relational data with
applications to social network analysis and comparison with multidimensional scaling. {it:Journal of Mathematical Psychology} 12(3), 328-383.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/who-could-replace/":Who could replace whom?}:
Find two people with the same position, even if they have never met.
Then read {browse "https://nwcommands.org/tutorials/14-positions-equivalence/":Tutorial 14: Positions & Equivalence}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwsimilar}, {help nwdissimilar}, {help nwhierarchy}, {help nwcommunity}, {help nwregular}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
