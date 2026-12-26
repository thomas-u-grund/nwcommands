{smcl}
{* *! version 2.0.0  19aug2016}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwcollapse {hline 2}}Collapse a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwcollapse} 
[{opt (stat)}]
[{it:{help netname}}]
{cmd:,}
{opth by(varname)} [
{opth label(varname)} 
{opth name(newnetname)} 
{opt replace}
{it:{help collapse##table_options:options}}]


{title:Description}

{pstd}
This command collapses a network, i.e. it merges network nodes. It works very similar as {help collapse}. With option {opth by(varname)} one specifies which nodes should
be merged. The rule for collapsing two nodes are specified with {it:stat}, by default {it:stat} = {bf:max} ({help collapse:see here for possible values}). For example, when nodes
A and B are collapsed to node Z, Z inherits all the ties from node A and B. A merged node takes the first label (in alphabetical order) of the nodes of its group, with the prefix
{bf:new_} (e.g. {it:new_A}); a node that is alone in its group keeps its label. {opt by()} is required.

{pstd}
Option {opth label(varname)} says which node variable gives the label of a merged node. The merged node gets the value of {it:varname}; with {cmd:label(}{it:byvar}{cmd:)},
the variable of {opt by()} itself, the merged nodes are named by their group (for example the states of a network of airports). If {it:varname} differs
within a group, the value of the first node of the group (in the order of the nodes of the network) is used. A numeric variable gives its value label,
or the number if it has none. Every group gets its label from {it:varname}, a group that is alone included; a group whose first node has an empty value keeps the default label described
above. Two groups must not end up with the same label (this includes a default label such as {it:new_A}): the command stops with r(198) and
lists the repeated labels, and nothing is changed. Blanks and punctuation in the labels are kept. {opt label()} needs {opt by()}.

{pstd}
The new network has the new labels as its only node data: the node variables of the original network are not carried over (the variable of {opt by()} is not kept
as a node variable). With {opt label()} set to the {opt by()} variable, the labels are the values of that variable, so {cmd:nwload} the new network and generate
what you need from {cmd:_nwnode} (see the example). Ties inside a group (a node's tie to another node of the same group, or to itself) do not appear in the collapsed network:
the diagonal of the collapsed network is empty, also with {it:stat} such as {bf:sum}.
The collapsed network keeps the directedness of the original network; in an undirected network each pair of
nodes counts once.

{pstd}
By default, an existing network is replaced, unless option {opt name(newnetname)} is specified; with {opt name()}, an existing network of that name is
overwritten only with {opt replace}. {opt generate()} is the older spelling of {opt name()} and still works; see {help nwoptions##name:nwoptions}. 


{marker examples}{...}


{title:Network types}

{pstd}
{bf:Directed:} yes. {bf:Valued:} the collapse function {it:stat} works on the tie values. {bf:Two-mode:} not
supported (error 6088; use {help nwproject} first). {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
With the statistics {bf:sum}, {bf:mean}, {bf:max}, {bf:min} and {bf:count} and option {opt by()} (up to 2,000 groups) the
statistic of each pair of groups is computed from the existing ties and the number of dyads of the pair, so no list of all dyads is built
and the number of nodes is not limited (the next version; 100,000 nodes with 40 ties per node and 20 groups took about 80 seconds in
Stata/BE on a Mac). The result is the one the other way gives; a mean is no longer rounded to seven digits.
Any other statistic, options for {cmd:collapse}, or more than 2,000 groups use the list of all dyads of the network
(see {help nwtoedge}), so the time and the memory grow with the square of the number of nodes: 5,000 nodes need about 4.5 GB,
and above 7,071 nodes (50,000,000 dyads) the command stops at once with r(484),
a message that says why and what to do instead.


{title:Examples}

{pstd}
This collapses the first and the second node of a random network. The collapsed node will have all ties that the original nodes had. 

	{cmd:. nwrandom 20, prob(.1) name(mynet)}
	{cmd:. gen att = _n}
	{cmd:. replace att = 1 in 2}
	{cmd:. nwcollapse mynet, by(att)}

{pstd}
Airline routes between US airports (648 airports, each with its {it:state}) added up to the number of routes between the states. The nodes of {cmd:flows} are the 53 states and
territories, labelled with their codes; the number of routes within a state is dropped.

	{cmd:. nwwebuse usair_full_bts, nwclear}
	{cmd:. nwcollapse (sum), by(state) label(state) name(flows)}
	{cmd:. nwload flows}
	{cmd:. generate str12 region = "West" if inlist(_nwnode, "CA", "OR", "WA")}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help collapse}

{hline}
{pstd}{it:nwcommands version 3.64.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
