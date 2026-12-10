{smcl}
{* *! 8jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwduplicate {hline 2}}Duplicate a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwduplicate}
[{it:{help netname}}]
[,
{opt name}({it:{help newnetname}})
{opt replace}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt name}({it:{help newnetname}})}name of the new network{p_end}
{synopt:{opt replace}}if a network named {it:newnetname} already exists, drop it and use this name anyway (see {help nwset} for the same convention){p_end}


{title:Description}

{pstd}
{cmd:nwduplicate} simply duplicates an existing network {it:netname}. By default, the duplicated network is called {it:netname_copy}. It also 
duplicates the node labels of the original network.

{pstd}
For example:

	{bf:. nwwebuse florentine, nwclear}
	{bf:. nwduplicate flomarriage}
	{bf:. nwname flomarriage_copy}
	{bf:. return list}


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}). {bf:Temporal:} the copy of a temporal network is temporal: events, times, intervals,
the temporal type and the names of the time variables are copied.{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwgenerate}, {help nwsubset}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
