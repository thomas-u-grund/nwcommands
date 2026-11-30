{smcl}
{* *! version 1.0.6  16may2012 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##concept:[NW-2.1] Concepts}

{title:Title}

{p2colset 9 22 24 2}{...}
{p2col :newnetname {hline 2}}Name of a new network{p_end}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
A {it:newnetname} is the name of a network that does not exist yet. 
A {it:newnetname} is a new {it:{help netname}}, such as 

{p 8 34 2}{cmd:x}{p_end}
{p 8 34 2}{cmd:mynet}{p_end}
{p 8 34 2}{cmd:flobusiness}{p_end}
{p 8 34 2}{cmd:flomarriage}{p_end}
{p 8 34 2}{cmd:friendship}{p_end}
{p 8 34 2}{cmd:friendship_wave2}{p_end}
{p 8 34 2}{cmd:_advice}{p_end}
{p 8 34 2}{cmd:_1994}{p_end}


{marker examples}{...}
{title:Examples}

{phang}{cmd:. nwclear}{p_end}
{phang}{cmd:. nwrandom 10, prob(.2) name(mynet)}{p_end}


{title:See also}

   {help netname}, {help nwoptions} (naming results: {opt name()}, {opt generate()}, {opt replace})

{hline}
{pstd}{it:nwcommands version 3.41.0, 30 November 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
