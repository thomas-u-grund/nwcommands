{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_cohesion:[NW-2.6.2] Cohesion, components and subgroups}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwnclan {hline 2}}Maximal n-clan enumeration{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwnclan}
[{it:{help netlist}}]
{cmd:,}
{c -(}{opth gen:erate(newvarname)} | {opt count:only}{c )-}
[{opt sym}
{opth n(int)}
{opt replace}
{opth minsize(int)}
{opt max:cliques(#)}
{opt maxt:ime(#)}
{opt nom:atrix}
{opt silent}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt sym}}On a directed network, analyse the symmetrized network (a tie counts in both directions, with the larger of its two values); without it a directed network with unreciprocated ties is
refused (error 198){p_end}
{synopt:{opth n(int)}}Maximum geodesic distance allowed between any two members; default = 2{p_end}
{synopt:{opth gen:erate(newvarname)}}{bf:Required.} Name of the Stata variable that stores each node's largest maximal-n-clan membership size; with several networks the variables are
numbered ({it:newvarname}{bf:1}, {it:newvarname}{bf:2}, ...){p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opth minsize(int)}}Smallest n-clan size to report; default = 3{p_end}
{synopt:{opt max:cliques(#)}}Stop with an error when more than this many maximal n-cliques have to be examined while looking for n-clans; default = 1,000,000{p_end}
{synopt:{opt maxt:ime(#)}}Stop with an error when the search has run for this many seconds without finishing; default = 60{p_end}
{synopt:{opt count:only}}Only count the sets (and tabulate them by size) - nothing is stored, so the count is not limited by memory; {opth gen:erate(newvarname)} is then not needed{p_end}
{synopt:{opt nom:atrix}}Do not build the sets-by-nodes matrix; the {opth gen:erate(newvarname)} variable and the count are still returned{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwnclan} enumerates every maximal n-clan (Mokken 1979) in the network(s) in {help netlist} - an
{help nwnclique:n-clique} (see that command for the base concept and {opth n(int)}) that additionally
requires every pair of its own members to be reachable from one another {it:while staying inside the group}, within {opth n(int)} steps. An ordinary n-clique only guarantees each pair's shortest path
in
the {it:whole} network is within {opth n(int)} - that path may run through a node that is not itself
one of the n-clique's own members, a known limitation of the plain n-clique concept (Alba 1973).
n-clans fix exactly that: every member must be able to reach every other member using only paths that
never leave the group.

{pstd}
{cmd:nwnclan} works by first enumerating every maximal n-clique (the same computation
{help nwnclique} itself performs) and then keeping only the ones whose own induced subgraph - built
from the {it:original} network, restricted to just that n-clique's members - has every pair of
members within {opth n(int)} steps of {it:each other, using only ties between members}. This matches
the standard treatment of n-clans in the literature: a maximal n-clique that fails this check is
simply not reported as a clan at all, rather than being replaced with some smaller, clan-qualifying
subset of itself - a genuine, deliberate limitation of the concept, not a shortcut taken here. Every
n-clan is therefore also an n-clique, but not every n-clique is an n-clan; on a network with no
"shortcut" structure (e.g. a network where every node's shortest paths to everyone else already stay
within whatever locally-dense region it belongs to) the two coincide exactly.

{pstd}
Like n-cliques, n-clans genuinely overlap, so {cmd:nwnclan} follows {help nwnclique}'s own output
shape: a single per-node "largest maximal n-clan membership size" summary variable
({opth gen:erate(newvarname)}, required), plus the complete overlapping structure in
{bf:r(nclan_matrix)} and {bf:r(nclans)}. {opth minsize(int)} defaults to 3, matching
{help nwclique} / {help nwnclique}.


{title:Network types}

{pstd}
{bf:Directed:} refused (error 198) when some ties are not reciprocated, because the measure is defined for undirected networks; option {opt sym} analyses the symmetrized network (a tie counts in both
directions, with the larger of its two
values) and the output says so. A directed network whose ties are all reciprocated is the same as an undirected one and is analysed as such (the output says so). {bf:Valued:} tie values are ignored
(every tie counts as present; the command
prints a note). {bf:Two-mode:} same as for the bipartite graph read as a one-mode network. {bf:Signed:} not checked. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{bf:Feasible sizes.} The n-clans are the maximal n-cliques whose members are also within {it:n} steps of each other
inside the group. The search does not list all maximal n-cliques first: it drops a branch as soon as a member
already in the group is more than {it:n} steps from the newest member inside the group plus its remaining
candidates (distances only grow in the subsets a clan below the branch can be), which leaves the clans found, and
their order, unchanged. For example, a random network of 5,000 nodes with 10 ties drawn per node has 165,097 2-clans: they can be found with {opt nomatrix}, but the
clans-by-nodes matrix (165,097 x 5,000) is too large to build.
Larger {opt n()} makes the "distance at most {it:n}" graph denser and the search much longer: at 1,000 nodes
and {opt n(3)} the default limit of 60 seconds ({opt maxtime()}) already stops the search.

{pstd}
{bf:Guards.} The command stops with r(484) and a message that names the option to raise when more than
{opt maxcliques()} maximal n-cliques (default 1,000,000) had to be examined, when the result matrix would be too
large to build (more than 50 million numbers; use {opt nomatrix}), or when the search has run for {opt maxtime()}
seconds (default 60). {opt countonly} counts and tabulates the clans by size without storing them.

{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwnclan flomarriage, generate(_nclannum)}
	{cmd:. nwnclan flomarriage, n(3) generate(_nclannum) replace}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(nclans)}}number of maximal n-clans found meeting {opth minsize(int)}{p_end}
{synopt:{bf:r(maxsize)}}size of the largest set (with {opt countonly} or {opt nomatrix}){p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(size_table)}}(with {opt countonly} or {opt nomatrix}) sizes and the number of sets of each size{p_end}
{synopt:{bf:r(nclan_matrix)}}n-clans-by-nodes 0/1 membership matrix, one row per maximal n-clan (not with {opt countonly} or {opt nomatrix}){p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created.{p_end}

{title:References}

{pstd}
Mokken, R.J. (1979). Cliques, clubs and clans. {it:Quality and Quantity} 13(2), 161-173.

{pstd}
Alba, R.D. (1973). A graph-theoretic definition of a sociometric clique. {it:Journal of Mathematical Sociology} 3(1), 113-126.

{pstd}
Wasserman, S., Faust, K. (1994). {it:Social Network Analysis: Methods and Applications}. Cambridge
University Press. (cliques and cohesive subgroups)


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwnclique}, {help nwclique}, {help nwkplex}, {help nwkcomponents}, {help nwgeodesic}, {help nwkcore}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
