{smcl}
{* *! version 3.39.0  26nov2026}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 22 26 2}{...}
{p2col :nwattributes {hline 2}}Node attributes: how the rows of the data belong to the nodes{p_end}
{p2colreset}{...}


{title:Contents}

{p 8 12 2}{help nwattributes##rule:The rule}{p_end}
{p 8 12 2}{help nwattributes##order:The node order of a network}{p_end}
{p 8 12 2}{help nwattributes##nwnode:The variable _nwnode}{p_end}
{p 8 12 2}{help nwattributes##add:Adding attributes by node name}{p_end}
{p 8 12 2}{help nwattributes##sort:After sort and merge}{p_end}
{p 8 12 2}{help nwattributes##lost:When _nwnode was removed}{p_end}
{p 8 12 2}{help nwattributes##several:Several networks}{p_end}
{p 8 12 2}{help nwattributes##nodes:Adding and removing nodes}{p_end}
{p 8 12 2}{help nwattributes##missing:Missing values}{p_end}
{p 8 12 2}{help nwattributes##messages:Messages and what to do}{p_end}
{p 8 12 2}{help nwattributes##check:How to check}{p_end}


{marker rule}{...}
{title:The rule}

{pstd}
A network stores its ties and the names of its nodes. It does not store attributes of the nodes. Attributes
are ordinary Stata variables in the data in memory, and

{p 8 8 2}{bf:row 1 of the data belongs to node 1 of the network, row 2 to node 2, and so on.}{p_end}

{pstd}
A command such as {cmd:nwassortativity friends, attribute(age)} takes the {it:i}th value of {cmd:age} as the age
of node {it:i}. The variable {cmd:_nwnode} holds the name of each row's node. It is what ties a row to its node
when the rows have moved.


{marker order}{...}
{title:The node order of a network}

{pstd}
The node order is set when the network is declared.

{p2colset 8 38 40 2}{...}
{p2col:Declared from}Node order{p_end}
{p2line}
{p2col:an edge list}the node names in ascending order: alphabetical for text IDs, by value for numeric
IDs (1, 2, 10; the nodes are then named n1, n2, n10). The order of the rows of the edge list does not matter{p_end}
{p2col:a matrix with {cmd:labs()}}the order of {cmd:labs()}, unless the rule below applies{p_end}
{p2col:a matrix without names}the order of the matrix. The nodes are named n1, n2, ...; when data in memory
already hold the rows of another network, the node names of those rows are used{p_end}
{p2colreset}{...}

{pstd}
{bf:The same node name means the same node.} Networks with the same node names are taken to describe the same
nodes, in different relations or at different times, so that one set of attributes belongs to all of them.

{pstd}
{bf:Networks with the same node names therefore share one node order.} When a network is declared, imported or loaded
and its node names are the names of a network already in memory, listed in another order, the new network is
given the order of the one in memory. Its ties stay between the same names, and a note says so:

{p 8 8 2}{txt:(note: network two has the same node names as network one in another order; its nodes are listed in the order of one)}{p_end}

{pstd}
This is what makes commands that combine two networks, such as {help nwqap}, {help nwcorrelate},
{help nwgenerate} and {help nwreplace}, and the covariate networks and waves of the model packages, compare the
same pair of people. The order that was listed in {cmd:labs()} or in a file is then not kept.

{pstd}
For two-mode networks the same holds when every name also belongs to the same mode in both networks (mode 1
stays first).

{pstd}
{bf:This also holds for the names n1, n2, ...} that {help nwset} makes up for a matrix without names, and that
{help nwrandom} and other generators give their nodes. Any number of random networks therefore match each
other, and a matrix without names matches a network whose nodes are called n1, n2, ...: row {it:i} of the
matrix is the node called n{it:i}, wherever that name stands in the order. A matrix whose rows are other nodes
must be given their names with {cmd:labs()}. (When the data in memory hold the rows of a network of the same
size, a matrix without names takes the names of those rows instead: row {it:i} of the matrix is row {it:i} of
the data.)

{pstd}
Rows of the data that have no node names yet, one per node, belong to the nodes in the order in which the
network is declared, also when the network is then reordered: they get their names first.

{pstd}
When two networks of the same size have {it:different} node names, there is nothing to match by:
node {it:i} of one is compared with node {it:i} of the other. {help nwqap}, {help nwcorrelate} (with two
networks) and {help nwgenerate} (with two or more networks in an expression) then say so in a note. Other
commands may not. A name spelled differently in one network ({cmd:Anna} and {cmd:anna}) makes the names
different.


{marker nwnode}{...}
{title:The variable _nwnode}

{pstd}
{bf:Do not rename, delete or edit _nwnode.} If a {help merge} needs the node names under another name, make
a copy: {cmd:generate name = _nwnode}.

{pstd}
Without {cmd:_nwnode}, nothing shows which node a row belongs to; see {help nwattributes##lost}.


{marker add}{...}
{title:Adding attributes by node name}

{pstd}
Declare the network first, then merge the attributes by name. The example first saves the ages, one row per
person with the variables {cmd:name} and {cmd:age}, in a temporary file. With your own data, use your file instead.

{p 8 8 2}{cmd:. nwclear}{p_end}
{p 8 8 2}{cmd:. clear}{p_end}
{p 8 8 2}{cmd:. input str4 name age}{p_end}
{p 8 8 2}{txt}Anna 21{p_end}
{p 8 8 2}Ben 24{p_end}
{p 8 8 2}Carl 19{p_end}
{p 8 8 2}{cmd:. end}{p_end}
{p 8 8 2}{cmd:. tempfile ages}{p_end}
{p 8 8 2}{cmd:. save `ages'}{p_end}
{p 8 8 2}{cmd:. clear}{p_end}
{p 8 8 2}{cmd:. input str4 ego str4 alter}{p_end}
{p 8 8 2}{txt}Carl Anna{p_end}
{p 8 8 2}Anna Ben{p_end}
{p 8 8 2}Ben  Anna{p_end}
{p 8 8 2}{cmd:. end}{p_end}
{p 8 8 2}{cmd:. nwset ego alter, edgelist directed name(club)}{p_end}
{p 8 8 2}{cmd:. generate name = _nwnode}{p_end}
{p 8 8 2}{cmd:. merge 1:1 name using `ages', nogenerate}{p_end}
{p 8 8 2}{cmd:. nwsync club, label}{p_end}

{pstd}
{help merge} changes the order of the rows; {cmd:nwsync club, label} puts them back into the node order. After
{cmd:nwset ..., edgelist} the variables of the edge list are no longer in memory, so save them first if you
need them. The names must match exactly, including capital letters and blanks.

{pstd}
Attributes that are already in memory in node order can be declared with a matrix:
row {it:i} is taken to be node {it:i}, whatever other variables say. If your data have their own name variable,
do not rely on it; declare the network and then merge by name as above.


{marker sort}{...}
{title:After sort and merge}

{pstd}
{help sort}, {help gsort}, {cmd:bysort} and {help merge} move rows. To put them back into node order, type

{p 8 8 2}{cmd:. nwsync} {it:netname}{cmd:, label}{p_end}

{pstd}
Each row keeps its values. Without the option {cmd:label}, {help nwsync} does not align the rows.

{pstd}
Commands of the package that use a node attribute or create one put the rows into node order themselves
before they read or write. {bf:A network command can therefore change the order of your data.} Some say so:
{txt:(data sorted into the node order of network club)}. Stata commands know nothing of the network:
{help regress} uses the rows as they are, which is right as long as each row holds the variables of one node,
in any order.


{marker lost}{...}
{title:When _nwnode was removed}

{pstd}
The data remember that they had node names. If {cmd:_nwnode} is then deleted, renamed, emptied or left out by
{cmd:keep}, the names are {bf:not} given back by position, because the rows may have moved. A command that
needs the rows stops with an error and changes nothing. Declaring a network still works; its rows are not
named, and a note says so. Bring the names back with {help nwsync}:

{p2colset 8 38 40 2}{...}
{p2col:Your situation}Command{p_end}
{p2line}
{p2col:a variable holds the node name of each row (for example after {cmd:rename _nwnode name})}
{cmd:nwsync} {it:netname}{cmd:, id(}{it:varname}{cmd:)}; the safe choice, also after sorting{p_end}
{p2col:no such variable, and the rows were not sorted, dropped or added since they were in node order}
{cmd:nwsync} {it:netname}{cmd:, byposition}{p_end}
{p2col:neither}load the data again and {help merge} them by node name{p_end}
{p2colreset}{...}

{pstd}
{opt byposition} cannot check the order of the rows. If they were sorted, it puts attributes on the wrong
nodes without any sign of it.

{pstd}
{help clear} and {cmd:drop _all} end the old data: what is loaded afterwards is new data.
{bf:Data that never had node names are named by position},
row {it:i} for node {it:i}, with a note (see below). The same applies to
data that lost this memory, for example after they were exported to a text file and read again, and to a data
set saved by an earlier version of the package if {cmd:_nwnode} is removed before any network command used it.


{marker several}{...}
{title:Several networks}

{pstd}
Networks on the same nodes share one node order, so one data set serves all of them. This is the case to
aim for with several relations among the same people, or several waves of a panel: use the same names,
spelled the same way, for every one.

{pstd}
Networks on different nodes can both be in memory, but the data can be in the node order of only one of
them at a time. Rows are matched by name when you switch ({cmd:nwsync} {it:netname}{cmd:, label}); rows of
other nodes are kept at the end, and the variable {cmd:_nwinclude} is 0 for them.

{pstd}
Some commands stop with an error when the networks they combine do not list the same nodes in the same
order, such as {help nwdiffuse} with several networks. Do not rely on this: other commands compare node by
node without a word.


{marker nodes}{...}
{title:Adding and removing nodes}

{pstd}
Remove nodes from the network, not from the data: {help nwdropnodes}, {help nwkeepnodes} or {help nwsubset}.
Dropping rows with {help drop} or {cmd:keep} leaves the network unchanged; at the next alignment the nodes get
their rows back, with their names and missing attributes. Rows whose name is no node of the network are moved
to the end and are not used.


{marker missing}{...}
{title:Missing values}

{pstd}
{bf:A tie that is unknown is not the same as no tie.} Enter it as a missing value in the matrix, or as a missing tie
value in an edge list. A pair that is simply absent from an edge list is a 0, also when the reason is that a person
did not answer. How a command then treats a missing tie differs: many count it as no tie and say so
({txt:(3 missing ties treated as 0)}), {help nwsummarize} leaves it out of the density, {help nwqap} leaves the pair
out, and the model packages have their own rules; see the help of the command.

{pstd}
{bf:A missing node attribute} is a missing value (or an empty string) in its variable. Commands do not treat two
unknown values as equal. {help nwexpand} counts a pair with an unknown value as "not the same" in {opt mode(same)}, or
as a missing tie with its option {opt keepmissing} (in the other modes it is always missing). {help nwqap} leaves those pairs
out, and {help nwassortativity}, {help nwmixing}, {help nwtabulate} and {help nwcontext} leave out the ties that
point to or from a node without a value. Each of them says how many. {help nwmodularity} stops, because every node
needs a group. {help nwhomophily} puts a node without a value in no group. Other commands have their own rules.

{pstd}
Leaving values out does not repair them. Report how much is missing, and think about why: the results are only
trustworthy if what is missing does not depend on the unknown values themselves.


{marker messages}{...}
{title:Messages and what to do}

{phang}
{txt:node X of network Y is in more than one row of the data} (error). The data have two or more rows with the
name of one node, for example long panel data. The rows cannot be matched. Keep one row per node, or
{help reshape} the data to wide form.

{phang}
{txt:the node names of the data were removed (variable _nwnode is missing or empty)} (error, or a note when a
network is declared). See {help nwattributes##lost}.

{phang}
{txt:the data had no node names, so the names of network Y are given to the rows in the order the rows have now}
(note). Row {it:i} is taken to be node {it:i}. If the rows are in that order, nothing needs to be done.
Otherwise load the data again and merge them by name. The note appears when the data hold variables of
your own. This includes a matrix declared without names, whose
rows are taken to be n1, n2, ... in the order of the matrix. Commands that generate a network, such as
{help nwrandom}, say nothing, and neither does {help nwset} when it takes the names from the data.

{phang}
{txt:N nodes of network Y had no row in the data; rows were added, with your variables missing} (note).
Some rows matched and some nodes found none. Look for names that are spelled differently, with
{cmd:list _nwnode if _nwinclude == 0}, or for rows that were dropped. The note appears when at least half of
the nodes found their rows; when fewer did, the data are taken to describe other nodes.

{phang}
{txt:networks A and B do not have the same node names} (note). Node {it:i} of A is compared with node {it:i}
of B. If both describe the same people, check the spelling of the names with {cmd:nwname}.

{phang}
{txt:networks A and B have node names in common but list them in another order} (note). Node {it:i} of A is
compared with node {it:i} of B, not name with name. This happens when two two-mode networks put a name in
different modes, and can happen after {help nwreplacemat} gives a network other names.


{marker check}{...}
{title:How to check}

{pstd}
The node order of a network is in {cmd:r(labs)} after {cmd:nwname} {it:netname}:

{p 8 8 2}{cmd:. nwname club}{p_end}
{p 8 8 2}{cmd:. display "`r(labs)'"}{p_end}

{pstd}
and the rows of the data are listed with

{p 8 8 2}{cmd:. list _nwnode age}{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwset}, {help nwsync}, {help nwname}, {help nwnoderename}, {help nwkeepnodes}, {help nwdropnodes}, {help nwsubset}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
