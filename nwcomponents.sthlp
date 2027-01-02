{smcl}
{* *! version 2.0.0  18aug2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_cohesion:[NW-2.6.2] Cohesion, components and subgroups}


{title:Title}

{p2colset 9 21 22 2}{...}
{p2col :nwcomponents {hline 2}}Network components and the largest component{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcomponents} 
[{it:{help netlist}}]
{cmd:,}
{opth generate(newvarname)}
[{opt lgc}
{opt replace}
{opt silent}
{opt listall}
{opt weak}
{opt cutp:oints(name)}
{opt count:only}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opth generate(newvarname)}}{bf:Required.} Name of the Stata variable that stores information about components (component membership, or largest-component membership if {opt lgc} is
given){p_end}
{synopt:{opt replace}}Replace existing variable{p_end}
{synopt:{opt lgc}}Calculate membership to largest component{p_end}
{synopt:{opt weak}}On a directed network, ignore the direction of the ties (weakly connected components); the default is strongly connected components{p_end}
{synopt:{opt cutp:oints(name)}}Also store the articulation points (cut vertices) in the 0/1 variable {it:name}; the network is read with the direction of its ties ignored; the number of biconnected
components (blocks with at least one tie) is returned; as igraph {cmd:articulation_points()} and {cmd:biconnected_components()}{p_end}
{synopt:{opt silent}}Suppress display of results{p_end}
{synopt:{opt count:only}}Return only {bf:r(components)} and {bf:r(largest)}, not the matrix {bf:r(comp_sizeid)}; faster for networks with thousands of components{p_end}
{synopt:{opt listall}}Print the full table of components; by default at most the first 30 rows are printed, with a note. Results in {cmd:r()} are unchanged{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
Calculate the components of a network or a list of networks. A component is a set of nodes that are
only connected among each other. In an undirected network the nodes of a component can reach each other through ties. In a directed network the default components are strongly connected: two nodes
belong to the same component if each can
reach the other along the direction of the ties ({cmd:igraph::components(mode = "strong")}); with {opt weak} the direction is ignored and the components are the weakly connected ones
({cmd:mode = "weak"}). The output says which kind was
computed. Nodes can only belong to one component. Missing ties count as no tie, and the output says how many there were.

{pstd}
{opt generate()} is required and names the new variable that stores the component membership. When
option {bf:lgc} is specified, the command instead stores in that variable
information about membership to the largest component (1 for its nodes, 0 for all others). With more than one network
in the {it:netlist}, a number is appended to the name ({it:newvarname}{bf:1}, {it:newvarname}{bf:2}, ...) and the stored
results are those of the last network.


{title:Network types}

{pstd}
{bf:Directed:} strongly connected components; {opt weak} ignores the direction. {bf:Valued:} tie values are ignored (every tie counts as
present; the command prints a note). {bf:Two-mode:} same as for the bipartite graph read as a one-mode network.
{bf:Signed:} not applicable. See {help nwnetworktypes}.{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwcomponents flomarriage, generate(_component)}

	{res}{hline 40}
	{txt}  Network name: {res}flomarriage
	{txt}  Components: {res}2

	 {txt}_component {c |}      Freq.     Percent        Cum.
	{hline 12}{c +}{hline 35}
	{txt}          1 {c |}{res}         15       93.75       93.75
	{txt}          2 {c |}{res}          1        6.25      100.00
	{txt}{hline 12}{c +}{hline 35}
	      Total {c |}{res}         16      100.00{txt}
  
 {pstd}
 This shows that there are two components in the Florentine marriage network. All except one node belong to the first
 component. Some alternative ways how the commands can be used.
 
	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwcomponents glasgow1, generate(mycomponent)}
	{cmd:. nwcomponents _all, lgc generate(_lgc)}
	{cmd:. nwcomponents _all, lgc generate(mylgc)}
  

 {title:Limits}

 {pstd}
 The components are found from the stored ties. A network with more than 1,000 components (any sparse network
 of a few thousand nodes) has its component sizes counted in Mata; the
 table is not printed above 1,000 components, and {bf:r(comp_sizeid)} holds the sizes ordered by size and then by component number.

 {title:See also}
 
	{help nwgen}, {help nwkcomponents}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(components)}}number of components{p_end}
{synopt:{bf:r(largest)}}number of nodes of the largest component (with {opt countonly}){p_end}
	  
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(n_cutpoints)}}number of articulation points (with {opt cutpoints()}){p_end}
{synopt:{bf:r(biconnected)}}number of biconnected components (with {opt cutpoints()}){p_end}
{synopt:{bf:r(connected)}}{bf:strong} (directed network, default), {bf:weak} (directed network with {opt weak}) or {bf:undirected}{p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:r(comp_sizeid)}}distribution over components: one row per component with the columns size, compid (component id) and share{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created.{p_end}

{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
Short exercises in the browser introduce the idea before the command
(about five minutes, no Stata needed). The last step of each runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/missing-link/":The Missing Link}:
Brief two students. Can the news reach all 13 by Friday?
Then read {browse "https://nwcommands.org/tutorials/09-centrality/":Tutorial 9: Centrality}.{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/draw-the-groups/":Draw the groups}:
Circle the groups you see. Does the algorithm agree?
Then read {browse "https://nwcommands.org/tutorials/11-cohesion-subgroups/":Tutorial 11: Cohesion & Subgroups}.{p_end}

{* try-it-first: end}{...}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
