{smcl}
{* *! version 1.0.0  21april2014}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwdissimilar {hline 2}}Generate node dissimilarities{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwdissimilar} 
[{it:{help netname}}]
[{cmd:,}
{opt type}({it:{help nwdissimilar##type:type}})
{opt context}({it:{help nwdissimilar##context:context}})
{opt name}({it:{help newnetname}})
{opt replace}
{opt xvars}
{opt labs}({it:lab1 lab2 ...})
{opt vars}({it:{help newvarlist}})
{opt force}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt type}({it:{help nwdissimilar##type:type}})}Type of dissimilarity between two nodes; default = euclidean{p_end}
{synopt:{opt context}({it:{help nwdissimilar##context:context}})}Context definition for dissimilarity calculation; default = both{p_end}
{synopt:{opt name}({it:{help newnetname}})}Name of the new dissimilarity network; default = {it:_dissimilar}{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists (without it, a name in use is an error); see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt xvars}}Generate Stata variables for the network{p_end}
{synopt:{opt labs}({it:lab1 lab2 ...})}overwrite node labels; default = the source network's own labels{p_end}
{synopt:{opt vars}({it:{help newvarlist}})}new variables that are used for the network{p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above about 13,700 nodes otherwise){p_end}

{synoptset 15 tabbed}{...}
{marker type}{...}
{p2col:{it:type}}{p_end}
{p2line}
{p2col:{cmd: euclidean}}Calculate Euclidean distance between the tie vectors of two nodes{p_end}
{p2col:{cmd: manhattan}}Calculate Manhattan distance between the tie vectors of two nodes (the older spelling {bf:manhatten} is still accepted){p_end}
{p2col:{cmd: hamming}}Calculate Hamming distance between the tie vectors of two nodes{p_end}
{p2col:{cmd: jaccard}}Calculate the Jaccard distance (1 minus the Jaccard coefficient) of the tie vectors of two nodes; with {cmd:context(both)} the out- and in-neighbours are pooled{p_end}
{p2col:{cmd: nonmatches}}Calculate percentage of non-matches in tie vectors of two nodes{p_end}

{synoptset 15 tabbed}{...}
{marker context}{...}
{p2col:{it:context}}{p_end}
{p2line}
{p2col:{cmd: both}}Calculate dissimilarity between nodes based on both in- and outgoing ties{p_end}
{p2col:{cmd: incoming}}Calculate dissimilarity between nodes based on incoming ties only{p_end}
{p2col:{cmd: outgoing}}Calculate dissimilarity between nodes based on outgoing ties only{p_end}


{title:Description}

{pstd}
This command calculates the dissimilarities between all nodes {it:i} and {it:j} and saves the result in a new network. The dissimilarity between two nodes reflects how dissimilar these nodes
are regarding the ties they have to other nodes (tie vectors). 

{pstd}
By default, the dissimilarity is calculated based on both incoming and outgoing ties ({bf:context(both)}). With {bf:context(incoming)} the dissimilarity
between two nodes {it:i} and {it:j} is calculated only based on the ties they receive (columns). Option {bf:context(outgoing)} only considers outgoing ties (rows) when calculating the dissimilarity
between nodes. Practially, option {bf:context(both)} stacks the vector of outgoing and incoming ties.


{pstd}
{bf:Euclidean distance:}

{pstd}
The Euclidean distance between two tie vectors is equal to the square root of the sum of the squared differences between them.  That is, the
strength of actor A's tie to C is subtracted from the strength of actor B's tie to C, and the difference is squared.  This is then repeated across
all the other actors (D, E, F, etc.), and summed.  The square root of the sum is then taken.

{pmore}
{it:D_ij = sqrt(sum((i_outvec :- j_outvec):^2) + sum((i_invec :- j_invec):^2))}


{pstd}
{bf:Manhattan distance:}

{pstd}
This distance is simply the sum of the absolute difference between the actor's ties to each alter, summed across the alters.

{pmore}
{it:D_ij = sum(abs(i_outvec :- j_outvec)) + sum(abs(i_invec :- j_invec))}


{pstd}
{bf:Hamming distance:}

{pstd}
The Hamming distance is the number of entries in the tie vector for one actor that would need to be changed in order to make it identical
to the tie vector of the other actor.  These differences could be either adding or dropping a tie, so the Hamming distance treats joint
absence as similarity.

{pmore}
{it:D_ij = sum(i_outvec :!= j_outvec) + sum(i_invec :!= j_invec)}


{pstd}
{bf:Jaccard distance:}

{pstd}
The Jaccard distance is simply: 1 - Jaccard index. The Jaccard index of two tie vectors A and B is the the number of ties that exist in both A and B divided by 
the total number of ties that exist either in A or in B. When the tie profiles of nodes {it:i} and {it:j} are exactly the same the Jaccard index equals 1. 

{pmore}
{it:D_ij = 1 - sum(A :!= 0 and B :!= 0) / sum(A :!= 0 or B :!= 0)}


{pstd}
{bf:Nonmatches distance:}

{pstd}
Simply gives the percentage of dyads (tie or non-tie) that nodes {it:i} and {it:j} have in NOT common with the same alters. Notice that {it:i} and {it:j} are excluded from
from these alters.

{pmore}
{it:D_ij = 1 - (sum(i_outvec :== j_outvec) + sum(i_invec :== j_invec)) / 2 * (n - 1)}


{title:Network types}

{pstd}
{bf:Directed:} {opt context()} restricts the comparison to incoming or outgoing ties. {bf:Valued:} {bf:euclidean} and
{bf:manhattan} use the tie values, {bf:hamming}, {bf:jaccard} and {bf:nonmatches} only their presence. {bf:Two-mode:}
yes - a node is compared with the nodes of its own mode over the other mode; pairs across modes are missing.
{bf:Signed:} negative values enter like any value. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
When the native plugin of your platform has this kernel, the cells are formed from the stored ties and not from
dense matrix products. The results are those of the Mata code
(differences below 1e-13). A network with missing tie values, and a platform whose plugin lacks this kernel, use the Mata code.

{pstd}
The result is a dense {it:n}-by-{it:n} valued network. About 8 matrices of that size are held at once (10,000 nodes: 6.3 GB). Above about 13,700 nodes the command stops at once with r(484) and a
message with the memory needed (25.6 GB at 20,000
nodes); option {opt force} runs it anyway. The node labels of the new network are the labels of the source network at any size.


{title:Examples}

{cmd:. nwwebuse florentine, nwclear}
{cmd:. nwdissimilar flomarriage}

{cmd:. nwdissimilar flomarriage, type(hamming) context(outgoing)}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwsimilar}, {help nwcorrelate}, {help nwhierarchy}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
