{smcl}
{* *! version 1.0.0  24aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_clustering:[NW-2.6.5] Clustering, mixing and balance}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwmixing {hline 2}}E-I index and mixing table for a categorical node attribute{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwmixing}
[{it:{help netname}}]
{cmd:,}
{opth attribute(varname)}
[{opt eiplot}
{opt eiplotoptions(string)}
{opt plot}
{opt plotoptions(string)}
{opt name(string)}
{opt saving(filename)}
{opt export(filename[, options])}
{opth permutations(int)}
{opth save(filename)}
{opt ind:ex(indices)}
{opt gen:erate(newvar)}
{opt replace}
{it:tab_options}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth attribute(varname)}}Categorical (string or numeric) node attribute to cross-tabulate
ties by{p_end}
{synopt:{opt eiplot}}Plot the null (QAP-permutation) distribution of the E-I index, with the observed
value marked{p_end}
{synopt:{opt eiplotoptions(string)}}Additional options forwarded to the {opt eiplot}'s own
{help kdensity}{p_end}
{synopt:{opt plot}}Plot the ego/alter mixing table as a bar plot in the style of {cmd:tabplot} (built in; see Remarks on plot){p_end}
{synopt:{opt plotoptions(string)}}Additional options forwarded to {help twoway} for {opt plot}{p_end}
{synopt:{opt name(string)}}Name of the graphs in memory: {it:name}{bf:_plot} and {it:name}{bf:_eiplot}; the graphs are unnamed when {opt name()}, {opt saving()} and {opt export()} are all
absent{p_end}
{synopt:{opt sav:ing(filename)}}Save the graph; with both plots, the graph name is put before the extension to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph(s) with {helpb graph export}; the file extension sets the format{p_end}
{synopt:{opth permutations(int)}}Number of QAP permutations for the E-I index's own null
distribution and p-value; default = 100. Set to 1 to skip the permutation test entirely (only the
observed table/index are reported){p_end}
{synopt:{opth save(filename)}}Save the QAP permutation draws (variable {it:EI_simulated}) and the
observed value (variable {it:EI_observed}) to a dataset (an existing file is replaced); only when {opt permutations()} > 1{p_end}
{synopt:{opt ind:ex(indices)}}Also calculate segregation indices: any of {bf:freeman}, {bf:gamix}, {bf:orwg}, {bf:smi}, {bf:coleman}, or {bf:all} for every index that applies to the network (see
below){p_end}
{synopt:{opt gen:erate(newvar)}}Undirected network: new variable with the spectral segregation index of each node{p_end}
{synopt:{opt replace}}Replace an existing variable of {opt generate()}{p_end}
{synopt:{it:tab_options}}Any other option is forwarded to the underlying {help tabulate twoway:tab}
call that builds the mixing table (e.g. {opt row}, {opt column}, {opt cell}){p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwmixing} cross-tabulates every tie in the network by the {opt attribute()} value of its ego
and alter (a "mixing table" or "mixing matrix"), and computes Krackhardt & Stern's (1988) E-I index:
the number of ties {it:external} to an attribute category minus the number {it:internal} to it,
divided by their sum. The index ranges from -1 (every tie stays within its own category - maximal
homophily/segregation) to +1 (every tie crosses categories - maximal heterophily/integration); 0
indicates ties are split between internal and external exactly as the network's overall tie count
would suggest.

{pstd}
Ties are treated as unvalued (presence/absence only) throughout - tie strength does not affect the
mixing table or the E-I index.

{pstd}
With {opt permutations()} greater than 1 (the default, 100), {cmd:nwmixing} also runs a QAP
permutation test: the attribute assignment is held fixed while the network itself is repeatedly
randomly permuted, building a null distribution of the E-I index under "no association between this
attribute and tie placement", and reports a two-sided p-value.


{title:Segregation indices: index() and generate()}

{pstd}
With {opt index()} or {opt generate()}, {cmd:nwmixing} also calculates indices of the segregation of a network by the attribute that the
{it:E-I} index and the mixing table do not give, and {help nwassortativity} does not either. The indices are those of the R package
{cmd:netseg}. The E-I index, the table and the QAP test are shown and stored as before. Nodes with a missing value of the attribute are left out of the groups, and so are their ties; the groups
are the distinct values of the attribute, in order.

{phang}
{bf:freeman} (undirected networks) is Freeman's (1972) segregation index: (expected - observed) / expected number of
ties between nodes of different groups, if the ties were spread at random over all pairs of nodes. It is 0 when the ties
are spread at random, 1 when no tie crosses a group boundary, and negative when ties cross more often than expected.

{phang}
{bf:gamix} is the mixing index of Gupta, Anderson and May (1989) as {cmd:netseg} calculates it: the table of the number of
ties from the group of the row to the group of the column (for an undirected network, of the ties between the groups, each tie
once; for a directed network the upper triangle of the table, as {cmd:netseg} does) is made symmetric, each row is divided by
its sum, and the index is (trace - 1) / (number of groups - 1). It is 1 when all ties are within groups and 0 when a
node's ties are spread over the groups in the same way whatever its group. It is not defined (.) when a group has no
ties at all.

{phang}
{bf:orwg} is the odds ratio of ties within groups: the odds that a pair of nodes of the same group is tied over the odds
for a pair of nodes of different groups. It is 1 without segregation and larger than 1 with it, and not defined (.) when no
tie or every tie is within groups.

{phang}
{bf:smi} (directed network, two groups) is the segregation matrix index of Bojanowski and Corten (2014): for each group,
the density of the ties within the group over the density of the ties from group 1 to group 2, rescaled as
(ratio - 1)/(ratio + 1) to run from -1 to 1. As in {cmd:netseg} the density from group 1 to group 2 is the reference
for both groups. {cmd:r(smi_ratio)} holds the ratios.

{phang}
{bf:coleman} (directed network) is Coleman's (1958) homophily index of each group: (ties within the group - expected) /
(ties sent by the group - expected), where the expected number of ties within the group is the ties it sends times
(group size - 1)/(number of nodes - 1); a group that sends fewer than the expected number of ties within the group
has the index (ties within - expected) / expected. It runs from -1 to 1. It is not defined (.) when it divides by 0.

{phang}
{opt generate()} (undirected network) saves the spectral segregation index of Echenique and Fryer (2007): for each group,
the subgraph of the nodes of the group is split into connected parts; within a part the ties are weighted by 1 over the
degree of the sending node in the whole network, and the index of a node is the leading eigenvalue of this matrix times the
node's share of the leading eigenvector, scaled to a mean of 1 within the part. A node with no tie to a node of its
group has the index 0; a node with a missing attribute has a missing index.

{pstd}
Ties are present or absent; the values of a valued network are ignored. Missing ties are treated as 0 and their number is
shown. Ties from a node to itself are ignored. The indices {bf:freeman}, {bf:gamix} and {bf:orwg} on a directed network
count the ties by direction, as {cmd:netseg} does. {opt index()} and {opt generate()} need an attribute with at least two groups among the nodes (error 198). A network without any tie between nodes
with a non-missing attribute has no mixing table and no E-I index and is refused with error 2000.


{title:Saving and exporting the graph}

{pstd}
{opt name()} names the graph in memory, {opt saving()} writes it to a {cmd:.gph} file and {opt export()} writes it with {helpb graph export}: the file extension sets the format, and {cmd:width()} and
the
other {cmd:graph export} options follow a comma. A graph or file of the same name is replaced; a trailing {cmd:, replace} is accepted and ignored. {opt plotoptions()} and {opt eiplotoptions()} remain
the
way to pass options to the two graphs ({opt twoway_options} cannot be used here: other options go to {helpb tabulate}).

{phang2}{cmd:. nwwebuse florentine, nwclear}{p_end}
{phang2}{cmd:. nwmixing flomarriage, attribute(priorates) plot eiplot name(mix) export(mix.png, width(1200))}{p_end}


{title:Remarks on plot}

{pstd}
The {opt plot} option draws the table with a built-in bar plot (the same plot the user-written {help tabplot} draws; {cmd:tabplot} itself is not needed, and is not used even if it is installed). Any
further options in {opt plotoptions()} are passed to {help twoway}. The built-in plot follows the idea and the look of Nick Cox's {cmd:tabplot} (SSC); thanks to N. J. Cox.


{title:Missing values}

{pstd}
Ties with a node whose attribute is missing are left out of the table and of the E-I index, and a note says how many
entries of the tie list that is. The permutations leave them out too: in each draw, the ties that then have a node
without a value. Two missing values do not count as the same group.


{title:Network types}

{pstd}
{bf:Directed:} the mixing table is directional (ego to alter); on an undirected network every tie is counted from both
ends, as the output notes. {bf:Valued:} tie values are ignored (every tie counts as present; the command prints a note). {bf:Missing ties:} count as no tie; the output gives their number.
{bf:Two-mode:} same as for the bipartite graph read as a one-mode network; {opt index()} and {opt generate()} refuse a two-mode network with error 6088. {bf:Signed:} not checked. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The segregation indices ({opt index()}, {opt generate()}) use the dense matrix of the network and the matrix of the group memberships (about four
{it:n} x {it:n} matrices). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused
with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}

{pstd}
The mixing table counts ties, so only the ties are listed (not all dyads). The significance test
({opt permutations()}) permutes the attribute on the dense adjacency matrix.

{pstd}
The permutations of {opt permutations()} act on the stored ties of a network that is held that way (a tie (u,v) lands in the cell
(inv u, inv v) of the permuted matrix, O(ties) per draw).


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwmixing flomarriage, attribute(priorates)}
	{cmd:. generate rich = wealth > 40 if !missing(wealth)}
	{cmd:. nwmixing flomarriage, attribute(rich) index(all) generate(ssi) permutations(1)}
	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwmixing lazega_adv, attribute(gender) index(smi coleman) permutations(1)}
	{cmd:. matrix list r(coleman)}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(EI_index)}}the observed E-I index{p_end}
{synopt:{bf:r(EI_pvalue)}}two-sided QAP permutation p-value with the plus-one Monte Carlo correction, 2(1 + k)/(permutations + 1) with k the number of draws in the smaller tail, so that it is never 0
(only when {opt permutations()} > 1){p_end}

{synopt:{bf:r(groups)}}number of groups (with {opt index()} or {opt generate()}){p_end}
{synopt:{bf:r(N_index)}}number of nodes in a group (with {opt index()} or {opt generate()}){p_end}
{synopt:{bf:r(freeman)}, {bf:r(gamix)}, {bf:r(orwg)}}the indices asked for in {opt index()}; missing if not defined{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(levels)}}the values of the attribute, in the order of the groups (with {opt index()} or {opt generate()}){p_end}
{synopt:{bf:r(generate)}}name of the new variable{p_end}
{synopt:{bf:r(netname)}}the network name{p_end}
{synopt:{bf:r(attribute)}}the {opt attribute()} variable name{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(table)}}the mixing table's own tie counts{p_end}
{synopt:{bf:r(col)}}the mixing table's column category values{p_end}
{synopt:{bf:r(row)}}the mixing table's row category values{p_end}
{synopt:{bf:r(smi)}, {bf:r(smi_ratio)}}1 x 2 matrices for the two groups (with {opt index(smi)}){p_end}
{synopt:{bf:r(coleman)}}1 x {it:G} matrix, one entry for each group (with {opt index(coleman)}){p_end}
{synopt:{bf:r(size)}}1 x {it:G} matrix of the group sizes (with {opt index()} or {opt generate()}){p_end}


{title:References}

{pstd}
Krackhardt, D., Stern, R.N. (1988). Informal networks and organizational crises: An experimental
simulation. {it:Social Psychology Quarterly} 51(2), 123-140.


{pstd}
Bojanowski, M. and Corten, R. (2014). Measuring segregation in social networks. {it:Social Networks} 39, 14-32.

{pstd}
Coleman, J.S. (1958). Relational analysis: the study of social organization with survey methods. {it:Human Organization}
17, 28-36.

{pstd}
Echenique, F. and Fryer, R.G. (2007). A measure of segregation based on social interactions. {it:Quarterly Journal of Economics} 122(2), 441-485.

{pstd}
Freeman, L.C. (1972). Segregation in social networks. {it:Sociological Methods and Research} 6, 411-429.

{pstd}
Gupta, S., Anderson, R.M. and May, R.M. (1989). Networks of sexual contacts: implications for the pattern of spread of
HIV. {it:AIDS} 3, 807-817.

{pstd}
The numbers of {opt index()} and {opt generate()} follow {cmd:freeman}, {cmd:gamix}, {cmd:orwg}, {cmd:smi}, {cmd:coleman} and {cmd:ssi} of the R package
{cmd:netseg} (Bojanowski, 2019).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/like-with-like/":Like with like}:
Do people mostly stay inside their own group?
Then read {browse "https://nwcommands.org/tutorials/15-homophily-mixing/":Tutorial 15: Homophily, Assortativity & Mixing}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwassortativity}, {help nwqap}, {help nwcorrelate}, {help nwegocomp}, {help nwclustering}, {help nwcommunity}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
