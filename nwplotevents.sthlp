{smcl}
{* *! version 3.50.0  8dec2026}{...}
{marker topic}
{helpb nwtopical##visualization:[NW-2.8] Visualization}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwplotevents {hline 2}}Plot the sequence of relational events{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab:nwplotevents}
[{it:netname}]
[{cmd:,} {it:options} {it:{help twoway_options}}]

{synoptset 28}{...}
{p2col:{it:options}}Description{p_end}
{p2line}
{p2col:{opt arc}}arc diagram instead of the timeline{p_end}
{p2col:{opt ord:er(string)}}order of the actors: {cmd:activity} (default), {cmd:first}, {cmd:name} or {cmd:id}{p_end}
{p2col:{opt from(#)}}draw the events at this time or later{p_end}
{p2col:{opt to(#)}}draw the events at this time or earlier{p_end}
{p2col:{opt top(#)}}draw only the {it:#} most active actors and the events among them{p_end}
{p2col:{opt type}}colour by the value of the event{p_end}
{p2col:{opt eventorder}}timeline: x axis is the number of the event instead of its time{p_end}
{p2col:{opt lines}}timeline: connect sender and receiver by a line (default up to 1,500 events){p_end}
{p2col:{opt dotsonly}}timeline: no connecting lines, only the markers{p_end}
{p2col:{opt noarrows}}timeline of a directed network: no arrow heads{p_end}
{p2col:{opt maxl:abels(#)}}at most {it:#} actor names on the axis; 0 for none; default 40{p_end}
{p2col:{opt name(string)}}name of the graph in memory; default {cmd:nwplotevents}; an existing graph is replaced{p_end}
{p2col:{opt sav:ing(filename)}}save the graph to a {cmd:.gph} file; an existing file is replaced{p_end}
{p2col:{opt exp:ort(filename[, options])}}write the graph with {helpb graph export}; the file extension ({cmd:.svg}, {cmd:.pdf}, {cmd:.png}, ...) sets the format{p_end}
{p2line}
{p2colreset}{...}
{p 4 6 2}{it:netname} is an event network, declared with the option {opt eventtime()} of {help nwset}; the current network if omitted.{p_end}


{title:Description}

{pstd}
{cmd:nwplotevents} draws the event log of an event network, so that it can be looked at before and after a model
({help nwrem}, {help nwdynam}) is fitted. It reads the events straight from the network, so an event network made as
in the examples of those packages needs no preparation. It works for directed and undirected events and for events at
the same time. A network that is not an event network is refused (error 198).

{pstd}
{bf:Timeline} (default). The actors are the rows (ordered by {opt order()}, the first at the top) and time is the x axis.
Each event is a vertical line from the row of the sender to the row of the receiver at the time of the event: a filled
dot marks the sender, a hollow ring the receiver, and for a directed network up to 300 events also an arrowhead points at the receiver.
Lines and dots are transparent, so that bursts of events and quiet periods show as dark and light places, and repeated events
between the same two actors darken. The picture stays readable from about 100 events (every event can be told apart) to about 5,000 events
(the pattern of activity per actor and time shows); above 1,500 events the connecting lines are left out unless {opt lines} is given, as
they form a block of colour. For an undirected event both ends are filled dots. Several events at the same time lie on one vertical;
{opt eventorder} spreads them by plotting the number of the event (events sorted by time, ties in the order of the network) instead of the time.
An event of an actor with itself is a dot on the row.

{pstd}
{bf:Arc diagram} ({opt arc}). The actors stand on a horizontal line and each event is an arc between sender and receiver. For a directed network
an event from an actor on the left to one on the right is drawn above the line and one in the other direction below it; undirected events are drawn above.
The colour runs from early (violet) to late (orange), so that bursts and repetition show; arcs are transparent, and a pair with many events
shows as a dense arc. With {opt type} the colour tells the value of the event instead of the time. Events of an actor with itself have no arc and are
counted in {cmd:r(N_loops)}. An arc diagram of more than about 1,000 events or 60 actors is hard to read: use {opt top()} or {opt from()} and {opt to()}.

{pstd}
{bf:Order of the actors.} {cmd:activity}: the number of events sent and received, the most active first. {cmd:first}: the time of the first event,
the earliest first. {cmd:name}: alphabetical. {cmd:id}: the order of the nodes in the network. Actors without an event in the drawn part are not drawn.
With 40 actors or fewer all names are on the axis; with more, every second, third, ... name.

{pstd}
{bf:Window and most active actors.} {opt from()} and {opt to()} keep the events in the time window. {opt top(#)} then keeps the {it:#} actors with the most
events in the window and draws only the events between two of them; the others are counted in {cmd:r(N_window)} less {cmd:r(N)}.

{pstd}
{bf:Types of events.} The value of an event (the third variable of {cmd:nwset} {it:sender receiver value}{cmd:, eventtime()}; 1 when there is none)
can serve as the type of the event: {opt type} gives each value its own colour and a legend. It works for up to 12 different values (error 198 for more).
When all events have the value 1 the picture has one colour and a legend with the single value.

{pstd}
All options of {help twoway_options} can be added (for example {cmd:xlabel(, format(%tdMon_DD))} or {cmd:title()}); they come after the options of the command
and win over its defaults.


{title:Examples}

{pstd}The e-mails of the first four days of the manufacturing company ({help nwwebuse}), as an event network:{p_end}

	{cmd:. nwwebuse manufacturing, nwclear}
	{cmd:. keep if t < 5}
	{cmd:. nwset sender receiver, directed eventtime(t) name(mail)}

{pstd}Timeline of all events, then of the 25 most active employees, with arrowheads; the nights are the gaps:{p_end}

	{cmd:. nwplotevents mail}
	{cmd:. nwplotevents mail, top(25)}

{pstd}Arc diagram of the 25 most active employees on the last day, written to a file:{p_end}

	{cmd:. nwplotevents mail, arc top(25) from(4) export(mail_arcs.svg)}

{pstd}Events as a sequence, the actors in order of their first event:{p_end}

	{cmd:. nwplotevents mail, top(25) eventorder order(first)}

{pstd}Events with a value, coloured by it:{p_end}

	{cmd:. clear}
	{cmd:. set seed 17}
	{cmd:. set obs 300}
	{cmd:. generate s = ceil(12*runiform())}
	{cmd:. generate r = ceil(12*runiform())}
	{cmd:. replace r = mod(s, 12) + 1 if r == s}
	{cmd:. generate t = ceil(50*runiform())}
	{cmd:. generate v = 1 + (runiform() < .3)}
	{cmd:. nwset s r v, undirected eventtime(t) name(ev)}
	{cmd:. nwplotevents ev, type}


{title:Network types}

{pstd}
Only event networks (see {help nwnetworktypes}). {bf:Directed:} arrowheads and rings mark the receiver; in the arc diagram the direction is above or below the line.
{bf:Undirected:} no direction is shown. {bf:Two-mode} event networks are drawn like one-mode ones (the actors of both modes are the rows). Snapshot and interval
networks ({cmd:time()}, {cmd:interval()}) are refused; {help nwattime} cuts a static view of them.


{title:Limits}

{pstd}
The arc diagram holds 22 points for each event, so 5,000 events make 110,000 points (a few seconds). The timeline draws up to 12 colours.


{title:Stored results}

{pstd}
{cmd:nwplotevents} stores in {cmd:r()}:{p_end}

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}events drawn{p_end}
{synopt:{cmd:r(N_total)}}events of the network{p_end}
{synopt:{cmd:r(N_window)}}events in the window ({opt from()}, {opt to()}){p_end}
{synopt:{cmd:r(N_actors)}}actors drawn{p_end}
{synopt:{cmd:r(N_nodes)}}nodes of the network{p_end}
{synopt:{cmd:r(N_tied)}}drawn events that share their time with another drawn event{p_end}
{synopt:{cmd:r(N_loops)}}arc diagram: events of an actor with itself, not drawn{p_end}
{synopt:{cmd:r(tmin)}, {cmd:r(tmax)}}first and last time drawn{p_end}
{synopt:{cmd:r(directed)}}1 for a directed network{p_end}

{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:r(layout)}}{cmd:timeline} or {cmd:arc}{p_end}
{synopt:{cmd:r(order)}}order of the actors{p_end}
{synopt:{cmd:r(netname)}}name of the network{p_end}
{synopt:{cmd:r(graph)}}name of the graph in memory{p_end}
{synopt:{cmd:r(actors)}}names of the actors drawn, in the order of the picture{p_end}
{synopt:{cmd:r(types)}}with {opt type}: the values of the events{p_end}
{p2colreset}{...}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwset}, {help nwattime}, {help nwplot}, {help nwmovie}, {help nwrem}, {help nwdynam}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
