{smcl}
{* *! version 1.0.6  16may2012 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##concept:[NW-2.1] Concepts}


{title:Title}

{p2colset 9 22 24 2}{...}
{p2col :netname {hline 2}}Name of an existing network{p_end}
{p2colreset}{...}


{title:Description}

{pstd}
A {it:netname} is one network name, such as 

{p 8 34 2}{cmd:x}{p_end}
{p 8 34 2}{cmd:mynet}{p_end}
{p 8 34 2}{cmd:flobusiness}{p_end}
{p 8 34 2}{cmd:flomarriage}{p_end}
{p 8 34 2}{cmd:friendship}{p_end}
{p 8 34 2}{cmd:friendship_wave2}{p_end}
{p 8 34 2}{cmd:_advice}{p_end}
{p 8 34 2}{cmd:_1994}{p_end}

{pstd}
Network names may be 1 to 32 characters long and must start with 
{cmd:a}-{cmd:z}, {cmd:A}-{cmd:Z}, or {cmd:_}, and the remaining 
characters may be 
{cmd:a}-{cmd:z}, {cmd:A}-{cmd:Z}, {cmd:_}, or {cmd:0}-{cmd:9}. A name that breaks these rules (for example one
of 33 characters) is refused with error 198 by every command that creates or renames a network.

{pstd}
When we use the term netname, we usually mean an existing netname -- a
network that already exists in Stata, i.e. it has been setted by {it: {help nwset}}, loaded or created by a network generator (see {help nwtopical##generator:[NW-1.2] Generators}). The alternative
would be a
{it:{help newnetname}}.

{pstd} 
When referring to an existing netname, we can abbreviate. We can use a {it: {help netlist}} notation, which is similar to the {it:{help varlist}} notation, but 
it must identify one network:

{pin}
{cmd:flob*} might uniquely identify {cmd:flobusiness}

{pin}
{cmd:friend*2} might uniquely identify
{cmd:friendship_wave2}.

{pstd}
In the netlist notation, 
{cmd:*} means that zero or more characters go here. Netnames are often specified inside options and then usually the netlist notation is allowed.

{pstd}
A list of all currently available networks is returned by {it: {help nwset}}. 

{pstd}
For most network commands a netname is optional. When no netname is explicitly specified the most current network is used. To find out which network is the current network and 
to change the current network use {it: {help nwcurrent}}.
 Furthermore, {it: {help nwload}} also changes the current network. 


{pstd}
On how commands name their results ({opt name()}, {opt generate()}, {opt replace}) and on loading data, see {help nwoptions}.


{marker examples}{...}
{title:Examples}

{phang}{cmd:. nwwebuse florentine, nwclear}{p_end}
{phang}{cmd:. nwset}{p_end}
{phang}{cmd:. nwdegree flobusiness, generate(deg)}{p_end}
{phang}{cmd:. nwcomponents *marriage, generate(comp)}{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.

{hline}
{pstd}{it:nwcommands version 3.53.2, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
