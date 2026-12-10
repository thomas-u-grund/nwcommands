{smcl}
{* *! version 1.0.0  5dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwegocomp {hline 2}}Composition of the ego networks by a node attribute{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab:nwegocomp}
[{it:{help netname}}]
{cmd:,}
{opt att:ribute}({it:{help varname}})
{opt gen:erate}({it:{help newvar:newvarname}})
[{opt type(categorical|continuous)}
{opt ties(any|out|in|reciprocated)}
{opt ignoreown}
{opt weight:ing(analytic|none|multiply)}
{opt replace}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt att:ribute}({it:varname})}{bf:Required.} The node attribute, a variable of the data set (row {it:i} is node {it:i}){p_end}
{synopt:{opt gen:erate}({it:newvarname})}{bf:Required.} Start of the names of the new variables, see {help nwegocomp##variables:New variables}{p_end}
{synopt:{opt type(string)}}{opt categorical} or {opt continuous}; default: categorical for a string variable, continuous for a numeric variable{p_end}
{synopt:{opt ties(string)}}which ties define the alters of a node: {opt any} (a tie in either direction; the default), {opt out} (ties the node sends), {opt in} (ties it receives) or
{opt reciprocated} (ties in both directions){p_end}
{synopt:{opt ignoreown}}categorical attribute: leave out the alters that are in the category of ego{p_end}
{synopt:{opt weight:ing(string)}}continuous attribute: {opt analytic} (tie values are analytic weights; the default), {opt none} (every alter counts once) or {opt multiply} (the attribute value of an
alter is multiplied by the tie value){p_end}
{synopt:{opt replace}}replace existing variables with these names{p_end}
{synoptline}


{title:Description}

{pstd}
For every node (ego), {cmd:nwegocomp} describes who its alters are, in terms of one attribute, and saves the numbers as new
variables. A categorical attribute (a type of workplace, a gender, an office) gives the number and the share of the alters in each
category and the heterogeneity of the mix (the Blau index and the index of qualitative variation, IQV). A continuous
attribute (an age, a score) gives the mean, the sum, the minimum, the maximum and the spread of the attribute among the alters.

{pstd}
The alters of a node are the nodes with which it has a tie that has a value above 0 (a negative value is not a tie); {opt ties()}
says in which direction. On a valued network the tie values weigh the alters: the count of a category is the sum of the tie values to its alters
(on a binary network, the number of alters).
A node is not its own alter, and a node whose attribute is missing is not counted as an alter.

{pstd}
For one summary statistic of the alters on a variable of the data set ({cmd:mean}, {cmd:sum}, {cmd:diversity},
{cmd:proportion}, ...) with more options for the neighbourhood, such as {opt hop()}, see {helpb nwaltergen}.


{marker variables}{...}
{title:New variables}

{pstd}
{bf:Categorical attribute.} The categories are the distinct values of the attribute, in the order of their values (alphabetical for a string); they
are numbered 1, 2, ..., {it:K} and each variable label says which category is meant.

{p2colset 9 33 35 2}{...}
{p2col:{it:generate}{bf:_f}{it:#}}number of alters in category {it:#}, weighted by the tie values{p_end}
{p2col:{it:generate}{bf:_p}{it:#}}share of the alters in category {it:#} (missing if the node has no alters){p_end}
{p2col:{it:generate}{bf:_blau}}Blau index, 1 minus the sum of the squared shares{p_end}
{p2col:{it:generate}{bf:_iqv}}IQV, the Blau index divided by its largest possible value 1 - 1/{it:K} (0 if the attribute has one category){p_end}
{p2colreset}{...}

{pstd}
{bf:Continuous attribute.} The statistics are over the alters with a known value of the attribute.

{p2colset 9 33 35 2}{...}
{p2col:{it:generate}{bf:_avg}}mean (weighted by the tie values with {cmd:weighting(analytic)}){p_end}
{p2col:{it:generate}{bf:_sum}}sum of the attribute values of the alters (not weighted){p_end}
{p2col:{it:generate}{bf:_min}, {it:generate}{bf:_max}}smallest and largest value{p_end}
{p2col:{it:generate}{bf:_sd}}standard deviation (divides by the sum of the weights){p_end}
{p2col:{it:generate}{bf:_estsd}}estimate of the standard deviation (the divisor is reduced by one alter){p_end}
{p2col:{it:generate}{bf:_cv}}coefficient of variation, {it:_sd}/{it:_avg} (0 if the mean is 0){p_end}
{p2col:{it:generate}{bf:_num}}number of alters{p_end}
{p2col:{it:generate}{bf:_wnum}}sum of the weights of the alters{p_end}
{p2colreset}{...}

{pstd}
A node without alters has 0 alters and missing values for the other statistics.


{title:Network types}

{pstd}
{bf:Directed:} {opt ties()} chooses the direction; {opt any} takes the larger of the two values of a pair, {opt reciprocated} the smaller.
An {bf:undirected} network gives the same result for every {opt ties()}. {bf:Valued:} the tie values weigh the alters as described above; a
value of 0 or less is no tie. {bf:Two-mode:} refused (error 6088); project it first ({help nw2project}). {bf:Signed:} a negative
value is not a tie. {bf:Missing ties:} a pair with a missing tie value in either direction needed by {opt ties()} is left out for ego (it is not counted as
0 and not as a tie); the output gives the number of missing ties. See {help nwnetworktypes}.{p_end}


{title:Remarks}

{pstd}
A numeric attribute is read as continuous unless {opt type(categorical)} says that its values are category codes. If it has no more
than five different values, all whole numbers, {cmd:nwegocomp} says so in the output, because such an attribute is usually a
set of codes.
A node whose own attribute value is missing has alters and counts, but with {opt ignoreown} no alter is left out for it.

{pstd}
The command needs the dense matrix of the network and refuses a network too large for it; compute it for a part of the network
({help nwsubset}, {help nwkeepnodes}).

{pstd}
The numbers are the same as those of the routines of the ego-network menu of UCINET for composition (Borgatti, Everett and Johnson 2018) and were checked
against the R package {cmd:xucinet} (Borgatti, Agneessens and Everett), which reproduces them, on directed and undirected, binary and valued
networks with missing ties, an isolated node, missing attribute values and an attribute with a single category (largest difference
below 1e-14).


{title:Stored results}

{pstd}
{cmd:nwegocomp} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(nodes)}}number of nodes{p_end}
{synopt:{cmd:r(ncat)}}number of categories (categorical attribute){p_end}
{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{cmd:r(freq)}}categorical attribute: number of nodes and share of nodes in each category{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(type)}}{cmd:categorical} or {cmd:continuous}{p_end}
{synopt:{cmd:r(ties)}}the {opt ties()} used{p_end}
{synopt:{cmd:r(attribute)}}the attribute{p_end}
{synopt:{cmd:r(vars)}}the new variables, in the order of the tables above{p_end}
{synopt:{cmd:r(weighting)}}continuous attribute: the weighting used{p_end}
{p2colreset}{...}


{title:Examples}

	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwegocomp lazega_adv, attribute(office) generate(_oc)}
	{cmd:. nwegocomp lazega_adv, attribute(office) generate(_oc) ties(out) ignoreown replace}
	{cmd:. nwegocomp lazega_adv, attribute(age) generate(_ac)}
	{cmd:. sum _ac_avg _ac_sd}


{title:References}

{pstd}
Blau, P.M. (1977). {it:Inequality and Heterogeneity}. New York: Free Press.

{pstd}
Borgatti, S.P., Everett, M.G. and Johnson, J.C. (2018). {it:Analyzing Social Networks}, 2nd ed. London: Sage.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwegosim}, {help nwegotie}, {help nwegorecip}, {help nwaltergen}, {help nwego}, {help nwegoplot}, {help nwhomophily}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
