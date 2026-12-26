{smcl}
{* *! version 3.63.0  26dec2026}{...}


{title:nwcommands {hline 2} Network analysis in Stata}

{pstd}
nwcommands imports, generates, describes, analyzes and plots networks in Stata. It has 162 commands, most of them
with a dialog box. Tutorials, data sets and manuals are at {browse "https://nwcommands.org"}.
{p_end}

{col 14}Section{col 31}Description
{col 14}{hline 56}
{help nwintro:{col 14}{bf:[NW-1]}{col 31}{bf:Introduction}}
{col 31}{it:what the package does, requirements, network size and speed}
{help nwtopical:{col 14}{bf:[NW-2]}{col 31}{bf:Commands by topic}}
{help nwalphabetical:{col 14}{bf:[NW-3]}{col 31}{bf:Commands in alphabetical order}}
{help nwstart:{col 14}{bf:[NW-4]}{col 31}{bf:Getting started}}
{col 31}{it:a first session and the tutorials}
{help nwprogramming:{col 14}{bf:[NW-5]}{col 31}{bf:Programming}}
{col 31}{it:how networks are stored; writing your own commands}
{help nwinstall:{col 14}{bf:[NW-6]}{col 31}{bf:Installation and updates}}
{help nwinternals:{col 14}{bf:[NW-7]}{col 31}{bf:Internal helper programs}}


{marker whatis}{...}
{title:What is a network?}

{pstd}
A {bf:network} is a set of {bf:nodes} and the {bf:ties} between them. Nodes can be people, organizations, countries, genes or web pages;
a tie says that two nodes are related: they are friends, they trade, they cite each other, one wrote to the other. The relations are
data too: a table of pupils with age and smoking status says nothing about who is friends with whom, a network records exactly that.
The words below are used on every help page. A longer version with pictures is at {browse "https://nwcommands.org/what-is-a-network"}.
{p_end}

{pstd}
{bf:Four questions describe any network.} {help nwsummarize} reports the answers.
{p_end}
{p2colset 8 38 40 2}{...}
{p2col:{bf:Direction?}}{it:undirected}: if A is tied to B, B is tied to A (marriage between families). {it:directed}: A can name B without B naming A (friendship nominations).{p_end}
{p2col:{bf:Strength?}}{it:binary}: a tie is there or not. {it:valued}: each tie has a number (emails sent).{p_end}
{p2col:{bf:Kinds of nodes?}}{it:one-mode}: all nodes are of one kind (pupils and pupils). {it:two-mode}: ties run between two kinds only (people and clubs).{p_end}
{p2col:{bf:Over time?}}{it:static}: one snapshot. {it:temporal}: several waves, or ties with times.{p_end}
{p2colreset}{...}

{pstd}
A {bf:self-loop} is a tie from a node to itself. Most networks have none; nwcommands tells you when a network does.
{p_end}

{pstd}
{bf:Two ways to write a network.} An {bf:edge list} has one row per tie (A B, A C, B C, C D, D E): this is how most data arrive, for example from a
survey that asks for up to five friends. An {bf:adjacency matrix} is a square table with one row and one column per node; the cell in row {it:i}
and column {it:j} is 1 if {it:i} is tied to {it:j} and 0 if not (the tie value in a valued network). The diagonal is empty without self-loops;
in an undirected network the matrix is symmetric, in a directed one row {it:i} lists whom {it:i} names. Most measures are computed from the matrix:
the {bf:degree} of a node (its number of ties) is its row sum, and the {bf:density} of a network is the share of all possible ties that exist.
{p_end}

{pstd}
{bf:How nwcommands keeps a network.} Each network is an adjacency matrix in Mata together with a few facts about it; you never need to handle the
matrix yourself ({help nwtomata} copies it out if you want it).
{p_end}
{p2colset 8 24 26 2}{...}
{p2col:{bf:name}}{stata "nwwebuse florentine, nwclear":nwwebuse florentine, nwclear} loads two networks, {cmd:flomarriage} and {cmd:flobusiness}.
Several networks exist side by side and most commands take the name of the network to work on ({it:netname}). If you leave it out, the command
uses the {bf:current network}, the one set or created most recently ({help nwcurrent} shows it and changes it). {help nwsummarize} shows what is in memory.{p_end}
{p2col:{bf:kind}}A network knows whether it is directed, valued, two-mode or temporal, and how many nodes and ties it has:
{stata "nwsummarize flomarriage":nwsummarize flomarriage} prints all of it.{p_end}
{p2col:{bf:nodes}}Information about the nodes lives in ordinary Stata variables, one observation per node in the order of the matrix;
{cmd:_nwnode} holds the node names (see {help nwcommands##attributes:Node attributes} below). So {help regress}, {help tabulate} and the rest of
Stata work on network data unchanged, and {cmd:nwplot, color(}{it:var}{cmd:)} colours nodes by a variable.{p_end}
{p2colreset}{...}

{pstd}
{bf:Vocabulary.} {it:node} (vertex, actor): one member of the network, one observation in Stata. {it:tie} (edge, arc, link): a relation between two nodes;
{it:edge} is the undirected word, {it:arc} the directed one. {it:netname}: the name of a network. See also {help nwnetworktypes} for what each command does with
directed, valued and two-mode networks.
{p_end}

{marker attributes}{...}
{title:Node attributes}

{pstd}
Node attributes are ordinary Stata variables: {bf:row i of the data belongs to node i of the network}, and the
variable {cmd:_nwnode} holds the node's name. Declare the network first, then merge attributes by name, and do
not rename or edit {cmd:_nwnode}. {help nwattributes} explains this in full: the node order, what happens after
{help sort} and {help merge}, and how several networks share the data. {bf:Read it before analyzing your own data.}
{p_end}


{title:Installation}

{pstd}
If you have installed only the package {cmd:nwcommands} so far, {stata "nwinstall, all":nwinstall, all}
downloads the commands, help files and dialog boxes; see {help nwinstall}. {help nwversion} shows the installed version.
{p_end}

{pstd}
The same command installs the companion package {browse "https://thomas-u-grund.github.io/knotly/":nwknotly}, which collects network data live in class or in a survey.
{p_end}


{title:Statistical network models}

{pstd}
The statistical models are separate packages that need this core. Install them with {stata "nwinstall, models":nwinstall, models}.
{p_end}

{p2colset 8 18 20 2}{...}
{p2col:{bf:{browse "https://nwcommands.org/nwsaom/":nwsaom}}}Stochastic actor-oriented models (SAOM): network and behavior dynamics between observed waves{p_end}
{p2col:{bf:{browse "https://nwcommands.org/nwergm/":nwergm}}}Exponential random graph models (ERGM) for cross-sectional networks{p_end}
{p2col:{bf:{browse "https://nwcommands.org/nwdynam/":nwdynam}}}Dynamic network actor models (DyNAM): choice and rate models for event sequences{p_end}
{p2col:{bf:{browse "https://nwcommands.org/nwrem/":nwrem}}}Relational event models (REM) for timed interaction events{p_end}
{p2col:{bf:{browse "https://nwcommands.org/nwalaam/":nwalaam}}}Autologistic actor attribute models (ALAAM): explaining actor outcomes from the network{p_end}
{p2col:{bf:{browse "https://nwcommands.org/nwsbm/":nwsbm}}}Stochastic block models (SBM) for network ties, fitted by variational EM{p_end}
{p2col:{bf:{browse "https://nwcommands.org/nwlsm/":nwlsm}}}Latent space models for network ties and social influence, fitted by MCMC{p_end}
{p2colreset}{...}


{marker plugin}{...}
{title:Compiled plugin and Mata library}

{pstd}
{cmd:net install} and {cmd:nwinstall} install the compiled plugins (macOS, Linux and Windows) and the compiled Mata library of nwcommands.

{pstd}
{bf:Plugin.} If the plugin of your platform is missing, older than the {cmd:.ado} files or does not work on your computer, compile it there with
{cmd:nwinstall, buildplugin(nwcommands)}. It fetches the C source, compiles it with the C compiler of your computer (macOS, Linux and Windows) and installs the
plugin. Restart Stata afterwards. {help nwinstall##buildplugin:nwinstall} says which compiler is needed. The C source is in the folder {cmd:native/} of the repository at
{browse "https://github.com/thomas-u-grund/nwcommands"}.

{pstd}
{bf:Several processors} (version 3.60.0). The kernels for {help nwbetween:nwbetween} (unweighted), {help nwcloseness:nwcloseness}, {help nwkatz:nwkatz} and the distances of
{help nwgeodesic:nwgeodesic} and {help nwreach:nwreach} run their searches on as many threads as Stata may use ({cmd:c(processors)}): one in Stata/BE and Stata/SE, the number
of cores of your licence in Stata/MP ({cmd:set processors}). From version 3.61.1 this includes the searches on tie values (least-cost paths with Dijkstra's
search) of {cmd:nwbetween}, {cmd:nwcloseness} and {cmd:nwgeodesic} on a valued network. This holds on macOS, Linux and Windows.

{pstd}
{bf:Mata library.} If the Mata library of nwcommands (lnwcommands.mlib) does not load in your Stata, for example with r(3499) because a newer Stata built it,
build it with your own Stata: {cmd:nwinstall, buildmata(core)}, or {cmd:nwinstall, buildmata(all)} when model packages are installed. Restart Stata
afterwards. The build clears the data and the Mata objects in memory. See {help nwinstall##buildmata:nwinstall}.

{pstd}
The model packages have their own plugins and libraries; their help files say how to build them.


{marker manual}{...}
{title:Manual}

{pstd}
The core is documented by these help files and at {browse "https://nwcommands.org"}. Each model package has a user manual of its own, archived at Zenodo; its
help file gives the address.


{marker version}{...}
{title:Version}

{pstd}
{help nwversion} shows the installed version of the core and of every installed model package. Quote it when reporting an analysis.


{title:Author}

{pstd}
Thomas U. Grund, RWTH Aachen University{break}
{browse "mailto:thomas.u.grund@gmail.com":thomas.u.grund@gmail.com}{break}
{browse "https://github.com/thomas-u-grund/nwcommands"}
{p_end}

{pstd}
Questions and bug reports: {browse "https://nwcommands.org/help/"}. How to cite: {help nwintro##citation:[NW-1.7]}.
nwcommands is free software under the GNU General Public License, version 3, as are the model packages.
{p_end}


{title:Also see}

{pstd}
{help nwintro}, {help nwtopical}, {help nwinstall}, {help nwversion}

{hline}
{pstd}{it:nwcommands version 3.63.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
