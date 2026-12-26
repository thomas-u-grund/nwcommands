{smcl}
{* *! version 1.0.6  23aug2014 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwgenvar {hline 2}}Generate variables from networks with network functions (like egen){p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:nwgenvar} {newvar} {cmd:=} {it:netfcn}({it:arguments}) [{cmd:,} {it:options}]

{p 8 17 2}
{cmd:nwgenvar} {newvar} {cmd:=} {it:stat}{cmd:(alter.}{it:srcvar}{cmd:)} [{cmd:,} {it:options}]


{title:Description}

{pstd}
{cmd:nwgenvar} generates Stata variables, one value for each node, much like {help egen} does for data.
A function or expression that would make a network stops with an error; to generate a network, use {help nwgen}.


{title:Generating variables from networks}

{pstd}
The command can be used to generate Stata variables with some function {it:netfcn} that takes 
{help netname} as an argument. For example, this can be used to generate centrality scores for 
each node in a network. 

{pstd}
{cmd:nwgenvar} {newvar} {cmd:=} {it:netfcn}({it:arguments}) [{cmd:,} {it:options}]

{pstd}
{it:netfcn} is one of:
 
{phang2}{opth between(netname)} [, {opt sym} {opt nosym}]
{p_end}
{pmore2}Calculate the betweenness centrality of network nodes (see {help nwbetween}). A directed network is analysed as it is; {opt sym} symmetrizes it first; {opt nosym} is accepted and is the
default.
 
{phang2}{opth closeness(netname)} [, {opth unconnected(integer)} {opt sym} {opt nosym}]
{p_end}
{pmore2}Calculate the closeness centrality of network nodes (see {help nwcloseness}). A directed network is analysed as it is; {opt sym} symmetrizes it first; {opt nosym} is accepted and is the
default.

{phang2}{opth clustering(netname)}
{p_end}
{pmore2}Calculate the clustering coefficient of network nodes (see {help nwclustering}).

{phang2}{opth components(netname)} 
{p_end}
{pmore2}Return the component membership of nodes (see {help nwcomponents}).

{phang2}{opth context(netname)}{cmd:,}
{opt attribute}({help varname})
[{opt stat}({help nwcontext##statistic:statistic})
{opt mode}({help nwcontext##context:context})
{opt mat}(string)
{opt noweight}]
{p_end}
{pmore2}Generate a context variable based on attributes of a node's neighbors (see {help nwcontext}).
				 
{phang2}{opth degree(netname)}
{p_end}
{pmore2}Calculate the degree centrality of network nodes. When the network is directed, the total degree (outdegree plus indegree) is returned (see {help nwdegree}).

{phang2}{opth evcent(netname)}
{p_end}
{pmore2}Calculate the eigenvector centrality of network nodes (see {help nwevcent}).

{phang2}{opth farness(netname)} 
{p_end}
{pmore2}Calculate the farness of network nodes (see {help nwcloseness}).

{phang2}{opth indegree(netname)}
{p_end}
{pmore2}Return the indegree of network nodes. When the network is undirected, the degree is returned (see {help nwdegree}).

{phang2}{opth isolates(netname)}
{p_end}
{pmore2}Returns the isolates of a network (see {help nwdegree}). 

{phang2}{opth lgc(netname)} 
{p_end}
{pmore2}Calculate membership to largest component as variable (see {help nwcomponents}).

{phang2}{opth nearness(netname)} 
{p_end}
{pmore2}Calculate the nearness of network nodes (see {help nwcloseness}).

{phang2}{opth outdegree(netname)}
{p_end}
{pmore2}Return the outdegree of network nodes. When the network is undirected, the degree is returned (see {help nwdegree}).


{pstd}
The number of an observation {help _n} in {help newvar} corresponds to the {help nodeid}
of a node in a network.


{title:Generating variables from alter/neighbor attributes}

{pstd}
{cmd:nwgenvar} {it:newvar} {cmd:=} {it:stat}{cmd:(alter.}{it:srcvar}{cmd:)} generates a variable summarizing
an existing Stata variable's values among each node's network neighbors (alters) - e.g.
{cmd:nwgenvar exposure = mean(alter.smoking)}. {it:stat} is one of {bf:mean}, {bf:wmean}, {bf:sum},
{bf:min}, {bf:max}, {bf:sd}, {bf:count}, {bf:diversity}, or {bf:proportion} (written
{cmd:proportion(alter.}{it:srcvar}{cmd:==}{it:value}{cmd:)}). This is a thin shortcut for
{help nwaltergen}, which documents the full syntax, options, and missing-value/directed-network
conventions.

{pstd}
{bf:Which network?} The network is not part of the expression. Without an option, {cmd:nwgenvar} uses the {bf:current network}, the one
set or created most recently ({help nwcurrent}), and says so ({it:no network name given: using the current network ...}). To name the network, add {opth net(netname)}:
{cmd:nwgenvar rich = mean(alter.wealth), net(flomarriage)}. {opt hop(#)} counts neighbors that many steps away and {opt replace} overwrites
an existing variable (see {help nwaltergen}).
{p_end}


{title:Network types}

{pstd}
The command works the same for every network type; what a function does with directed, valued, two-mode and signed
networks is in the help of that function (see {help nwnetworktypes}).{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwgenvar mydeg = degree(flomarriage)}
	{cmd:. nwgenvar mybet = between(flomarriage)}
	{cmd:. nwgenvar rich = mean(alter.wealth), net(flomarriage)}
	{cmd:. list mydeg mybet rich in 1/5}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.63.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
