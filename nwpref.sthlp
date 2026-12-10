{smcl}
{* *! version 1.0.0  11nov2014}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwpref {hline 2}}Generate a preferential-attachment network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwpref} 
{it:{help int:nodes}}
[{cmd:,}
{opth m0(int)} 
{opth m(int)} 
{opth prob(float)} 
{opt weights(p1, p2,...)}
{opt undirected}
{opt name}({it:{help newnetname}})
{opt replace}
{opt labs}({it:lab1, lab2, ...})
{opt xvars}
{opth ntimes(int)}
{opt vars(string)}
{opt stub(string)}]


{synoptset 21 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{it:nodes}}number of nodes{p_end}
{synopt:{opth m0(int)}}number of connected nodes at start; default = 2{p_end}
{synopt:{opth m(int)}}number of connections each new node forms; default = 2{p_end}
{synopt:{opth prob(float)}}probability that new node connects to existing nodes uniformly at random; default = 0{p_end}
{synopt:{opt weights(p1, p2,...)}}probabilities p_k for tie weights k{p_end}
{synopt:{opt undirected}}generate an undirected network; default = directed{p_end}
{synopt:{opt name}({it:{help newnetname}})}name of the new network{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt labs}({it:lab1, lab2, ...})}overwrite node labels{p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opth ntimes(int)}}number of preferential-attachment networks to be generated (named {it:name}_1, {it:name}_2, ...); default = 1{p_end}
{synopt:{opt noreplace}}reserved; has no effect (a network named in {opt name()} is only overwritten with {opt replace}){p_end}
{synopt:{opt vars(string)}}accepted; has no effect{p_end}
{synopt:{opt stub(string)}}accepted; has no effect{p_end}


{title:Description}

{pstd}
{cmd:nwpref} generates a (un-)directed, (un-)weighted preferential-attachment network using the Barabasi-Albert (1999) model. The network 
begins with an initial connected network of {it:m_0} nodes. One new node is added 
to the network at each time {it:t}. The preferential attachment process is stated as follows:

{pstd}
With a probability {it:0 <= prob <= 1}, this new node connects to {it:m <= m_0} nodes
uniformly at random.

{pstd} 
With a probability {it:1 - prob}, this new node connects to {it:m} existing nodes with a 
probability proportional to their current (in-)degree.

{pstd}
With option {bf:weights(}{it:p1, p2,...}{bf:)} the command generates a weighted network. Here,
{it:p_k} stands for the probability to sample tie weight {it:k}. The probabilities {it:p1, p2..., pn}
do not necessarily have to sum up to one; they are standardized. For example, the following
assigns a tie weight to each tie because of option {bf:weights()}. In this case,
{bf:weights(0.0, 0.3,0.7)} indicates that tie weight 1 should be sampled with probability 0.0, tie weight 2 with
probability 0.3 and tie weight 3 with probability 0.7. 

	{cmd}. nwpref 20, prob(1) undirected weights(0.0, 0.3, 0.7)
{txt}


{title:Network types}

{pstd}
Generates a one-mode network. {bf:Directed:} directed by default, {opt undirected} for undirected. {bf:Valued:}
{opt weights()} sets the tie values; attachment always follows degree. {bf:Two-mode:} not applicable. {bf:Signed:} not
checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
Above 2,000 nodes the ties are written as a list, with the same draws as the matrix version up to 10,000 nodes (the same seed gives
the same network); above 10,000 nodes the picks, proportional to the degrees, are uniformly chosen end points of the ties made so
far (a different stream; {cmd:rdiscrete()} takes at most 10,000 probabilities).
{opt weights()} uses the matrix.


{title:Examples}

	{cmd:. nwclear}
	{cmd:. nwpref 20, undirected}
	{cmd:. nwplot, layout(circle)}

	{cmd:. nwpref 20, prob(1) undirected}
	{cmd:. nwplot, layout(circle)}


{title:Stored results}

	{bf:nwpref} stores the following in {bf:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(netlist)}}list of new networks{p_end}


{title:References}

{pstd}
Barabasi, A-L., Albert, R. (1999). Emergence of scaling in random networks. {it:Science} 286(54439),
509-512.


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

	{help nwsmall}, {help nwrandom}, {help nwlattice}, {help nwring}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
