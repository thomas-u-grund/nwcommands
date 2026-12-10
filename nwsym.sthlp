{smcl}
{* *! 12jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 14 22 2}{...}
{p2col :nwsym  {hline 2}}Symmetrize a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsym}
[{it:{help netname}}]
[{cmd:,}
{opt mode}({it:{help nwsym##mode:mode}})
{opt check}
{opth name(newnetname)}
{opt replace}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mode}({it:{help nwsym##mode:mode}})}Logic for creating an undirected tie{p_end}
{synopt:{opt check}}Check if network is symmetric (regardless of whether is declared as directed or undirected){p_end}
{synopt:{opt name}({it:{help newnetname}})}Save the symmetrized network as a new network; the original stays as it was. {opt generate()} is the older spelling of {opt name()} and still works; see
{help nwoptions##name:nwoptions}{p_end}
{synopt:{opt replace}}With {opt name()}: overwrite a network of that name if it exists. Alone: change {it:netname} itself, which is also what happens without {opt name()}{p_end}

{p2colreset}{...}
{synoptset 20 tabbed}{...}
{marker mode}{...}
{p2col:{it:mode}}Description{p_end}
{p2line}
{p2col:{cmd: max}}Maximum of tie values (i,j) and (j,i); default. See {help nwsym##missing:Missing ties}.
		To build an undirected signed network from a list of ties use {help nwfromedge:nwfromedge, undirected}.
		{p_end}
{p2col:{cmd: min}}Minimum of tie values (i,j) and (j,i)
		{p_end}
{p2col:{cmd: sum}}Sum of tie values (i,j) and (j,i)
		{p_end}
{p2col:{cmd: mean}}Mean of tie values (i,j) and (j,i)
		{p_end}

{synoptline}
{p2colreset}{...}


{marker missing}{...}
{title:Missing ties}

{pstd}
A pair with both directions observed gets the value given by {opt mode()}. With {cmd:max}, {cmd:sum} and {cmd:mean}, a tie
(a value other than 0) observed in one direction is kept when the other direction is missing: the pair gets the observed
value, and a note gives the number of such pairs. With {cmd:min} the value of such a pair is not known, and it is missing.
A pair with both directions missing, or with one direction missing and the other 0, is missing. So {cmd:nwset, undirected}
keeps a missing tie that an edge list declares in one row. Commands that count a missing tie as no tie then count a
missing pair as no tie.


{title:Description}

{pstd}
Symmetrizes a network and changes the meta-information of a network, i.e. it transforms a directed network in an undirected
network. The logic for this transformation is defined by {bf:mode()}. 

{pstd}
By default, an undirected tie is formed when there is either a tie from node {it:i} to node {it:j} or
a tie from node {it:j} to node {it:i}; {bf:mode(max)}. 

{pmore}
{it:M_ij = max( M_ij, M_ji )}

{pstd}
Alternatively, with {bf:mode(min)} an undirected tie is only formed when there are both ties from node {it:i} to
node {it:j} and a tie from node {it:j} to node {it:i}. 

{pmore}
{it:M_ij = min( M_ij, M_ji )}

{pstd}
When not specified otherwise, the network {help netname} is replaced with the symmetrized network (equivalently, {opt replace} can be given explicitly to state this).
In case {opt name()} is specified, the symmetrized network is saved as a new network under that name and the original network is left untouched.

{pstd}
Option {bf:check} tests if the underlying adjacency matrix of the network is symmetric (but does not 
symmetrize the network). Notice that this is 
independent of any meta-information saved together with the network (see {help nwname}). Hence, a network can be set as directed, but still be
symmetric. In contrast, all undirected networks are by default also symmetric.

{pstd}
The logic for valued networks works in exactly the same way. 


{title:Network types}

{pstd}
{bf:Directed:} the command makes a directed network undirected ({opt check} only checks). {bf:Valued:} {opt mode()} sets
how two different values of a pair are combined. {bf:Two-mode:} yes - the flag, the modes and the level labels are kept
(a two-mode network is undirected already). {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Examples}

{pstd}
This loads the Glasgow data and symmetrizes the network {it:glasgow1}. After that the originally directed network has become undirected.

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwsym glasgow1}
	
	{cmd:. nwsym glasgow1, check}
	{res}{hline 50}
	{txt}   Network name: {res} glasgow1
	{txt}   Directed: {res}false
	{txt}   Symmetric: {res}true{txt}

	
{pstd}
This example only checks for symmetry, but does not change anything. Notice that by default {bf:nwrandom} produces a directed network. However,
a complete network (produced with {opt prob(1))}, where everybody is connected with everybody else, is also symmetric.
	
	{com}. nwrandom 10, prob(1)
	{com}. nwsym, check
	{res}{hline 50}
	{txt}   Network name: {res} network
	{txt}   Directed: {res}true
	{txt}   Symmetric: {res}true{txt}


{title:Stored results}

{pstd}
With option {opt check}, {cmd:nwsym} stores the following in {bf:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(is_symmetric)}}"true" or "false"{p_end}
{synopt:{bf:r(name)}}name of the network{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwsymmetrize} (an exact alias for this command)

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
