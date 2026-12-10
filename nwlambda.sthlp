{smcl}
{* *! version 1.0.0  31aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwlambda {hline 2}}Edge (line) connectivity matrix between all node pairs{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwlambda}
[{it:{help netname}}]
[{cmd:,}
{opt sym}
{opth name(newnetname)}
{opt xvars}
{opt replace}
{opt force}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt sym}}On a directed network, analyse the symmetrized network (a tie counts in both directions, with the larger of its two values); without it a directed network with unreciprocated ties is
refused (error 198){p_end}
{synopt:{opth name(newnetname)}}Name of the new connectivity network; default = {it:lambda}{p_end}
{synopt:{opt xvars}}Generate Stata variables for the new network{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; without it a name in use is an error{p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above 12 GB otherwise){p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwlambda} computes the EDGE (or "line") connectivity between every pair of nodes -
{it:lambda_ij}, the maximum number of edge-disjoint paths connecting {it:i} and {it:j}, equivalently
(by Menger's theorem's edge version) the size of the smallest set of ties whose removal would
disconnect them - and stores the result as a new, valued, undirected network {help newnetname}
(default: {it:lambda}). This is Borgatti, Everett & Shirey's (1990) own foundation for
{bf:lambda sets} (also called LS sets): a maximal subset of nodes where every pair inside has HIGHER
edge connectivity with each other than either one has with any node outside the set - a classical
cohesive-subgroup concept, and the edge-connectivity sibling of {help nwkcomponents}'s own
VERTEX-connectivity-based k-components.

{pstd}
Computed via a direct max-flow (Edmonds-Karp) between every pair of nodes on the network's own
symmetrized, binarized adjacency matrix - always undirected and binary, matching every other
classical cohesive-subgroup command in this package ({help nwclique}, {help nwkplex}, {help nwnclique}, {help nwkcomponents} all make the identical choice, since none of these concepts
has a standard directed/valued generalization in the literature). {it:lambda_ii} (self-comparison)
is undefined and stored as missing.


{marker lambdasets}{...}
{title:Extracting lambda sets}

{pstd}
{cmd:nwlambda} itself reports the raw connectivity matrix, not a discrete partition into lambda
sets - deliberately, since the extraction step is already exactly what {help nwhierarchy} does:
lambda sets are recoverable as SINGLE-LINKAGE hierarchical clustering on the lambda matrix (a real
graph-theoretic fact, not a heuristic: the Gomory-Hu tree of a graph represents every pairwise
min-cut/edge-connectivity value as a single tree, and cutting that tree at successive thresholds is
exactly single-linkage clustering on the full pairwise matrix). {help nwhierarchy} already accepts
an arbitrary dissimilarity network via its own {opt disnet()} option, so no new clustering code is
needed - only a similarity-to-dissimilarity flip (lambda is a SIMILARITY: higher means MORE
connected) and restoring a proper zero diagonal (a fresh network defaults to a missing, not zero,
diagonal - {opt set_selfloop(1)} is needed before writing a real 0 there):

{pstd}Worked example - two triangles {bf:A,B,C}/{bf:D,E,F} joined by a single bridge tie {bf:C-D}:

		{cmd:. nwset, mat((0,1,1,0,0,0\1,0,1,0,0,0\1,1,0,1,0,0\0,0,1,0,1,1\0,0,0,1,0,1\0,0,0,1,1,0)) name(bridge) labs(A,B,C,D,E,F)}
		{cmd:. nwlambda bridge, name(lam)}
		{cmd:. _nwsyntax lam}
		{cmd:. mata: __maxlam = max(*`netobj'->get_matrix())}
		{cmd:. mata: __dissim = __maxlam :- *`netobj'->get_matrix()}
		{cmd:. mata: _diag(__dissim, 0)}
		{cmd:. mata: `netobj'->set_selfloop(1)}
		{cmd:. mata: `netobj'->set_edge(__dissim)}
		{cmd:. mata: mata drop __maxlam __dissim}
		{cmd:. nwhierarchy, disnet(lam) linkage(singlelinkage) groups(2) generate(lamgroup)}

{pstd}
recovers exactly the two intuitive lambda sets, {bf:{A,B,C}} and {bf:{D,E,F}}.


{title:Network types}

{pstd}
{bf:Directed:} refused (error 198) when some ties are not reciprocated, because the measure is defined for undirected networks; option {opt sym} analyses the symmetrized network (a tie counts in both
directions, with the larger of its two
values) and the output says so. A directed network whose ties are all reciprocated is the same as an undirected one and is analysed as such (the output says so). {bf:Valued:} tie values are
ignored. {bf:Two-mode:} same as for the bipartite
graph read
as a one-mode network. {bf:Signed:} not applicable. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The edge connectivity of every pair is read from an equivalent-flow tree (Gusfield 1990): {it:n}-1 maximum flows on the
sparse network instead of {it:n}({it:n}-1)/2, each stopped as soon as it reaches the smaller degree of the two ends.
The result is a dense {it:n}-by-{it:n} valued network, which is what takes the memory: it is held twice while the network is
registered (20,000 nodes: 6.5 GB).


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwlambda flomarriage}
	{cmd:. nwsummarize lambda, matonly}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(nodes)}}number of nodes{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netname)}}name of the new connectivity network{p_end}


{title:References}

{pstd}
Borgatti, S.P., Everett, M.G., Shirey, P.R. (1990). LS sets, lambda sets and other cohesive subsets.
{it:Social Networks} 12(4), 337-357.

{pstd}
Menger, K. (1927). Zur allgemeinen Kurventheorie. {it:Fundamenta Mathematicae} 10, 96-115.

{pstd}
The result is an {it:n}-by-{it:n} network and two matrices are held at once: above about 27,000 nodes (12 GB) the command stops at once with r(484), and {opt force} runs it anyway.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwkcomponents}, {help nwcohesion}, {help nwhierarchy}, {help nwclique}, {help nwkplex}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
