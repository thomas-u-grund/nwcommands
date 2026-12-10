{smcl}
{* *! version 2.0.0  26aug2016}{...}
{marker topic}
{helpb nwtopical##generator:[NW-2.3] Generators}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwexpand {hline 2}}Expand a variable to a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwexpand} 
{it:{help varname}} [{it:{help if}}]
{cmd:,}
[{opt mode}({it:{help nwexpand##expand_mode:mode}})
{opt network}({it:{help netname}})
{opth nodes(int)}
{opt name}({it:{help newnetname}})
{opt keepm:issing}
{opt xvars}
{opt labs}({it:lab1 lab2 ...})
{opt replace}
{opt force}]

{synoptset 21 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt mode}({it:{help nwexpand##expand_mode:mode}})}mode used to expand variable; default = {it:same}{p_end}
{synopt:{opt network}({it:{help netname}})}apply node labels of {it:netname}{p_end}
{synopt:{opth nodes(int)}}size of the new network: the first {it:#} observations (of those selected by {it:if}); default: all of them{p_end}
{synopt:{opt name}({it:{help newnetname}})}name of the new random network; default = {it:{help nwexpand##expand_mode:mode}_varname}{p_end}
{synopt:{opt keepm:issing}}in {opt mode(same)}, make pairs with a missing value missing ties; see {help nwexpand##missing:Missing values}{p_end}
{synopt:{opt xvars}}generate Stata variables for the network{p_end}
{synopt:{opt labs}({it:lab1 lab2 ...})}overwrite node labels{p_end}
{synopt:{opt replace}}if a network named {it:newnetname} already exists, drop it and use this name anyway (see {help nwset} for the same convention){p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above 12 GB otherwise){p_end}

{synoptset 20 tabbed}{...}
{marker expand_mode}{...}
{p2col:{it:mode}}{p_end}
{p2line}
{p2col:{cmd: same}}{it:same(x_ij) = (varname[i] == varname[j])}{p_end}
{p2col:{cmd: dist}}{it:dist(x_ij) = (varname[i] - varname[j])}{p_end}
{p2col:{cmd: distinv}}{it:invdist(x_ij) = -(varname[i] - varname[j])}{p_end}
{p2col:{cmd: absdist}}{it:dist(x_ij) = (|varname[i] - varname[j]|)}{p_end}
{p2col:{cmd: absdistinv}}{it:invdist(x_ij) = max(absdist) - (|varname[i] - varname[j]|)}{p_end}
{p2col:{cmd: sender}}{it:sender(x_ij) = varname[i]}{p_end}
{p2col:{cmd: receiver}}{it:receiver(x_ij) = varname[j]}{p_end}


{title:Description}

{pstd}
This command generates a new network by expanding an existing variable. When option {bf:nodes()} is unspecified, the 
command generates a network with one node per observation ({help _variables:_N} nodes); with {it:if}, one node per observation that
satisfies the condition, in the order of the data. The data in memory are not changed.
 
{pstd}
The value {it:M_ij} of the adjacency matrix {it:M} of the new network is calculated from the values {help varname}{bf:[i]}, {help varname}{bf:[j]}
and some function {it:expfcn} defined by {it:{help nwexpand##expand_mode:mode}}. By default, {it:mode = same}.

{pstd}
Valid modes are: {bf:same, dist, distinv, absdist, absdistinv, sender, receiver}

{pstd}
The option {bf:network(}{help netname}{bf:)} applies the node labels of {it:netname} when expanding the variable. Often specifying this
option is needed.

{pstd} 
An example demonstrates how this works. First, we generate a small dataset with 6 observations and the new variable {it: gender}. This new variable
takes the value 0 for observations 1-3 and the value 1 for observations 4-6.

	{cmd:. nwclear}
	{cmd:. set obs 6}
	{cmd:. gen gender = (_n > 3)}
	{cmd:. list gender}
     
	   {c TLC}{hline 8}{c TRC}
	   {c |} {res}gender {txt}{c |}
	   {c LT}{hline 8}{c RT}
	1. {c |} {res}     0 {txt}{c |}
	2. {c |} {res}     0 {txt}{c |}
	3. {c |} {res}     0 {txt}{c |}
	4. {c |} {res}     1 {txt}{c |}
	5. {c |} {res}     1 {txt}{c |}
	   {c LT}{hline 8}{c RT}
	6. {c |} {res}     1 {txt}{c |}
	   {c BLC}{hline 8}{c BRC}


{pstd}
Next, we use {it:nwexpand} to generate a new network from this variable. This generate a new network called {it:same_gender}.

	{cmd:. nwexpand gender}	   

	
{pstd}
By looking closer at the adjacency matrix {it:M} of this new network we see how the default {it:exp_fcn = same} generated the entries {it:M_ij} as:

{pmore}
{it:M_ij = (varname[i] == varname[j])}.
	
	{com}. nwsummarize same_gender, matonly

	     1   2   3   4   5   6
	  {c TLC}{hline 25}{c TRC}
	1 {c |}  {res}0                    {txt}  {c |}
	2 {c |}  {res}1   0                {txt}  {c |}
	3 {c |}  {res}1   1   0            {txt}  {c |}
	4 {c |}  {res}0   0   0   0        {txt}  {c |}
	5 {c |}  {res}0   0   0   1   0    {txt}  {c |}
	6 {c |}  {res}0   0   0   1   1   0{txt}  {c |}
          {c BLC}{hline 25}{c BRC}
	
	
{pstd}
Alternatively, let us select another mode to illustrate the difference. This command generates a new network called {it:dist_gender} with 
the following adjacency matrix:

{pmore}
{it:M_ij = (varname[i] - varname[j])}.

	{cmd:. nwexpand gender, mode(dist)}
	{cmd:. nwsummarize dist_gender, matonly}


	     {txt} 1    2    3    4    5    6
	  {c TLC}{hline 31}{c TRC}
	1 {c |}  {res} 0    0    0   -1   -1   -1{txt}  {c |}
	2 {c |}  {res} 0    0    0   -1   -1   -1{txt}  {c |}
	3 {c |}  {res} 0    0    0   -1   -1   -1{txt}  {c |}
	4 {c |}  {res} 1    1    1    0    0    0{txt}  {c |}
	5 {c |}  {res} 1    1    1    0    0    0{txt}  {c |}
	6 {c |}  {res} 1    1    1    0    0    0{txt}  {c |}
          {c BLC}{hline 31}{c BRC}

	
{pstd}
Generally, creating networks like this can be extremely useful for many purposes. For example, one can use it to plot 
the edgecolors of ties differently when two nodes have the same value on some attribute. This example 
loads the {it:gang} network and plots the color of ties in such a way that it shows if two gang members
(who co-offend with each other) were either 1) both in prison before or 2) both not in prison before.

	{cmd:. nwwebuse gang, nwclear}
	{cmd:. nwexpand Prison, network(gang)}
	{cmd:. nwplot gang, edgecolor(same_Prison)}

{pstd}
Notice how here the we need to specify the option {bf:network(gang)}. Otherwise, {bf:nwepxand} does not know that the labels
of the gang network should be applied and it would consequently treat it is a completeley different network.	
	
{pstd}
The next example loads the {it:glasgow} dataset and colors ties differently depending on whether the sender
of a friendship tie did sport at wave1.

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwexpand sport1, mode(sender) network(glasgow1)}
	{cmd:. nwplot glasgow1, edgecolor(sender_sport1)}


{marker missing}{...}
{title:Missing values}

{pstd}
In {opt mode(same)}, a pair in which a value is missing (or an empty string) counts as "not the same": it gets a 0, also
when both values are missing. With option {opt keepmissing}, such a pair is a missing tie instead: it is not known
whether the two are the same. Use it when "unknown" should not count as "different". {help nwqap} and
{help nwcorrelate} with {opt attribute()} do so by themselves, and leave these pairs out. In every other {opt mode()},
a pair that needs a missing value is a missing tie.

{pstd}
A note says for how many nodes the value is missing, and {bf:r(nmissing_nodes)} stores the number. Before you use the
new network as a covariate, check what a command does with missing ties; some need a value for every pair.


{title:Network types}

{pstd}
Builds a new one-mode network from a node attribute. {bf:Directed:} undirected for
{opt mode(same|absdist|absdistinv)}, directed otherwise. {bf:Valued:} {opt mode(same)} gives 0/1 ties; the other modes give valued ties.
{bf:Two-mode:} not applicable. {bf:Signed:} {opt mode(dist)} and {opt mode(distinv)} can give negative values. See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The expanded network is built row by row (one {it:n}-by-{it:n} matrix):
10,000 nodes need about 1.7 GB, 20,000 nodes 6.3 GB (the network itself is dense by nature: 3.2 GB for the matrix).

{pstd}
The result is a network with a tie for every pair of nodes. Above about 27,000 nodes (12 GB) the command stops at once with r(484); expand a part of the nodes ({opt nodes()} or {opt if}), or use
{opt force}.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwcorrelate}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
