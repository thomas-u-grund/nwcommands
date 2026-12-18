{smcl}
{* *! version 1.0.0  16dec2026  Thomas U. Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 20 22 2}{...}
{p2col :nwegomerge {hline 2}}Merge ego networks into one network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmd:nwegomerge} [{it:{help netlist}}] [{cmd:,} {it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt name(newnetname)}}the merged network; default {bf:merged}{p_end}
{synopt:{opt replace}}replace a network of that name{p_end}
{synopt:{opth id(varname)}}variable that says who a node is; default: the node name{p_end}
{synopt:{opth ego(varname)}}variable with the name of the ego of each network: the ego is added and tied to the nodes{p_end}
{synopt:{opth egot:ie(varname)}}with {opt ego()}: tie the ego only to nodes where this variable is not 0{p_end}
{synopt:{opt loose}}ignore capitals, accents and punctuation when comparing names{p_end}
{synopt:{opt keepa:part(regex)}}names that match are never joined, for example {cmd:keepapart("mum|boss")}{p_end}
{synopt:{opt same("a = b" ...)}}treat two spellings as one person{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwegomerge} makes one network from several: nodes with the same identity are one node, and a tie in any of the
networks is a tie in the result (the largest value, if it differs). Without {it:netlist} all networks are merged.
The networks can come from anywhere. They are kept.

{pstd}
The variable {cmd:isego} marks the egos, and {cmd:mentions} counts the networks that name a node (not counting its
own). Positions and other attributes of single networks are not carried over, since they can differ between them.

{pstd}
People with the same name are joined, and one person written in two ways is not. Where names are all that identifies
people, check the result.


{title:Examples}

{phang2}{cmd:. nwegomerge ego1 ego2 ego3}{p_end}
{phang2}{cmd:. nwegomerge, id(person) ego(participant) loose keepapart("mum|dad|boss") replace}{p_end}
{phang2}{cmd:. nwplot merged, label(_nwnode)}{p_end}


{title:See also}

{pstd}
{helpb nwfromego}, {helpb nwstack}, {helpb nwcollapse}

{hline}
{pstd}{it:nwcommands version 3.59.1, 18 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
