{smcl}
{* *! version 1.0.6  23aug2014 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwdropnodes {hline 2}}Drop nodes from a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwdropnodes}
[{it:{help netname}}],
[
{opt nodes}({it:{help numlist:nodeid1...}} {help nodeid:{it:or} nodelab1...})
{opt keepmat}({it:matamatrix})
{opt attributes}({it:{help varlist}})
{opt name}({it:{help newnetname}})
{opt replace}
{opt netonly}
{opt xvars}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt nodes}({it:{help numlist:nodeid1...}})}{help numlist} of {help nodeid:nodeid's} to be dropped{p_end}
{synopt:{opt nodes}({it:{help nodeid:nodelab1...}})}List of {help nodeid:nodelab's} to be dropped{p_end}
{synopt:{opt keepmat}({it:matamatrix})}Mata {it:nodes} x 1 matrix; 0 = drop, 1 = keep; a matrix of another size is an error{p_end}
{synopt:{opth attributes(varlist)}}Attribute variables that are included in the drop{p_end}
{synopt:{opth name(newnetname)}}Make a new network and keep the original as it was. {opt generate()} is the older spelling of {opt name()} and still works; see {help nwoptions##name:nwoptions}{p_end}
{synopt:{opt replace}}with {opt name()}: overwrite a network of that name if it exists{p_end}
{synopt:{opt netonly}}Only drops the network, but keeps all Stata variables{p_end}
{synopt:{opt xvars}}Generate Stata variables for the network{p_end}

{pstd}
{opt nodes()} and {opt keepmat()} are both technically optional (neither is enforced by {cmd:nwdropnodes}
itself), but omitting both is a no-op - no node is dropped - rather than an error. Dropping every node
of a network (leaving zero) is not supported and errors clearly.

{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
Drops nodes from a network. The nodes that are to be dropped can be either specifified by their {help nodeid} or by their {help nodeid:nodelab}
in option {bf:nodes()}. Alternatively, one can also drop nodes based on a mata matrix. 

{pstd}
By default, the command overwrites the original network. This cannot be undone. Hence, it is recommended to specify option {bf:name()},
which makes a new network instead and keeps the original network as it was. 

{pstd}
Drop the first three nodes of network {it:flomarriage} and save it as network {it:flomarriage_reduced}:

{pmore}
{cmd:. nwwebuse florentine, nwclear}{p_end}
{pmore}
{cmd:. nwdropnodes flomarriage, nodes(1/3) name(flomarriage_reduced)}{p_end}


{pstd}
Drop the nodes "medici" and "pucci":

{pmore}
{cmd:. nwwebuse florentine, nwclear}{p_end}
{pmore}
{cmd:. nwdropnodes flomarriage, nodes(medici pucci)}{p_end}


{pstd}
Alternatively, one can also drop nodes based on a mata matrix. This drops the first node:

{pmore}
{cmd:. nwwebuse florentine, nwclear}{p_end}
{pmore}
{cmd:. mata: k = (0\1\1\1\1\1\1\1\1\1\1\1\1\1\1\1)}{p_end}
{pmore}
{cmd:. nwdropnodes flomarriage, keepmat(k)}{p_end}

{pstd}
Everything this command does can also be achieved with {help nwdrop} using the {bf:if} condition. For example, the following
command also drops the first three nodes:

{pmore}
{cmd:. nwwebuse florentine, nwclear}{p_end}
{pmore}
{cmd:. nwdrop flomarriage if _n <= 3}{p_end}

{pstd}
Note the opposite default polarity between the two interfaces: {help nwdrop} leaves Stata dataset
rows alone unless {bf:clean} is specified, while {cmd:nwdropnodes} rebuilds the Stata dataset by
default unless {bf:netonly} is specified.


{title:Network types}

{pstd}
{bf:Directed:}, {bf:Valued:}, {bf:Signed:} the ties and their values among the remaining nodes are kept.
{bf:Two-mode:} yes - the flag, the modes of the remaining nodes and the level labels are kept; if all nodes of one
mode are dropped the network stays two-mode with an empty level. {bf:Temporal:} the events, times and intervals among the remaining nodes are kept (those of a dropped node are dropped with it). See
{help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
A network held as stored ties stays so: the ties between the remaining nodes are the new network. With 10 ties per node, 20,000 nodes need about 0.3 GB.
The node labels of the remaining network are passed on in Mata.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}
   
   {help nwkeepnodes}, {help nwdrop}, {help nwclear}, {help nwkeep}

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
