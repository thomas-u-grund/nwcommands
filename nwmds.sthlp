{smcl}
{* *! version 1.0.0  5dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 16 21 2}{...}
{p2col :nwmds {hline 2}}Classical multidimensional scaling of the matrix of a network{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab:nwmds}
[{it:{help netname}}]
{cmd:,}
{opt gen:erate}({it:{help newvarlist:stub}})
{opt type}({it:similarities}|{it:dissimilarities})
[{opt dim:ensions}({it:#})
{opt replace}
{opt silent}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt gen:erate}({it:stub})}{bf:Required.} Stub of the new variables: {it:stub}1, {it:stub}2, ... hold the coordinates of the nodes{p_end}
{synopt:{opt type}({it:similarities}|{it:dissimilarities})}{bf:Required.} Larger values mean closer ({bf:similarities}) or further apart ({bf:dissimilarities}); {bf:s} and {bf:d} are accepted{p_end}
{synopt:{opt dim:ensions}({it:#})}number of dimensions of the map; default = 2; must be smaller than the number of nodes{p_end}
{synopt:{opt replace}}replace existing {it:stub}# variables{p_end}
{synopt:{opt silent}}suppress the display{p_end}


{title:Description}

{pstd}
{cmd:nwmds} places the nodes of a one-mode network on a map of {opt dimensions()} dimensions so that the distances between
the points reproduce the values of the network's matrix as well as possible. The method is classical (Torgerson) scaling:
the squared dissimilarities are double-centred and the coordinates are the eigenvectors of the largest eigenvalues, scaled by the
square roots of the eigenvalues (as {cmd:cmdscale} of R). The coordinates are stored in the variables {it:stub}1, {it:stub}2, ...
of the data set, row {it:i} for node {it:i}.

{pstd}
The network is read as a matrix of proximities. Typical inputs are a matrix of geodesic distances (for example from
{help nwgeodesic}), of similarities of nodes (from {help nwsimilar} or {help nwdissimilar}) or the ties of a valued network.
Similarities are, for example, ties, correlations or co-membership counts; dissimilarities are distances or geodesic distances.
A binary adjacency matrix read as {opt type(dissimilarities)} puts nodes that are tied far apart, and as
{opt type(similarities)} puts them close; the type has no default for this reason.

{pstd}
The following steps are taken, and reported:

{phang2}1. A matrix that is not symmetric is symmetrized by averaging x(i,j) and x(j,i).{p_end}
{phang2}2. With {opt type(similarities)}, the values become dissimilarities as m - x, where m is the largest off-diagonal value.
The diagonal is not used.{p_end}
{phang2}3. The diagonal of the dissimilarities is 0; negative dissimilarities are set to 0.{p_end}

{pstd}
The sign of a dimension is arbitrary. Here it is chosen so that the node with the coordinate of largest absolute value in the
dimension has a positive coordinate. Dimensions with an eigenvalue that is not positive cannot be computed: if fewer than
{opt dimensions()} eigenvalues are positive, the other variables are not created and a warning is shown.

{pstd}
Only classical scaling is offered. Non-metric (ordinal) scaling is not.


{title:Network types}

{pstd}
{bf:Directed:} symmetrized by averaging, as above. {bf:Valued:} the tie values are the proximities. {bf:Unvalued:} the matrix of 0 and 1.
{bf:Two-mode:} not supported; scale a one-mode network of one mode (for example from {help nw2project}), or use {help nwca}.
{bf:Missing ties:} the command stops (error 416); a missing proximity cannot be scaled. For geodesic distances of a disconnected network
replace the unreachable pairs by a finite value first. {bf:Self-loops:} ignored. See {help nwnetworktypes}.{p_end}


{title:Stored results}

{pstd}
{cmd:nwmds} stores the following in {cmd:r()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(dimensions)}}number of dimensions computed{p_end}
{synopt:{cmd:r(stress)}}stress, sqrt(sum (d - dhat)^2 / sum d^2) over all pairs, with d the dissimilarities and dhat the distances on the map{p_end}
{synopt:{cmd:r(gof1)}}goodness of fit 1: sum of the absolute values of the {opt dimensions()} largest eigenvalues over the sum of the absolute values of all{p_end}
{synopt:{cmd:r(gof2)}}goodness of fit 2: the same with the squares of the positive eigenvalues; missing if fewer than {opt dimensions()} are positive{p_end}
{synopt:{cmd:r(max)}}the largest off-diagonal value used to convert similarities; missing for dissimilarities{p_end}
{synopt:{cmd:r(symmetrized)}}1 if the matrix was symmetrized, else 0{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(eigenvalues)}}1 x n row vector of all eigenvalues of the double-centred matrix, largest first{p_end}
{synopt:{cmd:r(scree)}}the positive eigenvalues and their proportion of the sum of the positive eigenvalues{p_end}
{p2colreset}{...}


{title:Examples}

{pstd}Map of the karate club by geodesic distance{p_end}

	{cmd:. nwwebuse karate, nwclear}
	{cmd:. nwgeodesic karate, name(dist)}
	{cmd:. nwmds dist, generate(_mds) type(dissimilarities)}
	{cmd:. twoway scatter _mds2 _mds1, mlabel(_nwnode) aspectratio(1)}

{pstd}The ties of the network read as similarities, three dimensions{p_end}

	{cmd:. nwmds karate, generate(_mdss) type(similarities) dimensions(3)}


{title:References}

{pstd}
Torgerson, W.S. (1952). Multidimensional scaling: I. Theory and method. {it:Psychometrika} 17, 401-419.

{pstd}
Gower, J.C. (1966). Some distance properties of latent root and vector methods used in multivariate analysis.
{it:Biometrika} 53, 325-338.

{pstd}
Borgatti, S.P., Everett, M.G., Johnson, J.C. and Agneessens, F. (2022). {it:Analyzing Social Networks Using R}. Sage.
(The results were checked against the R package {cmd:xucinet}, which follows this book.)


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwca}, {help nwhierarchy}, {help nwconcor}, {help nwdissimilar}, {help nwsimilar}, {help nwgeodesic}, {help nwspectral}

{hline}
{pstd}{it:nwcommands version 3.54.0, 11 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
