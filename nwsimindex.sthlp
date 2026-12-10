{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwsimindex {hline 2}}Common-neighbor similarity indices between all node pairs{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsimindex}
[{it:{help netname}}]
[{cmd:,}
{opt measure(string)}
{opth name(newnetname)}
{opt xvars}
{opt replace}
{opt force}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt measure(common|jaccard|dice|cosine|adamicadar)}}Which similarity index to compute; default = {it:jaccard}{p_end}
{synopt:{opth name(newnetname)}}Name of the new similarity network; default = {it:simindex}{p_end}
{synopt:{opt xvars}}Generate Stata variables for the new network{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; without it a name in use is an error{p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above about 17,300 nodes otherwise){p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwsimindex} computes a common-neighbor similarity index (Liben-Nowell and Kleinberg 2007) for
every pair of nodes and stores the result as a new, valued, undirected network {help newnetname}
(default: {it:simindex}). These indices measure how much two nodes' neighborhoods overlap - a
standard building block for link prediction, structural-equivalence/role analysis, and as an input
to blockmodeling or one-mode projection (see {help nw2project}).

{pstd}
All calculations use the undirected neighbor sense: for directed networks, a node's neighbor set is
the union of its out- and in-neighbors (the same convention {help nwkcore} uses), since neighborhood
overlap is a direction-agnostic question. {it:measure} is one of:

{p 8 12 2}{bf:common}{p_end}
{p 12 12 2}the raw count of shared neighbors, {it:|N(i) intersect N(j)|}{p_end}
{p 8 12 2}{bf:jaccard} (default){p_end}
{p 12 12 2}{it:|N(i) intersect N(j)| / |N(i) union N(j)|}{p_end}
{p 8 12 2}{bf:dice}{p_end}
{p 12 12 2}the Sorensen-Dice coefficient, {it:2|N(i) intersect N(j)| / (|N(i)| + |N(j)|)}{p_end}
{p 8 12 2}{bf:cosine}{p_end}
{p 12 12 2}the Salton cosine similarity, {it:|N(i) intersect N(j)| / sqrt(|N(i)| * |N(j)|)}{p_end}
{p 8 12 2}{bf:adamicadar}{p_end}
{p 12 12 2}Adamic-Adar, {it:sum over shared neighbors k of 1/log(degree(k))} - weights rare
(low-degree) shared neighbors more heavily than common ones{p_end}

{pstd}
The similarity of a node with itself is not defined and is set to missing, as are any pairs where
the underlying formula is undefined - most notably {bf:cosine} between two isolate nodes (0/0). This
mirrors how {help nwgeodesic} reports an undefined diameter/radius rather than silently coercing an
undefined value to 0.


{title:Network types}

{pstd}
{bf:Directed:} the neighbours of a node are its out- and in-neighbours (the output says so). {bf:Valued:} tie values are ignored (every tie
counts as present; the command prints a note). {bf:Two-mode:} same as for the bipartite graph read as a one-mode
network. {bf:Signed:} not applicable. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The result is a dense {it:n}-by-{it:n} valued network. At 5,000 nodes it needs about 1.3 GB.

{pstd}
The result is a dense {it:n}-by-{it:n} valued network. About 5 matrices of that size are held at once (10,000 nodes: 4 GB). Above about 17,300 nodes the command stops at once with r(484) and a message
with the memory needed (16 GB at 20,000 nodes);
option {opt force} runs it anyway.


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwsimindex flomarriage, measure(jaccard)}
	{cmd:. nwsummarize simindex, matonly}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(nodes)}}number of nodes{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(measure)}}the measure used{p_end}
{synopt:{bf:r(netname)}}name of the new similarity network{p_end}


{title:References}

{pstd}
Liben-Nowell, D., Kleinberg, J. (2007). The link-prediction problem for social networks. {it:Journal of the American Society for Information Science and Technology} 58(7), 1019-1031.

{pstd}
Adamic, L.A., Adar, E. (2003). Friends and neighbors on the Web. {it:Social Networks} 25(3), 211-230.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwsimilar}, {help nw2project}, {help nwkcore}, {help nwburt}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
