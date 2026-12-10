{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_statmodels:[NW-2.6.7] Statistical tests}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwcug {hline 2}}Conditional Uniform Graph (CUG) test{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcug}
[{it:{help netname}}]
{cmd:,}
{opt stat(command)}
{opt rname(string)}
[{opth reps(int)}
{opt seed(int)}
{opt tail(both|upper|lower)}
{opt condition(density|census|mode1degree|mode2degree|degrees)}
{opt trades(#)}
{opt silent}
{opt plot}
{opt name(string)}
{opt saving(filename)}
{opt export(filename[, options])}
{it:twoway_options}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt stat(command)}}Command template used to compute the test statistic; the token {bf:##net##} marks where the network name belongs (without it, the name follows the command name){p_end}
{synopt:{opt rname(string)}}Name of the {it:stat}'s {bf:r()} scalar to use as the test statistic{p_end}
{synopt:{opth reps(int)}}Number of conditioned random networks to draw; default = 1000{p_end}
{synopt:{opt seed(int)}}Set the random-number seed before drawing (for reproducibility){p_end}
{synopt:{opt tail(both|upper|lower)}}Which tail(s) to report a p-value for; default = {it:both}{p_end}
{synopt:{opt condition(density|census|mode1degree|mode2degree|degrees)}}Null model to condition random draws on; default = {it:density}; {it:census} for directed one-mode networks, {it:degrees} for
one-mode and two-mode networks, {it:mode1degree} and {it:mode2degree} for two-mode networks{p_end}
{synopt:{opt trades(#)}}{bf:condition(degrees)}: the number of attempted tie swaps (one-mode; default = 10 times the number of ties) or curveball trades (two-mode; default = 5 times the number of
nodes of the smaller mode, the first draw follows 6 times that many) between two draws{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}
{synopt:{opt plot}}Draw a histogram of the {bf:reps()} null draws, with a dashed reference line at the observed statistic (the same comparison R's {bf:sna::plot.cug.test()} draws){p_end}
{synopt:{opt name(string)}}Name for the graph created by {opt plot}; default = {bf:cug}{p_end}
{synopt:{opt sav:ing(filename)}}Save the graph to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph with {helpb graph export}; the file extension sets the format{p_end}
{synopt:{it:twoway_options}}Other options of {helpb twoway}, applied last; without {opt plot}, {opt saving()}, {opt export()} and these options give an error{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwcug} performs a Conditional Uniform Graph (CUG) test (Anderson, Butts and Carley 1999): it
compares an observed network statistic against the distribution of that same statistic computed on
{bf:reps} random networks drawn uniformly from the set of all networks with the same number of nodes
and the same density as {help netname} (using {help nwrandom}'s {bf:density()} conditioning). This
answers "is my observed statistic unusual, given only the size and density of the network?" - a
standard baseline null model in network analysis, since many statistics (e.g. transitivity, number of
components) are mechanically related to density alone, and a CUG test controls for that before
attributing a finding to genuine structure.

{pstd}
{bf:stat()} is a full command template (any {cmd:nw*} command plus whatever options it needs) that
returns a scalar in {bf:r()}; use the literal token {bf:##net##} wherever the network name belongs -
{cmd:nwcug} substitutes it with the observed network's name once, and with a freshly-drawn random
network's name {bf:reps()} times. {bf:rname()} names the returned scalar (without the surrounding
{cmd:r(...)}). Passing whatever {bf:replace}-style option the command needs (as part of the template)
is the caller's responsibility, since the same command runs once per random draw. When {bf:stat()} has no
{bf:##net##}, the network name is put right after the command name, so {cmd:stat(nwclustering)} is
{cmd:stat(nwclustering ##net##)} and {cmd:stat(nwdyads)} is {cmd:stat(nwdyads ##net##)}; the token is
needed only for a command or a program of your own that takes the network elsewhere. For example, to
test whether the Florentine marriage network's component count is unusual for its size and density:

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwcug flomarriage, stat(nwcomponents ##net##, generate(cc) replace silent) rname(components) reps(1000) seed(12345)}

{pstd}
{opt condition(density|census)} chooses what property of {help netname} the random draws must
share, via {help nwrandom}'s own {bf:density()} (the default) or {bf:census()} conditioning.
{bf:condition(density)} draws uniformly from every network with the same node count and density -
the standard baseline used above. {bf:condition(census)} instead draws uniformly from every
network with the {it:same dyad census} (identical mutual/asymmetric/null tie counts, via
{help nwdyads}) as {help netname} - a stricter, reciprocity-aware null model: two directed networks
can share the same overall density while differing sharply in how many ties are reciprocated, so a
statistic that is unremarkable once density alone is held fixed can still be unusual once
reciprocity is held fixed too (or vice versa). {bf:condition(census)} requires a directed network -
mutual/asymmetric/null dyad types have no meaning for undirected ties, where every dyad is simply
tied or not.

{pstd}
{bf:condition(degrees)} keeps the degree of every node (in a directed network its out-degree and its in-degree): the
draws are random networks with exactly the degrees of {help netname}, no self-loops and no pair tied twice. It asks whether
a statistic goes beyond what the degrees alone produce: popular nodes are tied to each other more often by chance, so
clustering or a core can look remarkable against {bf:condition(density)} and ordinary against {bf:condition(degrees)}.
The draws form a chain of random tie swaps on a copy of {help netname} (two ties a-b and c-d become a-d and c-b, see
{help nwpermute} with {opt swap}), as R's {cmd:igraph::rewire(g, keeping_degseq())}; {opt trades()} sets the number of
attempted swaps between two draws. The copy keeps the node names and attributes of {help netname}, and tie values move
with their ties. The draws use the native plugin. For example, the global clustering
coefficient of the Florentine marriage network is 0.191; random networks with its density have 0.147 on average and
networks with its degrees 0.165 (sd 0.078), which agrees with {cmd:igraph} (0.162, sd 0.077):

	{cmd:. nwcug flomarriage, stat(nwclustering) rname(cluster_global) condition(degrees) reps(2000) seed(3)}

{pstd}
Some statistics are fixed by the dyad census (reciprocity, for example). With {bf:condition(census)} their null distribution has standard deviation 0 and the test carries no information; the command
prints a one-line note in that case.

{pstd}
{bf:tail()} controls which p-value(s) are reported: {bf:upper} is the proportion of random draws with
a statistic at least as large as observed (evidence the observed value is unusually {it:high});
{bf:lower} is the proportion at least as small (unusually {it:low}); {bf:both} (the default) reports
both, plus a two-sided p-value ({bf:r(p)}, twice the smaller one-sided p-value, capped at 1).

{pstd}
{opt plot} draws a histogram of the {bf:reps()} null draws with a dashed vertical line at the
observed statistic - the standard visual check for a CUG test (is the observed value out in the
tail of the null distribution, or comfortably inside it?), the same comparison R's {bf:sna}
package's {bf:plot.cug.test()} draws for its own {bf:cug.test()}. Grayscale by design, matching
every other plot this package produces.

{pstd}
For a two-mode network the null networks are two-mode networks with the same nodes (and the same node names and attributes) as {help netname}; the draws are made by a kernel of the native plugin, so
the time of a test is that of the statistic. The conditions are
{p_end}

{phang2}{bf:condition(density)} (the default): the same number of ties between a random mode-1 node and a random mode-2 node, no pair twice ({cmd:igraph::sample_bipartite(type = "gnm")},
{cmd:vegan::nullmodel(method = "r00")}).{p_end}
{phang2}{bf:condition(mode1degree)}: every mode-1 node keeps its degree and takes its partners at random among all mode-2 nodes ({cmd:vegan} method {cmd:r0}).{p_end}
{phang2}{bf:condition(mode2degree)}: the same for the mode-2 nodes ({cmd:vegan} method {cmd:c0}).{p_end}
{phang2}{bf:condition(degrees)}: both degree sequences stay, the curveball algorithm of Strona et al. (2014) ({cmd:vegan} method {cmd:curveball}; the same null model as {help nwpermute} with
{opt swap}, which exchanges the partners of two ties). The draws form a chain; {opt trades()} sets the number of trades between two draws.{p_end}

{pstd}
The values of a valued two-mode network are shuffled over the ties of every draw (the number of ties and the degrees count ties, not values). {bf:condition(census)} counts the dyads of a directed
one-mode network and is refused for a two-mode network (error 198); {bf:condition(mode1degree)} and {bf:condition(mode2degree)} are refused for a one-mode network. For example, to test whether the
nestedness of the Southern women is unusual for their degrees:

	{cmd:. nwwebuse davis, nwclear}
	{cmd:. nwcug davis, stat(nw2nested ##net##) rname(nodf) condition(degrees) reps(1000) seed(1)}

{pstd}
The means and standard deviations of the null distributions agree with those of {cmd:vegan::nullmodel} in R (1,000 draws of the nestedness NODF of the Southern women: 36.98 against 36.78 for
{it:density}, 38.81 against 38.81 for {it:mode1degree}, 44.53 against 44.53 for {it:mode2degree}, 48.36 against 48.43 for {it:degrees}).


{title:Network types}

{pstd}
{bf:Directed:} {opt condition(census)} needs a directed one-mode network; {opt condition(degrees)} keeps out-degrees and
in-degrees. {bf:Valued:} the use of tie values depends on the command in {opt stat()}; the values of a valued two-mode
network are shuffled over the ties of every draw. {bf:Two-mode:} yes - the null networks are two-mode networks with the
same nodes (conditions above). {bf:Signed:} depends on the command in {opt stat()}. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Every draw of the null distribution is a new random network ({help nwrandom}) and the statistic is computed on it. With {cmd:condition(density)} above 5,000 nodes the positions of the ties are drawn
directly, so the time is mainly that of the statistic.
{cmd:condition(census)} works on the matrix.


{title:Saving and exporting the graph}

{pstd}
{opt name()} names the graph in memory, {opt saving()} writes it to a {cmd:.gph} file and {opt export()} writes it with {helpb graph export}: the file extension sets the format, and {cmd:width()} and
the
other {cmd:graph export} options follow a comma. A graph or file of the same name is replaced; a trailing {cmd:, replace} is accepted and ignored. Other options go to {helpb twoway} and come last, so
they
replace the defaults. 

{phang2}{cmd:. nwwebuse florentine, nwclear}{p_end}
{phang2}{cmd:. nwcug flomarriage, stat(nwclustering) rname(cluster_global) condition(degrees) reps(500) seed(3) plot export(cug.png, width(1200))}{p_end}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(obs)}}observed statistic{p_end}
{synopt:{bf:r(reps)}}number of random draws{p_end}
{synopt:{bf:r(mean_null)}}mean of the statistic across random draws{p_end}
{synopt:{bf:r(sd_null)}}standard deviation of the statistic across random draws{p_end}
{synopt:{bf:r(p_greater)}}(1 + number of random draws >= observed)/(draws + 1) (upper-tail p-value, never 0){p_end}
{synopt:{bf:r(p_less)}}(1 + number of random draws <= observed)/(draws + 1) (lower-tail p-value, never 0){p_end}
{synopt:{bf:r(p)}}two-sided p-value (2 * min(p_greater, p_less), capped at 1){p_end}


{title:References}

{pstd}
Strona, G., Nappo, D., Boccacci, F., Fattorini, S., San-Miguel-Ayanz, J. (2014). A fast and unbiased procedure to randomize ecological binary matrices with fixed row and column
totals. {it:Nature Communications} 5, 4114.

{pstd}
Anderson, B.S., Butts, C., Carley, K. (1999). The interaction of size and density with graph-level
indices. {it:Social Networks} 21(3), 239-267.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/compared-with-what/":Compared with what?}:
Is this a lot of triangles? Compared with what?
Then read {browse "https://nwcommands.org/tutorials/19-testing/":Tutorial 19: Testing Hypotheses about Networks}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwrandom}, {help nwdyads}, {help nwpermute}, {help nwqap}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
