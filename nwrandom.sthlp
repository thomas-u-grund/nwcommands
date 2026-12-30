{smcl}
{* *! version 2.0.0, 1dec2016: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwrandom {hline 2}}Generate a random network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwrandom} 
{it:{help int:nodes}}
{cmd:,}
[{opt p:rob(#)}
{opt d:ensity(#)}
{opt c:ensus}({help nwdyads:{it:mutual}} [{it:asym} [{it:null}]])
{opt deg:ree}({it:numlist}|{varname})
{opt out:degree}({it:numlist}|{varname}) {opt in:degree}({it:numlist}|{varname})
{opt swaps(#)}
{opt weights(p1, p2,...)}
{opt undirected}
{opt directed}
{opth ntimes(int)}
{opt name}({it:{help newnetname}})
{opt replace}
{opt labs}({it:lab1, lab2, ...})
{opt selfloop}
{opt xvars}]

{pstd}Planted partition and stochastic block models

{p 8 17 2}
{cmdab: nwrandom}
{it:{help int:nodes}}
{cmd:,}
{opt blocks(numlist)}
{c -(}{opt pin(#)} {opt pout(#)} | {opt blockprob(matname)}{c )-}
[{opt undirected}
{opt name}({it:{help newnetname}})
{opt gen:erate(newvarname)}
{opt replace}
{opt labs}({it:lab1, lab2, ...})
{opt xvars}
{opt force}]

{pstd}LFR benchmark networks

{p 8 17 2}
{cmdab: nwrandom}
{it:{help int:nodes}}
{cmd:,}
{opt lfr}
{opt mu(#)}
{opt tau1(#)}
{opt tau2(#)}
{c -(}{opt avgdegree(#)} | {opt mindegree(#)}{c )-}
[{opt maxdegree(#)}
{opt mincommunity(#)}
{opt maxcommunity(#)}
{opt name}({it:{help newnetname}})
{opt gen:erate(newvarname)}
{opt replace}
{opt labs}({it:lab1, lab2, ...})
{opt xvars}]

{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{it:{help int:nodes}}}number of nodes{p_end}
{synopt:{opt p:rob(#)}}probability for a tie{p_end}
{synopt:{opt d:ensity(#)}}exact density of the new network{p_end}
{synopt:{opt c:ensus}({help nwdyads:{it:mutual}} [{it:asym} [{it:null}]])}dyad census of the new network: numbers of mutual and asymmetric dyads (default 0); a third number is ignored{p_end}
{synopt:{opt deg:ree}({it:numlist}|{varname})}degree of every node of a new undirected network: a list of {it:nodes} numbers, or a variable (its first {it:nodes} observations){p_end}
{synopt:{opt out:degree()} {opt in:degree()}}out-degree and in-degree of every node of a new directed network; both are needed{p_end}
{synopt:{opt swaps(#)}}with degrees: the number of attempted tie swaps that randomize the network; default = 10 times the number of ties{p_end}
{synopt:{opt weights(p1, p2,...)}}probabilities p_k for tie weights k{p_end}
{synopt:{opt undirected}}generate an undirected network; default = directed{p_end}
{synopt:{opt directed}}generate a directed network; this is the default, so the option changes nothing (it cannot be combined with {opt undirected}){p_end}
{synopt:{opth ntimes(int)}}number of random networks to be generated; default = 1{p_end}
{synopt:{opt name}({it:{help newnetname}})}name of the new random network; default = {it:random}{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt labs}({it:lab1, lab2, ...})}overwrite node labels{p_end}
{synopt:{opt selfloop}}allow self-loops (a node tied to itself) in the generated network; default = no self-loops{p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opt noreplace}}reserved; has no effect (a network named in {opt name()} is only overwritten with {opt replace}){p_end}


{title:Description}

{pstd}
{cmd:nwrandom} generates a (un-)directed, (un-)weighted Erdos-Renyi network. Each
potential tie in the network has the same probability to exist, which is defined 
by {bf:prob()}. Option {bf:prob()} generates ties based on probabilities, which means that
the exact number of ties can vary. 

{pstd}
Alternatively, the overall density of the network can be specified with 
{bf:density()}. This option always generates the same number of ties
({it:density} times the number of possible ties, rounded down), where each tie has the same probability to exist.

{pstd}
Lastly, one can also generate a random network that has a specific {help nwdyads:dyad census} using {opt census()} (see {help nwdyads}).
An undirected network has no asymmetric dyads, so with
{opt undirected} give the number of mutual dyads only.

{pstd}
A random network with given degrees is drawn with {opt degree()} (undirected) or with {opt outdegree()} and {opt indegree()}
(directed); see {it:Networks with given degrees} below.

{pstd}
Either {bf:prob()}, {bf:density()}, {bf:census()} or the degrees need to be specified.

{pstd}
With option {bf:weights(}{it:p1, p2,...}{bf:)} the command generates a weighted network. Here,
{it:p_k} stands for the probability to sample tie weight {it:k}. The probabilities {it:p1, p2..., pn}
do not necessarily have to sum up to one; they are standardized. For example, the following
produces a random network with 10 nodes, where each tie has the probability 0.5 to exist. Furthermore,
each one of these randomly sampled ties gets assigned a tie weight because of option {bf:weights()}. In this case,
{bf:weights(0.0, 0.3,0.7)} indicates that tie weight 1 should be sampled with probability 0.0, tie weight 2 with
probability 0.3 and tie weight 3 with probability 0.7. 

	{cmd}. nwrandom 10, prob(.5) weights(0.0, 0.3, 0.7)
{txt}
{pstd}
The command can also be used to generate many random networks at the same time. For example, the following command
produces 100 random networks, where ties have the probability 0.1 to exist.

{pmore}
{bf:. nwrandom 50, prob(.1) ntimes(100)}

{pstd}
By default, directed networks are generated, option {bf:undirected} generates undiretced networks instead. 

{pstd}
The command can also be used to generate both complete ({bf:prob(1)}) and empty networks ({bf:prob(0)}). 


{marker blocks}{...}
{title:Planted partition and stochastic block models}

{pstd}
{opt blocks()} puts the nodes into blocks of the given sizes, which must add up to {it:nodes}: the first nodes form block 1, the next block 2, and so on. Every pair of nodes is tied
independently, with a probability that depends on the blocks of the two nodes (Holland, Laskey and Leinhardt 1983). With {opt pin()} and {opt pout()} it is {opt pin()} within a block and
{opt pout()} between blocks (the planted partition model); {opt blockprob()} is a Stata matrix with one row and column per block, the probabilities from the row's block to the column's block
(symmetric for an undirected network). The network is directed unless {opt undirected}, and has no self-loops. {opt generate()} saves each node's block. The default name is {it:sbm}. Ties
are drawn by jumping from one tie to the next, so large sparse networks are quick; more than about 20 million expected ties need {opt force}. To fit a block model to an observed network see the
{cmd:nwsbm} package.

	{cmd:. nwrandom 100, blocks(50 50) pin(.2) pout(.02) undirected generate(block)}
	{cmd:. matrix P = (.3, .05 \ .01, .2)}
	{cmd:. nwrandom 60, blocks(20 40) blockprob(P) name(two)}


{marker lfr}{...}
{title:LFR benchmark networks}

{pstd}
{opt lfr} draws an undirected network with planted communities for testing community detection (Lancichinetti, Fortunato and Radicchi 2008), in which both the degrees and the community sizes
follow power laws: the degrees with exponent {opt tau1()} (above 1) between a minimum and {opt maxdegree()}, the community sizes with exponent {opt tau2()} (1 or more) between
{opt mincommunity()} and {opt maxcommunity()}. {opt mu()} is the mixing parameter, the share of each node's ties that go to nodes outside its community: the smaller, the clearer the
communities. Give {opt avgdegree()}, the wanted average degree (the minimum degree is then chosen to give it), or {opt mindegree()}. The defaults are {opt maxcommunity()} = {it:nodes}/4 (a community
that holds most of the nodes leaves too few outside it for the ties that must leave it), {opt maxdegree()} = the largest degree
whose share inside a community still fits, ({opt maxcommunity()} - 1)/(1 - {opt mu()}) but at most {it:nodes} - 1,
{opt mincommunity()} = half the average degree plus 1 (with {opt mindegree()}: that number plus 1), at least 3. {opt generate()} saves the planted community of each node; the default name is {it:lfr}.

{pstd}
The degrees are drawn first. Community sizes are then drawn until they add up to {it:nodes} and have room for the ties of every node inside its community (when no such draw is found, the closest one
is used); each node gets a community large enough for its ties inside it; ties are then matched at random within every community and between communities, and a pair that
would be repeated is repaired by exchanging ends with another tie. A few ties can still remain unplaced, and a node whose within-community ties exceed what any community allows sends the
excess outside; the output says how many, and it stores {bf:r(dropped)} and {bf:r(capped)}. {bf:r(mixing)} is the realized share of ties between communities: compare it with {opt mu()}. The network
follows the construction of the paper but is not the same random-number stream or the same algorithm as NetworkX {cmd:LFR_benchmark_graph}. The draws use the compiled plugin;
{helpb set seed} makes them reproducible.

	{cmd:. nwrandom 1000, lfr mu(.1) tau1(2.5) tau2(1.5) avgdegree(10) mincommunity(20) maxcommunity(100) generate(community)}


{marker degrees}{...}
{title:Networks with given degrees}

{pstd}
{opt degree()} draws an undirected network in which every node has exactly the degree given, with no self-loop and no
pair of nodes tied twice; {opt outdegree()} and {opt indegree()} do the same for the out-degrees and in-degrees of a
directed network. The degrees are a list of whole numbers, one for each node, or a numeric variable whose first {it:nodes}
observations hold them, for example the degrees of an observed network from {help nwdegree}. Use a variable for long lists.
All networks with these degrees are about equally likely: a network with the degrees is first built (Havel-Hakimi; directed:
Kleitman-Wang) and then randomized by {opt swaps()} random tie swaps, which exchange the partners of two ties (a-b and c-d
become a-d and c-b) whenever that makes no self-loop and no repeated tie, so the degrees never change. This is the method
{cmd:edge.switching.simple} of R's {cmd:igraph::sample_degseq()}. The network is unweighted. A random network with the degrees
of an observed one is the usual baseline for asking whether a pattern (clustering, reciprocity, segregation) goes beyond what
the degrees alone produce; {help nwcug} with {opt condition(degrees)} runs such a test and {help nwpermute} with {opt swap}
rewires a copy of the observed network itself.

{pstd}
Not every list of degrees can be the degrees of a network: their sum must be even (directed: the out-degrees and the
in-degrees must have the same sum), no node can have more than {it:nodes} - 1 ties, and more conditions follow from these
(Erdos and Gallai 1960). {cmd:nwrandom} stops with error 198 when no network has the degrees. For example, three nodes
cannot all have degree 1, and in {cmd:degree(3 3 1 1)} the two nodes of degree 3 would give every other node at least
degree 2. {opt degree()} cannot be combined with {opt prob()}, {opt density()}, {opt census()}, {opt weights()} or
{opt selfloop}. The draws use the native plugin.

	{cmd:. nwrandom 8, degree(3 3 2 2 2 2 1 1)}
	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwdegree glasgow1, generate(od id)}
	{cmd:. nwrandom 50, outdegree(od) indegree(id) name(glasgow_null)}


{title:Network types}

{pstd}
Generates a one-mode network. {bf:Directed:} directed by default, {opt undirected} for undirected; {opt degree()}
draws an undirected, {opt outdegree()} / {opt indegree()} a directed network. {bf:Valued:} {opt weights()} sets the
tie values. {bf:Two-mode:} not applicable. {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
{opt prob()} above 2,000 nodes draws the ties as a list from the same random numbers as the matrix version (the same seed gives
the same network). {opt density()} above 2,000 nodes draws the positions of the ties directly instead of shuffling all {it:n}^2
cells: a different random-number stream (and the same distribution); with 2,000 nodes or fewer the shuffle is used (before version 3.60.0 the limit was 5,000 nodes: the same {opt seed} gives a
different network between 2,001 and 5,000 nodes).
{opt weights()} and {opt census()} work on the matrix.


{title:Examples}
	
	{cmd:. nwclear}
	{cmd:. nwrandom 50, prob(.1)}
	{cmd:. nwrandom 15, density(0.5)}
	{cmd:. nwrandom 20, prob(.3) ntimes(5)}
	{cmd:. nwrandom 10, prob(.2) undirected}
	{cmd:. nwrandom 200, census(100 2000)}
	{cmd:. nwrandom 10, density(.2) weights(0.1, 0.3, 0.6)}
	{cmd:. nwrandom 8, degree(3 3 2 2 2 2 1 1)}


{title:Stored results}

	{bf:nwrandom} stores the following in {bf:r()}:
		  
{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netlist)}}list of new networks{p_end}

{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(blocks)}}number of blocks ({opt blocks()}){p_end}
{synopt:{bf:r(communities)}}number of communities ({opt lfr}){p_end}
{synopt:{bf:r(ties)} {bf:r(mixing)}}number of ties and share of them between communities ({opt lfr}){p_end}
{synopt:{bf:r(dropped)} {bf:r(capped)}}ties that could not be placed and nodes with more ties inside their community than any community allows ({opt lfr}){p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/growing/":How did it grow?}:
Three networks, three growth rules. Which rule made which?
Then read {browse "https://nwcommands.org/tutorials/07-generating-networks/":Tutorial 7: Generating Networks}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwsmall}, {help nwpref}, {help nwlattice}, {help nwring}, {help nwcug}, {help nwpermute}

{hline}
{pstd}{it:nwcommands version 3.65.0, 29 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
