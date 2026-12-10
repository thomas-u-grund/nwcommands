{smcl}
{* *! 8jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwkeep {hline 2}}Keep networks or nodes{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwkeep} 
{it:{help netlist}}

{p 8 17 2}
{cmdab: nwkeep} 
[{it:{help netname}}]
{ifin}
[{cmd:,}
{opt clean}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt clean}}Drop node observations{p_end}


{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
Keeps a network or a list of networks (a list or an {help if} or {help in} condition is required). The command is the network version of {help keep} and mirrors {help nwdrop}.

{pstd}
It can also be used together with {help if} or {help in}. In this case, the command operates on the node-level
and keeps only certain nodes of a network.


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

{pstd}
Load two networks and keep only one of them by name:

	{cmd:. nwclear}
	{cmd:. nwrandom 5, prob(.4) name(net1)}
	{cmd:. nwrandom 5, prob(.4) name(net2)}
	{cmd:. nwkeep net2}
	{cmd:. nwset}

{pstd}
Keep only certain nodes of a network, using {help if} (a condition that no node meets stops with r(2000) and changes
nothing; {help nwdrop} removes a network):

	{cmd:. nwclear}
	{cmd:. nwrandom 6, prob(.4) name(net3)}
	{cmd:. nwkeep net3 if _n <= 3}
	{cmd:. nwsummarize net3}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
