{smcl}
{* *! version 1.0.0  11nov2014}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwsubset {hline 2}}Subset the nodes of a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsubset} 
[{it:{help netname}}]
[{it:{help if}}]
[,
{opt name}({it:{help newnetname}})
{opt replace}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt name}({it:{help newnetname}})}name of the new network{p_end}
{synopt:{opt replace}}replace existing network{p_end}


{title:Description}

{pstd}
{cmd:nwsubset} simply subsets an existing network {it:netname}. By default, the subset network is called {it:netname_sub}. It
consists of all the nodes of the original network {it:netname} for which the {bf:if} condition
is true. When no {help if} condition is specified, the command simply generates a duplicate.

{pstd}
For example, this generates a new network from the {bf:flomarriage} network that consists of only
the nodes with {bf:wealth > 50}.

	{bf:. nwwebuse florentine, nwclear}
	{bf:. nwsubset flomarriage if wealth > 50}

{pstd}
By default, this generates a new network called {it:flomarriage_sub}. Notice that something similar could be achieved with {help nwgen}:

	{bf:. nwgen flo_sub = flomarriage if wealth > 50}	

{pstd}
However, the last command does not copy the node labels of network {it:flomarriage}. This is because the {help if} condition in {help nwgen} applies to a whole
{help netexp:network expression}. Because
network expressions can be very complicated, no labels are copied. 


{title:Network types}

{pstd}
{bf:Directed:}, {bf:Valued:}, {bf:Signed:} the ties and their values are kept. {bf:Two-mode:} yes - the flag, the
modes and the level labels are kept for the remaining nodes. {bf:Temporal:} the events, times and intervals among the remaining nodes are kept. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
A network held as stored ties keeps the ties between the remaining nodes without an {it:n}-by-{it:n} matrix. The same holds for {help nwdrop}, {help nwkeep},
{help nwdropnodes} and {help nwkeepnodes}.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwgenerate}, {help nwduplicate}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
