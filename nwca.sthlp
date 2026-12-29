{smcl}
{* *! version 1.0.0  5dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 15 20 2}{...}
{p2col :nwca {hline 2}}Correspondence analysis of the matrix of a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab:nwca}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:{help newvarlist:stub}})
[{opt dim:ensions}({it:#})
{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:stub})}{bf:Required.} Stub of the new variables with the coordinates (see below){p_end}
{synopt:{opt dim:ensions}({it:#})}number of dimensions; default = 2; reduced to the rank of the table (the smaller of the number of rows and columns, minus 1) if larger{p_end}
{synopt:{opt replace}}replace existing variables{p_end}
{synopt:{opt silent}}suppress the display{p_end}


{title:Description}

{pstd}
{cmd:nwca} runs a correspondence analysis of the matrix of a network, read as a table of non-negative values (counts, frequencies or
tie values). It puts the rows and the columns of the table on one map: rows with similar profiles lie close together, columns with
similar profiles lie close together, and a row lies near the columns it has most of its values in. The coordinates are principal
coordinates on both margins (the default scaling of UCINET).

{pstd}
On a {bf:two-mode} network the rows are the nodes of the first mode and the columns the nodes of the second mode (people and the
organizations they belong to). Every node receives one coordinate per dimension in the variables {it:stub}1, {it:stub}2, ...:
nodes of the first mode their row coordinates, nodes of the second mode their column coordinates, so that one scatter plot of
{it:stub}2 against {it:stub}1 shows the map of both modes.

{pstd}
On a {bf:one-mode} network the rows are the nodes as senders and the columns the nodes as receivers. The row coordinates are in
{it:stub}1, {it:stub}2, ... and the column coordinates in {it:stub}c1, {it:stub}c2, ... (row {it:i} of the data set is node {it:i}).

{pstd}
The computation follows the usual steps. Missing cells are replaced by the mean of all cells that are not missing. Rows and columns
with a sum of 0 are left out (their variables are missing). With the table {bf:P} (divided by its total), row masses {bf:r} and column masses {bf:c}, the matrix
S = D(r)^(-1/2) (P - r c') D(c)^(-1/2) is decomposed into singular values d(k). The inertia of dimension k is d(k)^2; the total
inertia is the sum over all dimensions, k = 1, ..., rank; the chi-square statistic is N times the total inertia (N is the sum of the
table) with (rows - 1) x (columns - 1) degrees of freedom. Coordinates are D(r)^(-1/2) U d for the rows and D(c)^(-1/2) V d for the
columns. The sign of a dimension is arbitrary; here the row with the coordinate of largest absolute value is positive. If two
singular values are equal, the coordinates of those dimensions are not unique.

{pstd}
The chi-square test is meaningful for a table of counts of independent observations, not for the ties of a network, which are
not independent; read the inertia as a measure of association and the percentages as the share of it that each dimension holds.
The diagonal of a one-mode network (self-loops) is 0 unless the network has self-loops.


{title:Network types}

{pstd}
{bf:Two-mode:} rows are mode 1, columns mode 2. {bf:One-mode:} rows and columns are all nodes; ties go from the row node to the
column node, so a directed network is not symmetrized. {bf:Valued:} the tie values are the cells; {bf:negative values} stop the command
(error 411). {bf:Unvalued:} the cells are 0 and 1. {bf:Missing ties:} replaced by the mean cell, as above; their number is returned.
{bf:Fewer than two rows or two columns with ties:} the command stops. See {help nwnetworktypes}.{p_end}


{title:Stored results}

{pstd}
{cmd:nwca} stores the following in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(inertia)}}total inertia{p_end}
{synopt:{cmd:r(chi2)}, {cmd:r(df)}, {cmd:r(p)}}chi-square statistic, degrees of freedom and p-value of the table{p_end}
{synopt:{cmd:r(N)}}sum of the table (after replacing missing cells){p_end}
{synopt:{cmd:r(rank)}}rank of the table, min(rows, columns) - 1{p_end}
{synopt:{cmd:r(dimensions)}}number of dimensions computed{p_end}
{synopt:{cmd:r(nmissing)}, {cmd:r(fill)}}number of missing cells replaced and the value used{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(singular)}}rank x 4: singular value, inertia, percent of the total inertia, cumulative percent{p_end}
{synopt:{cmd:r(rowcoord)}}row principal coordinates, one row per row of the table that was kept{p_end}
{synopt:{cmd:r(colcoord)}}column principal coordinates{p_end}
{synopt:{cmd:r(rowcontrib)}}contribution of each row to the inertia of each dimension, in percent (the columns sum to 100){p_end}
{synopt:{cmd:r(colcontrib)}}the same for the columns{p_end}
{synopt:{cmd:r(rowkept)}}node numbers of the rows in {cmd:r(rowcoord)}{p_end}
{synopt:{cmd:r(colkept)}}node numbers of the columns in {cmd:r(colcoord)}{p_end}
{p2colreset}{...}


{title:Examples}

{pstd}Map of people and organizations of a two-mode network{p_end}

	{cmd:. nwclear}
	{cmd:. use "https://nwcommands.org/examples/institutions.dta", clear}
	{cmd:. nwset person institution, twomode name(mynet)}
	{cmd:. nwca mynet, generate(_ca)}
	{cmd:. matrix list r(singular)}
	{cmd:. twoway scatter _ca2 _ca1, mlabel(_nwnode) aspectratio(1) yline(0) xline(0)}

{pstd}Senders and receivers of a valued one-mode network, three dimensions{p_end}

	{cmd:. nwwebuse lazega, nwclear}
	{cmd:. nwca lazega_adv, generate(_ca) dimensions(3)}


{title:References}

{pstd}
Greenacre, M. (2017). {it:Correspondence Analysis in Practice}, 3rd edition. Chapman & Hall/CRC.

{pstd}
Borgatti, S.P., Everett, M.G., Johnson, J.C. and Agneessens, F. (2022). {it:Analyzing Social Networks Using R}. Sage.
(The results were checked against the R package {cmd:xucinet}, which follows this book.)


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwmds}, {help nw2project}, {help nw2nested}, {help nwhierarchy}, {help nwconcor}, {help nwplotmatrix}

{hline}
{pstd}{it:nwcommands version 3.65.0, 29 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
