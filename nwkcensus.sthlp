{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.3] Paths, flows and ego networks}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwkcensus {hline 2}}Census of the paths and cycles up to a length{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwkcensus}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:stub})
[{opt t:ype}({it:type})
{opt max:len}(#)
{opt replace}
{opt force}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:stub})}{bf:Required.} Stub of the new variables: {it:stub}{bf:_}{it:k} for each length {it:k}{p_end}
{synopt:{opt t:ype}({it:type})}{bf:path} (the default) or {bf:cycle}{p_end}
{synopt:{opt max:len}(#)}longest length to count; default 3 (at least 1 for paths, 2 for cycles; at most 100){p_end}
{synopt:{opt replace}}replace existing variables{p_end}
{synopt:{opt force}}run although the estimated time is above the limit{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwkcensus} counts the paths or the cycles of each length up to {opt maxlen()}, in the whole network and through
each node, as {cmd:sna::kpath.census} and {cmd:sna::kcycle.census} do. A path of length {it:k} runs along {it:k} ties
through {it:k} + 1 different nodes; a cycle of length {it:k} runs along {it:k} ties and back to its first node through {it:k}
different nodes.

{pstd}
In a directed network the ties are followed in their direction and each directed path or cycle is counted once. A
mutual pair of ties is a cycle of length 2. In an undirected network each path and each cycle is counted once,
whichever way it is walked; cycles have at least three nodes, so there is no cycle of length 2. A path of length 1 is
a tie, a cycle of length 3 a triangle.

{pstd}
For each length {it:k} the command creates the variable {it:stub}{bf:_}{it:k} holding the number of paths (cycles) of
that length that contain the node as one of their nodes (as the end, or inside the path). The total number of paths (cycles)
of each length is stored in {cmd:r(count)}.

{pstd}
Ties are present or absent; the values of a valued network are ignored. Missing ties are treated as 0 and their number is
shown. Ties from a node to itself are ignored.


{title:Network types}

{pstd}
{bf:Directed:} the direction of the ties is used. {bf:Undirected:} paths and cycles are counted without direction.
{bf:Valued:} a tie is present or absent. {bf:Signed:} a negative value is a tie. {bf:Two-mode:} refused with error 6088.
{bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The number of paths grows quickly with the length and the density of the network: the command lists them one by one, so
that a long {opt maxlen()} on a large dense network takes very long: a network of 60 nodes with 18 ties per node takes 4 seconds with {opt maxlen(4)}, a minute with {opt maxlen(5)} and about 20
minutes with {opt maxlen(6)}.
The command estimates the time from the number of walks of each length and stops at once with error 484 when it is more than 2 minutes; option {opt force} runs it anyway. Start with the default of
3. For all commands at
network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwkcensus} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(N)}}number of nodes{p_end}
{synopt:{cmd:r(maxlen)}}the longest length counted{p_end}
{synopt:{cmd:r(count)}}matrix with one row for each length: the number of paths (cycles) in the network{p_end}
{synopt:{cmd:r(network)}}name of the network{p_end}
{synopt:{cmd:r(type)}}{bf:path} or {bf:cycle}{p_end}
{synopt:{cmd:r(generate)}}the stub of the new variables{p_end}


{title:Examples}

	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwkcensus samplike, generate(pa) maxlen(4)}
	{cmd:. matrix list r(count)}
	{cmd:. nwkcensus samplike, generate(cy) type(cycle) maxlen(5)}
	{cmd:. sum cy_*}


{title:References}

{pstd}
The numbers follow {cmd:sna::kpath.census} and {cmd:sna::kcycle.census} in R (Butts, 2008, {it:Journal of Statistical Software} 24(6)); the census of the cycles builds on Butts (2006),
{it:Sociological Methodology} 36, 253-293.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwtriads}, {help nwdyads}, {help nwpath}, {help nwkcore}, {help nwsummarize}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
