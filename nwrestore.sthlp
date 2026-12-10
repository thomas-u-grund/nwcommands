{smcl}
{* *! 21dec2017 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwrestore {hline 2}}Restore network data previously preserved{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}{cmd:nwrestore}


{marker description}{...}
{title:Description}

{pstd}
{cmd:nwrestore} restores network data (including all normal Stata variables) previously saved by
{help nwpreserve:nwpreserve} - the network-aware counterpart of Stata's own {help preserve:preserve} /
{help restore:restore} pair. If nothing was preserved (or it was already restored once), {cmd:nwrestore}
reports "Nothing to restore" and does nothing further.

{pstd}
The temporary file {cmd:nwrestore} reads from is deleted once restored, so a given {help nwpreserve:nwpreserve}
call can only be restored once - exactly like Stata's own {help preserve:preserve} / {help restore:restore}.


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

{pstd}
Preserve a network, drop it, then restore it:

	{cmd:. nwclear}
	{cmd:. nwrandom 5, prob(.4) name(mynet)}
	{cmd:. nwpreserve}
	{cmd:. nwdrop mynet}
	{cmd:. nwset}
	{cmd:. nwrestore}
	{cmd:. nwset}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

   {help nwpreserve}, {help restore}, {help preserve}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
