{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_clustering:[NW-2.6.5] Clustering, mixing and balance}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwsegregation {hline 2}}Segregation and homophily indices by group{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsegregation}
[{it:{help netname}}]
{cmd:,}
{opt attr:ibute}({it:{help varname}})
[{opt ind:ex}({it:indices})
{opt gen:erate}({it:newvar})
{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt attr:ibute}({it:varname})}{bf:Required.} Variable that assigns each node to a group; numbers or text{p_end}
{synopt:{opt ind:ex}({it:indices})}any of {bf:freeman}, {bf:gamix}, {bf:orwg}, {bf:smi}, {bf:coleman}; default: all that apply to the network{p_end}
{synopt:{opt gen:erate}({it:newvar})}undirected network: new variable with the spectral segregation index of each node{p_end}
{synopt:{opt replace}}replace an existing variable{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwsegregation} calculates indices of the segregation of a network by a group variable that {help nwmixing}
({it:E-I} index and mixing table) and {help nwassortativity} do not give. The indices are those of the R package
{cmd:netseg}. Nodes with a missing value of the attribute are left out of the groups, and so are their ties; the groups
are the distinct values of the attribute, in order.

{phang}
{bf:freeman} (undirected networks) is Freeman's (1972) segregation index: (expected - observed) / expected number of
ties between nodes of different groups, if the ties were spread at random over all pairs of nodes. It is 0 when the ties
are spread at random, 1 when no tie crosses a group boundary, and negative when ties cross more often than expected.

{phang}
{bf:gamix} is the mixing index of Gupta, Anderson and May (1989) as {cmd:netseg} calculates it: the table of the number of
ties from the group of the row to the group of the column (for an undirected network, of the ties between the groups, each tie
once; for a directed network the upper triangle of the table, as {cmd:netseg} does) is made symmetric, each row is divided by
its sum, and the index is (trace - 1) / (number of groups - 1). It is 1 when all ties are within groups and 0 when a
node's ties are spread over the groups in the same way whatever its group. It is not defined (.) when a group has no
ties at all.

{phang}
{bf:orwg} is the odds ratio of ties within groups: the odds that a pair of nodes of the same group is tied over the odds
for a pair of nodes of different groups. It is 1 without segregation and larger than 1 with it, and not defined (.) when no
tie or every tie is within groups.

{phang}
{bf:smi} (directed network, two groups) is the segregation matrix index of Bojanowski and Corten (2014): for each group,
the density of the ties within the group over the density of the ties from group 1 to group 2, rescaled as
(ratio - 1)/(ratio + 1) to run from -1 to 1. As in {cmd:netseg} the density from group 1 to group 2 is the reference
for both groups. {cmd:r(smi_ratio)} holds the ratios.

{phang}
{bf:coleman} (directed network) is Coleman's (1958) homophily index of each group: (ties within the group - expected) /
(ties sent by the group - expected), where the expected number of ties within the group is the ties it sends times
(group size - 1)/(number of nodes - 1); a group that sends fewer than the expected number of ties within the group
has the index (ties within - expected) / expected. It runs from -1 to 1. It is not defined (.) when it divides by 0.

{phang}
{bf:generate()} (undirected network) saves the spectral segregation index of Echenique and Fryer (2007): for each group,
the subgraph of the nodes of the group is split into connected parts; within a part the ties are weighted by 1 over the
degree of the sending node in the whole network, and the index of a node is the leading eigenvalue of this matrix times the
node's share of the leading eigenvector, scaled to a mean of 1 within the part. A node with no tie to a node of its
group has the index 0; a node with a missing attribute has a missing index.

{pstd}
Ties are present or absent; the values of a valued network are ignored. Missing ties are treated as 0 and their number is
shown. Ties from a node to itself are ignored. The indices {bf:freeman}, {bf:gamix} and {bf:orwg} on a directed network
count the ties by direction, as {cmd:netseg} does.


{title:Network types}

{pstd}
{bf:Directed:} {bf:gamix}, {bf:orwg}, {bf:coleman} and, with two groups, {bf:smi}. {bf:Undirected:} {bf:freeman}, {bf:gamix},
{bf:orwg} and the spectral index. {bf:Valued:} a tie is present or absent. {bf:Signed:} a negative value is a tie.
{bf:Two-mode:} refused with error 6088. {bf:Missing ties:} treated as 0; the output gives their number. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The calculation uses the dense matrix of the network and the matrix of the group memberships (about four {it:n} x {it:n}
matrices). A network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is
refused with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwsegregation} stores in {cmd:r()}:

{synoptset 22 tabbed}{...}
{synopt:{cmd:r(N)}}number of nodes in a group{p_end}
{synopt:{cmd:r(groups)}}number of groups{p_end}
{synopt:{cmd:r(freeman)}, {cmd:r(gamix)}, {cmd:r(orwg)}}the indices, if asked for or applicable; missing if not defined{p_end}
{synopt:{cmd:r(smi)}, {cmd:r(smi_ratio)}}1 x 2 matrices for the two groups{p_end}
{synopt:{cmd:r(coleman)}}1 x {it:G} matrix, one entry for each group{p_end}
{synopt:{cmd:r(size)}}1 x {it:G} matrix of the group sizes{p_end}
{synopt:{cmd:r(levels)}}the values of the attribute, in the order of the groups{p_end}
{synopt:{cmd:r(network)}, {cmd:r(attribute)}}names of the network and the attribute{p_end}
{synopt:{cmd:r(generate)}}name of the new variable{p_end}


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. generate rich = wealth > 40 if !missing(wealth)}
	{cmd:. nwsegregation flomarriage, attribute(rich) generate(ssi)}
	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwsegregation lazega_adv, attribute(office)}
	{cmd:. nwsegregation lazega_adv, attribute(gender) index(smi coleman)}
	{cmd:. matrix list r(coleman)}


{title:References}

{pstd}
Bojanowski, M. and Corten, R. (2014). Measuring segregation in social networks. {it:Social Networks} 39, 14-32.

{pstd}
Coleman, J.S. (1958). Relational analysis: the study of social organization with survey methods. {it:Human Organization}
17, 28-36.

{pstd}
Echenique, F. and Fryer, R.G. (2007). A measure of segregation based on social interactions. {it:Quarterly Journal of Economics} 122(2), 441-485.

{pstd}
Freeman, L.C. (1972). Segregation in social networks. {it:Sociological Methods and Research} 6, 411-429.

{pstd}
Gupta, S., Anderson, R.M. and May, R.M. (1989). Networks of sexual contacts: implications for the pattern of spread of
HIV. {it:AIDS} 3, 807-817.

{pstd}
The numbers follow {cmd:freeman}, {cmd:gamix}, {cmd:orwg}, {cmd:smi}, {cmd:coleman} and {cmd:ssi} of the R package
{cmd:netseg} (Bojanowski, 2019).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwmixing}, {help nwassortativity}, {help nwegocomp}, {help nwclustering}, {help nwcommunity}

{hline}
{pstd}{it:nwcommands version 3.45.0, 5 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
