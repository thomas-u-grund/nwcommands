{smcl}
{* *! version 2.0.0  18Aug2016}{...}
{marker topic}
{helpb nwtopical##utilities:[NW-2.7] Utilities}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwclear {hline 2}}Clear all networks and variables from memory{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 13 2}{cmd:nwclear}


{title:Description}

{pstd}
Clears all networks and variables from memory. This is the network extension of {help clear}. One can also just drop
some or all networks using {help nwdrop}.

{pstd}
Note that Stata's own {cmd:clear} (or {cmd:clear all}) does not remove the networks held by nwcommands; only {cmd:nwclear} does (or {help nwdrop} for chosen networks).

{pstd}
This example loads network data and clears everything afterwards.

	{cmd:. nwwebuse glasgow}
	{cmd:. nwclear}

{pstd}	
Alternatively, one can also just drop networks. This does not delete the Stata variables that are not associated 
with networks. For more information see {help nwdrop}. 

	{cmd:. nwwebuse glasgow}
	{cmd:. nwdrop _all}


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

  {help nwdrop}, {help clear}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
