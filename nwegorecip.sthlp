{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 20 25 2}{...}
{p2col :nwegorecip {hline 2}}Reciprocity of the ties of each node{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwegorecip}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:stub})
[{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:stub})}{bf:Required.} Stub of the six new variables (see below){p_end}
{synopt:{opt replace}}replace existing variables{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwegorecip} describes, for every node (ego), how symmetric its ties are. The contacts of ego are the nodes with
which it has a tie in at least one direction. A tie counts when its value is greater than 0. A pair of ego and a
contact is {it:symmetric} when the value of the tie from ego to the contact equals the value of the tie back, so that
on a binary network a symmetric pair is a reciprocated tie; on a valued network a tie of 3 that is answered by a tie of 2
is not symmetric, although a count of reciprocated ties would call it reciprocated. A missing tie is
read as 0.

{pstd}
Six variables are created, all proportions:

{synoptset 20 tabbed}{...}
{synopt:{it:stub}{bf:_sym}}symmetric pairs, as a share of ego's contacts{p_end}
{synopt:{it:stub}{bf:_asym}}non-symmetric pairs, as a share of ego's contacts (1 minus {bf:_sym}){p_end}
{synopt:{it:stub}{bf:_outasym}}of the non-symmetric pairs, the share in which ego has a tie to the contact{p_end}
{synopt:{it:stub}{bf:_inasym}}of the non-symmetric pairs, the share in which the contact has a tie to ego{p_end}
{synopt:{it:stub}{bf:_symout}}of ego's out-ties, the share that are symmetric{p_end}
{synopt:{it:stub}{bf:_symin}}of ego's in-ties, the share that are symmetric{p_end}

{pstd}
A proportion is missing when its denominator is 0: a node without ties has all six missing, a node without
non-symmetric pairs has {bf:_outasym} and {bf:_inasym} missing. On an undirected network every tie is symmetric.
On a valued network a pair with ties in both directions and different values counts in both {bf:_outasym} and
{bf:_inasym}, so the two can add to more than 1.


{title:Network types}

{pstd}
{bf:Directed:} the point of the command. {bf:Undirected:} every contact is symmetric. {bf:Valued:} symmetric means
equal values. {bf:Signed:} a negative value is not a tie, but is compared as a value. {bf:Two-mode:} the network is
read as the bipartite graph. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The calculation uses the dense matrix of the network (a few {it:n} x {it:n} matrices at once). A network whose dense
matrices would need more memory than the limit of the suite (12 GB, about 22,000 nodes) is refused with error 484.
For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwegorecip} stores in {cmd:r()}: {cmd:r(N)}, the number of nodes; {cmd:r(network)}; {cmd:r(generate)}, the stub;
{cmd:r(variables)}, the six variable names.


{title:Examples}

	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwegorecip samplike, generate(rc)}
	{cmd:. sum rc_sym rc_symout rc_symin}


{title:References}

{pstd}
The measures follow Network | Ego Networks | Egonet Reciprocity of UCINET (Borgatti, Everett and Freeman 2002); the
numbers agree with {cmd:xucinet::xegoreciprocity} (Borgatti, Agneessens and Everett).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwego}, {help nwegocomp}, {help nwegosim}, {help nwegotie}, {help nwdegree}, {help nwsymmetrize}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
