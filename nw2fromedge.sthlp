{smcl}
{* *! version 4jul2016 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.2] Import/Export}


{title:Title}

{p2colset 9 19 22 2}{...}
{p2col :nw2fromedge {hline 2}}Import two-mode network data from an edge list{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nw2fromedge} 
{it:{help varname:level1}}
{it:{help varname:level2}}
[{it:{help varname:tievalue}}]
[{it:{help if}}]
[{cmd:,}
{opt name}({it:{help newnetname}})
{opt xvars}
{opt replace}
{it:{help nwfromedge:nwfromedge_options}}
]

{synoptset 21 tabbed}{...}
{synopt:{opt name}({it:{help newnetname}})}name of the new network{p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opt replace}}if a network named in {opt name()} exists, replace it; without {opt replace} the command stops{p_end}
{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nw2fromedge} imports a two-mode network from a dataset in edgelist format. It is very similar to {help nwfromedge}. 

{pstd}
The two id variables must name different nodes. When both are numeric and their ranges overlap, the ids in {it:level2} are
shifted by the largest id in {it:level1}; when both are string variables and share a value, the prefixes {bf:m1_} and
{bf:m2_} are added to the ids of {it:level1} and {it:level2}. Both changes apply to the node names of the network only;
the id variables themselves are not changed.

{pstd} 
A two-mode network consists of two sets of units (e. g. people and events) and relations connect the two sets, e. g. participation
of people in social events. Some examples are: 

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
A corresponding graph is called bipartite graph – lines
connect only vertices from one to vertices from another set –
inside sets there are no connections.


{marker edgelist}{...}
{pstd}
An edgelist is a set of two (or three in the case of a valued network) variables representing
relations. Nodes are identified by entries in the cells.  For example, the data

	{com}. use "https://nwcommands.org/examples/institutions.dta", clear
	{com}. list _all
	{txt}
		{c TLC}{hline 10}{c -}{hline 11}{c -}{hline 7}{c TRC}
		{c |} {res}  person   institu~n   years {txt}{c |}
		{c LT}{hline 10}{c -}{hline 11}{c -}{hline 7}{c RT}
	     1. {c |} {res}  Thomas      Oxford       5 {txt}{c |}
	     2. {c |} {res}   Peter      Oxford       7 {txt}{c |}
	     3. {c |} {res}     Tim      Oxford       4 {txt}{c |}
	     4. {c |} {res}   Peter         LiU       1 {txt}{c |}
	     5. {c |} {res}     Tim         LiU       1 {txt}{c |}
		{c LT}{hline 10}{c -}{hline 11}{c -}{hline 7}{c RT}
	     6. {c |} {res}  Thomas         LiU       1 {txt}{c |}
	     7. {c |} {res}Mathilde        UdeM       5 {txt}{c |}
	     8. {c |} {res}  Thomas        UdeM       1 {txt}{c |}
	     9. {c |} {res} Michael         ETH       3 {txt}{c |}
	    10. {c |} {res} Michael   Groningen       5 {txt}{c |}
		{c LT}{hline 10}{c -}{hline 11}{c -}{hline 7}{c RT}
	    11. {c |} {res}  Thomas         ETH       1 {txt}{c |}
		{c BLC}{hline 10}{c -}{hline 11}{c -}{hline 7}{c BRC}

{pstd}
stores information about the affiliation of individual researchers.  

{pstd}
The following command declares such data as two-mode network data:

	{cmd:. nw2fromedge person institution, name(mynet)}
					
{pstd}
Besides setting the network, this also creates a new variable {it:_nwmode}, which has the value 1 for persons (Peter, Tim,
Thomas, Michael, Mathilde) and value 2 for institutions (LiU, UdeM, Oxford, ETH, Groningen).

{pstd}
{help nwplot} has no bipartite-specific logic of its own, so nodes are {bf:not} colored by mode
automatically; pass the {it:_nwmode} variable this command creates to {opt color()} (or
{opt symbol()}) explicitly to tell the two node sets apart at a glance:

	{cmd:. nwplot mynet, color(_nwmode)}


{marker project_stat}{...}
{marker project_level}{...}


{title:One-mode projection}

{pstd}
Sometimes one wants to collapse a two-mode network to a one-mode network (see {help nw2project}). This is called a one-mode projection. Such a projection is a simplification of the network to nodes
of one level only. For example, in our example one can either collapse to the level of persons or to the level of institutions. The level to which one wants to collapse is
specified in option {bf:project()}. 

{pstd}
For example, this loads the data above as a one-mode projection on level 1 (persons):

	{cmd: nw2project mynet, project(1) name(myproject1)}

{pstd}
This generates a network {it:myproject1} with five unique actors (Peter, Tim, Thomas, Michael and Mathilde). By default, a one-mode projection
on one level generates ties between nodes (on this level) when they have at least one network neighbor on the 
other level in common. In our case, projecting to the level of persons creates ties between persons when they share
at least one institution. By default, such a one-mode projection is a valued network, where the
tie values indicate how many institutions individuals share. To illustrate this, 
let us consider the relationship between Peter and Thomas. In this example, they share
two institutions: Oxford and LiU.

{pmore}
Thomas - LiU

{pmore}
Peter  - LiU

{pmore}
Thomas - Oxford

{pmore}
Peter  - Oxford

{pstd}
A one-mode projection to the level of persons generates a tie between Thomas and Peter with value 2, because
they share two institutions. A one-mode projection to the level of institutions would generate a tie
with value 2 between the institutions Oxford and LiU, because they share two persons (Peter and Thomas).

{pstd}
When ties in the original network are valued there are several ways how the value of projected ties is generated. Option {opt stat()} can
be one of the following: {bf:min, max, minmax, sum, mean}. To illustrate what each one of them calculates tie values for
the projection, let us consider the relationship between Peter and Thomas. They share two institutions: Oxford and LiU.

{pmore}
Thomas - LiU    - 1 year

{pmore}
Peter  - LiU    - 1 year

{pmore}
Thomas - Oxford - 5 years

{pmore}
Peter  - Oxford - 7 years

{pstd}
The option {bf:stat(min)} takes the overall minimum from all these ties and generates the projection:

{pmore}
Peter - Thomas  - 1 year

{pstd}
The option {bf:stat(max)} takes the overall maximum from all these ties and generates the projection:

{pmore}
Peter - Thomas  - 7 years

{pstd}
The option {bf:stat(sum)} takes the sum over all these ties and generates the projection:

{pmore}
Peter - Thomas  - 14 years

{pstd}
The option {bf:stat(mean)} takes the mean over all these ties and generates the projection:

{pmore}
Peter - Thomas  - 3.5 years

{pstd}
The option {bf:stat(minmax)} takes for each institution Peter and Thomas share the minimum (Oxford = 5, LiU = 1) and 
and takes the maximum out of these scores as tie value. Substantially, this corresponds to the 
longest time that Peter and Thomas were at the same institution. This is the default option. 

{pmore}
Peter - Thomas  - 5 years


{title:Network types}

{pstd}
{bf:Directed:} not applicable (two-mode ties are undirected). {bf:Valued:} tie values from an optional third column.
{bf:Two-mode:} yes - builds the two-mode network from two columns of ids, whose names become the level labels; a row
with value 0 declares a node without a tie. {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Above 20,000 nodes in both modes together the command stops at once with r(484).
A network of 20,000 nodes (13,333 + 6,667) needs about 3.4 GB.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/clubs/":Shared clubs}:
Two students never met but share three clubs. Are they connected?
Then read {browse "https://nwcommands.org/tutorials/16-two-mode-networks/":Tutorial 16: Two-Mode Networks}.{p_end}

{* try-it-first: end}{...}

{title:Also see}
	
{p 4 4 2}{help nwfromedge} (whose own {opt twomode} option is an exact alias for this command), {help nw2project} ({help nwproject}), {help nw2set}{p_end}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
