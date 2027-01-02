{smcl}
{* *!  4jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwdegree {hline 2}}Degree centrality and distribution{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwdegree} 
[{it:{help netname}}]
{cmd:,}
{opt generate}({it:{help varlist:varlist}})
[{opth alpha(real)}
{opth ties(varlist)}
{opt replace}
{opt silent}
{opt isolates}
{opt standardize}
{opt in}({it:{help tabulate_oneway##tabulate1_options:tabulate_opt}})
{opt out}({it:{help tabulate_oneway##tabulate1_options:tabulate_opt}})
{it:{help tabulate_oneway##tabulate1_options:tabulate_opt}}
{opt outputoff}
{opt onemode}
{opt raw}
{opt group(varname)}
{opt binary}
{opt cent:ralization(values|ties)}
{opt plot}
{opt ccdf}
{opt name(string)}
{opt saving(filename)}
{opt export(filename[, options])}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt alpha}}Tuning parameter for valued networks; default = 1 (strength) on a valued network, 0 (number of ties) otherwise{p_end}
{synopt:{opt ties}({it:varlist})}Valued networks: variables for the number of ties (one name, or outdegree and indegree), next to the strength in {opt generate()}{p_end}
{synopt:{opt generate}({it:{help varlist}})}{bf:Required} (except with {opt group()}). Variable name(s) for degree (undirected) or outdegree/indegree (directed) - and, if {opt isolates} is also given,
an extra name for the
isolate indicator{p_end}
{synopt:{opt replace}}Overwrite existing variables {it:varlist}{p_end}
{synopt:{opt silent}}Surpress output{p_end}
{synopt:{opt outputoff}}Reserved/internal - has no effect on a one-mode network's own output; use {opt silent} instead. Only meaningful when {help netname} turns out to be two-mode (where it is named,
along with any other one-mode-only option, in the note explaining which options have no two-mode form and were ignored){p_end}
{synopt:{opt isolates}}Generate variable for network isolates{p_end}
{synopt:{opt standardize}}Divide degree or strength by N - 1{p_end}
{synopt:{opt in}({it:{help tabulate_oneway##tabulate1_options:tabulate_opt}})}Options for tabulating {it:indegree}{p_end}
{synopt:{opt out}({it:{help tabulate_oneway##tabulate1_options:tabulate_opt}})}Options for tabulating {it:outdegree}{p_end}
{synopt:{it:{help tabulate_oneway##tabulate1_options:tabulate_opt}}}Options for tabulating {it:degree}{p_end}
{synopt:{opth group(varname)}}Degree centrality of sets of nodes (see {help nwdegree##group:below}){p_end}
{synopt:{opt binary}}Ignore the tie values of a valued network (by default they are used){p_end}
{synopt:{opt cent:ralization(string)}}Valued networks: compute the degree centralization from the tie values ({bf:values}, the default) or from the numbers of ties ({bf:ties}){p_end}
{synopt:{opt onemode}}Two-mode network: compute the one-mode degree of the bipartite graph instead of the two-mode degree (the default){p_end}
{synopt:{opt raw}}Two-mode network: the number of ties itself, not divided by the size of the other mode ({cmd:tnet::degree_tm}){p_end}
{synopt:{opt plot}}Draw the degree distribution: a histogram of the degree variable (outdegree and indegree side by side for a directed network); one one-mode network{p_end}
{synopt:{opt ccdf}}With {opt plot}: the complementary cumulative distribution P(degree >= k) on log-log axes instead of the histogram{p_end}
{synopt:{opt name(string)}}Name for the graph created by {opt plot}; default = {bf:degree}{p_end}
{synopt:{opt sav:ing(filename)}}Save the graph to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph with {helpb graph export}; the file extension sets the format{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwdegree} calculates the generalized degree centrality of the nodes as outlined in Opsahl et al (2010) for the (un-)weighted, (un-directed) networks in {help netlist}. {opt generate()} is
required: name one variable for an undirected network, or two (outdegree, indegree, in that order) for a directed one. It also tabulates the newly generated variable(s).

{pstd}
Following Opsahl et al. (2010) the degree centrality C_i of node i is defined as:

{pmore}
{it:C_i = k_i * ( s_i / k_i ) ^ alpha}

{pstd}
where {it:k_i} is the number of ties that node {it:i} is involved in (regardless of tie values) and {it:s_i} is the sum of the tie values of these ties. When {it:alpha = 0} (the default for an
unvalued network), this generalized
degree centrality gives the number of ties that a node has. When {it:alpha = 1} (the default for a valued network), it gives the node strength, i.e. the sum of the tie values that a node is involved
in. For unvalued networks the
value of {it:alpha} does not matter. 

{pstd}
Option {bf:isolates} adds one more name to {opt generate()} (after the degree name(s)) for a variable
indicating whether a node is an isolate (not connected to any other node) - e.g.
{cmd:generate(mydeg myisolate) isolates} on an undirected network, or
{cmd:generate(myout myin myisolate) isolates} on a directed one. When that extra name is not given, the variable is called {it:_isolates}.

{pstd}
Option {bf:standardize} divides the degree (undirected network) or the outdegree and the indegree (directed network) by N - 1, where N = number of nodes in a network. Each variable is divided once.

{pstd}
The stored results {bf:r(dg_central)} (undirected), {bf:r(indg_central)} and {bf:r(outdg_central)} (directed) are Freeman's degree centralization, computed from the raw scores whether or not
{bf:standardize} is given: sum(max - c_i) / ((N-1)*(N-2)) for an undirected network and sum(max - c_i) / ((N-1)*(N-1)) for the in- and outdegree of a directed network.
On a valued network {opt centralization()} chooses c_i. With {bf:values}, the default, c_i is the score that is reported (the strength, unless
{opt alpha()} is given) and the denominator stays that of binary ties, as in {cmd:sna::centralization}, so the index can exceed 1. With {bf:ties}, c_i is the number
of ties, as in {cmd:igraph::centr_degree}, so the index lies between 0 and 1, while the node scores stay as they are. {opt binary} gives the numbers of ties
for both the scores and the index.

{pstd}
{cmd:nwdegree} accepts a {help netlist} (e.g. {bf:nwdegree glasgow1 glasgow2, generate(deg)}), calculating degree
centrality independently for each network in the list. When more than one network is given,
{opt generate()}'s own name(s) get the network's own name appended (e.g. {it:deg_glasgow1},
{it:deg_glasgow2}); a single-network call is unaffected and keeps the plain name(s) exactly as
given. {bf:r()} results (e.g. {bf:r(dg_central)}) reflect whichever network was processed last,
matching this package's convention for other {help netlist} commands.


{marker group}{...}
{title:Group degree}

{pstd}
With {opth group(varname)} the command treats sets of nodes as units (Everett and Borgatti 1999) instead of single nodes and creates no variable. The sets are the values of
{it:varname} (numeric or string; a node with a missing value is in no set); each value is one row of the table and of {bf:r(table)}, with rows named {bf:g_}{it:value} (characters not allowed in a name
become {bf:_}; a number is added if two values would give the same name). {bf:degree} is the number of
nodes outside the set that have a tie with at least one member; {bf:n_degree} divides it by the number of nodes outside the set. In a directed network {bf:outdegree} counts the outsiders that a member
sends a tie to and {bf:indegree} those that send a tie to a member.
The nodes of the other sets count as outsiders. Self-loops and tie values are not used; two-mode networks are refused. {opt group()} takes one network and cannot be combined with
{opt generate()} and the options for single nodes. {bf:r(groups)} is the number of sets, {bf:r(nodes)} the number of nodes, {bf:r(measure)} and {bf:r(directed)} say what was computed.

{pstd}
{cmd:. nwwebuse florentine, nwclear}{break}
{cmd:. generate side = cond(_n <= 4, 1, cond(_n <= 8, 2, .))}{break}
{cmd:. nwdegree flomarriage, group(side)}{break}
{cmd:. matrix list r(table)}


{title:Network types}

{pstd}
{bf:Directed:} in- and out-degree (in- and out-strength) separately. {bf:Valued:} the strength by default,
{opt alpha()} for Opsahl's generalized degree, {opt binary} for the number of ties; {opt ties()} stores the tie
counts. {bf:Two-mode:} two-mode form by default (option {opt onemode} for the one-mode computation) - ties divided by
the size of the other mode, {opt raw} the count. {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Examples}

{pstd}This is the example used in Opsahl et al. (2010, Table 1):

	{cmd:. nwclear}
	{cmd:. mata: M = (0,4,4,0,0,0 \ 4,0,2,1,1,0 \ 4,2,0,0,0,0 \ 0,1,0,0,0,0 \ 0,1,0,0,0,7 \ 0,0,0,0,7,0)}
	{cmd:. nwset, mat(M) undirected labs(A, B, C, D, E, F) name(opsahl)}
	{cmd:. nwdegree opsahl, alpha(0) generate(deg0)}
	{cmd:. nwdegree opsahl, alpha(.5) generate(deg0_5)}
	{cmd:. nwdegree opsahl, alpha(1) generate(deg1)}
	{cmd:. nwdegree opsahl, alpha(1.5) generate(deg1_5)}
	{cmd:. list _nwnode deg*}

{pstd}
In the following example, the degree distributions for in- and outdegree are saved in Stata matrices {it:matindeg} and {it:matoutdeg}:

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwdegree glasgow1, generate(_outdegree _indegree) in(matcell(matindeg)) out(matcell(matoutdeg))}
	{cmd:. mat list matindeg}
	
{pstd}
The next example saves the out- and indegree centrality in the variables {it:myout} and {it:myin} and the information about isolates in {it:myisolate}.

	{cmd:. nwdegree glasgow1, generate(myout myin myisolate) isolates}


{title:Drawing the distribution}

{pstd}
{opt plot} draws the distribution of the variable(s) just generated, over the nodes of the network: a histogram of the fraction of nodes at each degree (whole degrees get one bar each), or, with
{opt ccdf}, the share of nodes with degree at least k on log-log axes (nodes of degree 0 are not on a log axis; their number is in the note).
A directed network gives two panels, outdegree and indegree. {opt standardize} is respected: the variables are then the degrees divided by N - 1. {opt name()} names the graph in memory, {opt saving()}
writes a {cmd:.gph} file and {opt export()} writes it with {helpb graph export} (the file extension sets the format; {cmd:width()} and the other {cmd:graph export} options follow a comma).
With {opt plot}, the options that are not listed here are options of {helpb twoway} (of {helpb graph combine} for a directed network) and come last; without {opt plot} they are the options of the
table, as always, and {opt name()}, {opt saving()}, {opt export()} and {opt ccdf} give an error.
{opt plot} needs one network: a two-mode network (use {cmd:histogram} of the variable of {help nw2degree}), a valued network whose degree is the strength (use {opt binary} or {opt alpha(0)}) and a
list of networks stop with error 198.

{phang2}{cmd:. nwdegree glasgow1, generate(myout myin) replace plot export(degree.png, width(1000))}{p_end}
{phang2}{cmd:. nwdegree glasgow1, generate(myout myin) replace plot ccdf name(ccdf)}{p_end}


{title:Stored results}

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{bf:r(alpha)}}value of {it:alpha} used{p_end}
{synopt:{bf:r(centralization)}}{bf:values} or {bf:ties} (macro; not with {opt isolates}){p_end}
{synopt:{bf:r(mean_ties)}}valued network: mean number of (out-)ties{p_end}
{synopt:{bf:r(mean_strength)}}valued network: mean (out-)strength{p_end}
{synopt:{bf:r(dg_central)}}undirected network: degree centralization (not with {opt isolates}){p_end}
{synopt:{bf:r(indg_central)}}directed network: indegree centralization (not with {opt isolates}){p_end}
{synopt:{bf:r(outdg_central)}}directed network: outdegree centralization (not with {opt isolates}){p_end}
{p2colreset}{...}

{pstd}
These results are those of a one-mode network; for a two-mode network see {help nw2degree}.{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:References}

{pstd}
Tore Opsahl, Filip Agneessens, John Skvoretz (2010). Node centrality in weighted networks: Generalizing degree and shortest paths. {it:Social Networks} 32 (3), 245-251.


{pstd}
Everett, M.G. and Borgatti, S.P. (1999). The centrality of groups and classes. {it:Journal of Mathematical Sociology} 23(3), 181-201.

{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
Short exercises in the browser introduce the idea before the command
(about five minutes, no Stata needed). The last step of each runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/missing-link/":The Missing Link}:
Brief two students. Can the news reach all 13 by Friday?
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/most-important/":Who is most important?}:
Point at the most important person. Then see four measures disagree.
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

   {help nwbetween}, {help nwcloseness}, {help nwclustering}, {help nwevcent}, {help nwkatz}, {help nwprestige}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
