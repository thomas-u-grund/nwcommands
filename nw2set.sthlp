{smcl}
{* *! version 4jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.2] Import/Export}


{title:Title}

{p2colset 9 17 23 2}{...}
{p2col :nw2set {hline 2}}Declare data to be two-mode network data{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{pstd}Declare data to be two-mode network data

{p 8 15 2}
{cmd:nw2set} {it:{help varlist}} [, {it:options} ]

{p 8 15 2}
{cmd:nw2set}
,
{opt mat}({it:matamatrix})
[ {it:options} ]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt edgelist}}declare data in edgelist format{p_end}
{synopt:{opt name}({it:{help newnetname}})}name of the new network; default = {it:network}{p_end}
{synopt:{opt labs}({it:lab1 lab2...})}new node labels that are used for the network{p_end}
{synopt:{opth rownames(varname)}}names of nodes on level 2{p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opt vars(namelist)}}Stata variable names to store the network as (one per node, level 1 then level 2); default = auto-generated{p_end}
{synopt:{opt clear}}drop all existing networks (but not the Stata dataset) before declaring this one{p_end}
{synopt:{opt nwclear}}same as {opt clear}{p_end}


{title:Description}

{pstd}
This command declares data to be two-mode network data. A two-mode network consists of two sets of units (e. g. people and
events) and relations connect the two sets, e. g. participation of people in social events. Some examples are: 

{pmore}
- Membership in institutions - people, institutions, is a member, e.g. directors and commissioners on the boards of corporations.

{pmore}
- Voting for suggestions - polititians, suggestions, votes for.

{pmore}
- Citation network, where first set consists of authors,
the second set consists of articles/papers,
connection is a relation author cites a paper.

{pmore}
- Co-autorship networks - authors, papers, is a (co)author.

{pstd}
A corresponding graph is called bipartite graph – lines
connect only vertices from one to vertices from another set –
inside sets there are no connections.

{pstd}
Setting two-mode networks is very similar to setting normal networks with {help nwset}. With M nodes
on level 1 and N nodes on level 2, the command internally generates a (M+N) x (M+N) matrix, which stores
the network data. Furthermore, it generates a variable {it:_nwmode}, which has the value 1 for nodes on level 1 (e.g. persons: Peter, Tim,
Thomas, Michael, Mathilde) and value 2 for nodes on level 2 (e.g institutions: LiU, UCD, Oxford, ETH).

{pstd} 
When a network is set as two-mode, this meta-information is stored with the network. Other 
nwcommands automatically recognize that the network is two-mode and deal with it accordingly (e.g. {help nwplot}).

{pstd}
There are three ways to explicitly declare data to be two-mode network data:

{pstd}
{bf:{ul:1. Declare adjacency matrix from variables}}

{pstd}
Declare the variables in {help varlist} to represent the adjacency matrix of the two-mode network. In this case a
{help varlist} (var_1, var_2,..., var_z) needs to be given. Each variable stands for a
node on level 1 (e.g. organisations). Each row in the dataset stands for a node on level 2 (e.g. persons).

{pstd}
In this dummy example we create 5 observations and 3 new variables v1-v3. After that we set a two-mode network from this data. This
creates an empty network with 3 nodes on level 1 and 5 nodes on level 2.

	{cmd:. nwclear}
	{cmd:. set obs 5}
	{cmd:. forvalues i = 1/3 {c -(}}
	{cmd:     gen v`i' = 0}
	{cmd:  {c )-}}
	{cmd:. nw2set v*}

{pstd}
By default, the nodes on level 1 are named after the variables v1, v2 and v3. If option {bf:rownames(varname)} is
specified, the nodes on level 2 are named after the values found in variable {bf:varname}. The variables in {it:varlist}
and the variable in {opt rownames()} are dropped from the dataset after the network has been set.
	
{pstd}
{bf:{ul:2. Declare edgelist from variables}}

{pstd}
In this case, the command interprets the variables {help varlist} as edgelist (see {help nw2fromedge}). 

{pstd}
An edgelist or arclist is a set of two (or three in the case of a valued network) variables representing
relations. Nodes are identified by entries in the cells.  For example, imagine the following kind of data:

                 {c TLC}{hline 18}{c -}{c TRC}
                 {c |} {res} fromid      toid {txt}{c |}
                 {c LT}{hline 18}{c -}{c RT}
              1. {c |} {res} Peter       LiU  {txt}{c |}
              2. {c |} {res} Andreas     UCD  {txt}{c |}
              3. {c |} {res} Thomas      UCD  {txt}{c |}
                 {c BLC}{hline 18}{c -}{c BRC}

{pstd}			
We can declare this data as a two-mode network like this:
	
	{cmd:. nwclear}
	{cmd:. clear}
	{cmd:. input str7 fromid str3 toid}
	{txt}Peter   LiU
	Andreas UCD
	Thomas  UCD
	{cmd:. end}
	{cmd:. nw2set fromid toid, edgelist}
	
{pstd}	
This commands generates a network with 5 nodes in total; 3 nodes on level 1 (Peter, Andreas, Thomas) and 2 nodes
on level 2 (LiU, UCD). 
	
{pstd}
{bf:{ul:3. Declare adjacency matrix from Mata matrix}}

{pstd}
Set a network from a {it:M x N} Mata matrix that holds the adjacency matrix of the new network with N nodes on level 1 and M nodes on level
2. The option {bf:mat()} is specified with the name of an existing Mata matrix.

{pstd}
For example, this generates a Mata matrix and sets a two-mode network with 6 nodes (2 nodes on level 1 and 4 nodes on level 2):

	{cmd:. nwclear}
	{cmd:. mata: net = (0,1\1,0\1,1\1,1)}
	{cmd:. nw2set, mat(net) name(network)}


{title:Remarks}
 
{pstd}
By default, two-mode networks are undirected. 

{pstd}
By default, network generators (including {cmd:nw2set} itself) only produce a network object - they do NOT load a network as Stata
variables (see {help nwload}). Many network generators allow the option {bf:xvars}, which ADDITIONALLY loads the new network as Stata
variables right away (equivalent to following the generator with a separate {help nwload} call). Leaving {bf:xvars} unspecified keeps
Stata's own variable budget free when one deals with many or large networks - all commands that require a {help netname} still work
even when no Stata variables for that network exist at all, or after {bf: drop _all}. This also means that one can still deal with
larger networks even when using {bf:Small Stata}.

{pstd}
Each node in a network also has a node label. This is a unique name for each node. This meta-information can be set with
option {bf:labs()}. As before, there need to be as many entries as there are nodes in the network. When not specified, the program
automatically labels nodes according the variables that have been set.
	
{pstd}
Whenever a network is set with {bf:nw2set}, it is also made the {help nwcurrent:current network}. The current network is always 
the network that has been most recently loaded or generated. Many nwcommands allow that a {help netname} or a {help netlist} is
optional. In case no network is given, all nwcommands generally refer to the current network.

{pstd}
Programmers can use {bf:nw2set} to write their own import routines  (see also {help nwimport}) for different network
file formats that are not natively supported by the nwcommands. All you need to do is transform your data either in
an adjacency list or an edgelist represented by Stata variables. 

{pstd}
From a two-mode network one can also produce a one-mode projection (see {help nw2project}). This basically,
collapses the network to use only nodes from either level 1 or level 2.


{title:Network types}

{pstd}
{bf:Directed:} not applicable (two-mode ties are undirected). {bf:Valued:} tie values are stored as given.
{bf:Two-mode:} yes - declares a two-mode network from a rectangular matrix or a variable list. {bf:Signed:} not
checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
A two-mode network is stored as one dense matrix over the nodes of both modes (the cells between nodes of the same mode
are missing), so the memory grows with the square of the total number of nodes. With 10 ties per mode-1 node and half as many mode-2 nodes, 7,500 nodes (5,000 + 2,500) need about 1.1 GB and
15,000 nodes (10,000 + 5,000) about 7 GB.
{help nw2toedge} without {opt compress} lists every pair of nodes of the two modes and is refused above 50,000,000 rows.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

{p 4 4 2}{help nwset} (whose own {opt twomode}/{opt bipartite} options can also declare a two-mode network directly), {help nw2fromedge}, {help nwload}, {help nw2project} ({help nwproject}){p_end}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
