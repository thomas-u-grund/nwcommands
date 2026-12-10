{smcl}
{* *! version 1.0.0  24aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##information:[NW-2.4] Information}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwds {hline 2}}List the networks in memory (like ds){p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwds}
[{it:{help netlist}}]
[{cmd:,}
{opt alpha}
{opt not}
{it:ds_options}]

{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt alpha}}List network names in alphabetical order (the default is creation order){p_end}
{synopt:{opt not}}Invert the selection - list every {it:other} loaded network instead of the ones
named in {it:netlist}{p_end}
{synopt:{it:ds_options}}Any other option is forwarded to Stata's own {help ds} (e.g. {opt varwidth},
which controls the display's own column width){p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwds} lists the networks currently loaded in memory, reusing Stata's own {help ds} command for
the display (network names are shown the way {cmd:ds} shows variable names). With no {it:netlist}, every
loaded network is listed. {bf:r(netlist)} always returns the exact list of network names shown.


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwds}
	{cmd:. nwds, alpha}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netlist)}}the exact list of network names shown{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help ds}, {help nwcurrent}, {help nwclear}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
