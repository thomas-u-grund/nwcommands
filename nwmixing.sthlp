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
{synopt:{opt name(string)}}Name of the graphs in memory: {it:name}{bf:_plot} and {it:name}{bf:_eiplot}; the graphs are unnamed when {opt name()}, {opt saving()} and {opt export()} are all absent{p_end}
{synopt:{opt sav:ing(filename)}}Save the graph; with both plots, the graph name is put before the extension to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph(s) with {helpb graph export}; the file extension sets the format{p_end}
{synopt:{opth permutations(int)}}Number of QAP permutations for the E-I index's own null
distribution and p-value; default = 100. Set to 1 to skip the permutation test entirely (only the
observed table/index are reported){p_end}
{synopt:{opth save(filename)}}Save the QAP permutation draws (variable {it:EI_simulated}) and the
observed value (variable {it:EI_observed}) to a dataset (an existing file is replaced); only when {opt permutations()} > 1{p_end}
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


{title:Saving and exporting the graph}

{pstd}
{opt name()} names the graph in memory, {opt saving()} writes it to a {cmd:.gph} file and {opt export()} writes it with {helpb graph export}: the file extension sets the format, and {cmd:width()} and the
other {cmd:graph export} options follow a comma. A graph or file of the same name is replaced; a trailing {cmd:, replace} is accepted and ignored. {opt plotoptions()} and {opt eiplotoptions()} remain the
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
{bf:Two-mode:} same as for the bipartite graph read as a one-mode network. {bf:Signed:} not checked. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The mixing table counts ties, so only the ties are listed (not all dyads). The significance test
({opt permutations()}) permutes the attribute on the dense adjacency matrix.

{pstd}
The permutations of {opt permutations()} act on the stored ties of a network that is held that way (a tie (u,v) lands in the cell
(inv u, inv v) of the permuted matrix, O(ties) per draw).


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwmixing flomarriage, attribute(priorates)}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(EI_index)}}the observed E-I index{p_end}
{synopt:{bf:r(EI_pvalue)}}two-sided QAP permutation p-value with the plus-one Monte Carlo correction, 2(1 + k)/(permutations + 1) with k the number of draws in the smaller tail, so that it is never 0
(only when {opt permutations()} > 1){p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netname)}}the network name{p_end}
{synopt:{bf:r(attribute)}}the {opt attribute()} variable name{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(table)}}the mixing table's own tie counts{p_end}
{synopt:{bf:r(col)}}the mixing table's column category values{p_end}
{synopt:{bf:r(row)}}the mixing table's row category values{p_end}


{title:References}

{pstd}
Krackhardt, D., Stern, R.N. (1988). Informal networks and organizational crises: An experimental
simulation. {it:Social Psychology Quarterly} 51(2), 123-140.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwassortativity}, {help nwqap}, {help nwcorrelate}

{hline}
{pstd}{it:nwcommands version 3.43.1, 1 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
