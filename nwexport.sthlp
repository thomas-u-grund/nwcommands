{smcl}
{* *! version 1.0.6  23aug2014 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.2] Import/Export}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwexport  {hline 2}}Export a network as a Pajek, UCINET, GML, GraphML, GEXF, DOT, VNA or edge list file{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwexport} 
[{it:{help netname}}],
{opt type}({it:{help nwexport##exp_type:exp_type}})
[{opth fn:ame(filename)}
{opth attr:ibutes(varlist)}
{opt replace}
{opt agg:regate}]


{synoptset 20 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt type}({it:{help nwexport##exp_type:exp_type}})}{bf:Required.} file format: {cmd:pajek}, {cmd:ucinet}, {cmd:gml}, {cmd:graphml}, {cmd:gexf}, {cmd:dot}, {cmd:vna} or {cmd:edgelist}{p_end}
{synopt:{opth fn:ame(filename)}}filename of the exported network without the file ending: default = {it:netname}{p_end}
{synopt:{opth attr:ibutes(varlist)}}node variables to write with the nodes ({cmd:graphml}, {cmd:gexf}, {cmd:dot}, {cmd:vna}){p_end}
{synopt:{opt replace}}overwrite exported file{p_end}
{synopt:{opt agg:regate}}temporal network: export the ties aggregated over all times (see {help nwexport##temporal:Temporal networks}){p_end}


{synoptset 20 tabbed}{...}
{marker exp_type}{...}
{p2col:{it:exp_type}}Description{p_end}
{p2line}
{p2col:{cmd: pajek}}network is saved in {browse "https://docs.gephi.org/desktop/User_Manual/Import/Pajek_NET_Format/":Pajek .NET file format}
		{p_end}
{p2col:{cmd: ucinet}}network is saved in {help nwimport##ucinet:Ucinet .DL file format}
		{p_end}
{p2col:{cmd: gml}}network is saved in GML format (file ending .gml)
		{p_end}
{p2col:{cmd: graphml}}network is saved in {browse "http://graphml.graphdrawing.org/":GraphML} (XML, file ending .graphml; read by igraph, Gephi, yEd, Cytoscape)
		{p_end}
{p2col:{cmd: gexf}}network is saved in {browse "https://gexf.net/":GEXF} 1.3 (XML, file ending .gexf; read by Gephi and the R package rgexf)
		{p_end}
{p2col:{cmd: dot}}network is saved as a {browse "https://graphviz.org/doc/info/lang.html":Graphviz DOT} graph (file ending .dot; export only)
		{p_end}
{p2col:{cmd: vna}}network is saved in the VNA format of UCINET and NetDraw (file ending .vna)
		{p_end}
{p2col:{cmd: edgelist}}network is saved as a plain-text edge list (file ending .txt)
		{p_end}


{title:Description}

{pstd}
Exports a network to 1) Pajek .NET, 2) Ucinet .DL, 3) GML, 4) GraphML, 5) GEXF, 6) Graphviz DOT, 7) VNA or 8) plain-text edge list file format.
Only exports one network. Node variables are written only in the formats that have a place for them
({cmd:graphml}, {cmd:gexf}, {cmd:dot} and {cmd:vna}), and only the variables named in {opt attributes()}. By default, the
new network file is saved in the working directory. When no {opt fname} is specified, the program calls the new file {it:netname.dl} (Ucinet),
{it:netname.net} (Pajek), {it:netname.gml} (GML), {it:netname.graphml}, {it:netname.gexf}, {it:netname.dot}, {it:netname.vna} or {it:netname.txt} (edge list). The ending of the format is added to
{opt fname()}; when it is given already, it is not added twice.

{pstd}
{bf:attributes(}{it:varlist}{bf:)} writes the variables of the data in memory (row {it:i} is node {it:i}) with the nodes: as {cmd:data} elements of the nodes in
GraphML (with a key of type {cmd:int} for variables stored as byte, int or long, {cmd:double} for other numbers, {cmd:string} for text), as {cmd:attvalue}
elements in GEXF, as attributes of the node in DOT, and as columns of the {cmd:*Node data} block in VNA.
Numbers are written as stored (a date as its number of days, a labelled value as its code): value labels and formats are not written. A missing number is left out (GraphML, GEXF, DOT) or
written as {cmd:NA} (VNA). The node labels are the node names; the node itself is identified by its position
({cmd:n0}, {cmd:n1}, ... in GraphML, {cmd:0}, {cmd:1}, ... in GEXF), and by its name in DOT and VNA.
The XML characters {cmd:& < > " '} in names and text are written as character entities.
The names {cmd:label} (GraphML, GEXF) and {cmd:nwmode} cannot be node variables: the files use them for the node names and the modes (error 198).
In a VNA file double quotes in names and text are written as apostrophes and line breaks and tabs as blanks.


{title:Network types}

{pstd}
{bf:Directed:} yes. {bf:Valued:} the tie values of a valued network are written; a binary (unvalued) network is written without tie values (ego and
alter only, in GML without {cmd:value}, in GraphML, GEXF and DOT without a weight; a VNA file always has the column {cmd:strength}), so that {help nwimport}
reads it back as binary (a two-mode network keeps its form). In UCINET DL a label that contains a blank or a comma is written in double quotes.
{bf:Two-mode:} yes - Pajek bipartite form, UCINET rectangular matrix, edge list with the modes of both nodes, GML, GraphML, GEXF, DOT and VNA node
attribute {cmd:nwmode} (1 or 2); level labels are kept in Pajek, GML, GraphML and the edge list, not in UCINET DL, GEXF, DOT or VNA. {bf:Signed:} not
checked. {bf:Temporal:} see below. See {help nwnetworktypes}.{p_end}

{pstd}
{bf:What a format cannot hold.} {cmd:type(edgelist)} lists ties only, so isolated nodes are not in the file. In {cmd:pajek}, {cmd:ucinet},
{cmd:gml}, {cmd:graphml}, {cmd:gexf}, {cmd:dot}, {cmd:vna} and {cmd:edgelist} files a tie with a missing value is not written, so a file read back with {help nwimport} has no tie there (the matrix
of a two-mode network in UCINET DL holds 0). GraphML, GEXF and DOT declare the direction (an undirected network is written once per tie); a VNA file always lists the ties as directed, so an undirected
network
is written in both directions, and a network whose ties are all reciprocated is read back as undirected. A UCINET DL file and an edge list do not say whether a network is directed: when importing
them, specify
{opt forceundirected} for an undirected edge list, and {opt forcedirected} for a directed network in which every tie is reciprocated.
Double quotes in node names are written as apostrophes. Node names read back by {help nwimport} cannot hold commas (they become blanks).
{help nwsave} keeps the network as it is.{p_end}


{marker temporal}{...}
{title:Temporal networks}

{pstd}
A network declared with {cmd:time()}, {cmd:interval()} or {cmd:eventtime()} in {help nwset} has times that only the edge list can hold.
{cmd:type(edgelist)} writes one row per event (per observation of a tie of a snapshot network, per interval of an interval network) with the
times in the last column(s), tab-delimited and without a header: {it:ego alter} [{it:value}] {it:time} for event and snapshot networks, {it:ego alter} [{it:value}]
{it:start end} for interval networks. The value column is there for a valued network. {help nwimport} reads such a file back with
the type option {cmd:eventtime}, {cmd:time} or {cmd:interval}, and every event, time and value comes back exactly. The file does not say whether a network is directed;
state {cmd:directed} or {cmd:undirected} when importing it.{p_end}

{pstd}
The formats {cmd:pajek}, {cmd:ucinet}, {cmd:gml}, {cmd:graphml}, {cmd:gexf}, {cmd:dot} and {cmd:vna}, and the edge list of a two-mode network, cannot hold times: for a temporal network the command
stops with
error 198 and writes nothing. Specify {opt aggregate} to write the ties of the network aggregated over all times (a tie that is present at any time), as a network that is not temporal;
with {cmd:type(edgelist)}, {opt aggregate} writes the aggregated tie list instead of the times. {help nwsave} keeps the temporal network as it is.{p_end}


{title:Limits}

{pstd}
Every format is written from the ties only and in blocks. Within a Pajek, UCINET, GML, GraphML, GEXF, DOT or VNA file the ties are
ordered by the label of the alter, then of the ego. Numbers are written with 15 digits, with 17 where 15 do not read back exactly, and with a leading zero. In a GraphML or GEXF file the nodes are not
nested and
no ties are grouped; GEXF files carry no dynamics or visual attributes. A DOT file is meant to be read by Graphviz and is not read by {help nwimport}.


{title:Examples}

{pstd}
This example loads the {help netexample:Florentine marriage data} and exports to both .DL and .NET format. 

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwexport flomarriage, type(ucinet)}
	{cmd:. nwexport flobusiness, type(pajek)}

{pstd}
Write a network with two node variables for Gephi (GEXF) and for R (GraphML, read with {cmd:igraph::read_graph(, format = "graphml")}):

	{cmd:. nwset, mat((0,2,0\2,0,3\0,3,0)) name(demo) undirected labs(Ann,Bo,Cy)}
	{cmd:. generate age = 30 + 10 * _n in 1/3}
	{cmd:. generate str1 grp = "x" in 1/3}
	{cmd:. nwexport demo, type(gexf) attributes(age grp)}
	{cmd:. nwexport demo, type(graphml) attributes(age grp)}


{title:Stored results}

{pstd}
{cmd:nwexport} stores no results of its own in {cmd:r()}.

 {title:See also}
 
	{help nwimport}, {help nwuse}, {help nwsave}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
