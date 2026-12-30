{smcl}
{* *! version 2.0.0  17may2019 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##information:[NW-2.4] Information}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwsummarize {hline 2}}Summarize a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsummarize} 
[{it:{help netlist}}]
[,
{opt mat}
{opt matonly}
{opt detail}
{opt krack:hardt}
{opt eff:iciency}
{opt small:world}
{opt reps(#)}
{opt niter(#)}
{opt seed(#)}
{cmd:save(}{it:filename}[{cmd:, replace}]{cmd:)}
{opt force}
{opt silent}
]

{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mat}}Display adjacency matrix of the network{p_end}
{synopt:{opt matonly}}Only display adjacency matrix of the network{p_end}
{synopt:{opt detail}}Calculate additional network measures: reciprocity, transitivity and the centralization measures (their {cmd:r()} results are only filled with {opt detail}); reciprocity is
displayed as n/a for an undirected network (the stored {cmd:r(reciprocity)} is unchanged){p_end}
{synopt:{opt krack:hardt}}Calculate Krackhardt's measures of hierarchy: connectedness, hierarchy, efficiency and LUBness (directed network; see below){p_end}
{synopt:{opt eff:iciency}}Global and local efficiency (see {help nwsummarize##efficiency:below}){p_end}
{synopt:{opt small:world}}Small-world coefficients sigma and omega (see {help nwsummarize##smallworld:below}){p_end}
{synopt:{opt reps(#)}}{opt smallworld}: number of random graphs and lattice references; default 10{p_end}
{synopt:{opt niter(#)}}{opt smallworld}: tie swaps attempted per tie for each random graph; default 10{p_end}
{synopt:{opt seed(#)}}{opt smallworld}: random-number seed{p_end}
{synopt:{cmd:save(}{it:filename}[{cmd:, replace}]{cmd:)}}Save the network measures in a Stata data set, one observation per network; an existing file is replaced (with or without {cmd:replace}){p_end}
{synopt:{opt force}}With {opt krackhardt}, {opt efficiency} or {opt smallworld}: run although the estimated time is above the limit{p_end}
{synopt:{opt silent}}Compute and return results without displaying anything{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwsummarize} calculates and displays a variety of network summary statistics. 
 If no netlist is specified, summary statistics are calculated for 
 the current network.

{pstd}
{bf:Missing ties.} To test whether a network has missing ties, do not test {bf:r(missing_edges)} > 0: the count includes the diagonal cells of a network without self-loops, so it equals the
number of nodes for a network without any missing tie. Use {bf:r(missing_edges)} - {bf:r(nodes)} > 0 for a one-mode network without self-loops (see the stored results).


{title:Krackhardt's measures of hierarchy}

{pstd}
With {opt krackhardt}, {cmd:nwsummarize} also calculates the four measures with which Krackhardt (1994) describes how far the ties of a directed
network form a hierarchy. Each measure runs from 0 to 1.

{phang2}
{bf:Connectedness} is the share of the pairs of nodes that are joined by a path when the direction of the ties is
ignored: the sum over the weak components of {it:c}({it:c} - 1)/2, divided by {it:n}({it:n} - 1)/2. It is 1 when the
network is in one piece.

{phang2}
{bf:Hierarchy} is 1 minus the share of mutual pairs among the pairs of nodes of which at least one can reach the other
along a directed path. It is 1 when whoever can reach another node cannot be reached by it, as in a tree of command
that points away from the top. The result is not defined (shown as .) when no node can reach another.

{phang2}
{bf:Efficiency} is 1 minus the surplus of ties over the minimum that keeps every component in one piece:
1 - (number of ties - sum of ({it:c} - 1)) / sum of ({it:c} - 1)^2. It is 1 when the network has no more ties than a
tree needs. Ties from a node to itself are ignored.

{phang2}
{bf:LUBness} (least upper bound) is 1 minus the share of the pairs of nodes in a weak component of at least three nodes
that have no least upper bound: of all the nodes from which both can be reached, one that can reach every other. It is 1
when every two nodes have a common superior that stands under all other common superiors.

{pstd}
It also stores a second measure of hierarchy that {cmd:sna::hierarchy} gives by default,
{cmd:r(hierarchy_recip)}: 1 minus the share of the pairs of nodes in which the two nodes are tied in both
directions or not at all, that is, the share of the pairs with exactly one tie.

{pstd}
A tie counts as present when its value is not 0, so the values of a valued network are ignored; missing ties are treated
as 0 and their number is shown. The measures need the reachability of every pair of nodes, which is why they are only calculated when asked for. They are defined for directed networks. On an
undirected network every tie is read
as a tie in both directions, which is also what {cmd:sna} does with a symmetric matrix: hierarchy is then 0.


{marker efficiency}{...}
{title:Efficiency}

{pstd}
With {opt efficiency} (Latora and Marchiori 2001), {bf:r(global_efficiency)} is the mean of 1/{it:d} over all ordered pairs of different nodes, {it:d} the number of steps of the shortest
path (0 for a pair without a path), so that disconnected networks are handled. {bf:r(local_efficiency)} is the mean over all nodes of the global efficiency of the network among the
neighbours of the node, without the node itself (0 for a node with fewer than two neighbours). In a directed network paths follow the ties and the neighbours of a node are those tied to it in either
direction. Tie values and self-loops are not used; two-mode networks are refused. The values agree with NetworkX {cmd:global_efficiency()} and {cmd:local_efficiency()};
{cmd:igraph::local_efficiency()} lets the paths between neighbours run through the whole network and therefore gives other numbers.


{marker smallworld}{...}
{title:Small-world coefficients}

{pstd}
With {opt smallworld}, {cmd:nwsummarize} compares a network with random graphs and lattices that have the same degrees. A directed network is symmetrized, tie values are not used, and
the computation uses the largest component ({bf:r(sw_nodes)} nodes; the coefficients are missing below 4 nodes).

{phang2}
{bf:sigma} = ({it:C}/{it:C_r}) / ({it:L}/{it:L_r}) (Humphries and Gurney 2008), with {it:C} the transitivity, {it:L} the average path length and {it:C_r}, {it:L_r} their means over {opt reps()} random
graphs.
A network is often called a small world when sigma is above 1.

{phang2}
{bf:omega} = {it:L_r}/{it:L} - {it:C}/{it:C_l} (Telesford et al. 2011), with {it:C} the average local clustering coefficient and {it:C_l} the larger of {it:C} and the average clustering of
the lattices. Values near 0 indicate a small world, negative values a lattice-like and positive values a random-like network.

{pstd}
The random graphs are made by degree-preserving tie swaps ({opt niter()} attempts per tie) that keep the network connected. The lattices are made by swaps that do not lengthen the ties when
the nodes are placed on a ring in random order (a new order for every lattice), with ten times as many attempts. Both coefficients are random: set {opt seed()} to repeat a result, and raise
{opt reps()} to reduce the noise. The formulas are those of NetworkX {cmd:sigma()} and {cmd:omega()}. Sigma agrees with it up to sampling noise. Omega can differ clearly from it: NetworkX
decides which swaps make a lattice by another rule, and the clustering that the lattices reach, and with it omega, depends on that rule.

{pstd}
The time grows with ({opt reps()} + 1) times the number of nodes times the number of ties (5,000 nodes with 10 ties per node: about 5 seconds); a run estimated above 2 minutes stops with error 484
unless {opt force} is given. {opt efficiency} has the same kind of guard.


{title:Network types}

{pstd}
{bf:Directed:}, {bf:Valued:} the summaries reflect direction and tie values. {bf:Two-mode:} yes - shows the two levels
with sizes and labels; the density is the ties over the pairs from different modes. {bf:Signed:} negative values are
not treated specially. The output says that edges and density count every tie with a non-zero value on a valued network, and how many missing ties there are: they are not counted as ties and not as
pairs in the density (the measures of {opt detail}
treat them as 0). With {opt krackhardt}: the network must be one-mode (a two-mode network is refused with error 6088), a tie is present or absent, and a negative value is a tie. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Counts, minimum, maximum and density of a network held as stored ties are read from the ties: 20,000 nodes need about 0.2 GB.

{pstd}
{opt krackhardt} uses the dense matrix of the network and its reachability matrix (about five {it:n} x {it:n} matrices), and the search for least
upper bounds takes time of the order of {it:n}^4 in the worst case, when almost no two nodes reach each other (a pure hierarchy of several thousand nodes); a network of 2,000 nodes
with 10 ties per node takes about 5 seconds, one of 5,000 nodes about 30 seconds and one of
10,000 nodes with 5 ties per node about 80 seconds. A sparse directed network has many groups of nodes that reach each other and takes much longer (1,000 nodes with 2 ties per
node: 70 seconds, 2,000 nodes: about 20 minutes); the command estimates the time and stops at once with error 484 when it is more than 2 minutes, and option {opt force} runs it
anyway. A network whose dense matrices would need more memory than the limit of the suite
(12 GB, about 19,000 nodes) is refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd}. nwsummarize flomarriage
	{res}{hline 50}
	{txt}   Network name: {res} flomarriage
	{txt}   Network id: {res} 2
	{txt}   Nodes: {res}16
	{txt}   Directed: {res}false
	{txt}   Valued: {res} false
	{txt}   Two-mode: {res}false
	{txt}   Selfloop: {res}false
	{txt}   Edges: {res}20
	{txt}   Minimum value: {res} 0
	{txt}   Maximum value: {res} 1
	{txt}   Density: {res} .167
	{txt}   Mean degree: {res} 2.50


	{com}. nwclear
	. nwrandom 5, prob(.2) name(mynet)
	. nwsummarize mynet, mat
	{res}{hline 50}
	{txt}   Network name: {res} mynet
	{txt}   Network id: {res} 1
	{txt}   Nodes: {res}5
	{txt}   Directed: {res}true
	{txt}   Valued: {res} false
	{txt}   Two-mode: {res}false
	{txt}   Selfloop: {res}false
	{txt}   Arcs: {res}5
	{txt}   Minimum value: {res} 0
	{txt}   Maximum value: {res} 1
	{txt}   Density: {res} .25
	{txt}   Mean outdegree: {res} 1.00

             {txt}1   2   3   4   5
          {c TLC}{hline 21}{c TRC}
	1 {c |}  {res}0   0   0   0   1{txt}  {c |}
	2 {c |}  {res}0   0   0   0   0{txt}  {c |}
	3 {c |}  {res}0   0   0   0   1{txt}  {c |}
	4 {c |}  {res}0   0   0   0   0{txt}  {c |}
	5 {c |}  {res}1   1   0   1   0{txt}  {c |}
          {c BLC}{hline 21}{c BRC}


	{com}. nwwebuse sampson, nwclear
	. nwsummarize samplike, krackhardt silent
	. display r(efficiency)

	{com}. nwwebuse florentine, nwclear
	. nwsummarize flomarriage, efficiency smallworld seed(1)


{title:Stored results}

	{bf:nwsummarize} stores the following in {bf:r()}:
	
{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(id)}}internal ID of the network{p_end}
{synopt:{bf:r(nodes)}}number of nodes in the network{p_end}
{synopt:{bf:r(minval)}}minimum of tie values{p_end}
{synopt:{bf:r(maxval)}}maximum of tie values{p_end}
{synopt:{bf:r(edges)}}number of edges (undirected network){p_end}
{synopt:{bf:r(arcs)}}number of arcs (directed network){p_end}
{synopt:{bf:r(edges_sum)}}sum of edge values (undirected network){p_end}
{synopt:{bf:r(arcs_value)}}sum of arc values (directed network){p_end}
{synopt:{bf:r(density)}}network density (two-mode network: ties over the pairs between the two modes){p_end}
{synopt:{bf:r(meandegree)}}mean degree: twice the edges per node (undirected network) or arcs per node, the mean outdegree, which equals the mean indegree (directed network); not for two-mode
networks{p_end}
{synopt:{bf:r(reciprocity)}}network reciprocity{p_end}
{synopt:{bf:r(transitivity)}}network transitivity{p_end}
{synopt:{bf:r(connectedness)}}Krackhardt connectedness (with {opt krackhardt}){p_end}
{synopt:{bf:r(hierarchy)}}Krackhardt hierarchy, by reachability; missing if not defined (with {opt krackhardt}){p_end}
{synopt:{bf:r(hierarchy_recip)}}1 minus the dyadic reciprocity (with {opt krackhardt}){p_end}
{synopt:{bf:r(efficiency)}}Krackhardt efficiency; missing if not defined (with {opt krackhardt}){p_end}
{synopt:{bf:r(lubness)}}LUBness; missing if no component has three nodes (with {opt krackhardt}){p_end}
{synopt:{bf:r(global_efficiency)}}global efficiency (with {opt efficiency}){p_end}
{synopt:{bf:r(local_efficiency)}}local efficiency (with {opt efficiency}){p_end}
{synopt:{bf:r(sigma)}}small-world coefficient sigma (with {opt smallworld}){p_end}
{synopt:{bf:r(omega)}}small-world coefficient omega (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_transitivity)}}transitivity of the largest component (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_clustering)}}average local clustering of the largest component (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_pathlength)}}average path length of the largest component (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_transitivity_random)}}mean transitivity of the random graphs (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_pathlength_random)}}mean path length of the random graphs (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_clustering_lattice)}}clustering of the lattice reference (with {opt smallworld}){p_end}
{synopt:{bf:r(sw_nodes)}}nodes of the largest component (with {opt smallworld}){p_end}
{synopt:{bf:r(dg_central)}}degree centralization (undirected network, with {opt detail}){p_end}
{synopt:{bf:r(indg_central)}}indegree centralization (directed network, with {opt detail}){p_end}
{synopt:{bf:r(outdg_central)}}outdegree centralization (directed network, with {opt detail}){p_end}
{synopt:{bf:r(missing_edges)}}number of cells of the adjacency matrix without a value (missing),
including the {it:n} diagonal cells of a network without self-loops ({bf:r(selfloop)} is {bf:false}) and the pairs within a mode of a two-mode network;
it is therefore {it:n} and not 0 for a network without any missing tie. In an undirected network a missing tie fills two cells.
The number of missing off-diagonal cells of a one-mode network without self-loops is {bf:r(missing_edges)} - {bf:r(nodes)}{p_end}
{synopt:{bf:r(selfloops)}}number of self-loops{p_end}
{synopt:{bf:r(nodes1)}}number of mode-1 nodes (two-mode networks only){p_end}
{synopt:{bf:r(nodes2)}}number of mode-2 nodes (two-mode networks only){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(directed)}}if network is directed or not (undirected){p_end}
{synopt:{bf:r(valued)}}if network is declared as valued or not{p_end}
{synopt:{bf:r(mode2)}}if network two-mode or not{p_end}
{synopt:{bf:r(name)}}name of the network (alias: {bf:r(netname)}){p_end}
{synopt:{bf:r(labs)}}comma-separated node labels{p_end}
{synopt:{bf:r(vars)}}Stata variable names used to represent the network{p_end}
{synopt:{bf:r(selfloop)}}if the network permits self-loops{p_end}
{synopt:{bf:r(provenance)}}provenance/source note, if set (see {help nwname}){p_end}
{synopt:{bf:r(temporal)}}if the network is temporal{p_end}
{synopt:{bf:r(temporaltype)}}temporal storage type, if {bf:r(temporal)} is true{p_end}
{synopt:{bf:r(mode1_desc)}}description of mode 1 (two-mode networks only){p_end}
{synopt:{bf:r(mode2_desc)}}description of mode 2 (two-mode networks only){p_end}

{pstd}
With a {it:netlist}, the results are those of the last network. The other results of {help nwname}
(for example {bf:r(title)}, {bf:r(modes)}, {bf:r(mode1desc)}) are also left in {bf:r()}; see its {bf:Stored results}.


{title:References}

{pstd}
Humphries, M.D. and Gurney, K. (2008). Network small-world-ness. {it:PLoS ONE} 3(4), e0002051.

{pstd}
Latora, V. and Marchiori, M. (2001). Efficient behavior of small-world networks. {it:Physical Review Letters} 87(19), 198701.

{pstd}
Telesford, Q.K., Joyce, K.E., Hayasaka, S., Burdette, J.H. and Laurienti, P.J. (2011). The ubiquity of small-world networks. {it:Brain Connectivity} 1(5), 367-375.

{pstd}
Krackhardt, D. (1994). Graph theoretical dimensions of informal organizations. In K.M. Carley and M.J. Prietula (eds.),
{it:Computational Organization Theory}, 89-111. Hillsdale, NJ: Lawrence Erlbaum.

{pstd}
The numbers of {opt krackhardt} follow {cmd:sna::connectedness}, {cmd:sna::hierarchy}, {cmd:sna::efficiency} and {cmd:sna::lubness} in R
(Butts, 2008, {it:Journal of Statistical Software} 24(6)).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwname}, {help nwdyads}, {help nwtriads}, {help nwkcensus}, {help nwcohesion}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
