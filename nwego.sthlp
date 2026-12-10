{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwego {hline 2}}Ego-network size and density{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwego}
[{it:{help netlist}}]
{cmd:,}
{opth sizevar(newvarname)} {opth densvar(newvarname)}
[{opt replace}
{opt silent}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth sizevar(newvarname)}}{bf:Required.} Name of the Stata variable that stores ego-network size{p_end}
{synopt:{opth densvar(newvarname)}}{bf:Required.} Name of the Stata variable that stores ego-network density{p_end}
{synopt:{opt replace}}Replace existing variables{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwego} calculates, for every node, the size and density of its ego network. A node's alters are
every other node it has any tie with - for a directed network, the union of its incoming and
outgoing ties (the standard "who is in ego's network at all" question; this is distinct from
{help nwaltergen}'s own alter-aggregation convention, which deliberately keeps incoming and outgoing
ties separate for a different purpose).

{pstd}
{bf:Ego-network size} is simply the number of alters (equivalent to {help nwdegree} for an
undirected network; for a directed network it is the count of {it:distinct} nodes tied in either
direction, not the sum of in- and out-degree, which could double-count a reciprocated tie).

{pstd}
{bf:Ego-network density} is the proportion of possible ties actually present {it:among the alters themselves} - ego itself is excluded, the standard convention for reporting how interconnected an
ego's contacts are with each other, independent of their (by definition, complete) ties to ego. For
a directed network, ordered alter-alter pairs are counted (an alter set of size {it:k} has
{it:k(k-1)} possible ties); for an undirected network, unordered pairs are counted ({it:k(k-1)/2}
possible ties). An ego with fewer than 2 alters has no pair to assess - density is reported missing
for it, not spuriously 0 or 1.

{pstd}
{opt sizevar()} and {opt densvar()} are both required and name the Stata variables that store
ego-network size and density, respectively. With a list of several networks the variables are numbered by
network: {it:sizevar}{bf:1} and {it:densvar}{bf:1} for the first network, {it:sizevar}{bf:2} and {it:densvar}{bf:2} for
the second, and so on.


{title:Network types}

{pstd}
{bf:Directed:} the alters are the in- and out-neighbours; the alter-alter density counts ordered pairs. {bf:Valued:} tie
values are ignored (every tie counts as present; the command prints a note). {bf:Two-mode:} same as for the bipartite
graph read as a one-mode network. {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwego flomarriage, sizevar(_egosize) densvar(_egodensity)}


{title:References}

{pstd}
Burt, R.S. (1992). {it:Structural Holes: The Social Structure of Competition}. Harvard University
Press. (ego-network density as used in structural holes analysis - see also {help nwconstraint},
{help nwburt})


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/how-far/":How many handshakes?}:
How many steps from one person to another, and can you get back?
Then read {browse "https://nwcommands.org/tutorials/10-paths-ego-networks/":Tutorial 10: Paths & Ego Networks}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwegocomp}, {help nwegosim}, {help nwegotie}, {help nwegorecip}, {help nwdegree}, {help nwaltergen}, {help nwconstraint}, {help nwburt}, {help nwegoplot}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
