{smcl}
{* *! 15jul2016 Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwreach {hline 2}}Reachability network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwreach} 
[{it:{help netname}}]
[{cmd:,}
{opt sym}
{opth name(newnetname)}
{opt gen:erate(name)}
{opt xvars}
{opt replace}
{opt force}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt sym}}Symmetrize network before calculation of reachability{p_end}
{synopt:{opth name(newnetname)}}Name of the new network; default = {it:_reach}, or the next free name, such as {it:_reach_1}, when that is taken{p_end}
{synopt:{opt gen:erate(name)}}add the variables {it:name}_ancestors and {it:name}_descendants{p_end}
{synopt:{opt xvars}}Generate Stata variables for the network{p_end}
{synopt:{opt replace}}overwrite the network named in {opt name()}, or the default {it:_reach} ({opt nwreplace} is an older spelling); see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above 12 GB otherwise){p_end}


{title:Description}

{pstd}
{cmd:nwreach} calculates the reachability network. The dyads {it:x_ij} in the reachibility network take
value 1 when there is at least one path between {it:nodes i} and {it:j} in the original network {help netname}, and
0 if there is no such path. 

{pstd}
{opt generate(name)} adds two node variables: {it:name}_ancestors, the number of other nodes from which the node can be reached, and
{it:name}_descendants, the number of other nodes it can reach. In an undirected network (or with {opt sym}) the two are equal. With {opt replace}
existing variables of these names are overwritten. {bf:r(varnames)} lists the two variables and the matrix {bf:r(nodestats)} has their
N, mean, sd, min and max.{p_end}

{title:Network types}

{pstd}
{bf:Directed:} reachability follows the direction of the ties; {opt sym} symmetrizes. {bf:Valued:} tie values are
ignored and a note is printed. {bf:Two-mode:} same as for the bipartite graph read as a one-mode network. {bf:Signed:}
not applicable. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The reachability network is one n-by-n matrix, made from the distances in place. At 20,000 nodes it needs about 6.4 GB.

{pstd}
Reachability of all pairs of nodes is an {it:n}-by-{it:n} matrix; two matrices are held at once. Above about 27,000 nodes (12 GB) the command stops at once with r(484), and {opt force} runs it
anyway. For connectedness use {help nwcomponents}, for one pair {help nwpath}.


{title:Examples}
	
	{com}. nwclear
	. nwrandom 10, prob(.1)
	{com}. nwreach random, sym
	{com}. nwsummarize _reach, matonly

	1    2    3    4    5    6    7    8    9   10
     {c TLC}{hline 51}{c TRC}
   1 {c |}  {res} 0                                             {txt}  {c |}
   2 {c |}  {res} 1    0                                        {txt}  {c |}
   3 {c |}  {res} 1    1    0                                   {txt}  {c |}
   4 {c |}  {res} 1    1    1    0                              {txt}  {c |}
   5 {c |}  {res} 1    1    1    1    0                         {txt}  {c |}
   6 {c |}  {res} 1    1    1    1    1    0                    {txt}  {c |}
   7 {c |}  {res} 1    1    1    1    1    1    0               {txt}  {c |}
   8 {c |}  {res} 0    0    0    0    0    0    0    0          {txt}  {c |}
   9 {c |}  {res} 1    1    1    1    1    1    1    0    0     {txt}  {c |}
  10 {c |}  {res} 1    1    1    1    1    1    1    0    1    0{txt}  {c |}
     {c BLC}{hline 51}{c BRC}{txt}
	 
{pstd}
In this example, there is basically one isolate node (node 8) who is unconnected from everybody else.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/how-far/":How many handshakes?}:
How many steps from one person to another, and can you get back?
Then read {browse "https://nwcommands.org/tutorials/10-paths-ego-networks/":Tutorial 10: Paths & Ego Networks}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwgeodesic}, {help nwpath}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
