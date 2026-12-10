{smcl}
{* *! 14jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##programming:[NW-2.9] Programming}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwsync {hline 2}}Synchronize a network with Stata variables{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsync}
[{it:{help netname}}]
[{cmd:,}
{opt label}
{opt fromstata}
{opt id(varname)}
{opt byposition}]

{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt label}}Put the rows of the data back into the node order{p_end}
{synopt:{opt fromstata}}Change the direction of the sync{p_end}
{synopt:{opt id(varname)}}Restore removed node names from a variable{p_end}
{synopt:{opt byposition}}Restore removed node names: row {it:i} is node {it:i}{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
Networks ultimately exist as Mata objects. However, one can also load them
as Stata variables that represent the adjacency matrix of a network 
(see {help nwload}). Normally, when a network is changed through another {help nwcommands:nwcommand} the 
copies that {help nwload} made (if they exist) are automatically synced. Other variables that have the names of the
nodes, such as those a network was declared from with {help nwset}, are left as they are. But one can also invoke such 
a sync explicitly. Furthermore, {help nwsync} can be used to sync the other way around, i.e.
one can change the values of the Stata variables that represent the network and sync the 
network (that lives in Mata).   
 
{pstd}


{title:Options}

{phang}
{opt fromstata} Change the direction of the sync, i.e. the network is updated based on the
Stata variables that represent the network.
{p_end}

{phang}
{opt label} First put the rows of the data back into the node order of the network, matching each row to its
node by the variable {cmd:_nwnode}; each row keeps its values. Use it after {help sort} or {help merge}. See
{help nwattributes}. The option does not change any node name (see {help nwnoderename}).
{p_end}

{phang}
{opt id(varname)} Use when the variable {cmd:_nwnode} was removed or renamed. {it:varname} holds the node name
of each row; {cmd:_nwnode} is made from it and the rows are put into the node order. It does not matter how the
rows are sorted. A node name in two rows is an error, and nothing is changed; values that are no node of the
network are reported. A numeric {it:varname} also matches the names n1, n2, ... that {help nwset} gives to
numeric identifiers. See {help nwattributes##lost}.
{p_end}

{phang}
{opt byposition} Use when {cmd:_nwnode} was removed, no variable holds the node names, and the rows are still
in node order: row {it:i} gets the name of node {it:i}. The data must have one row per node. The command cannot
tell whether the rows were sorted in the meantime; if they were, attributes end up on the wrong nodes.
{p_end}


{title:Remarks}

{pstd}
One can use {help nwload} and {help nwsync: nwsync, fromstata} to replace tie values in a network. For example,
	
	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwload flomarriage}
	{cmd:. replace acciaiuoli = 99 in 2}
	{cmd:. nwsync flomarriage, fromstata}	

{pstd}
However, the preferred method to change the same tie value would be using {help nwreplace} instead:
 	
	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwreplace flomarriage[2,1] = 99 }


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}). {bf:Temporal:} the variables of a temporal network hold its ties aggregated over all times.
{cmd:fromstata} changes these ties only; the times (events, snapshots, intervals) stay as they were and the command warns that they may no longer match the ties.{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwattributes}, {help nwload}, {help nwreplace}, {help nwname}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
