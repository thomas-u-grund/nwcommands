{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_centrality:[NW-2.6.1] Centrality}


{title:Title}

{p2colset 9 17 22 2}{...}
{p2col :nwprestige {hline 2}}Prestige: influence domain and proximity prestige{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwprestige}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:newvar})
[{opt t:ype}({it:type})
{opt resc:ale}
{opt replace}
{opt force}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:newvar})}{bf:Required.} Name of the new variable{p_end}
{synopt:{opt t:ype}({it:type})}{bf:domain}, {bf:proximity} (the default), {bf:lin}, {bf:indrow} or {bf:eigrow}; see below{p_end}
{synopt:{opt resc:ale}}divide the scores by their sum, so that they add up to 1{p_end}
{synopt:{opt replace}}replace an existing variable{p_end}
{synopt:{opt force}}run {bf:type(eigrow)} although the estimated time is above the limit{p_end}
{synopt:{opt silent}}suppress the display of results{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwprestige} calculates measures of the prestige of the nodes of a directed network: how many nodes can reach a
node, and how closely. The in-degree is the {cmd:indegree} prestige of {cmd:sna::prestige} and is given by
{help nwdegree}; the eigenvector prestige is the eigenvector centrality of the reversed ties ({help nwevcent}). This
command adds the other measures of {cmd:sna::prestige}. A node {it:i} reaches node {it:j} if there is a directed path
from {it:i} to {it:j}; the nodes that reach {it:j} are its influence domain. Ties from a node to itself are
ignored, and a tie is present when its value is not 0.

{pstd}
Prestige is the family of measures of the nodes that are reached, where centrality measures what a node reaches, so that {cmd:nwprestige} does not repeat a command that exists. {help nwcloseness}
takes the distances
from the node to the nodes it reaches, over all of them; the proximity prestige takes the distances from the nodes that reach it, and counts the size of that influence domain, which closeness does not
give.
{help nwpagerank} needs a damping factor strictly below 1 (a random jump to any node); {bf:eigrow} is the stationary distribution of the undamped walk and is refused where that
is not unique. {bf:indrow} and {bf:eigrow} divide every row of the matrix by its sum first, which {help nwdegree} and {help nwevcent} do not do.

{synoptset 12 tabbed}{...}
{synopt:{bf:domain}}the size of the influence domain: the number of other nodes that reach the node ({cmd:cmode = "domain"}){p_end}
{synopt:{bf:proximity}}proximity prestige as {cmd:sna::prestige} calculates it ({cmd:cmode = "domain.proximity"}): the
squared size of the influence domain over the sum of the distances from the nodes of the domain to the node times
{it:n} - 1. In {cmd:sna} a node that some other node cannot reach has the score 0; the score is positive only for a node
that all other nodes can reach, and then equals ({it:n} - 1) over the sum of the distances to it{p_end}
{synopt:{bf:lin}}proximity prestige of Lin (1976) as the textbook gives it: the same formula but over the influence
domain only, so that a node reached by some of the nodes has a positive score and a node that nobody reaches has 0{p_end}
{synopt:{bf:indrow}}the in-degree of the row-normalised matrix ({cmd:cmode = "indegree.rownorm"}): every row of the
matrix of tie values is divided by its sum (a row of 0 stays 0), and the columns are added{p_end}
{synopt:{bf:eigrow}}the leading eigenvector of the transposed row-normalised matrix, scaled to unit length and positive
({cmd:cmode = "eigenvector.rownorm"}), the stationary distribution of a random walk along the ties. It is defined when
the eigenvalue 1 is the only eigenvalue of largest modulus; a network with a node without outgoing ties, with several
strong components or with periodic structure is refused with error 459{p_end}

{pstd}
{opt rescale} divides the scores by their sum. {cmd:indrow} and {cmd:eigrow} use the tie values; the other measures
read the network as 0/1. Missing ties are treated as 0 and their number is shown. On an undirected network every tie is
read as a tie in both directions. The type {cmd:rowcolnorm} of {cmd:sna} is not offered: it is the result of a random
annealing procedure and differs from run to run.

{pstd}
With a {help netlist} the command runs once for each network and creates {it:name}_{it:netname},
where {it:name} is the name given in {opt generate()}.
A network named twice is run once. No variable is written when one of the names is already taken (without {opt replace}) or when the command fails for one of the networks.{p_end}


{title:Network types}

{pstd}
{bf:Directed:} the direction of the ties is used. {bf:Undirected:} every tie counts in both directions. {bf:Valued:}
{cmd:indrow} and {cmd:eigrow} use the values, the other types read a tie as present or absent. {bf:Signed:} negative
values are used as they are, which is not the meaning the measures were built for. {bf:Two-mode:} refused with error
6088. {bf:Missing ties:} treated as 0; the output gives their number. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
With {bf:domain}, {bf:proximity} or {bf:lin} the distances come from one breadth-first search from every node over the stored ties
in the plugin, without a matrix of distances (10,000 nodes with 10 ties per node take about 3 seconds). A platform whose plugin lacks this kernel
uses Mata and the dense matrix of the network and its distance matrix (about five {it:n} x {it:n} matrices; about 80 seconds for 10,000 nodes with 5 ties per node). {bf:eigrow} solves a dense
eigenproblem and takes about 25 seconds at 2,000 nodes; above about 5,000 nodes it stops at once with error 484 when the estimated time exceeds the limit of the suite, and option {opt force} runs it
anyway. A
network whose dense matrices would need more memory than the limit of the suite (12 GB, about 19,000 nodes) is refused
with error 484. For all commands at network sizes of 1,000 to 100,000 nodes see the web page
{browse "https://nwcommands.org/nwcommands/size-limits/":How large a network can I analyze?}


{title:Stored results}

{pstd}
{cmd:nwprestige} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{synopt:{cmd:r(N)}}number of nodes{p_end}
{synopt:{cmd:r(network)}}name of the network{p_end}
{synopt:{cmd:r(type)}}the type of prestige{p_end}
{synopt:{cmd:r(generate)}}name of the new variable{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created, and the matrix {bf:r(nodestats)} has one row for each of them with the
columns N, mean, sd, min and max.{p_end}

{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwprestige flobusiness, generate(domain) type(domain)}
	{cmd:. nwwebuse sampson, nwclear}
	{cmd:. nwprestige samplike, generate(prox) type(lin)}
	{cmd:. nwprestige samplike, generate(walk) type(eigrow) rescale}
	{cmd:. list prox walk in 1/5}


{title:References}

{pstd}
Lin, N. (1976). {it:Foundations of Social Research}. New York: McGraw-Hill.

{pstd}
Wasserman, S. and Faust, K. (1994). {it:Social Network Analysis: Methods and Applications}. Cambridge University Press.

{pstd}
The numbers follow {cmd:sna::prestige} in R (Butts, 2008, {it:Journal of Statistical Software} 24(6)); {cmd:lin} follows
the definition of Lin and Wasserman and Faust.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwdegree}, {help nwevcent}, {help nwpagerank}, {help nwhits}, {help nwcloseness}, {help nwsummarize}

{hline}
{pstd}{it:nwcommands version 3.67.1, 2 January 2027} ({help nwversion:check your installed version}){p_end}{* nwversion}
