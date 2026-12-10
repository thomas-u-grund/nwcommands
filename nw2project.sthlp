{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nw2project {hline 2}}One-mode projection of a two-mode network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nw2project}
[{it:{help netname}}]
{cmd:,}
{opt project(1|2)}
[{opth name(newnetname)}
{opt stat(string)}
{opt xvars}
{opt replace}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt project(1|2)}}Mode/level to collapse to{p_end}
{synopt:{opth name(newnetname)}}Name of the new one-mode network; default = {it:project}{p_end}
{synopt:{opt stat(min|max|minmax|sum|mean|count|binary|jaccard|cosine|newman)}}How to combine tie values (or, for the last 5, how to score shared-neighbor structure directly; {it:newman} is the
collaboration weight of Newman 2001, the sum over the shared nodes of the other mode of 1/(k - 1) with k the number of ties of the shared node, the weight of {cmd:tnet::projecting_tm}; for tie values
the mean of tnet's two directions); default = {it:minmax}{p_end}
{synopt:{opt xvars}}Generate Stata variables for the new network{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; without it a name in use is an error{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
Sometimes one wants to collapse a two-mode network to a one-mode network. This is called a one-mode
projection. Such a projection is a simplification of the network to nodes of one level only. The level
to which one wants to collapse is specified in option {bf:project()}.

{pstd}
For example, this loads a two-mode network and projects it onto level 1:

	{cmd:. nwwebuse davis, nwclear}
	{cmd:. nw2project davis, project(1) name(myproject1)}

{pstd}
By default, a one-mode projection on one level generates ties between nodes (on this level) when they
have at least one network neighbor on the other level in common.

{pstd}
When the source network is {bf:unvalued}, the tie value in the projection is simply the number of
shared neighbors on the other level (e.g. the number of institutions two people share).

{pstd}
When the source network is {bf:valued}, option {bf:stat()} controls how the tie values of the two
original ties (ego-to-shared-neighbor and alter-to-shared-neighbor) are combined, for every shared
neighbor, into a single projected tie value:

{p 8 12 2}{bf:stat(min)}{p_end}
{p 12 12 2}the overall minimum across all ego/alter-to-shared-neighbor tie values{p_end}
{p 8 12 2}{bf:stat(max)}{p_end}
{p 12 12 2}the overall maximum across all ego/alter-to-shared-neighbor tie values{p_end}
{p 8 12 2}{bf:stat(sum)}{p_end}
{p 12 12 2}the sum across all ego/alter-to-shared-neighbor tie values{p_end}
{p 8 12 2}{bf:stat(mean)}{p_end}
{p 12 12 2}the mean across all ego/alter-to-shared-neighbor tie values{p_end}
{p 8 12 2}{bf:stat(minmax)} (default){p_end}
{p 12 12 2}for each shared neighbor, take the minimum of the ego/alter tie values to that
neighbor, then take the maximum of those minima across all shared neighbors -
substantively, the strongest shared bond{p_end}

{pstd}
The remaining five options score the {bf:shared-neighbor structure itself} rather than
combining tie values. They are available for valued and unvalued source networks alike
(unlike the five above, which require a valued one). {opt count}, {opt binary}, {opt jaccard}
and {opt cosine} ignore tie values; {opt newman} uses them:

{p 8 12 2}{bf:stat(count)}{p_end}
{p 12 12 2}the number of shared neighbors - identical to the default on an
unvalued source network; on a valued one it ignores
tie strength entirely{p_end}
{p 8 12 2}{bf:stat(binary)}{p_end}
{p 12 12 2}1 whenever at least one shared neighbor exists, 0 (no tie) otherwise - a
plain co-affiliation indicator{p_end}
{p 8 12 2}{bf:stat(jaccard)}{p_end}
{p 12 12 2}the Jaccard similarity of the two nodes' neighbor sets: shared neighbors
divided by the size of the union of their neighbor sets{p_end}
{p 8 12 2}{bf:stat(cosine)}{p_end}
{p 12 12 2}the cosine similarity of the two nodes' neighbor sets: shared neighbors
divided by the geometric mean of their two degrees{p_end}
{p 8 12 2}{bf:stat(newman)}{p_end}
{p 12 12 2}the collaboration weight of Newman (2001): the sum over the shared neighbors of
1/(k - 1), with k the number of ties of the shared neighbor. On a valued network each term is
multiplied by the mean of the two tie values to the shared neighbor{p_end}

{pstd}
For example, suppose Peter and Thomas are both affiliated with Oxford (Peter: 7 years, Thomas: 5
years) and LiU (Peter: 1 year, Thomas: 1 year). Then:

		{c TLC}{hline 12}{c -}{hline 8}{c TRC}
		{c |} stat      {c |} value  {c |}
		{c LT}{hline 12}{c -}{hline 8}{c RT}
		{c |} min       {c |}   1    {c |}
		{c |} max       {c |}   7    {c |}
		{c |} sum       {c |}  14    {c |}
		{c |} mean      {c |} 3.5    {c |}
		{c |} minmax    {c |}   5    {c |}
		{c BLC}{hline 12}{c -}{hline 8}{c BRC}

{pstd}
The projected network's provenance (which network and mode it was projected from, and with
which {opt stat()}) is recorded on the new network itself, not just printed - see
{bf:r(provenance)} via {help nwname}, and {help nwsummarize}, which displays it.


{title:Network types}

{pstd}
{bf:Directed:} the projection is undirected. {bf:Valued:} on a valued network {opt stat()} combines the tie values
(default {opt minmax}); on an unvalued network the weight is the number of shared nodes; {opt count}, {opt binary},
{opt jaccard} and {opt cosine} ignore the values, {opt newman} uses them. {bf:Two-mode:} yes - the projection onto one mode.
{bf:Signed:} not treated specially. See {help nwnetworktypes}.{p_end}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(nodes)}}number of nodes in the projected network{p_end}
{synopt:{bf:r(ties)}}number of edges in the projected (undirected) network, each pair counted once{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/clubs/":Shared clubs}:
Two students never met but share three clubs. Are they connected?
Then read {browse "https://nwcommands.org/tutorials/16-two-mode-networks/":Tutorial 16: Two-Mode Networks}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

{p 4 4 2}{help nwproject} (an exact alias for this command), {help nw2set}, {help nw2fromedge}, {help nw2toedge}, {help nw2clustering}{p_end}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
