{smcl}
{* *! version 1.0.0  16dec2026  Thomas U. Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.1] Import/Export}


{title:Title}

{p2colset 5 17 19 2}{...}
{p2col:{cmd:nwedit} {hline 2}}Change a network in a window{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmd:nwedit} {it:{help netname}} [{cmd:,} {it:options}]

{title:Description}

{pstd}
{cmd:nwedit} opens a network in the drawing window of {helpb nwdraw}: add or delete people and ties, change
attributes, and send it back to Stata. It is shown as {helpb nwplot} draws it, and takes {cmd:color()}, {cmd:symbol()},
{cmd:size()}, {cmd:layout()} and {cmd:label()} as there. The look is only shown; it is not written into your data.
All options are those of {helpb nwdraw}.

{pstd}
To change how a graph {it:looks}, use {cmd:nwplot ..., interactive}.

{title:Examples}

{phang2}{cmd:. webnwuse florentine, nwclear}{p_end}
{phang2}{cmd:. nwedit flomarriage}{p_end}
{phang2}{cmd:. nwedit flomarriage, color(wealth) size(priorates) name(mine)}{p_end}

{hline}
{pstd}{it:nwcommands version 3.64.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
