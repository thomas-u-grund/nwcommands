{smcl}
{* *! version 2.0 Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwnoderename {hline 2}}Rename a single node in a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwnoderename} 
[{it:{help netname}}]
{cmd:,}
{opt old}({it:old_nwnode})
{opt new}({it:new_nwnode})


{marker description}{...}
{title:Description}

{pstd}
{cmd:nwnoderename} changes the name of a single node in a network. When a
node with name {it:old_nwnode} is found in {it:netname}, it is replaced with
{it:new_nwnode}. If {it:old_nwnode} is not found or {it:new_nwnode} is not a
valid name, the command stops with an error (r(198)) and the network is not changed.


{marker examples}{...}


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

	{com}. nwclear
	{com}. nwrandom 4, prob(1) name(mynet)
	{com}. list _nwnode _nwinclude
	{txt}
		 {c TLC}{hline 9}{c -}{hline 10}{c TRC}
		 {c |} {res}_nwnode   _nwinc~e {txt}{c |}
		 {c LT}{hline 9}{c -}{hline 10}{c RT}
	      1. {c |} {res}     n1          1 {txt}{c |}
	      2. {c |} {res}     n2          1 {txt}{c |}
	      3. {c |} {res}     n3          1 {txt}{c |}
	      4. {c |} {res}     n4          1 {txt}{c |}
		 {c BLC}{hline 9}{c -}{hline 10}{c BRC}

	{com}. nwnoderename mynet, old(n1) new(x1)
	{com}. list _nwnode _nwinclude
	{txt}
		 {c TLC}{hline 9}{c -}{hline 10}{c TRC}
		 {c |} {res}_nwnode   _nwinc~e {txt}{c |}
		 {c LT}{hline 9}{c -}{hline 10}{c RT}
	      1. {c |} {res}     x1          1 {txt}{c |}
	      2. {c |} {res}     n2          1 {txt}{c |}
	      3. {c |} {res}     n3          1 {txt}{c |}
	      4. {c |} {res}     n4          1 {txt}{c |}
	      5. {c |} {res}     n1          0 {txt}{c |}
		 {c BLC}{hline 9}{c -}{hline 10}{c BRC}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(success)}}1 if the node was renamed, 0 if {it:old_nwnode} was not found or {it:new_nwnode} is not a valid name{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwrename}, {help nwname}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
