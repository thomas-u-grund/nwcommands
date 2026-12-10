{smcl}
{* *! version 2.0 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwtranspose {hline 2}}Transpose a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtranspose} 
[{it:{help netname}}]
[{cmd:,}
{opt name}({it:{help newnetname}})
{opt replace}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt name}({it:{help newnetname}})}Save the transpose as a new network; the original stays as it was. {opt generate()} is the older spelling of {opt name()} and still works; see
{help nwoptions##name:nwoptions}{p_end}
{synopt:{opt replace}}with {opt name()}: overwrite a network of that name if it exists{p_end}

{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
Simply transposes a network, i.e. a directed tie from node {it:i} to node {it:j} is transformed in a 
directed tie from node {it:j} to node {it:i}. By default, {cmd:nwtranspose} replaces a network, but you 
can specify that it should create a new network instead with {bf:name()}. 


{title:Network types}

{pstd}
{bf:Directed:} the command transposes the matrix (no change for an undirected network). {bf:Valued:} the tie values are
transposed with the ties. {bf:Two-mode:} yes - the flag, the modes and the level labels are kept (the matrix of a
two-mode network is symmetric). {bf:Signed:} values are kept as they are. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
A network held as stored ties is transposed tie by tie.


{title:Examples}

	{com}. nwclear
	. nwrandom 5, prob(.3) name(net)
	{com}. nwsummarize net, matonly
	
	{res}     {txt}1   2   3   4   5
          {c TLC}{hline 21}{c TRC}
	1 {c |}  {res}0   0   1   0   0{txt}  {c |}
	2 {c |}  {res}1   0   0   0   0{txt}  {c |}
	3 {c |}  {res}0   0   0   1   0{txt}  {c |}
	4 {c |}  {res}1   1   0   0   1{txt}  {c |}
	5 {c |}  {res}0   0   1   0   0{txt}  {c |}
          {c BLC}{hline 21}{c BRC}

	{com}. nwtranspose net, name(net_transp)
	{com}. nwsummarize net_transp, matonly
	
	{res}     {txt}1   2   3   4   5
          {c TLC}{hline 21}{c TRC}
	1 {c |}  {res}0   1   0   1   0{txt}  {c |}
	2 {c |}  {res}0   0   0   1   0{txt}  {c |}
	3 {c |}  {res}1   0   0   0   1{txt}  {c |}
	4 {c |}  {res}0   0   1   0   0{txt}  {c |}
	5 {c |}  {res}0   0   0   1   0{txt}  {c |}
          {c BLC}{hline 21}{c BRC}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
