{smcl}
{* *! version 2.0 Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwrename {hline 2}}Rename a network{p_end}
{p2colreset}{...}


{title:Syntax}

{pstd}
Rename single network

{p 8 16 2}
{opt nwrename} {it:old_netname} {it:new_netname}


{pstd}
Rename multiple networks

{p 8 16 2}
{opt nwrename} ({it:old1 old2 ...}) ({it:new1 new2 ...})


{marker description}{...}
{title:Description}

{pstd}
{cmd:nwrename} changes the name of an existing network {it:old_netname} to
{it:new_netname}; the content of the network remains unchanged.


{marker examples}{...}

{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

	{com}. nwwebuse florentine, nwclear

	{res}{txt}(2 networks)
	{hline 20}
		{res}flobusiness
		{res}flomarriage
	
	{com}. nwds
	{res}{txt}{col 1}flobusiness{col 24}flomarriage

	{com}. nwrename flobusiness business
	{com}. nwrename flomarriage marriage{txt}

	{com}. nwds
	{res}{txt}{col 1}business{col 21}marriage


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwname}, {help rename}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
