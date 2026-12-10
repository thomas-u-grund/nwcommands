{smcl}
{* *! version 1.0.0  7dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_other:[NW-2.6.8] Other analysis tools}


{title:Title}

{p2colset 9 22 24 2}{...}
{p2col :nwmultiplex {hline 2}}Multilayer (multiplex) networks: layer overlap, correlation, multiplex degree, neighbours and flattening{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmd:nwmultiplex overlap} {it:{help netlist}} [{cmd:,} {opt force}]

{p 8 17 2}
{cmd:nwmultiplex correlate} {it:{help netlist}} [{cmd:,} {opt bin:ary} {opt force}]

{p 8 17 2}
{cmd:nwmultiplex degree} {it:{help netlist}}{cmd:,} {opt gen:erate(stem)} [{opt mode(all|out|in)} {opt replace} {opt force}]

{p 8 17 2}
{cmd:nwmultiplex neighbors} {it:{help netlist}}{cmd:,} {opt gen:erate(stem)} [{opt mode(all|out|in)} {opt replace} {opt force}]

{p 8 17 2}
{cmd:nwmultiplex flatten} {it:{help netlist}}{cmd:,} {opt n:ame(newnetname)} [{opt rule(union|intersection|count|sum)} {opt at:least(#)} {opt bin:ary} {opt replace} {opt force}]


{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate(stem)}}stem of the new node variables ({cmd:degree} and {cmd:neighbors}; required){p_end}
{synopt:{opt mode(all|out|in)}}directed layers: ties sent and received (default), sent, or received{p_end}
{synopt:{opt bin:ary}}use the presence of ties, not their values{p_end}
{synopt:{opt n:ame(newnetname)}}name of the flattened network ({cmd:flatten}; required){p_end}
{synopt:{opt rule(rule)}}how the layers are combined; default {cmd:union}{p_end}
{synopt:{opt at:least(#)}}a tie is in the flattened network when it is present in at least {it:#} layers (an integer from 1 to the number of layers){p_end}
{synopt:{opt replace}}replace existing variables or an existing network{p_end}
{synopt:{opt force}}run although the dense matrices would be large{p_end}
{synoptline}


{title:Description}

{pstd}
A multilayer (multiplex) network is the same set of nodes observed through several kinds of tie, for example friendship, advice and
trade among the same people. In nwcommands the layers are networks that are held in memory side by side: the {it:netlist} is the list of
layers, in the order given. The layers must have the same nodes (the same number, matched by position; if the node names differ the command
says so), all be directed or all undirected, and all be one-mode or all two-mode with the same two sets of nodes.
There must be at least two layers.

{pstd}
The measures are those of the R package multinet (Dickison, Magnani and Rossi 2016) and of Battiston, Nicosia and Latora (2014), and agree with
multinet's {cmd:layer_comparison_ml} ({cmd:jaccard.edges}, {cmd:sm.edges}), {cmd:degree_ml}, {cmd:neighborhood_ml}, {cmd:xneighborhood_ml},
{cmd:relevance_ml}, {cmd:xrelevance_ml}, {cmd:connective_redundancy_ml} and {cmd:flatten_ml} (the {cmd:rule(count)} network has the weights of
{cmd:flatten_ml(method="weighted")}), and with manynet's {cmd:to_aggregated} (rules max, min and sum are {cmd:union}, {cmd:intersection} and {cmd:sum}).
multinet's other layer comparisons (actors, triangles, degree distributions) and its degree deviation are not offered here.

{pstd}
{cmd:nwmultiplex overlap} compares the sets of ties of the layers, for every pair of layers: the number of ties both layers share, the Jaccard index of the two
sets of ties (shared ties divided by ties in either layer) and the simple matching coefficient (the share of pairs of nodes on which the two
layers agree, tied in both or in neither). Undirected layers count every pair of nodes once, directed layers every ordered pair, two-mode layers every pair of a node of the first mode and one of the
second.
Self-loops are not counted. The command also gives the number of ties that are present in at least one layer and in all layers.

{pstd}
{cmd:nwmultiplex correlate} gives the Pearson correlation between the layers over the same pairs of nodes (as {help nwcorrelate} does for two networks, without
permutations). On valued layers the tie values are used; {opt binary} correlates the presence of ties instead. A layer in which all pairs have
the same value has no defined correlation; the result is missing.

{pstd}
{cmd:nwmultiplex degree} creates the variables {it:stem}{cmd:_deg1}, {it:stem}{cmd:_deg2}, ... (the degree of each node in each layer), {it:stem}{cmd:_degall} (the overlapping degree: the
sum of the layer degrees) and {it:stem}{cmd:_part} (the multiplex participation coefficient of Battiston et al. (2014),
{it:M/(M-1) (1 - sum over layers of (degree in the layer / overlapping degree)^2)} for {it:M} layers, between 0 for a node whose ties are all in one layer
and 1 for a node that is equally active in all layers; missing for a node without ties: multinet has no participation coefficient).
For directed layers {opt mode(all)} (default) counts ties sent plus ties received, as {cmd:igraph} does with {cmd:mode="all"}, {opt mode(out)} the ties sent and {opt mode(in)} the ties received.

{pstd}
{cmd:nwmultiplex neighbors} creates the variables
{it:stem}{cmd:_nbrs} (the number of different nodes the node is tied to in at least one layer: its multiplex neighbourhood),
{it:stem}{cmd:_redund} (connective redundancy, 1 minus {it:stem}{cmd:_nbrs} divided by the overlapping degree;
0 when every neighbour is reached in one layer only, larger when the same neighbours are tied through several layers;
0 for a node without ties, as in multinet),
{it:stem}{cmd:_x1}, {it:stem}{cmd:_x2}, ... (the exclusive neighbours of each layer: nodes that are neighbours in that layer and in no other),
{it:stem}{cmd:_rel1}, ... (the relevance of each layer: its neighbours divided by {it:stem}{cmd:_nbrs}) and
{it:stem}{cmd:_xrel1}, ... (the exclusive relevance: the exclusive neighbours of the layer divided by {it:stem}{cmd:_nbrs}). For a node without ties {it:stem}{cmd:_redund}, {it:stem}{cmd:_rel1},
... and {it:stem}{cmd:_xrel1}, ... are 0, as
in multinet. The numbers 1, 2, ... are the positions of the layers in the {it:netlist}.
The new variables go on the rows of the first layer's nodes, as for the other commands that create node variables.

{pstd}
{cmd:nwmultiplex flatten} makes one network from all layers (the aggregated or flattened network): with {cmd:rule(union)} (default) a tie is present when it is present in any layer,
with {cmd:rule(intersection)} when it is present in all layers, with {opt atleast(k)} when it is present in at least {it:k} layers, with {cmd:rule(count)} the tie value is the number of layers that
have the tie
and with {cmd:rule(sum)} the sum of the tie values of the layers ({opt binary}: of the indicators). The result takes the node names and the direction of the layers and, for two-mode layers, their two
modes; {cmd:count} and {cmd:sum} give a valued network.


{title:Network types}

{pstd}
{bf:Directed:} supported (all layers directed). {bf:Valued:} {cmd:overlap}, {cmd:degree} and {cmd:neighbors} are binary measures: they treat every non-zero value as a tie (and print a
note); {cmd:correlate} and {cmd:flatten, rule(sum)} use the values
unless {opt binary} is given; the other rules of {cmd:flatten} use the presence of ties. {bf:Two-mode:} {cmd:overlap}, {cmd:correlate} and {cmd:flatten} are supported;
{cmd:degree} and {cmd:neighbors} stop with error 6088. {bf:Missing values} are treated as no tie. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The measures hold about 4 {it:K} + 8 dense {it:n}-by-{it:n} matrices for {it:K} layers. The command stops at once with r(484) when they would need more memory than allowed; {opt force} runs it anyway.


{title:Examples}

{pstd}Three layers among five people, and the measures that compare them{p_end}
	{cmd:. matrix A = (0,1,1,0,0\1,0,1,0,0\1,1,0,1,0\0,0,1,0,0\0,0,0,0,0)}
	{cmd:. matrix B = (0,1,0,0,1\1,0,1,0,0\0,1,0,1,0\0,0,1,0,0\1,0,0,0,0)}
	{cmd:. matrix C = (0,0,1,0,0\0,0,0,0,0\1,0,0,0,0\0,0,0,0,1\0,0,0,1,0)}
	{cmd:. nwset, mat(A) name(friend) undirected}
	{cmd:. nwset, mat(B) name(advice) undirected}
	{cmd:. nwset, mat(C) name(trade) undirected}
	{cmd:. nwmultiplex overlap friend advice trade}
	{cmd:. nwmultiplex correlate friend advice trade}

{pstd}Multiplex degree and neighbourhood of every person, and the network of all ties{p_end}
	{cmd:. nwmultiplex degree friend advice trade, generate(m)}
	{cmd:. nwmultiplex neighbors friend advice trade, generate(n)}
	{cmd:. list m_degall m_part n_nbrs n_redund n_x2}
	{cmd:. nwmultiplex flatten friend advice trade, name(all)}
	{cmd:. nwmultiplex flatten friend advice trade, name(twoplus) atleast(2)}


{title:Stored results}

{pstd}All subcommands store

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(nlayers)}}number of layers{p_end}
{synopt:{bf:r(nodes)}}number of nodes{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(layers)}}names of the layers{p_end}

{pstd}{cmd:overlap} also stores

{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(dyads)}}number of pairs of nodes that are compared{p_end}
{synopt:{bf:r(union)}}number of ties present in at least one layer{p_end}
{synopt:{bf:r(intersection)}}number of ties present in all layers{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(directed)}}{cmd:true} or {cmd:false}{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(ties)}}number of ties of each layer (1 x {it:K}){p_end}
{synopt:{bf:r(common)}}number of ties in both layers; the diagonal holds the ties of the layer ({it:K} x {it:K}){p_end}
{synopt:{bf:r(jaccard)}}Jaccard index; missing when both layers have no ties{p_end}
{synopt:{bf:r(matching)}}simple matching coefficient{p_end}

{pstd}{cmd:correlate} also stores {bf:r(dyads)} and the matrix {bf:r(corr)}. {cmd:degree} and {cmd:neighbors} also store {bf:r(varlist)}
(the new variables) and {bf:r(mode)} (directed layers). {cmd:flatten} also stores {bf:r(ties)} (the number of ties of the new network) and {bf:r(netname)}.


{title:References}

{pstd}
Battiston, F., Nicosia, V., Latora, V. (2014). Structural measures for multiplex networks. {it:Physical Review E} 89, 032804.

{pstd}
Berlingerio, M., Coscia, M., Giannotti, F., Monreale, A., Pedreschi, D. (2011). Foundations of multidimensional network
analysis. {it:International Conference on Advances in Social Networks Analysis and Mining (ASONAM)}, 485-489.

{pstd}
Magnani, M., Rossi, L. (2011). The ML-model for multi-layer social networks. {it:ASONAM}, 5-12.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwcorrelate}, {help nwstack}, {help nwdegree}, {help nwneighbor}, {help nwsimilar}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
