{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwcloseness {hline 2}}Closeness and harmonic centrality{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcloseness} 
[{it:{help netlist}}]
{cmd:,}
{opt generate}({it:{help varname:var1 var2 var3}})
[{opt unconnected(#|max)}
{opt sym}
{opt nosym}
{opt replace}
{opt silent}
{opt force}
{opt binary}
{opt twomode}
{opt onemode}
{opt legacy}
{opt harm:onic}
{opt rev:erse}
{opt stand:ardize}
{opt cut:off(#)}
{opt group(varname)}]


{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt unconnected(#|max)}}defines the length of the (non-existent) path between two unconnected nodes{p_end}
{synopt:{opt legacy}}on an unconnected network, use (nodes - 1) / farness instead of the number of reachable nodes / farness{p_end}
{synopt:{opt generate}({it:{help varname:var1 var2 var3}})}{bf:Required} (except with {opt group()}). Exactly 3 variable names to save closeness, farness and nearness scores, in that order; with
{opt harmonic} exactly 1
name{p_end}
{synopt:{opt sym}}on a directed network, symmetrize first: a tie counts in both directions with the larger of its two values{p_end}
{synopt:{opt nosym}}the default and accepted for backward compatibility: distances follow the direction of the ties{p_end}
{synopt:{opt replace}}overwrite existing {it:var1, var2, var3}; required if they already exist{p_end}
{synopt:{opt silent}}Do not display the summary of the new variables{p_end}
{synopt:{opt force}}Run the command although its estimated time is more than 2 minutes (it stops with r(484) otherwise); also passed on to {help nwgeodesic}{p_end}
{synopt:{opt binary}}Ignore the tie values of a valued network (by default they are used){p_end}
{synopt:{opt twomode}}Two-mode network: the default; accepted as a synonym of the default (closeness is the smallest possible farness of a node of its mode divided by its farness, Borgatti and Everett
1997){p_end}
{synopt:{opt onemode}}Two-mode network: the closeness of the bipartite graph read as a one-mode graph, without the normalisation of Borgatti and Everett{p_end}
{synopt:{opt harm:onic}}calculate harmonic centrality, the sum of 1 / distance to the other nodes, instead of closeness; {opt generate()} takes one name{p_end}
{synopt:{opth group(varname)}}Closeness of sets of nodes (see {help nwcloseness##group:below}); with {opt symmetrize}, {opt reverse}, {opt silent} and {opt force} only{p_end}
{synopt:{opt rev:erse}}directed network: the distances to the node (from the nodes that reach it) instead of the distances from it (igraph {it:mode = "in"}); on a valued network with
{opt binary}{p_end}
{synopt:{opt stand:ardize}}{opt harmonic}: divide by the number of nodes minus 1{p_end}
{synopt:{opt cut:off(#)}}count only the paths of at most # steps (igraph {it:cutoff}); 0, the default, counts all; on a valued network with {opt binary}; needs the native plugin{p_end}


{title:Description}

{pstd}
Calculates the closeness centrality (and farness and nearness score) for each node {it:i} in a network or network list and 
saves the result as Stata variables. 

{pstd}
The closeness centrality for node {it:i} is defined in the following way:
	
	{it:farness_i = sum(dist_ik), over all k}
	
	{it:nearness_i = 1 / farness_i}
	
	{it:closeness_i = nearness_i * (nodes - 1)}

{pmore}	
with: {it:dist_ik} being the length of the shortest path from node {it:i} to node {it:k} (see {help nwgeodesic})

{pstd}
Closeness as defined above ((nodes - 1) / farness) is only defined for a connected network. When the network is unconnected (or, for a directed network, not strongly connected) the command prints a
warning and, as in R's igraph, takes the sum of the distances over the nodes that {it:i} can reach and divides the {it:number of those nodes} by it: {it:closeness_i = reach_i / farness_i}. This equals
the formula above for a connected network and never exceeds 1. Farness and nearness are the plain sum of finite distances and its inverse. A node that reaches no other node gets a missing
closeness. Option {bf:legacy} returns (nodes - 1) / farness, which can exceed 1 on an unconnected network. Scores based on all (nodes - 1) other nodes can also be obtained when
option {bf:unconnected()} is specified. Any integer value can be choosen; {bf:unconnected(max)} assigns non-existent
paths a length based on the longest shortest path length observed in the network (plus one) (see {help nwgeodesic}).	

{pstd}
{opt generate()} is required and must always give exactly 3 names ({it:var1 var2 var3}, for closeness,
farness and nearness respectively). Existing Stata variables {it:var1, var2, var3} require option
{bf:replace} to be overwritten. In case, closeness centrality is calculated
for {it:z} networks at the same time (e.g. {bf: nwcloseness glasgow1 glasgow2, generate(clo far near)}), the command appends the number
of the network to each name: {it:var11, var21, var31} for the first network, {it:var12, var22, var32} for the second, and so on
(e.g. {it:clo1, far1, near1, clo2, far2, near2}).


{title:Harmonic centrality}

{pstd}
Option {opt harmonic} replaces closeness, farness and nearness by one score, the harmonic centrality of Marchiori and Latora (2000) and Boldi and Vigna (2014):

	{it:harmonic_i = sum(1 / dist_ik), over all k other than i}

{pstd}
with 1 / infinity = 0 for a node that {it:i} cannot reach, so that the score is defined on a network that is not connected, where closeness needs a rule for the missing paths. The numbers equal
{cmd:igraph::harmonic_centrality}. {opt standardize} divides by the number of nodes minus 1
({it:normalized = TRUE}); a directed network follows the direction of the ties, {opt reverse} turns them around (igraph {it:mode = "in"}) and {opt sym} symmetrizes first. On a valued network the
distance of a step is
1 / value^alpha, with {opt alpha(#)} as for closeness (the only {it:geodesic_option} that {opt harmonic} takes; {opt binary} counts steps); this equals igraph with the weights 1 / value^alpha. A node
without ties scores 0.
{opt generate()} takes one name; for {it:z} networks the number of the network is appended as for closeness. The options {opt twomode}, {opt onemode}, {opt legacy} and {opt unconnected()} do not
apply, and a
two-mode network is refused with error 6088 (project it with {help nw2project} first). The search runs from every node in the native plugin when the platform has it (10,000 nodes with 10 ties per node
take about 3 seconds); otherwise in Mata (about 5 million tie visits per second). A valued network uses a plain
distance scan in Mata
and is refused above 5,000 nodes unless {opt force} or {opt binary} is given.


{marker group}{...}
{title:Group closeness}

{pstd}
With {opth group(varname)} the command treats sets of nodes as units (Everett and Borgatti 1999) instead of single nodes and creates no variable. The sets are the values of
{it:varname} (numeric or string; a node with a missing value is in no set); each value is one row of the table and of {bf:r(table)}, with rows named {bf:g_}{it:value} (characters not allowed in a name
become {bf:_}; a number is added if two values would give the same name). The distance from a set to a
node is the length of the shortest path from the nearest member. {bf:farness} is the sum of these distances over the outsiders that are reached, {bf:reached} their number and {bf:closeness} = reached
/ farness (missing if none is reached), as for single nodes. In a directed network the paths lead from the set to the outsiders; with {opt reverse} from the outsiders to the set (NetworkX
{cmd:group_closeness_centrality()}).
The nodes of the other sets count as outsiders. Self-loops and tie values are not used; two-mode networks are refused. {opt group()} takes one network and cannot be combined with
{opt generate()} and the options for single nodes. {bf:r(groups)} is the number of sets, {bf:r(nodes)} the number of nodes, {bf:r(measure)} and {bf:r(directed)} say what was computed.

{pstd}
{cmd:. nwwebuse florentine, nwclear}{break}
{cmd:. generate side = cond(_n <= 4, 1, cond(_n <= 8, 2, .))}{break}
{cmd:. nwcloseness flomarriage, group(side)}{break}
{cmd:. matrix list r(table)}


{title:Valued networks of any size}

{pstd}
On a valued network the distances are least-cost distances (cost 1/w^alpha, {opt alpha(#)}, default 1; {opt alpha(-1)} reads the values as lengths as {it:igraph::closeness} with weights does) and
closeness is the number of nodes a node can reach divided by the sum of these distances ({it:igraph::closeness} with {it:normalized = TRUE}). A kernel of the native plugin computes them for every node
without the n x n distance matrix. A valued
network is never reduced to step counts silently: without the native plugin a network of more than 100 nodes stops with r(198) unless {opt force} or {opt binary} is given.


{title:Network types}

{pstd}
{bf:Directed:} distances follow the direction of the ties (distances from the node to the nodes it can reach, as igraph's {cmd:closeness(mode = "out")}); {opt sym} symmetrizes first (the larger of the
two directions of a tie); {opt nosym} is the
default and is accepted for backward compatibility. The output says whether the network was analysed as directed, undirected or symmetrized. {bf:Valued:} tie values are used by default
(least-cost distances of {help nwgeodesic}, cost 1/w); {opt binary} counts steps; options of {help nwgeodesic} such as
{opt alpha()} are passed on. {bf:Two-mode:} two-mode form by default (option {opt onemode} for the one-mode
computation), {opt twomode} is a synonym of the default. {bf:Signed:} not checked. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Without {it:geodesic_options} the sums of the distances come from one breadth-first search per node over the stored ties in
the plugin (no matrix of distances); a platform whose plugin lacks this kernel, or any {it:geodesic_options}
({opt alpha()}, {opt unconnected()}, ...), takes the route over the matrix of {help nwgeodesic}, which needs much more memory. Without {it:geodesic_options} the time grows with the number of nodes
times the number of ties.

{pstd}
A network of 100,000 nodes with 10 ties per node needs about 0.6 GB. When the estimated time is more than 2 minutes (about 63,000 nodes with 10 ties per
node) the command stops at once with r(484) and a message; option {opt force} runs it anyway.


{title:Examples}
	
	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwcloseness gang, generate(_closeness _farness _nearness)}
	{cmd:. sum _closeness _farness _nearness}
	{cmd:. nwcloseness gang, harmonic generate(_harmonic) standardize}


{title:References}

{pstd}
Boldi, P. and Vigna, S. (2014). Axioms for centrality. {it:Internet Mathematics} 10(3-4), 222-262.

{pstd}
Marchiori, M. and Latora, V. (2000). Harmony in the small-world. {it:Physica A} 285, 539-546.


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(cl_central)}}Freeman's closeness centralization (igraph {it:centr_clo}): the sum of the differences between the largest closeness and every closeness, divided by its largest possible
value; stored for the closeness (not {opt harmonic}, {opt legacy}, {opt cutoff()}, {opt twomode}, not for tie values) of the last network in a {help netlist}{p_end}
{p 8 8 2}The largest possible value is that of a connected network. On a network that is not connected the index is not bounded by 1
(as in igraph); nodes without a closeness are left out of the sum.{p_end}
{p2colreset}{...}


{pstd}
Everett, M.G. and Borgatti, S.P. (1999). The centrality of groups and classes. {it:Journal of Mathematical Sociology} 23(3), 181-201.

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

	{help nwgeodesic}, {help nwpath}, {help nwbetween}, {help nwdegree}, {help nwevcent}, {help nwkatz}, {help nwcentral}, {help nwprestige}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
