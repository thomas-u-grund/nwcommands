{smcl}
{* *! version 1.0.0  21april2015}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwsimilar {hline 2}}Generate node similarities{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsimilar} 
[{it:{help netname}}]
[{cmd:,}
{opt type}({it:{help nwsimilar##type:type}})
{opt context}({it:{help nwsimilar##context:context}})
{opt name}({it:{help newnetname}})
{opt replace}
{opt xvars}
{opt force}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt type}({it:{help nwsimilar##type:type}})}Type of similarity between two nodes; default = pearson{p_end}
{synopt:{opt context}({it:{help nwsimilar##context:context}})}Context definition for similarity calculation; default = both (alias: {opt mode()}, kept for backward compatibility - {help nwdissimilar},
this command's own sibling, uses {opt context()} for the identical concept){p_end}
{synopt:{opt name}({it:{help newnetname}})}Name of the new similarity network; default = {it:_similar}{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists (without it, a name in use is an error); see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt xvars}}Generate Stata variables for the network{p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above about 12,900 nodes otherwise){p_end}

{synoptset 15 tabbed}{...}
{marker type}{...}
{p2col:{it:type}}{p_end}
{p2line}
{p2col:{cmd: pearson}}Calculate Pearson correlation for tie vectors of two nodes{p_end}
{p2col:{cmd: hamming}}Calculate the Hamming similarity (number of identical entries) of the tie vectors of two nodes{p_end}
{p2col:{cmd: jaccard}}Calculate the Jaccard coefficient of the tie vectors of two nodes (shared neighbours divided by the neighbours of either node; with {cmd:context(both)} the out- and in-neighbours
are pooled){p_end}
{p2col:{cmd: matches}}Calculate percentage of matches in tie vectors of two nodes{p_end}
{p2col:{cmd: crossproduct}}Calculate the cross-product of the tie vectors of two nodes, the sum over all other nodes k of w_ik*w_jk (the number of common contacts in a binary network){p_end}

{synoptset 15 tabbed}{...}
{marker context}{...}
{p2col:{it:context}}{p_end}
{p2line}
{p2col:{cmd: both}}Calculate similarity between nodes based on both in- and outgoing ties{p_end}
{p2col:{cmd: incoming}}Calculate similarity between nodes based on incoming ties only{p_end}
{p2col:{cmd: outgoing}}Calculate similarity between nodes based on outgoing ties only{p_end}


{title:Description}

{pstd}
This command calculates the similarities between all nodes {it:i} and {it:j} and saves the result in a new network. The similarity between two nodes reflects how similar these nodes
are regarding the ties they have to other nodes (tie vectors). 

{pstd}
By default, the similarity is calculated based on both incoming and outgoing ties ({bf:context(both)}). With {bf:context(incoming)} the similarity
between two nodes {it:i} and {it:j} is calculated only based on the ties they receive (columns). Option {bf:context(outgoing)} only considers outgoing ties (rows) when calculating the similarity
between nodes. Practially, option {bf:context(both)} stacks the vector of outgoing and incoming ties.


{pstd}
{bf:Pearson similarity:}

{pstd}
This measure calculates the Pearson correlation coefficient for two tie vectors of nodes {it:i} and {it:j}. See {help nwcorrelate##nodes:here for more information} on this (see also
{help nwcorrelate}. 


{pstd}
{bf:Hamming similarity:}

{pstd}
The Hamming similarity is the number of entries in the tie vectors of nodes {it:i} and {it:j} that are identical. Notice that the Hamming similarity treats joint
absence as similarity as well.

{pmore}
{it:D_ij = sum(i_outvec :== j_outvec) + sum(i_invec :== j_invec)}


{pstd}
{bf:Jaccard similarity:}

{pstd}
The Jaccard similarity (or Jaccard index) of two tie vectors A and B is the the number of ties that exist in both A and B divided by 
the total number of ties that exist either in A or in B. When the tie profiles of nodes {it:i} and {it:j} are exactly the same the Jaccard index equals 1. In contrast to the
Hamming similarity, the Jaccard similarity does not consider non-ties. 

{pmore}
{it:D_ij = sum(A :!= 0 and B :!= 0) / sum(A :!= 0 or B :!= 0)}


{pstd}
{bf:Matches similarity:}

{pstd}
Simply gives the percentage of dyads (tie or non-tie) that nodes {it:i} and {it:j} have in common with the same alters. Notice that {it:i} and {it:j} are excluded from
from these alters.

{pmore}
{it:D_ij = (sum(i_outvec :== j_outvec) + sum(i_invec :== j_invec)) / (2 * (n - 2))}, the sums over the alters other than {it:i} and {it:j}


{pstd}
{bf:Cross-product similarity:}

{pstd}
Calculates the cross-product of the tie vectors of nodes {it:i} and {it:j}

{pmore}
{it:D_ij = (sum(i_outvec :* j_outvec) + sum(i_invec :* j_invec))}

{pstd}
For {opt pearson}, a pair of nodes in which the tie vector of one node, without the two cells of the pair, is constant (for
example a node whose only tie is to the other node) has no correlation: the cell is missing, as in R's {cmd:cor()}.

{pstd}
The similarity network has a non-missing diagonal (a node is maximally similar to itself) and the node labels of
its source network, so it can be compared with the source network node for node.


{title:Network types}

{pstd}
{bf:Directed:} {opt context()} restricts the comparison to incoming or outgoing ties. {bf:Valued:} {opt pearson} and
{opt crossproduct} use the tie values; {opt hamming}, {opt jaccard} and {opt matches} use only the presence of ties.
{bf:Two-mode:} yes - a node is compared with the nodes of its own mode over the other mode; pairs from different modes
are missing. {bf:Signed:} negative values are not treated specially. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{opt type(pearson)} is refused above 7,000 nodes (it forms about 25 dense matrices); the other types are limited by the
memory check only.

{pstd}
When the native plugin of your platform has this kernel, the cells are formed from the stored ties and not from
dense matrix products. The results are those of the Mata code
(differences below 1e-13). A network with missing tie values, and a platform whose plugin lacks this kernel, use the Mata code.

{pstd}
The result is a dense {it:n}-by-{it:n} valued network. 5,000 nodes need about 1.9 GB, 10,000 nodes about 7 GB. About 9 matrices of that size are held at once: above
about 12,900 nodes the command stops at once with r(484) and a message with the memory needed (28.8 GB at 20,000 nodes); option
{opt force} runs it anyway. The node labels of the new network are the labels of the source network at any size.


{title:Examples}

{cmd:. nwwebuse florentine, nwclear}
{cmd:. nwsimilar flomarriage}

{cmd:. nwsimilar flomarriage, type(hamming) context(outgoing)}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/who-could-replace/":Who could replace whom?}:
Find two people with the same position, even if they have never met.
Then read {browse "https://nwcommands.org/tutorials/14-positions-equivalence/":Tutorial 14: Positions & Equivalence}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwdissimilar}, {help nwcorrelate}, {help nwhierarchy}, {help nwregular}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
