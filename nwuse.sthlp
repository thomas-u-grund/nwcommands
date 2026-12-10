{smcl}
{* *! version 2.1  13may2019 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.2] Import/Export}


{title:Title}

{p2colset 9 14 22 2}{...}
{p2col :nwuse  {hline 2}}Load a Stata network dataset{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwuse}
{it:{help filename}}
[{cmd:,}
{cmd:nwclear}
{cmd:nwappend}
{opt force}
{opt clear}]

{p 8 17 2}
{cmdab: nwwebuse}
{it:{help netexample}}
[{cmd:,}
{cmd:nwclear}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt nwclear}}clear memory before loading dataset{p_end}
{synopt:{opt nwappend}}append to existing data{p_end}
{synopt:{opt clear}}load even though the data in memory have changed and were not saved; without {opt clear}, {opt nwclear} or {opt nwappend} the command stops{p_end}
{synopt:{opt force}}when combined with {opt nwappend}, if the incoming data contains a network with the same name as one already in memory, auto-renumber the incoming network to a fresh name instead
of erroring - unlike {opt replace} elsewhere in this group (e.g. {help nwset}), which overwrites the existing network in place under the same name, {opt force} leaves the existing network
untouched{p_end}


{title:Description}

{pstd}
{bf:nwuse} loads a Stata network dataset previously saved with {help nwsave}. This includes all networks and Stata variables. If {it:{help filename}}
is specified without an extension, {bf:.nwdta} is assumed. If your {it:filename} contains embedded spaces, remember to enclose
it in double quotes.

{pstd}
The data in memory are replaced by those of the file (with {opt nwappend}, added to them). They then belong to no data
file: {cmd:c(filename)} is empty, so that {cmd:save, replace} cannot write over the network file; use {help nwsave} to
save networks, or {help save} with a file name. When the command fails, for example because the file does not exist or
is not a complete network file, the data, the networks and the current network stay as they were, also with {opt nwclear}.

{pstd}
With {opt nwappend} no observation and no variable is lost. Observations are matched by the node name in
{it:_nwnode}; observations in memory without a match (also all of them, when the data have no {it:_nwnode}) and
observations of the file without a match are kept as separate observations. Where a node has a value of the same
variable both in memory and in the file, the value in memory stays and a note names the variable; missing values are
filled from the file. When a variable is a string variable in one and numeric in the other, the one from the file is
added under a new name, for example {it:age_2}. A variable that {help nwload} created to show a network gives way to a
variable of the same name in the file. A plain Stata dataset (without networks) cannot be appended.

{pstd}
Every network comes back as it was saved: a network saved as directed stays directed even when its ties
happen to be symmetric, and a two-mode network keeps the node order it was saved in.


{title:Network types}

{pstd}
The command works the same for every network type (see {help nwnetworktypes}); files of two-mode networks that list
every pair of nodes also load. A temporal network (event, snapshot or interval network, see {help nwset}) comes back with
its times, and with its type and the names of its time variables, exactly as {help nwsave} wrote them; a file that holds no times loads as a network that is not temporal.{p_end}


{title:Limits}

{pstd}
For all commands at network sizes of 1,000 to 100,000 nodes see the web page {browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Examples}
        
{pstd}
This example creates 5 new random networks and {help nwsave:saves} them as {it:mynets}.A new dataset called {it:mynets.nwdta} is created in the working directory with the networks and all Stata
variables.

        {cmd:. nwclear}
        {cmd:. nwrandom 20, ntimes(5) prob(.2)}
        {cmd:. nwsave mynets}
		{cmd:. nwclear}

{pstd}
One can bring the data back with:
	
        {cmd:. nwuse mynets, nwclear}
		
{pstd}
This load the Florentine dataset from the internet and appends it to the existing data.

        {cmd:. nwwebuse florentine, nwappend}       


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

        {help nwwebuse}, {help nwsave}, {help use}, {help nwappend}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
