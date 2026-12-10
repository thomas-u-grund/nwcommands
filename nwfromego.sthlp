{smcl}
{* *! version 1.0.0  5dec2026  author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##import:[NW-2.2] Import/Export}


{title:Title}

{p2colset 9 20 25 2}{...}
{p2col :nwfromego {hline 2}}Network of egocentric survey data: ego, alter and alter-alter tables{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmdab:nwfromego}
{it:{help varname:egoid}} {it:{help varname:alterid}}
[{cmd:,}
{opt aa:ties(source)}
{opt aaf:rom(varname)}
{opt aat:o(varname)}
{opt aav:alue(varname)}
{opt ego:s(source)}
{opt inc:ludeego}
{opt egot:ie(#)}
{opt dir:ected}
{opth name(newnetname)}
{opt nwc:lear}]

{pstd}
The data in memory are the {bf:alters}: one row for each person named by a respondent, with the id of the respondent
({it:egoid}) and the id of the alter ({it:alterid}, unique within the ego), and the variables that describe the alters.
{it:source} is the name of a frame or a file of Stata data.

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt aa:ties(source)}}the alter-alter ties, one row for each tie: the ego id (a variable with the name {it:egoid}) and the ids of the two alters{p_end}
{synopt:{opt aaf:rom(varname)}, {opt aat:o(varname)}}{bf:Required} with {opt aaties()}: the variables of the alter-alter data that hold the ids of the two alters of a tie (values of
{it:alterid}){p_end}
{synopt:{opt aav:alue(varname)}}variable of the alter-alter data with the value of the tie; default: every tie has the value 1{p_end}
{synopt:{opt ego:s(source)}}the data of the egos, one row for each ego, with a variable {it:egoid}; needs {opt includeego}{p_end}
{synopt:{opt inc:ludeego}}add a node for each ego, tied to each of its alters{p_end}
{synopt:{opt egot:ie(#)}}value of the tie between an ego and each of its alters; default 1; needs {opt includeego}{p_end}
{synopt:{opt dir:ected}}the ties are directed: an alter-alter tie goes from {opt aafrom()} to {opt aato()}, and an ego sends a tie to each of its alters; default: undirected{p_end}
{synopt:{opth name(newnetname)}}name of the new network; default {bf:egonet}{p_end}
{synopt:{opt nwc:lear}}drop the networks that exist; without it the command stops if a network exists{p_end}
{synoptline}
{p2colreset}{...}


{title:Description}

{pstd}
{cmd:nwfromego} turns the tables of an egocentric survey (the layout of the R package {cmd:egor}) into one network. A
survey that asks each respondent (ego) to name alters, to describe them and to say which of them know each other has
three tables: the egos, the alters and the alter-alter ties. The command makes one network from them. The network is
the disjoint union of the networks of all egos: a node for each alter and, with {opt includeego}, for each ego; the
ties of an ego network are only between nodes of that ego.

{pstd}
The data in memory are replaced by one row for each node: the ego nodes first within each ego (with {opt includeego}),
then the alters in the order of {it:alterid}. The rows keep the variables of the alters; with {opt egos()} the rows of
the egos have the variables of the ego data. A variable of the same name in both is one variable: an ego and an alter
are both persons, so {cmd:sex} is the sex of the person of the node. Keep a copy of the data if you need them
as they were. Variable {cmd:_isego} is 1 on the rows of the egos and 0 on the others (with {opt includeego}).

{pstd}
The node names are {cmd:ego}{it:id} for an ego and {cmd:e}{it:id}{cmd:_a}{it:alterid} for an alter, with characters that
are not letters, digits, {bf:_} or {bf:.} replaced by {bf:_}. Names that are the same after the replacement (the ids
{cmd:a b} and {cmd:a_b}) get {cmd:_1}, {cmd:_2}, ... added in the order of the rows.

{pstd}
An ego without alters is a node without ties (with {opt egos()} the egos of the ego data are all in the network). An
alter-alter tie that is given twice, or in both directions in an undirected network, is one tie; if the values differ,
the value of the last row counts. A tie of an alter with itself is left out. A tie without a value, and a tie with the value 0, is left out.
It is an error if an alter id occurs twice within an ego, if an id is missing, if an alter-alter tie names an alter that
the ego does not have, or if an alter belongs to an ego that is not in the ego data.


{title:The statistics of the egos}

{pstd}
With {opt includeego} each ego is tied to all of its alters, so the commands for the nodes of a network give the
statistics of the ego networks of the survey on the rows of the egos ({cmd:if _isego == 1}). The statistics of the egor
package, and the commands that give them with the same numbers:

{p2colset 9 38 40 2}{...}
{p2col :{bf:egor}}{bf:nwcommands}{p_end}
{p2col :{cmd:ego_density()}}{help nwego}: {opt densvar()} (density of the ties between the alters); {opt sizevar()} is the number of alters{p_end}
{p2col :{cmd:composition()}}{help nwegocomp}: {opt attribute()} {opt type(categorical)}, the numbers {it:generate}{cmd:_f}{it:#} and the shares {it:generate}{cmd:_p}{it:#}{p_end}
{p2col :{cmd:comp_ei()}}{help nwegosim}: {opt attribute()} {opt type(categorical)}, the variable {it:generate}{cmd:_ei}{p_end}
{p2col :{cmd:alts_diversity_count()}}the number of the categories with {it:generate}{cmd:_f}{it:#} above 0 ({help nwegocomp}){p_end}
{p2col :{cmd:alts_diversity_entropy()}}from the shares {it:generate}{cmd:_p}{it:#} of {help nwegocomp}{p_end}
{p2col :{cmd:ego_constraint()}}{help nwburt}: {cmd:_constraint}{p_end}
{p2colreset}{...}

{pstd}
The Blau index and the IQV of the composition are {it:generate}{cmd:_blau} and {it:generate}{cmd:_iqv} of
{help nwegocomp}. The other commands of the ego family are {help nwegotie}, {help nwegorecip} and {help nwaltergen}.
The alters of the egos have statistics too, but they are not ego-network statistics: use the rows of the egos.

{pstd}
The numbers agree with {cmd:egor} to 1e-8 or better, with these differences. {help nwegocomp} leaves the alters with a
missing value of the attribute out of the shares, {cmd:egor} counts them as a category of their own. {help nwburt} gives 0
for an ego without alters and {cmd:egor} a missing value. {help nwego} gives a missing density for an ego with fewer
than two alters, {cmd:egor} gives {cmd:NaN}.


{title:Size}

{pstd}
The network is stored without a matrix of all pairs and is made in seconds, for example 33,000 nodes (3,000 egos with 10
alters each) in a second; {help nwego}, {help nwdegree} and {help nwburt} work on it. {help nwegocomp}, {help nwegosim} and
the other commands that need the matrix of all pairs refuse such a large network. Make the network of a part of
the egos at a time (keep the alters of the egos of the part, {cmd:keep if}) and stack the results.


{title:Stored results}

{pstd}
{cmd:nwfromego} stores in {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(nodes)}}number of nodes{p_end}
{synopt:{cmd:r(egos)}}number of egos{p_end}
{synopt:{cmd:r(alters)}}number of alters{p_end}
{synopt:{cmd:r(aaties)}}number of ties between alters{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(network)}}name of the new network{p_end}
{p2colreset}{...}


{title:Examples}

{pstd}
Three tables made here: two egos with three and two alters, and the ties between the alters.

	{cmd:. clear}
	{cmd:. input egoid alterid str6 job}
	{cmd:.   1 1 "nurse"}
	{cmd:.   1 2 "nurse"}
	{cmd:.   1 3 "driver"}
	{cmd:.   2 1 "driver"}
	{cmd:.   2 2 "nurse"}
	{cmd:. end}
	{cmd:. frame create aa}
	{cmd:. frame aa: input egoid a b}
	{cmd:.   1 1 2}
	{cmd:.   1 2 3}
	{cmd:.   2 1 2}
	{cmd:. end}
	{cmd:. frame create egos}
	{cmd:. frame egos: input egoid sex}
	{cmd:.   1 1}
	{cmd:.   2 0}
	{cmd:. end}

{pstd}
One network of the three tables, with a node for each ego; then the size and the density of the ego networks and the
composition of the alters by their job:

	{cmd:. nwfromego egoid alterid, aaties(aa) aafrom(a) aato(b) egos(egos) includeego nwclear}
	{cmd:. nwego, sizevar(size) densvar(dens) silent}
	{cmd:. nwegocomp, attribute(job) generate(jc) type(categorical)}
	{cmd:. list egoid size dens jc_f1 jc_f2 if _isego == 1}


{title:References}

{pstd}
Krenz, T., Krivitsky, P., Vacca, R., Bojanowski, M. and Herz, A. (2025). {it:egor: Import and Analyse Ego-Centered Network Data}. R package version 1.25.10. https://CRAN.R-project.org/package=egor.
The layout of the tables and the statistics follow this package; the numbers above were checked against it.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwfromedge}, {help nwego}, {help nwegocomp}, {help nwegosim}, {help nwegotie}, {help nwegorecip}, {help nwaltergen}, {help nwburt}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
