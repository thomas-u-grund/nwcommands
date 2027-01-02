{smcl}
{* *! version 2.0.0  21aug2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_positions:[NW-2.6.4] Positions, roles and similarity}


{title:Title}

{p2colset 9 18 22 2}{...}
{p2col :nwhierarchy {hline 2}}Hierarchical clustering of nodes (role/position analysis){p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwhierarchy}
[{it:{help netname}}]
{cmd:,}
[{opt context}({it:{help nwdissimilar##context:context}})
{opt type}({it:{help nwdissimilar##type:type}})
{opt linkage}({it:{help cluster linkage:linkage}})
{opth groups(int)}
{opth equiv:gen(newvarname)}
{opt replace}]

{p 8 17 2}
{cmdab: nwhierarchy}
{cmd:,}
{opt dismat(matname)}
[{opt linkage}({it:{help cluster linkage:linkage}}) {opth groups(int)} {opth equiv:gen(newvarname)} {opt replace}]

{p 8 17 2}
{cmdab: nwhierarchy}
{cmd:,}
{opth disnet(netname)}
[{opt linkage}({it:{help cluster linkage:linkage}}) {opth groups(int)} {opth equiv:gen(newvarname)} {opt replace}]

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt type}({it:{help nwdissimilar##type:type}})}Type of dissimilarity between two nodes; default = euclidean{p_end}
{synopt:{opt context}({it:{help nwdissimilar##context:context}})}Context definition for dissimilarity calculation; default = both{p_end}
{synopt:{opt linkage}({it:{help cluster linkage:linkage}})}Clustering linkage method (e.g. {cmd:singlelinkage}, {cmd:averagelinkage}, {cmd:completelinkage}); default = {cmd:singlelinkage}{p_end}
{synopt:{opth groups(int)}}Cut the resulting dendrogram into this many role/position equivalence classes, generated as an ordinary Stata variable{p_end}
{synopt:{opth equiv:gen(newvarname)}}Name of the variable {opth groups(int)}
generates. {bf:Required whenever {opth groups(int)} is specified} - give exactly one of {opt generate()} or {opt equivgen()}
(they are the same option; alias {opt generate()} matches {help nwcommunity} / {help nwspectral}'s own naming in this same group), not both. Has no effect, and is not required, without
{opth groups(int)}{p_end}
{synopt:{opt replace}}Replace an existing {opth equiv:gen(newvarname)} variable{p_end}
{synopt:{opt force}}Cluster a network with more than 6,000 nodes (without {opt dismat()}){p_end}
{synopt:{it:clustermat_options}}Any other option (e.g. {opt add} or {opt clear}) is passed on to {help clustermat}; {opt add} is used when neither {opt add} nor {opt clear} is given{p_end}

{synoptset 15 tabbed}{...}
{marker type}{...}
{p2col:{it:type}}{p_end}
{p2line}
{p2col:{cmd: euclidean}}Calculate Euclidean distance between the tie vectors of two nodes{p_end}
{p2col:{cmd: manhattan}}Calculate Manhattan distance between the tie vectors of two nodes{p_end}
{p2col:{cmd: hamming}}Calculate Hamming distance between the tie vectors of two nodes{p_end}
{p2col:{cmd: jaccard}}Calculate Jaccard distance between the tie vectors of two nodes{p_end}
{p2col:{cmd: nonmatches}}Calculate percentage of non-matches in tie vectors of two nodes{p_end}

{synoptset 15 tabbed}{...}
{marker context}{...}
{p2col:{it:context}}{p_end}
{p2line}
{p2col:{cmd: both}}Calculate dissimilarity between nodes based on both in- and outgoing ties{p_end}
{p2col:{cmd: incoming}}Calculate dissimilarity between nodes based on incoming ties only{p_end}
{p2col:{cmd: outgoing}}Calculate dissimilarity between nodes based on outgoing ties only{p_end}


{title:Description}

{pstd}
{cmd:nwhierarchy} performs hierarchical clustering of a network's nodes based on their pairwise
structural dissimilarity (by default, computed the same way {help nwdissimilar} computes it - see
that command's own {opt type()}/{opt context()} options, which {cmd:nwhierarchy} passes straight
through) and returns a Stata {help cluster:cluster analysis} object built via {help clustermat}. The default linkage is {bf:single} ({cmd:singlelinkage}); single linkage tends to chain nodes into one
large cluster, so consider {opt linkage(averagelinkage)} or {opt linkage(completelinkage)}.

{pstd}
{opt dismat()}, {opt disnet()}, and {opt type()}/{opt context()} are three alternative ways to supply
the pairwise dissimilarity {cmd:nwhierarchy} clusters on, not independent options - the single
{cmd:syntax} statement accepts all of them together with no validation, so if more than one is given,
only one is actually used: {opt dismat()} wins if specified at all; otherwise {opt disnet()} wins if
specified; otherwise {opt type()}/{opt context()} (computed via {help nwdissimilar}) is used. The
others are silently ignored, not combined or warned about - specify only one.

{pstd}
This is the clustering step of a three-stage {bf:role/position analysis} workflow: {help nwdissimilar}
(or {help nwsimilar}, inverted) computes how structurally similar every pair of nodes is; {cmd:nwhierarchy}
builds a dendrogram from those distances; and {opth groups(int)} (below) cuts that dendrogram into a
fixed number of role/position equivalence classes, generated as an ordinary per-node Stata variable -
directly analogous to {help nwcomponents}' own single component-id-variable output, except the
partition here is by structural role rather than by connectivity.

{pstd}
{opth groups(int)}, when specified, additionally cuts the dendrogram into exactly that many groups
(via Stata's own {cmd:cluster generate ..., groups()}) and stores the result in {opth equiv:gen(newvarname)}
(or its {opt generate()} alias - one of the two is then required) - one call in place of first working out {cmd:clustermat}'s own auto-generated
cluster-object name (never itself returned in {cmd:r()}, so it cannot otherwise be recovered
programmatically) and then calling {cmd:cluster generate} by hand. Without {opth groups(int)}, {cmd:nwhierarchy}
creates only the cluster object itself (usable with {help cluster} and
{help clustermat}'s own full postestimation suite, e.g. {help nwdendrogram} or {cmd:cluster dendrogram}
directly), and no {it:_role}-style variable is generated.


{title:Network types}

{pstd}
As for {help nwdissimilar} with {opt context()} / {opt type()}; a matrix from {opt dismat()} or {opt disnet()} is used
as given (not checked to be a dissimilarity matrix). {bf:Two-mode:} not supported (error 6088; use {help nwproject}
first). See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The hierarchical clustering is Stata's {cmd:clustermat} on the dense dissimilarity matrix. The time grows quickly with the number of nodes. Above 2,000 nodes the command prints a note; above 6,000
nodes it stops with r(484)
unless {opt force} is given (Stata keeps the dissimilarity matrix as a Stata matrix, at most 11,000 rows in Stata/BE).
{help nwdendrogram} of such a clustering adds the time of the plot.


{title:Examples}

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwhierarchy flomarriage}
	{cmd:. cluster dendrogram _clus_1}

{pstd}
The full role/position workflow, cutting directly to a usable per-node role variable:

	{cmd:. nwwebuse florentine, nwclear}
	{cmd:. nwhierarchy flomarriage, groups(3) generate(_role)}
	{cmd:. tab _role}
	{cmd:. nwdendrogram _nwhierarchy_role, label(_nwnode)}

{pstd}
Using a specific dissimilarity type/context, and a custom variable name:

	{cmd:. nwhierarchy flomarriage, type(hamming) context(outgoing) groups(3) equivgen(role3)}


{title:Stored results}

{pstd}
{cmd:nwhierarchy} is {cmd:rclass}. The following are only set when {opth groups(int)} is specified:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:r(groups)}}number of role/position groups requested{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:r(rolevar)}}name of the generated role/position variable{p_end}


{pstd}
{bf:r(varnames)} (macro) lists the variables the call created.{p_end}

{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/who-could-replace/":Who could replace whom?}:
Find two people with the same position, even if they have never met.
Then read {browse "https://nwcommands.org/tutorials/14-positions-equivalence/":Tutorial 14: Positions & Equivalence}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

	{help nwdissimilar}, {help nwsimilar}, {help nwcomponents}, {help cluster}, {help clustermat},
	{help nwdendrogram}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
