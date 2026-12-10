{smcl}
{* *!  01dec2026 Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwreplace  {hline 2}}Replace a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwreplace} 
{it:{cmd:{help nwreplace##netsub:netname[subnet]}}}
{cmd:=}{it:{help netexp}}
[{it:{help nwreplace##conditions:ifego}}]
[{it:{help nwreplace##conditions:ifalter}}]
[{it:{help nwreplace##conditions:if}}]


{title:Description}

{pstd}
Replaces a whole network, a subnetwork or specific tie values with a network expression. This command
is the network version of {help replace}. A {help netexp:network expression} is 
very similar to a normal {help exp:expression} in Stata, but it also accepts {help netname:netnames}. 

{pstd}
One can also replace tie values in networks by 1) loading a network as Stata variables 
(see {help nwload}), 2) changing the Stata variables (see {help replace}) and 3) syncing Stata variables and network afterwards
(see {help nwsync}). However, replacing the networks directly (as shown below) is the faster and preferred method.

{pstd}
One can also change the entire adjaceny matrix of a network with an existing Mata matrix using {help nwreplacemat}.


{title:Assign values}

{pstd}
Only replace dyad (2,1) to a constant:

	{bf:. nwset, mat((0,0,1\1,0,0\1,1,0)) name(mynet)}
	{bf:. nwreplace mynet[2,1] = 55}

{pstd}
Instead of positions, you can give node names, in quotes. A name can be combined with a position, or with
{bf:.} for a whole row or column:

	{bf:. nwwebuse lazega, nwclear}
	{bf:. nwreplace lazega_adv["n12","n13"] = 0}
	{bf:. nwreplace lazega_adv["n12",.] = 0}

{pstd}
Only the cells that you name change: in an undirected network, also replace the cell in the other direction,
or the network becomes directed.

{pstd}
Set all dyads x_ij of an existing network {it:mynet} to a constant: 

{pmore}
{bf:. nwrandom 5, prob(.3) name(mynet)}{break}
{bf:. nwreplace mynet = 99}


{title:Network expressions}

{pstd}
A network expresssion is similar to a normal expression in Stata with the addition that it accepts
network names. It can be a simple constant, but also a very complicated expression that consists of 
operators, networks and variables. 

{pstd}
The usual operators are allowed in network expressions. All calculations in a 
network expression are performed element-by-element.

{pstd}
For example, one can calculate the intersection of two networks.

	{bf:nwwebuse florentine, nwclear}
	{bf:nwgen bus_marr = flomarriage * flobusiness}
	
{pstd}
This generates a new network {it:bus_marr}, which takes the values 1 when two Florentine families
have both marriage and business ties. 

{pstd}
A more complicated network expression:

	{bf:gen test = _n}
	{bf:nwgen net = 2 * exp(flomarriage) / flobusiness * test}
	
{pstd}
Basically, one can do all sorts of calculations using network expressions. See
more on network expressions {help netexp:here}.


{title:Network subsets}
{marker netsub}{...}

{pstd}
Set a subnetwork to a constant:

{pmore}
{bf:. nwclear}

{pmore}
{bf:. nwrandom 6, prob(.2) name(mynet)}

{pmore}
{bf:. nwreplace mynet[(1::4),(1::4)] = 55}

{pstd}
Tie values can also be replaced with the values found in other networks for the corresponding positions. For example, this replaces
the whole network {it:first} with the network {it:second}.


	{bf:. nwclear}
	{bf:. nwrandom 7, density(.2) name(first)}
	{bf:. nwrandom 7, density(.3) name(second)}
	{bf:. nwreplace first = second}

{pstd}
Again, one can limit such a nwreplace command by using network subsetting. Furthermore,
one can use a network expression which performs element-by-element calculations:

	{bf:. nwclear}
	{bf:. nwrandom 6, density(1) name(first)}
	{bf:. nwreplace first = first * 5}
	{bf:. nwreplace first[(1::3),(1::3)] = 0}
	{bf:. nwsummarize first, matonly}

	{res}     {txt}1   2   3   4   5   6
	  {c TLC}{hline 25}{c TRC}
	1 {c |}  {res}.                    {txt}  {c |}
	2 {c |}  {res}0   .                {txt}  {c |}
	3 {c |}  {res}0   0   .            {txt}  {c |}
	4 {c |}  {res}5   5   5   .        {txt}  {c |}
	5 {c |}  {res}5   5   5   5   .    {txt}  {c |}
	6 {c |}  {res}5   5   5   5   5   .{txt}  {c |}
	  {c BLC}{hline 25}{c BRC}


{marker conditions}	  


{title: Network conditions}

{pstd}
For networks different conditions can be used:

	{it:command} {cmd:if} {help netexp}
		
	{it:command} {cmd:ifego} {help exp}

	{it:command} {cmd:ifalter} {help exp}

{pstd}
The first one evaluates the following expression as a network expression (which generates a new temporary network).
For example, this code replaces the {it:first} network with the values of the {it:second} network, but only for the ties where
the {it:third} network is 1. When instead of a network expression a normal expression is given, the if condition 
acts in the same way as the ifego condition.

	{bf:. nwclear}
	{bf:. nwrandom 10, prob(.2) name(first)}
	{bf:. nwrandom 10, prob(.2) name(second)}
	{bf:. nwrandom 10, prob(.2) name(third)}

	{bf:. nwreplace first = second if third == 1}

 {pstd}
 The {bf:ifego} {help exp} condition only replaces those dyads x_ij where the expression is true
 for x_i (the {it:sender} of a tie). For example, this code only multiplies the tie values of a network where the sender of a tie
 is node 4 or higher ({bf:_n > 3}).

	{bf:. nwclear}
	{bf:. nwrandom 6, prob(1) name(mynet)}
	{bf:. nwreplace mynet = 5 * mynet ifego _n > 3 }
	{bf:. nwsummarize mynet, matonly}
	
	{res}     {txt}1   2   3   4   5   6
	  {c TLC}{hline 25}{c TRC}
	1 {c |}  {res}0   1   1   1   1   1{txt}  {c |}
	2 {c |}  {res}1   0   1   1   1   1{txt}  {c |}
	3 {c |}  {res}1   1   0   1   1   1{txt}  {c |}
	4 {c |}  {res}5   5   5   0   5   5{txt}  {c |}
	5 {c |}  {res}5   5   5   5   0   5{txt}  {c |}
	6 {c |}  {res}5   5   5   5   5   0{txt}  {c |}
	  {c BLC}{hline 25}{c BRC}
  {pstd}	
 The {bf:ifalter} condition works in a similar way, but limits changes to those ties where the {it:receiver}
 x_j of a tie has certain attributes.
	
	{bf:. nwclear}
	{bf:. nwrandom 6, prob(1) name(mynet)}
	{bf:. nwreplace mynet = 5 * mynet ifalter _n > 3 }
	{bf:. nwsummarize mynet, matonly}
	
	{res}     {txt}1   2   3   4   5   6
	  {c TLC}{hline 25}{c TRC}
	1 {c |}  {res}0   1   1   5   5   5{txt}  {c |}
	2 {c |}  {res}1   0   1   5   5   5{txt}  {c |}
	3 {c |}  {res}1   1   0   5   5   5{txt}  {c |}
	4 {c |}  {res}1   1   1   0   5   5{txt}  {c |}
	5 {c |}  {res}1   1   1   5   0   5{txt}  {c |}
	6 {c |}  {res}1   1   1   5   5   0{txt}  {c |}
	  {c BLC}{hline 25}{c BRC}
 {pstd}	
 Both {bf:ifego} and {bf:ifalter} can be combined (and could even be combined with the normal {bf:if} condition as well).
	
	{bf:. nwclear}
	{bf:. nwrandom 6, prob(1) name(mynet)}
	{bf:. nwreplace mynet = 5 * mynet ifego _n > 3 ifalter _n > 3 }
	{bf:. nwsummarize mynet, matonly}
	
	{res}     {txt}1   2   3   4   5   6
	  {c TLC}{hline 25}{c TRC}
	1 {c |}  {res}0   1   1   1   1   1{txt}  {c |}
	2 {c |}  {res}1   0   1   1   1   1{txt}  {c |}
	3 {c |}  {res}1   1   0   1   1   1{txt}  {c |}
	4 {c |}  {res}1   1   1   0   5   5{txt}  {c |}
	5 {c |}  {res}1   1   1   5   0   5{txt}  {c |}
	6 {c |}  {res}1   1   1   5   5   0{txt}  {c |}
	  {c BLC}{hline 25}{c BRC}


{pstd}	
All network expressions, network subsetting and network conditions can be combined with each other. 

	{bf:. nwclear}
	{bf:. nwrandom 10, prob(.2) name(first)}
	{bf:. nwrandom 10, prob(.2) name(second)}
	{bf:. nwrandom 10, prob(.2) name(third)}
	{bf:. nwload first}
	{bf:. gen attr= _n * 2}
	{bf:. nwreplace first[(1::3),(1::3)]  = exp(second) * attr ifego _n >= 5 ifalter attr < 4 if third == 1}


{title:Network types}

{pstd}
{bf:Directed:} a bracket write sets exactly the cell addressed, also on an undirected network
({bf:nwreplace mynet[2,1] = 55} does not write cell (1,2); write both cells or use {help nwsym}); an undirected network whose matrix is then no longer symmetric becomes directed (a note says
so). {bf:Valued:},
{bf:Signed:} any value can be assigned. {bf:Two-mode:} same as for the bipartite graph read as a one-mode network. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{cmd:nwreplace} evaluates an expression over the whole {it:n}-by-{it:n} network and holds three such matrices; above about 22,000 nodes (12 GB) it stops at once with r(484). Use {help nwrecode} or
{help nwdichotomize} to change tie values, {help nwfromedge} or {help nwset} to add or remove ties, {help nwsubset} to work on a part of the network.


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(symmetric)}}1 if the network's updated adjacency matrix is symmetric, 0 otherwise{p_end}
{synopt:{bf:r(valued)}}1 if the network is valued, 0 otherwise{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwreplacemat}, {help nwsync}, {help nwload}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
