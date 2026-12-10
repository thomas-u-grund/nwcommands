{smcl}
{* *! version 1.0.0  5dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwegosim {hline 2}}Similarity of ego and alters on a node attribute (homophily of each node){p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab:nwegosim}
[{it:{help netname}}]
{cmd:,}
{opt att:ribute}({it:{help varname}})
{opt gen:erate}({it:{help newvar:newvarname}})
[{opt type(categorical|continuous)}
{opt ties(any|out|in|reciprocated)}
{opt corr:ection(#)}
{opt m:ethod(methodlist)}
{opt norm:alize(none|additive|ratio|interval)}
{opt replace}]

{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt att:ribute}({it:varname})}{bf:Required.} The node attribute, a variable of the data set (row {it:i} is node {it:i}){p_end}
{synopt:{opt gen:erate}({it:newvarname})}{bf:Required.} Start of the names of the new variables, see {help nwegosim##variables:New variables}{p_end}
{synopt:{opt type(string)}}{opt categorical} or {opt continuous}; default: categorical for a string variable, continuous for a numeric variable{p_end}
{synopt:{opt ties(string)}}which ties of ego are used: {opt out} (ties it sends; the default), {opt in} (ties it receives), {opt any} (a tie in either direction) or {opt reciprocated} (ties in both
directions){p_end}
{synopt:{opt corr:ection(#)}}categorical attribute: a number added to each cell of ego's 2 x 2 table before Yule's Q, the odds ratio and the log odds; default 0; 0.5 is the Haldane-Anscombe
correction{p_end}
{synopt:{opt m:ethod(methodlist)}}continuous attribute: any of {opt zegers}, {opt minovermax}, {opt absdiff}, {opt sqdiff}, {opt product}, {opt negabsdiff}, or {opt all}; default
{opt negabsdiff}{p_end}
{synopt:{opt norm:alize(string)}}continuous attribute: rescale it first: {opt none} (default), {opt additive} (subtract the mean), {opt ratio} (divide by the root of the sum of squares around the
mean) or {opt interval} (z-scores){p_end}
{synopt:{opt replace}}replace existing variables with these names{p_end}
{synoptline}


{title:Description}

{pstd}
For every node (ego), {cmd:nwegosim} measures how much the nodes it is tied to resemble it on one attribute: the homophily of each node. The
measures are saved as new variables, so that they can be used in a regression or a plot.

{pstd}
{bf:Categorical attribute.} For ego, every other node with a known category is a case, and the network is dichotomized (a tie is a value above 0).
Ego's 2 x 2 table has the cells {it:a} (tie, same category), {it:b} (tie, other category), {it:c} (no tie, same category) and {it:d} (no tie, other category).
The measures are computed from it; nothing is computed for a node without ties of the kind chosen with {opt ties()}.

{pstd}
{bf:Continuous attribute.} For each other node, the similarity of the two nodes on the attribute is calculated with the chosen
{opt method()}; the measure of ego is the Pearson correlation, over all other nodes, between the tie value of ego to the node and this
similarity (population moments). A positive value means that ego has stronger ties to nodes that are more similar.


{marker variables}{...}
{title:New variables}

{pstd}
{bf:Categorical attribute.}

{p2colset 9 33 35 2}{...}
{p2col:{it:generate}{bf:_h}}{it:H} = {it:a}/({it:a}+{it:b}), the share of ego's ties that go to its own category{p_end}
{p2col:{it:generate}{bf:_hstar}}{it:H*} = {it:H} minus the share of the other nodes in ego's category, ({it:a}+{it:c})/{it:n}{p_end}
{p2col:{it:generate}{bf:_coleman}}Coleman's index: {it:H*} divided by 1 - ({it:a}+{it:c})/{it:n} if {it:H*} >= 0, by ({it:a}+{it:c})/{it:n} otherwise{p_end}
{p2col:{it:generate}{bf:_ei}}E-I index, ({it:b}-{it:a})/({it:a}+{it:b}){p_end}
{p2col:{it:generate}{bf:_jaccard}}{it:a}/({it:a}+{it:b}+{it:c}){p_end}
{p2col:{it:generate}{bf:_yuleq}}Yule's Q, ({it:ad}-{it:bc})/({it:ad}+{it:bc}){p_end}
{p2col:{it:generate}{bf:_kappa}}Cohen's kappa of tie and same category, scaled by its largest value{p_end}
{p2col:{it:generate}{bf:_phi}}phi coefficient{p_end}
{p2col:{it:generate}{bf:_bona}}Bona's measure, ({it:ad} - sqrt({it:abcd}))/({it:ad} - {it:bc}){p_end}
{p2col:{it:generate}{bf:_odds}, {it:generate}{bf:_logodds}}odds ratio {it:ad}/{it:bc} and its logarithm{p_end}
{p2col:{it:generate}{bf:_fin}, {it:generate}{bf:_fout}}{it:a} and {it:b}: the number of ties inside and outside ego's category{p_end}
{p2colreset}{...}

{pstd}
Each measure is missing where its denominator is 0 (for example, the odds ratio of a table with an empty cell, unless {opt correction()} is used).
The attribute has to be known for ego.

{pstd}
{bf:Continuous attribute.} One variable per method, named {it:generate}{bf:_}{it:method}. The similarities of ego (value {it:x}) and another node (value {it:y}) are

{p2colset 9 33 35 2}{...}
{p2col:{bf:zegers}}2{it:xy}/({it:x}^2 + {it:y}^2) (Zegers and ten Berge 1985){p_end}
{p2col:{bf:minovermax}}min({it:x},{it:y})/max({it:x},{it:y}); equal values give 1 and a value of 0 is read as 0.01{p_end}
{p2col:{bf:absdiff}}|{it:x} - {it:y}|{p_end}
{p2col:{bf:sqdiff}}({it:x} - {it:y})^2{p_end}
{p2col:{bf:product}}{it:xy}{p_end}
{p2col:{bf:negabsdiff}}-|{it:x} - {it:y}|{p_end}
{p2colreset}{...}

{pstd}
{bf:absdiff} and {bf:sqdiff} are differences: a positive correlation means that the ties of ego go to nodes that are less like it.


{title:Network types}

{pstd}
{bf:Directed:} {opt ties()} chooses the direction; {opt any} takes the larger of the two values of a pair, {opt reciprocated} the smaller. An
{bf:undirected} network gives the same result for every {opt ties()}. {bf:Valued:} the categorical measures dichotomize (a value above 0 is a tie); the continuous
measures use the values. {bf:Two-mode:} refused (error 6088). {bf:Signed:} a negative value is not a tie for the categorical measures and enters the correlation of the
continuous ones. {bf:Missing ties:} a pair with a missing tie value needed by {opt ties()} is left out for ego, as a case of the 2 x 2 table and of the correlation; the output gives the number of
missing ties.
See {help nwnetworktypes}.{p_end}


{title:Remarks}

{pstd}
A numeric attribute is read as continuous unless {opt type(categorical)} says that its values are category codes; with no more than five whole-number
values {cmd:nwegosim} points this out.

{pstd}
The command needs the dense matrix of the network and refuses a network too large for it; compute it for a part of the network
({help nwsubset}, {help nwkeepnodes}).

{pstd}
The numbers are the same as those of the ego-alter similarity routines of the ego-network menu of UCINET (Borgatti, Everett and Johnson 2018) and were checked
against the R package {cmd:xucinet} (Borgatti, Agneessens and Everett), which reproduces them, on directed and undirected, binary and valued
networks with missing ties, an isolated node, missing attribute values and an attribute with a single category (largest difference
below 1e-14). {opt correction()} is an addition of {cmd:xucinet}, not of UCINET.


{title:Stored results}

{pstd}
{cmd:nwegosim} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(nodes)}}number of nodes{p_end}
{synopt:{cmd:r(correction)}}the correction (categorical attribute){p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(type)}}{cmd:categorical} or {cmd:continuous}{p_end}
{synopt:{cmd:r(ties)}}the {opt ties()} used{p_end}
{synopt:{cmd:r(attribute)}}the attribute{p_end}
{synopt:{cmd:r(vars)}}the new variables, in the order of the tables above{p_end}
{synopt:{cmd:r(method)}, {cmd:r(normalize)}}continuous attribute: the methods and the normalization used{p_end}
{p2colreset}{...}


{title:Examples}

	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwegosim lazega_adv, attribute(gender) generate(_gs) type(categorical)}
	{cmd:. sum _gs_h _gs_ei _gs_yuleq}
	{cmd:. nwegosim lazega_adv, attribute(gender) generate(_gs) type(categorical) correction(0.5) replace}
	{cmd:. nwegosim lazega_adv, attribute(age) generate(_as) method(all) normalize(interval)}


{title:References}

{pstd}
Borgatti, S.P., Everett, M.G. and Johnson, J.C. (2018). {it:Analyzing Social Networks}, 2nd ed. London: Sage.

{pstd}
Coleman, J.S. (1958). Relational analysis: the study of social organizations with survey methods. {it:Human Organization} 17, 28-36.

{pstd}
Krackhardt, D. and Stern, R.N. (1988). Informal networks and organizational crises: an experimental simulation. {it:Social Psychology Quarterly} 51, 123-140.

{pstd}
Zegers, F.E. and ten Berge, J.M.F. (1985). A family of association coefficients for metric scales. {it:Psychometrika} 50, 17-24.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwegocomp}, {help nwegotie}, {help nwegorecip}, {help nwhomophily}, {help nwmixing}, {help nwassortativity}, {help nwego}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
