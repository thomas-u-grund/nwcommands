{smcl}
{* *! version 3.42.0  30nov2026 author: Thomas U. Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwoptions {hline 2}}Options that many commands share{p_end}
{p2colreset}{...}


{title:Description}

{pstd}
Two kinds of results can come out of a command: networks, which {cmd:nwcommands} keeps beside the data, and variables,
which are part of the data. Two options say what each is called:

{p 8 8 2}{opt generate()} names new {bf:variables}.{break}
{opt name()} names a new {bf:network} (in commands that draw, a new {bf:graph}, as in Stata).

{pstd}
The help file of each command says which of these options it takes, and what it does when something differs from this page.


{marker generate}{...}
{title:generate()}

{pstd}
Measures such as {help nwdegree}, {help nwbetween}, or {help nwcommunity} store one value for each node in Stata variables.
{opt generate()} names these variables. When a command returns several variables, give one name for each, or leave
the option out to get the default names. Most commands stop when a variable of that name exists, unless {opt replace} is given;
where a command overwrites its variables without asking, its help file says so. ({help nwbalance} overwrites the variables
under its default names; the ones you name in {opt generate()} are protected.)


{marker name}{...}
{title:name()}

{pstd}
{bf:Commands that create networks}, such as {help nwset}, {help nwimport}, {help nwrandom}, or {help nwreach}, name the
new network with {opt name()}. Without it the network gets the command's default name.

{pstd}
{bf:Commands that change a network} change the network itself when {opt name()} is not given, in the way {help recode}
changes a variable. With {opt name()} the result is a new network, and the original stays as it was:

{p 8 8 2}{help nwaddnodes}, {help nwcollapse}, {help nwdichotomize}, {help nwdropnodes}, {help nwkeepnodes}, {help nwrecode},
{help nwsym} ({help nwsymmetrize}), {help nwtranspose}{p_end}

For example, with a network {it:friends} whose ties have the values 0 to 5:{p_end}

{phang2}{cmd:. nwclear}{p_end}
{phang2}{cmd:. mata: M = floor(6 :* runiform(8, 8))}{p_end}
{phang2}{cmd:. mata: _diag(M, 0)}{p_end}
{phang2}{cmd:. nwset, mat(M) name(friends) directed}{p_end}
{phang2}{cmd:. nwrecode friends (2/5 = 1)}{space 14}{it:changes friends}{p_end}
{phang2}{cmd:. nwrecode friends (2/5 = 1), name(any)}{space 4}{it:leaves friends, makes any}{p_end}

{pstd}
{help nwsubset} and {help nwduplicate} always make a new network. {help nwpermute} needs {opt name()} or {opt replace}.
For the commands of the first list, {opt replace} without {opt name()} is accepted: the network is changed in place.
In {help nwpath},
{opt name()} is the stem of the names of the networks that show the paths.

{pstd}
{bf:The older spelling.} {cmd:nwaddnodes}, {cmd:nwbackbone}, {cmd:nwcollapse}, {cmd:nwdichotomize}, {cmd:nwdropnodes},
{cmd:nwkeepnodes}, {cmd:nwpath}, {cmd:nwpermute}, {cmd:nwrecode}, {cmd:nwsym}, and {cmd:nwtranspose} used {opt generate()}
for the name of a new network. This spelling still works, so existing do-files do not have to be changed. Give one of the two,
not both.


{marker default}{...}
{title:Default names}

{pstd}
Without {opt name()} a new network gets the default name of the command, such as {it:random}, {it:_reach} or
{it:backbone}. When that name is taken, the command takes the next free one, such as {it:random_1}, and what is in
memory stays; with {opt replace} it overwrites the default name. There are two exceptions: {help nwgeodesic} and the
node correlations of {help nwcorrelate} always write their results to {it:_geodesic} and {it:_corr} (with
{opt noreplace}, {help nwgeodesic} stops instead).

{pstd}
Only a name that matches in full counts as taken or is overwritten. A network that you refer to may be abbreviated, as
a variable in Stata: with only {it:friends2014} in memory, {cmd:nwsummarize friends} and {cmd:nwdrop friends} act on
it. A command that makes a network {it:friends} leaves {it:friends2014} alone.


{marker replace}{...}
{title:replace}

{pstd}
{opt replace} allows a command to overwrite something that exists: the network named in {opt name()}, or the variables
named in {opt generate()}. When a name that you give to a network is in use, the command stops and changes nothing:
add {opt replace}, or choose another name. A name that you type is never changed to another one. (Default names are
described above; with {opt ntimes()} the next free numbers are taken.) Renaming with {help nwrename}
needs a free name. Some commands that create networks have also used {opt nwreplace}, which still works.

{pstd}
Where {opt replace} appears inside {opt saving()}, {opt save()}, or {opt export()}, it refers to a file, as in Stata.


{marker loading}{...}
{title:Loading data: nwclear, nwappend, clear, force}

{pstd}
{help nwuse}, {help nwwebuse}, and {help nwimport} bring networks into memory together with data about their nodes.
When something is already in memory that would be lost, they stop and ask for one of these options:

{p2colset 9 24 26 2}{...}
{p2col :{opt nwclear}}remove the networks and the data in memory, then load{p_end}
{p2col :{opt nwappend}}keep what is in memory and add the new networks{p_end}
{p2col :{opt clear}}load and discard what is in memory, as {opt nwclear} does{p_end}
{p2col :{opt force}}({cmd:nwuse} and {cmd:nwwebuse}, with {opt nwappend}) when a network being added has the name of one in memory,
give the new one another name{p_end}
{p2colreset}{...}

{pstd}
In {help nwset} and {help nw2set}, which create a network from what is already in memory, the words mean something
narrower: {opt clear} removes the existing networks and keeps the data, and {opt nwclear} removes both.

{pstd}
{help nwclear} is also a command: it removes all networks and all data. Stata's own {help clear} removes the data but
{bf:not} the networks. (Likewise, {help nwappend} is also a command of its own, which appends a network dataset.)


{marker xvars}{...}
{title:xvars}

{pstd}
Many commands that create or change networks take {opt xvars}, which also writes the new network into Stata variables
(see {help nwload}).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

{pstd}
{help netname}, {help netlist}, {help nwdrop}, {help nwrename}, {help nwduplicate}, {help nwsubset}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
