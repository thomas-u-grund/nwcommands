{smcl}
{* *! version 2.0.0, 1dec2016: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 16 22 2}{...}
{p2col :nwsmall {hline 2}}Generate a small-world network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwsmall} 
{it:{help int:nodes}}
{cmd:,}
{opth k(int)} 
{opth prob(float)} 
[{opt weights(p1, p2,...)}
{opt undirected}
{opth ntimes(int)}
{opt name}({it:{help newnetname}})
{opt replace}
{opt labs}({it:lab1,lab2,...})
{opt xvars}]

{p 8 17 2}
{cmdab: nwsmall} 
{it:{help int:nodes}}
{cmd:,}
{opth k(int)} 
{opt shortcuts(integer)} 
[{opt weights(p1, p2,...)}
{opt undirected}
{opth ntimes(int)}
{opt name}({it:{help newnetname}})
{opt labs}({it:lab1,lab2,...})
{opt xvars}]

{synoptset 21 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{it:{help int:nodes}}}number of nodes{p_end}
{synopt:{opth k(int)}}number of neighbors on ring-lattice on each side{p_end}
{synopt:{opth prob(float)}}probability for a tie to rewire{p_end}
{synopt:{opth shortcuts(int)}}exact number of ties to rewire{p_end}
{synopt:{opt weights(p1, p2,...)}}probabilities p_k for tie weights k{p_end}
{synopt:{opt undirected}}generate an undirected network; default = directed{p_end}
{synopt:{opth ntimes(int)}}number of small-world networks to be generated; default = 1{p_end}
{synopt:{opt name}({it:{help newnetname}})}name of the new network; default = {it:small}{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt labs}({it:lab1,lab2,...})}overwrite node labels (separated by commas){p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opt noreplace}}reserved; has no effect (a network named in {opt name()} is only overwritten with {opt replace}){p_end}


{title:Description}

{pstd}
{cmd:nwsmall} generates a (un-)directed, (un-)weighted small-world network using the original Watts-Strogatz model (see Watts and Strogatz 1998). The algorithm starts
with a ring-lattice where each node has {it:k} neighbors on each side. Next, the ties of the ring-lattice 
are rewired in one of two ways:

{pstd}
1) When option {bf:prob()} is specified, each tie of the ring-lattice has a certain probability to get rewired. A tie is rewired to a node
chosen at random among the nodes that are farther than {it:k} steps away on the ring (so never to the node itself or to a node inside the band of the ring-lattice) and to which the node has no tie
at that moment. Ties of the original ring-lattice are therefore never rewiring targets, not even after a previous rewiring removed them; ties
produced by previous rewirings already exist and are not picked again.

{pstd}
2) When option {bf:shortcuts()} is specified, an exact number of ties of the ring-lattice gets rewired. In this algorithm, only ties 
that had not been in the original ring-lattice are valid rewirings. 

{pstd}
Either option {bf:prob()} or {bf:shortcuts()} needs to be specified.

{pstd}
With option {bf:weights(}{it:p1, p2,...}{bf:)} the command generates a weighted network. Here,
{it:p_k} stands for the probability to sample tie weight {it:k}. The probabilities {it:p1, p2..., pn}
do not necessarily have to sum up to one; they are standardized. For example, the following
produces a small-world network with 20 nodes. Furthermore,
each one of these sampled ties gets assigned a tie weight because of option {bf:weights()}. In this case,
{bf:weights(0.0, 0.3,0.7)} indicates that tie weight 1 should be sampled with probability 0.0, tie weight 2 with
probability 0.3 and tie weight 3 with probability 0.7. 

	{cmd}. nwsmall 20, k(2) prob(.2) weights(0.0, 0.3, 0.7)
{txt}


{title:Network types}

{pstd}
{bf:Directed:} directed by default; {opt undirected} gives an undirected network. {bf:Valued:} {opt weights()} draws tie
values. {bf:Two-mode:} not applicable - the command always creates a one-mode network. {bf:Signed:} not checked. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Above 2,000 nodes the ties are kept in a hash and written as a list, with the same draws as the matrix version (the same seed gives
the same network). {opt weights()} uses the matrix.


{title:Examples}
	
{pstd}
In the first example, each tie on the ring-lattice has a probability to get rewired.

	{cmd:. nwclear}
	{cmd:. nwsmall 20, k(2) prob(.2)}
	{cmd:. nwplot, layout(circle)}

{pstd}
In the second example, there are exactly three shortcuts.

	{cmd:. nwsmall 30, k(2) shortcuts(3) undirected}
	{cmd:. nwplot, layout(circle)}


{title:Stored results}

	{bf:nwsmall} stores the following in {bf:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netlist)}}list of new networks{p_end}


{title:References}

{pstd}
Watts, D. J., Strogatz, S. H. (1998). Collective dynamics of 'small-world' networks. {it:Nature}
393(6684), 440-442.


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

	{help nwpref}, {help nwrandom}, {help nwlattice}, {help nwring}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
