{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwhomophily {hline 2}}Generate a homophily network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwhomophily} 
{it:{help varlist}}
{cmd:,}
{opt homophily}({it:{help float:h1 h2 ...}})
{opth density(float)}
[{opt mode}({it:{help nwexpand##expand_mode:expand_mode}})
{opth nodes(integer)}
{opth name(string)}
{opt replace}
{opt xvars}
{opt undirected}
{opth ntimes(int)}]


{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt homophily}({it:{help float:h1 h2 ...}})}degree of homophily for each variable in {help varlist}{p_end}
{synopt:{opth density(float)}}density of the new network{p_end}
{synopt:{opt mode}({it:{help nwexpand##expand_mode:expand_mode}})}mode used to generate probabilities for ties, one entry per variable; default = {it:same}{p_end}
{synopt:{opth nodes(integer)}}number of nodes; if not specified the number of valid cases of {it:{help varname}} is used{p_end}
{synopt:{opth name(newnetname)}}name of the new random network; default = {it:homophily}{p_end}
{synopt:{opt replace}}overwrite a network of the name given in {opt name()} if it exists; see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opt undirected}}generate an undirected network{p_end}
{synopt:{opth ntimes(int)}}number of networks to be generated, named {it:name}_1, {it:name}_2, ...; default = 1; {bf:r(netlist)} lists them{p_end}


{title:Description}

{pstd}
{cmd:nwhomophily} generates a homophily network - a network where ties between nodes {it:i} and {it:j} are 
more/less likely to exist when the two nodes have the same values on {help varlist}. Basically, this command 
is a convenience wrapper for {help nwdyadprob}. 

{pstd}
Each possible tie in the new network has the probability {it:p_ij} to exist. These proabilities are 
derived from a weight {it:w_ij} and the values defined in {bf:homophily()} and {bf:density()}. 

{pstd}
The weight {it:w_ij} is calculated on the basis of the identity/similarity of nodes {it:i} and {it:j} 
on variables in {help varlist} (see {help nwexpand}). By default, 

{pmore}
{it:w_ij = (varname[i] == varname[j])}, i.e. node {it:i} and node {it:j} have the same 
value on a variable.

{pstd}
Another way to calculate {it:w_ij} would be using {bf: mode(absdistinv)}

{pmore}
{it:w_ij = max(absdist) - abs(var[i] - var[j])} - a bounded inverse-distance transform (closer pairs
score higher), not a literal {it:1/|diff|} reciprocal, deliberately avoiding the numerical blowup a
true reciprocal would cause for near-equal values (see the caveat below)

{pstd}
For more information on how {it:w_ij} is calculated based on {bf:mode()} see {help nwexpand}.

{pstd}
The probability {it:p_ij} is defined as:

{pmore}
{it:p_ij =  (exp(w_ij * homophily) / (sum_allk_alll(exp(w_kl * homophily)))}

{pstd}
The following example generates a variable {it:gender} and creates networks where ties are more likely to
exist between nodes with the same gender.

	{cmd:. nwclear}
	{cmd:. set obs 20}
	{cmd:. gen gender = (_n > 10) + 2}
	{cmd:. gen genderlabel = "Name"}
	{cmd:. label define genderlabel 2 "male" 3 "female"}
	{cmd:. label values gender genderlabel}

{pstd}
So far, we just generated the variable {it:gender}. The next step produces the homophily network based on this 
variable and a positive {bf:homophily()} effect. The size of this effect can be interpreted just like a logistic
regression coefficient for homophilious ties to exist (conditioning on {bf:density()}).

	{cmd:. nwhomophily gender, density(0.05) homophily(5)}
	{cmd:. nwplot, color(gender) layout(circle) title("homophily = 5")}
	{cmd:. graph save g1, replace}
	
{pstd}
Next, we produce a network with a negative homophily parameter (heterophily). In this network, ties are more likely
between nodes of different gender.
	
	{cmd:. nwhomophily gender, density(0.05) homophily(-5)}
	{cmd:. nwplot, color(gender) layout(circle) title("homophily = -5")}
	{cmd:. graph save g2, replace}

{pstd}
Lastly, let us produce a network with no homohily effect at all.
	
	{cmd:. nwhomophily gender, density(0.05) homophily(0)}
	{cmd:. nwplot, color(gender) layout(circle) title("homophily = 0")}
	{cmd:. graph save g3, replace}
	
{pstd}
All three new networks can be displayed in comparison:

	{cmd:. graph combine g1.gph g2.gph g3.gph}

{pstd}
Notice that when {it:nwhomophily} is used together with {it:z} variables in {help varlist}, the option
{bf:homophily()} also needs to have {it:z} entries. The next example also shows how the command works with
non-categorical variables. After generating a categorical variable {it:gender} and a metric variable {it:income},
this would generate a homophily network where ties are less likely to exist between individuals with the same gender
(effect size = -2) and more likely to exist between individuals who have similar (not the same) income (effect size = 0.5).

	{cmd:. generate income = 10 * runiform()}
	{cmd:. nwhomophily gender income, density(0.05) homophily(-2 0.5) mode(same absdistinv)}

{pstd}
{bf:mode(absdistinv)}'s own weight scales with the raw magnitude of the underlying variable (unlike
{bf:mode(same)}'s bounded 0/1 indicator) - a large {it:homophily()} coefficient combined with a
large-magnitude variable (e.g. income in the thousands) can produce weights skewed enough that the
underlying sampler fails; scale the variable (e.g. to a 0-10 range) or use a smaller {it:homophily()}
coefficient for {bf:absdistinv}/{bf:distinv} in that case.


{title:Remarks}

{pstd}
The program needs no additional packages: the weighted sampling of ties is built in (it gives the same sample as the user-written {bf:gsample}, for the same random-number seed). Nothing is downloaded
or installed.


{pstd}
A node without a value of a variable is in no group of that variable: in {opt mode(same)}, its pairs count as "not
the same" (as in {help nwexpand} without {opt keepmissing}).


{title:Network types}

{pstd}
Generates a one-mode network. {bf:Directed:} directed by default, {opt undirected} for undirected. {bf:Valued:} no,
ties are 0/1. {bf:Two-mode:} not applicable. {bf:Signed:} not applicable. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The tie probabilities are an {it:n}-by-{it:n} matrix and the ties are drawn with these weights from all dyads
({help nwdyadprob}), so the time and the memory grow with the square of the number of nodes. Since version 3.61.0 the ties are drawn
from the matrix itself (the same ties for the same seed as before): 5,000 nodes take about 12 seconds instead of 80 (Stata/BE on a Mac).
Above 10,000 nodes the command stops at once with r(484)
(more than 100,000,000 dyads), before any matrix is built. The memory is about 86 bytes per dyad (8.6 GB at 10,000 nodes) and the time grows like
{it:n}^2.2 (about 70 seconds at 10,000 nodes on a Linux PC).


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/like-with-like/":Like with like}:
Do people mostly stay inside their own group?
Then read {browse "https://nwcommands.org/tutorials/15-homophily-mixing/":Tutorial 15: Homophily, Assortativity & Mixing}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwdyadprob}

{hline}
{pstd}{it:nwcommands version 3.64.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
