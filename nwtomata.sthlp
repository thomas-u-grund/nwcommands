{smcl}
{* *! version 1.0.1  24aug2014 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##programming:[NW-2.9] Programming}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwtomata {hline 2}}Return the adjacency matrix of a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtomata}
[{it:{help netname}}] 
{cmd:, }
{opt mat(matamatrix)}
{p_end}

{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mat(matamatrix)}}name of the new Mata matrix{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
This creates a Mata matrix with name {it:matamatrix} holding a copy of the adjacency matrix of a network.

{pstd}
You do not need to know Mata to use any of the nwcommands, but sometimes you might want to obtain the 
adjacency matrix, for example, when programming your own network commands. 

{pstd}
When you make alterations to a Mata matrix derived from {bf:nwtomata} you do not change the
underlying network. It simply gives you a copy of the underlying matrix used to store the
network. To make changes to this network use  {help nwreplace} or {help nwreplacemat}. 

{pstd}
The adjacency matrix of a network can also be displayed with:

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwsummarize, mat}
	
{pstd}
Advanced programmers who might want to directly interact with the adjacency matrix of a network 
and not with a copy of it, see {help nwprogramming##internaldesign:advanced network programming}. 


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}).{p_end}


{title:Examples}

	{cmd:. nwrandom 5, density(.2) name(net)}
	{cmd:. nwtomata net, mat(mymat)}
	{cmd:. mata: mymat}
	
	{res}{txt}     1   2   3   4   5
	  {c TLC}{hline 21}{c TRC}
	1 {c |}  {res}0   0   0   0   0{txt}  {c |}
	2 {c |}  {res}0   0   1   0   0{txt}  {c |}
	3 {c |}  {res}0   0   0   1   0{txt}  {c |}
	4 {c |}  {res}0   1   0   0   0{txt}  {c |}
	5 {c |}  {res}1   0   0   0   0{txt}  {c |}
	  {c BLC}{hline 21}{c BRC}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netname)}}name of the network{p_end}
{synopt:{bf:r(adj_copy)}}name of the new Mata matrix{p_end}
{synopt:{bf:r(adj)}}Mata expression for the network's own matrix (see {help nwtomatafast}){p_end}
{synopt:{bf:r(netobj)}}name of the Mata network object{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwtomatafast}, {help nwload}, {help nwsummarize}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
