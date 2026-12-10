{smcl}
{* *! version 1.0.0  07dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_paths:[NW-2.6.6] Paths, flows and ego networks}


{title:Title}

{p2colset 9 18 20 2}{...}
{p2col :nwtpath {hline 2}}Time-respecting paths, reachable sets, temporal closeness and betweenness, and tie durations of a temporal network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwtpath}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate(stub)}
[{opt start(#)}
{opt end(#)}
{opt step:time(#)}
{opt from(node)}
{opt betw:eenness}
{opt dur:ation}
{opt mat:rix(name)}
{opt rep:lace}]


{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate(stub)}}start of the names of the new node variables (required unless only {opt matrix()} is asked for){p_end}
{synopt:{opt start(#)}}time at which the paths start; default = the first time of the network{p_end}
{synopt:{opt end(#)}}no path leaves a node at this time or later; default = no end{p_end}
{synopt:{opt step:time(#)}}time that passing a tie takes; default = 0{p_end}
{synopt:{opt from(node)}}also give the earliest path from this node to every other node{p_end}
{synopt:{opt betw:eenness}}also give temporal betweenness (event and snapshot networks, needs {opt steptime()} > 0){p_end}
{synopt:{opt dur:ation}}also give the total duration and the number of the tie spells of every node{p_end}
{synopt:{opt mat:rix(name)}}store the elapsed times of the earliest paths of all pairs in a Stata matrix{p_end}
{synopt:{opt rep:lace}}replace variables of these names{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwtpath} describes a temporal network (declared with {opt time()}, {opt interval()} or {opt eventtime()} of
{help nwset}) by the paths that follow the order of time: a path may use a tie only at a time at which the tie exists,
and each tie of the path comes at the same time or later than the one before. The earliest path from a node reaches
every other node as soon as the order of time allows. The rules are those of the earliest arrival paths of
{cmd:tPath()} in the R package tsna (statnet): the results agree with it for every pair of nodes.

{pstd}
The times of the ties are read as follows. In an {bf:event} network a tie exists at the time of the event only. In a
{bf:snapshot} network a tie exists at the times of the waves in which it was observed. In an {bf:interval} network a tie
exists from its start up to, but not including, its end; a missing end is open. A path leaves a node at the time it has
arrived there or later, it passes a tie within {opt steptime()}, and it arrives at the next node at the time it left plus
{opt steptime()}. With a step time of 0 several ties of one time may follow each other. A path may leave a node only at
a time from {opt start()} up to, but not including, {opt end()}. To get the ties of a single time use {help nwattime}.

{pstd}
The new variables hold one value per node ({it:stub} is the text given in {opt generate()}):

{p2colset 9 28 30 2}{...}
{p2col :{it:stub}{bf:_reach}}number of nodes the node reaches by a path that follows time, itself included (as {cmd:tReach()} in tsna){p_end}
{p2col :{it:stub}{bf:_reachback}}number of nodes from which a path that follows time leads to the node, itself included{p_end}
{p2col :{it:stub}{bf:_close}}temporal closeness of the node as the source of paths{p_end}
{p2col :{it:stub}{bf:_closeback}}temporal closeness of the node as the target of paths{p_end}
{p2col :{it:stub}{bf:_betw}}temporal betweenness; with {opt betweenness}{p_end}
{p2col :{it:stub}{bf:_tied}, {it:stub}{bf:_spells}}total duration and number of the tie spells of the node (undirected networks); with {opt duration}{p_end}
{p2col :{it:stub}{bf:_tiedout}, {it:stub}{bf:_tiedin}}the same for the ties sent and the ties received (directed networks); with {opt duration}{p_end}
{p2col :{it:stub}{bf:_spellsout}, {it:stub}{bf:_spellsin}}the numbers of the spells sent and received (directed networks); with {opt duration}{p_end}
{p2col :{it:stub}{bf:_tdist}, {it:stub}{bf:_steps}}elapsed time and number of steps of the earliest path from the node of {opt from()}; missing if not reached{p_end}
{p2colreset}{...}

{pstd}
In an undirected network a tie can be used in both directions.


{title:Options}

{phang}
{opt generate(stub)} gives the start of the names of the new variables. The variables are written into the first rows of
the data, in the order of the nodes (see {help nwdegree} for the variables of the nodes). An existing variable of the
same name is an error unless {opt replace} is given.

{phang}
{opt start(#)} is the time at which every path starts; a tie that ended before it is not used and a tie of an event
or a snapshot before it is not used. The elapsed times are counted from this time. The default is the first time of
the network.

{phang}
{opt end(#)} limits the window: no path leaves a node at this time or later (the path may arrive later when a step
time is set). The default is no limit. With {opt duration} the default is the last time of the network, ties that
exist at that time included; with {opt end()} a contact at that time is not included.

{phang}
{opt steptime(#)} is the time needed to pass a tie; the default 0 lets ties of the same time follow each other.

{phang}
{opt from(node)} adds the earliest path from the node with this label to every node: its elapsed time ({it:stub}{bf:_tdist},
arrival time minus {opt start()}) and its number of steps ({it:stub}{bf:_steps}). If several paths arrive first, the
one with the fewest steps is given (tsna gives the first it finds; the times are always equal).

{phang}
{opt betweenness} gives temporal betweenness of every node: for each ordered pair of nodes the paths that arrive at the
target first and, of these, have the fewest steps are collected; the betweenness is the sum over the pairs of the share
of these paths on which the node lies between the ends. Two different ties between the same nodes are two paths. In an undirected
network every pair is counted in both directions and the sum is halved. The paths leave a node at the earliest
{opt steptime()} after the previous tie was used, which is why {opt steptime()} must be larger than 0. The
definition applies to ties at single times and is not available for interval networks. The computation takes one
pass over the ties for every node: networks of a few thousand nodes and some ten thousand ties take a minute or more.

{phang}
{opt duration} adds the total duration of the tie spells of the node, as {cmd:tiedDuration()} of tsna (the duration of
each spell inside the window is added; an event has duration 0; an open end counts up to the end of the window; a tie that ends before it starts is ignored) and the
number of the spells. Of the ties of an undirected network each end gets the spell. The stored results give the total over the network.

{phang}
{opt matrix(name)} stores the elapsed times of the earliest paths of all pairs (row = start node, column = target node,
missing if not reached) in a Stata matrix. The network must not have more nodes than {cmd:c(matsize)}.

{phang}
{opt replace} replaces existing variables of the generated names.


{title:Closeness}

{pstd}
Temporal closeness of a node as the source of paths is (r - 1)/(n - 1) times (r - 1)/s, where n is the number of nodes,
r the number of nodes it reaches (itself included) and s the sum of the elapsed times of the earliest paths to them. It is
large for a node that reaches many nodes soon. The value for the node as the target of paths uses the paths that lead to
it. The value is missing if the node reaches no node or if all nodes are reached at the time of the start (s = 0; a step
time larger than 0 avoids this). (R: tsna has no temporal closeness; the values are computed from the elapsed times
that {cmd:tPath()} gives.)


{title:Examples}

{pstd}Events, with a step time of one unit:{p_end}

	{cmd:. clear}
	{cmd:. input str5 a str5 b t}
	{txt}"A" "B" 1
	"B" "C" 2
	"C" "D" 2
	"D" "E" 4
	{cmd:. end}
	{cmd:. nwset a b, eventtime(t) name(ev) undirected}
	{cmd:. nwtpath ev, generate(tp) steptime(0.5) betweenness from(A)}
	{cmd:. list _nwnode tp_reach tp_close tp_betw tp_tdist tp_steps in 1/5}

{pstd}The earliest arrival times of all pairs:{p_end}

	{cmd:. nwtpath ev, generate(tp) steptime(0.5) matrix(M) replace}
	{cmd:. matrix list M}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(nodes)}}number of nodes{p_end}
{synopt:{bf:r(contacts)}}number of ties with a time (events, observations, intervals){p_end}
{synopt:{bf:r(start)}, {bf:r(end)}}the start used and the end of the window (the last time of the network if {opt end()} is not given){p_end}
{synopt:{bf:r(steptime)}}the step time{p_end}
{synopt:{bf:r(mean_reach)}}mean size of the forward reachable set{p_end}
{synopt:{bf:r(duration)}, {bf:r(spells)}, {bf:r(mean_duration)}}total duration, number and mean duration of the tie spells (with {opt duration}){p_end}


{title:Limits}

{pstd}
One earliest path search is run for every node, in compiled code of the plugin of the core, which has to be
installed for your platform (see {help nwinstall}). A network of 10,000 nodes and 100,000 events takes about ten seconds, with
betweenness about half a minute (an interval network more than events); the time grows with the number of nodes times the number of ties. A two-mode network is refused with error 6088 (project it with
{help nw2project} first).


{title:Differences from tsna}

{pstd}
The backward reachable set of a node is the set of the nodes from which a path leads to it; {cmd:tReach()} of tsna with
{cmd:direction = "bkwd"} does not always give this (it misses paths in which several ties of one time follow each
other). {cmd:tPath()} of tsna with a step time larger than 0 compares the elapsed time with the end of a tie and so
refuses short ties at small times; {cmd:nwtpath} compares the time of the departure.

{pstd}
Latest departure times (backward paths, {cmd:tPath()} with {cmd:direction = "bkwd"}) are not given: tsna's backward search
is not the exact reverse of its forward search (it treats the end of a tie as a possible time of departure, misses
ties of one time that follow each other, and handles a step time larger than 0 differently), so its numbers cannot be reproduced
without giving up the rules of the forward paths. The backward reachable sets and the closeness as the target of paths
({it:stub}{bf:_reachback}, {it:stub}{bf:_closeback}) are the exact counterparts of the forward ones.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwattime}, {help nwturnover}, {help nwdiffuse}, {help nwset}, {help nwpath}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
