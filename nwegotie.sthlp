{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 18 23 2}{...}
{p2col :nwegotie {hline 2}}Egonet tie composition and valued tie composition{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwegotie}
[{it:{help netlist}}]
{cmd:,}
{opt gen:erate}({it:stub})
[{opt ties(which)}
{opt op(operator)}
{opt cutoff(#)}
{opt diag:onal}
{opt val:ues}
{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:stub})}{bf:Required.} Stub of the new variables (see below){p_end}
{synopt:{opt ties(which)}}which ties of ego are counted: {opt any} (a tie in either direction, counted once; the default),
{opt both} (ties in and out counted separately, so a reciprocated tie counts twice), {opt out}, {opt in}, {opt reciprocated},
or {opt equal} (reciprocated with the same value in both directions). With {opt values} the default is {opt out} and {opt any} is not allowed{p_end}
{synopt:{opt op(operator)}}what counts as a tie, together with {opt cutoff()}: the value must satisfy {it:value op cutoff}; one of {opt !=} (the default), {opt >}, {opt >=}, {opt ==}, {opt <=},
{opt <}{p_end}
{synopt:{opt cutoff(#)}}the value to compare with; default 0. A value of 0 is never a tie, whatever the operator{p_end}
{synopt:{opt diag:onal}}count ties of a node to itself (the network must allow self-loops); the default leaves them out{p_end}
{synopt:{opt val:ues}}describe the {it:values} of the ties of one network instead of mixing over a list of networks{p_end}
{synopt:{opt replace}}replace existing variables{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwegotie} describes the ties of each node (ego) in two ways.

{pstd}
{bf:Tie composition} (the default). The networks of the {it:netlist} are different relations among the same nodes (for
example advice, friendship and conflict). For each ego, {cmd:nwegotie} counts its ties in each relation and shows how
the ties are spread over the relations. The number of ties of an ego in one relation is its degree (out-degree,
in-degree or the union of both, according to {opt ties()}). Variables created (the stub is {it:s}, the networks are
{it:n1}, {it:n2}, ...):

{synoptset 25 tabbed}{...}
{synopt:{it:s}{bf:_ties}}the number of ties of ego over all networks{p_end}
{synopt:{it:s}{bf:_f_}{it:n1}, {it:s}{bf:_f_}{it:n2}, ...}the number of ties of ego in each network{p_end}
{synopt:{it:s}{bf:_p_}{it:n1}, {it:s}{bf:_p_}{it:n2}, ...}the share of ego's ties in each network{p_end}
{synopt:{it:s}{bf:_blau}}the Blau index of the mix, 1 minus the sum of the squared shares{p_end}
{synopt:{it:s}{bf:_iqv}}the Blau index divided by its largest value 1 - 1/{it:R} for {it:R} networks (the index of qualitative variation){p_end}

{pstd}
An ego without ties has a count of 0 and missing shares, Blau index and IQV. With one network the shares are 1, the
Blau index is 0 and the IQV is missing.

{pstd}
{bf:Valued tie composition} ({opt values}, one network). For each ego, the values of its ties: how many ties there are,
and the sum, mean, standard deviation, minimum, maximum and range of their values. The standard deviation divides by
the number of ties, not by one less. With {opt ties(both)} the values of the ties in both directions are taken
together; with {opt reciprocated} and {opt equal} both values of each pair are taken. Variables created:
{it:s}{bf:_n}, {it:s}{bf:_sum}, {it:s}{bf:_mean}, {it:s}{bf:_sd}, {it:s}{bf:_min}, {it:s}{bf:_max}, {it:s}{bf:_range}.
An ego without ties has {it:s}{bf:_n} = 0 and missing for the others.

{pstd}
All networks of the list must have the same number of nodes, and they must describe the same nodes in the same order.
Missing ties are not ties and their number is shown.


{title:Network types}

{pstd}
{bf:Directed:} the direction is used as {opt ties()} says. {bf:Undirected:} out, in and any are the same (the degree).
{bf:Valued:} {opt op()} and {opt cutoff()} decide which values are ties; {opt values} describes the values.
{bf:Signed:} negative values are ties when the operator allows (the default {opt !=} counts them; use {opt op(>)} to
count the positive ties only). {bf:Two-mode:} the network is read as the bipartite graph. {bf:Missing ties:} not ties.
See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The calculation uses dense matrices of the network (a few {it:n} x {it:n} matrices at once). A network whose dense
matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused with error 484.
For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwegotie} stores in {cmd:r()}: {cmd:r(N)}, the number of nodes; {cmd:r(R)}, the number of networks;
{cmd:r(networks)}; {cmd:r(generate)}, the stub; {cmd:r(ties)}; {cmd:r(variables)}, the names of the new variables.


{title:Examples}

{pstd}
The mix of the ties of each monk over the three liking rankings of Sampson's data:

	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwegotie samplk1 samplk2 samplk3, generate(t) ties(out)}
	{cmd:. list t_ties t_blau t_iqv in 1/5}

{pstd}
The values of the ties each monk sends in the pooled liking network:

	{cmd:. nwegotie samplike, generate(v) values ties(out)}
	{cmd:. sum v_n v_mean}


{title:References}

{pstd}
The measures follow Network | Ego Networks | Egonet Tie Composition and Egonet Valued Tie Composition of UCINET
(Borgatti, Everett and Freeman 2002); the numbers agree with {cmd:xucinet::xtiecomposition} and
{cmd:xucinet::xvaluedtiecomposition} (Borgatti, Agneessens and Everett).

{pstd}
Blau, P.M. (1977). {it:Inequality and Heterogeneity}. Free Press.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwego}, {help nwegocomp}, {help nwegosim}, {help nwegorecip}, {help nwdegree}, {help nwaltergen}, {help nwsummarize}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
