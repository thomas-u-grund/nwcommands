{smcl}
{* *! version 1.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwattime {hline 2}}Static graph view of a temporal network at a given time{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwattime}
[{it:{help netname}}]
{cmd:,}
{c -(}{opt at(#)} | {opt from(#)} {opt to(#)}{c )-}
[{opt agg:regate(binary|count|first|last)}
{opt rule(any|all)}
{opth name(newnetname)}
{opt xvars}
{opt replace}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt at(#)}}The timepoint to slice at{p_end}
{synopt:{opt from(#)} {opt to(#)}}Slice a window of time, from <= time < to, instead of one timepoint; either end may be left out (open window){p_end}
{synopt:{opt agg:regate(string)}}How the observations of a tie in the window become its value: {opt binary} (default), {opt count}, {opt first} or {opt last}; with a window only{p_end}
{synopt:{opt rule(string)}}Interval networks, with a window: {opt any} (default; active at some moment of the window) or {opt all} (active throughout){p_end}
{synopt:{opth name(newnetname)}}Name of the new static network; default = {it:atview}{p_end}
{synopt:{opt xvars}}Generate Stata variables for the new network{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; without it a name in use is an error{p_end}

{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwattime} takes a temporal network (declared via {help nwset}'s {bf:time()}, {bf:interval()}, or
{bf:eventtime()} options) and produces an ordinary, static one-mode network containing only the ties
active at the requested timepoint - the "temporal network -> select edges active at t -> static graph
view -> ordinary nw algorithm" model: the resulting network is a completely normal network, usable with
any existing {bf:nw*} command exactly as if it had never been temporal at all. This is deliberate
groundwork, not a full temporal-network modelling system - see {help nwset##temporal:nwset}'s own
temporal section for what is and is not supported yet.

{pstd}
The slicing rule depends on the source network's own temporal semantics:

{p 8 12 2}{bf:snapshot}{p_end}
{p 12 12 2}a tie is active at {it:t} when one of its recorded times equals {it:t} exactly (a pair
listed at several times is active at each of them){p_end}
{p 8 12 2}{bf:interval}{p_end}
{p 12 12 2}a tie is active at {it:t} when {it:start} <= {it:t} < {it:end} - the documented convention.
A tie with a missing {it:end} (an ongoing tie with no recorded end date) is treated as open-ended
and stays active for every {it:t} from its {it:start} onward. A missing {it:start} is not specially
handled and excludes that row. A pair with several rows is active in each of its periods{p_end}
{p 8 12 2}{bf:event}{p_end}
{p 12 12 2}an exact-timestamp match: every event recorded at precisely {it:t} becomes a binary tie in
the static view. This is the one place an event network is allowed to become a persistent graph in
this package, and only because {it:t} was explicitly requested - no windowing or aggregation across a
range of timestamps is done with {opt at()}; use {opt from()} and {opt to()} for a window{p_end}

{pstd}
For example, a network declared with {cmd:nwset ego alter, time(wave)} can be sliced to the ties that
existed in wave 2:

	{cmd:. clear}
	{cmd:. input ego alter wave}
	{txt}1 2 1
	2 3 1
	1 3 2
	2 3 2
	3 4 3
	{cmd:. end}
	{cmd:. nwset ego alter, time(wave) name(mynet)}
	{cmd:. nwattime mynet, at(2) name(wave2)}


{title:Windows}

{pstd}
With {opt from(#)} and {opt to(#)} the static view holds the ties observed in the window [{it:from}, {it:to}): {it:from}
included, {it:to} excluded. A window needs {it:from} < {it:to}; leaving out one option opens that end of the window.
{opt at()} cannot be combined with a window; without a window the command works as described above.
Every observation in the window (an event, a wave of a snapshot network, an interval of an interval network) is counted;
{cmd:r(nobs)} holds their number. An observation belongs to the window as follows:

{p 8 12 2}{bf:event}{p_end}
{p 12 12 2}{it:from} <= time < {it:to}{p_end}
{p 8 12 2}{bf:snapshot}{p_end}
{p 12 12 2}the wave lies in the window: {it:from} <= wave < {it:to}{p_end}
{p 8 12 2}{bf:interval}{p_end}
{p 12 12 2}with {cmd:rule(any)} (the default) the interval overlaps the window: {it:start} < {it:to} and {it:end} > {it:from},
that is, the tie is active at some moment of the window. With {cmd:rule(all)} the interval covers the window: {it:start} <= {it:from}
and {it:end} >= {it:to}, the tie is active throughout. A missing {it:end} is open-ended. {cmd:rule()} applies to interval networks only{p_end}

{pstd}
{opt aggregate()} sets the value of a tie that has observations in the window. {opt binary} (the default) gives every
such tie the value 1. {opt count} gives the number of its observations (events, waves or intervals). {opt first} and {opt last} give
the value of its earliest or latest observation (by time, for intervals by start); the value is the one declared with the time
variable, 1 without a value variable, and for a snapshot or interval network without values the value of the tie itself.
A tie whose chosen value is 0 or missing is not in the view. In an undirected network the events of a pair in
either direction count for the same tie. These results agree with
{cmd:network.extract(onset=, terminus=, rule="any"/"all")} of the R package networkDynamic.

{pstd}
For example, the ties of the first three time units of an event network, with the number of events per pair as the tie value:

	{cmd:. nwattime events, from(0) to(3) aggregate(count) name(early)}


{title:Network types}

{pstd}
{bf:Directed:} kept from the source network. {bf:Valued:} in a snapshot or interval network the ties of the slice have
the values declared for that time or period (1 without a value variable; a tie whose value there is 0 or missing is not
in the slice). In an event network every event pair at {it:t} has the value 1. {bf:Two-mode:} a temporal two-mode network ({help nwset} with
{opt twomode} and {opt time()}, {opt interval()} or {opt eventtime()}) gives a two-mode slice with the same modes and
level labels. {bf:Signed:} negative values are not treated
specially. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The ties at the time point are taken from the stored ties and the matrix of tie times;
{cmd:nwset, time()}/{cmd:interval()}/{cmd:eventtime()} find the node of every label in a hash. The matrix of tie times itself is dense, 3.2 GB at 20,000 nodes.

{pstd}
For a temporal network of more than 2,000 nodes the times (or the starts and ends) of the ties are kept as a list of the ties that have one, not as {it:n}-by-{it:n} matrices (80 GB each at 100,000
nodes).


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(ties)}}number of rows in the tie list of the static view (an undirected tie is stored as two rows, so this is twice the number of ties in the printed {it:Ties} line){p_end}
{synopt:{bf:r(at)}}the timepoint sliced at (without a window){p_end}
{synopt:{bf:r(from)}, {bf:r(to)}}the window; missing for an end that was left open (with a window){p_end}
{synopt:{bf:r(nobs)}}number of observations (events, waves or intervals) in the window (with a window){p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwset}, {help nwsummarize}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
