{smcl}
{* *! version 1.0.0  08dec2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_clustering:[NW-2.6.5] Clustering, mixing and balance}

{viewerjumpto "Syntax" "nw2level##syntax"}{...}
{viewerjumpto "Description" "nw2level##description"}{...}
{viewerjumpto "Options" "nw2level##options"}{...}
{viewerjumpto "Indices" "nw2level##indices"}{...}
{viewerjumpto "Examples" "nw2level##examples"}{...}
{viewerjumpto "Stored results" "nw2level##results"}{...}
{viewerjumpto "Network types" "nw2level##types"}{...}
{viewerjumpto "References" "nw2level##references"}{...}


{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:nw2level} {hline 2}}Network-level and level-specific indices of a two-mode network (after R's bipartite::networklevel){p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:nw2level} [{it:netname}] [{cmd:,} {opt ind:ex(list)} {opt high:er(#)} {opt bin:ary} {opt nonorm:alise} {opt ext:inct(random|degree)} {opt rep:s(#)} {opt seed(#)} {opt silent}]

{synoptset 24 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt ind:ex(list)}}the indices to compute, by the keys of the table below, or {cmd:all}; the default is every index of the table except {cmd:meanlinks}{p_end}
{synopt:{opt high:er(#)}}the mode whose nodes form the higher level (the columns of the web), 1 or 2; default {cmd:higher(2)}{p_end}
{synopt:{opt bin:ary}}weight the nodes of a level equally in the level-specific means (R: {cmd:weighted = FALSE}){p_end}
{synopt:{opt nonorm:alise}}raw instead of normalised C score and togetherness (R: {cmd:normalise = FALSE}){p_end}
{synopt:{opt ext:inct(random|degree)}}order of the primary extinctions for {cmd:extslope} and {cmd:robustness}; default {cmd:random}{p_end}
{synopt:{opt rep:s(#)}}number of random extinction sequences averaged; default 100{p_end}
{synopt:{opt seed(#)}}random-number seed for the extinction sequences{p_end}
{synopt:{opt silent}}suppress the output{p_end}
{synoptline}


{marker description}{...}
{title:Description}

{pstd}
{cmd:nw2level} computes, for a two-mode network, the indices that R's {cmd:bipartite::networklevel()} (Dormann, Fruend, Bluethgen and Gruber 2009) reports for a web: connectance, web asymmetry, links
per species, compartments,
nestedness, specialisation and evenness measures, H2', and, separately for the two levels, shared partners, cluster coefficients, niche overlap, togetherness, the C score, the V ratio, extinction
slopes and robustness,
partner diversity and generality. The network is read as a web: mode 1 nodes are the rows and mode 2 nodes the columns of the tie matrix, and the columns are R's "higher level" (HL), the rows its
"lower level" (LL). Use {opt higher(1)}
when the nodes of mode 1 are the higher level. Tie values are the interaction frequencies of the web; ties of value 0 are absent, and a negative value is refused. Empty rows and columns are dropped
first, as
{cmd:networklevel()} does.

{pstd}
The numbers equal those of {cmd:bipartite} 2.24 to 6 digits for every index except the ones listed under {it:Deviations from R}. Related two-mode commands:
{help nw2nested} (NODF and C-score, with the C-score of either mode), {help nw2degree}, {help nw2clustering}, {help nw2motifs} (bipartite motifs), {help nw2project}.

{pstd}
A network made with {cmd:nw2set, mat()} gets the columns of the matrix as mode 1 and the rows as mode 2. To compute for it what R computes for the same matrix as a web (rows = lower level), use
{opt higher(1)}.


{marker options}{...}
{title:Options}

{phang}
{opt index(list)} keys of the indices wanted (see below), separated by spaces; {cmd:index(all)} adds {cmd:meanlinks}. A key such as {cmd:clustcoef} that exists both for the network and for the levels
returns both.

{phang}
{opt higher(#)} chooses which mode is the higher level. The results with the suffix {cmd:_hl} belong to it, those with {cmd:_ll} to the other mode.

{phang}
{opt binary} gives every node of a level the same weight in the level-specific means of the cluster coefficient, partner diversity and generality ({cmd:networklevel(weighted = FALSE)}); the ties
themselves keep their values.

{phang}
{opt nonormalise} reports the mean number of checkerboard units (C score) and the mean togetherness without division by their maximum ({cmd:networklevel(normalise = FALSE)}).

{phang}
{opt extinct()}, {opt reps()} and {opt seed()} control the simulated extinction ({cmd:second.extinct()} of {cmd:bipartite}): the nodes of the higher level go extinct one by one, in random order or the
most connected first (ties
broken at random), and a node of the other level goes extinct when it has lost all its partners. {cmd:extslope} is the exponent {it:a} of the curve
{it:y = 1 - x^a} fitted to the survival of the other level and {cmd:robustness} the area under that curve (Burgos et al. 2007). The default
random sequence is averaged over {opt reps()} runs (R's {cmd:nrep}); two runs of R and of {cmd:nw2level} agree only up to the simulation error.


{marker indices}{...}
{title:Indices}

{pstd}
Keys of {opt index()}, the name in R's {cmd:networklevel()}, and the stored result. Level-specific indices are stored with the suffixes {cmd:_hl} (higher level) and {cmd:_ll} (lower level).

{p2colset 5 18 34 2}{...}
{p2col:{it:key}}{it:R name; remark}{p_end}
{p2line}
{p2col:{cmd:connectance}}connectance{p_end}
{p2col:{cmd:webasym}}web asymmetry; (columns - rows) / (columns + rows){p_end}
{p2col:{cmd:linksper}}links per species{p_end}
{p2col:{cmd:ncompart}}number of compartments{p_end}
{p2col:{cmd:compdiv}}compartment diversity; missing with one compartment{p_end}
{p2col:{cmd:clustcoef}}cluster coefficient of {cmd:bipartite::networklevel()} (network: median over the columns; levels: weighted mean).
It is not the coefficient of {help nwclustering} on a two-mode network (Opsahl 2013, {cmd:tnet::clustering_tm}); the two measures differ{p_end}
{p2col:{cmd:nodf}}NODF, percent (the same number as {help nw2nested}){p_end}
{p2col:{cmd:wnodf}}weighted NODF, percent{p_end}
{p2col:{cmd:specrad}}spectral radius of the full adjacency matrix{p_end}
{p2col:{cmd:isa}}interaction strength asymmetry (Bluethgen's method){p_end}
{p2col:{cmd:sa}}specialisation asymmetry (Bluethgen's method){p_end}
{p2col:{cmd:linkdens}}linkage density, quantitative{p_end}
{p2col:{cmd:wconn}}weighted connectance{p_end}
{p2col:{cmd:fisher}}Fisher alpha (missing when every cell is a singleton){p_end}
{p2col:{cmd:shannon}}Shannon diversity of the interactions{p_end}
{p2col:{cmd:interevenness}}interaction evenness{p_end}
{p2col:{cmd:alatalo}}Alatalo interaction evenness{p_end}
{p2col:{cmd:h2}}H2' (Bluethgen et al. 2006; needs integer tie values for R's integer search; other values use the real-valued form){p_end}
{p2line}
{p2col:{cmd:nspecies}}number of species of the level{p_end}
{p2col:{cmd:meanlinks}}mean number of links (not in R's {cmd:networklevel()} output; weighted mean of the degrees){p_end}
{p2col:{cmd:shared}}mean number of shared partners{p_end}
{p2col:{cmd:wclustcoef}}weighted cluster coefficient (Opsahl 2013, arithmetic-mean weights){p_end}
{p2col:{cmd:nicheoverlap}}niche overlap (Horn-Morisita){p_end}
{p2col:{cmd:togetherness}}togetherness (Stone and Roberts){p_end}
{p2col:{cmd:cscore}}C score, mean over pairs of nodes of the level{p_end}
{p2col:{cmd:vratio}}V ratio{p_end}
{p2col:{cmd:discrepancy}}discrepancy{p_end}
{p2col:{cmd:extslope}}extinction slope{p_end}
{p2col:{cmd:robustness}}robustness{p_end}
{p2col:{cmd:fc}}functional complementarity (total branch length of the average-linkage tree of the Euclidean distances){p_end}
{p2col:{cmd:partnerdiv}}partner diversity{p_end}
{p2col:{cmd:generality}}generality of the higher level ({cmd:_hl}) and vulnerability of the lower level ({cmd:_ll}){p_end}
{p2colreset}{...}

{pstd}
{it:Not computed:} modularity Q ({cmd:computeModules()} is a stochastic search), nestedness temperature, the weighted nestedness WINE and the fitted degree distributions of R.

{pstd}
{it:Deviations from R.} {cmd:fisher}: R solves with {cmd:uniroot()} and is exact to about 1e-4; {cmd:nw2level} solves to machine precision. {cmd:extslope} and {cmd:robustness}: R fits with {cmd:nls()}
(convergence 1e-5) and integrates with
{cmd:integrate()} (tolerance 1e-4); {cmd:nw2level} fits and integrates exactly, so the results of a sequence with no random element
({cmd:extinct(degree)} on a web without tied degrees) agree to about 1e-5, and random sequences agree up to simulation error. {cmd:h2}: R breaks ties
of its integer search at random and returns one of two values on some webs; {cmd:nw2level} takes the first candidate. {cmd:wclustcoef}, {cmd:sa} and {cmd:h2} grow quickly with the number of nodes; use
{opt index()} to leave them out for large networks.


{marker examples}{...}
{title:Examples}

{pstd}Setup: the Southern women (18 women, 14 events); the women are mode 1, the events the higher level{p_end}
{phang2}{cmd:. nwwebuse davis, nwclear}{p_end}

{pstd}All indices{p_end}
{phang2}{cmd:. nw2level davis}{p_end}

{pstd}Some indices{p_end}
{phang2}{cmd:. nw2level davis, index(connectance webasym nodf cscore togetherness)}{p_end}

{pstd}A weighted web as a matrix: rows are plants, columns pollinators; for a network made by {cmd:nw2set, mat()} these are mode 2 and mode 1{p_end}
{phang2}{cmd:. nwclear}{p_end}
{phang2}{cmd:. mata: X = (5,0,2,0 \ 0,3,1,1 \ 4,0,0,6 \ 1,1,0,0)}{p_end}
{phang2}{cmd:. nw2set, mat(X) name(web)}{p_end}
{phang2}{cmd:. nw2level web, higher(1) index(shannon interevenness h2 shared robustness) seed(1)}{p_end}
{phang2}{cmd:. return list}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:nw2level} stores in {cmd:r()}, for every index asked for:

{synoptset 20 tabbed}{...}
{p2col 5 16 20 2: Scalars}{p_end}
{synopt:{cmd:r(}{it:key}{cmd:)}}each network-level index{p_end}
{synopt:{cmd:r(}{it:key}{cmd:_hl)}, {cmd:r(}{it:key}{cmd:_ll)}}each level-specific index{p_end}
{synopt:{cmd:r(n_higher)}, {cmd:r(n_lower)}}number of nodes of the higher and the lower level after the empty ones are dropped{p_end}
{synopt:{cmd:r(higher)}}the mode chosen as higher level{p_end}

{p2col 5 16 20 2: Macros}{p_end}
{synopt:{cmd:r(netname)}}name of the network{p_end}
{p2colreset}{...}


{marker types}{...}
{title:Network types}

{pstd}
{bf:Directed:} not applicable. {bf:Valued:} yes, the tie values are the interaction frequencies; the binary indices read presence only.
{bf:Two-mode:} yes - the command needs a two-mode network and stops on a one-mode one. {bf:Signed:} a negative tie is refused.
See {help nwnetworktypes}.{p_end}


{marker references}{...}
{title:References}

{phang}
Blüthgen, N., F. Menzel, and N. Blüthgen. 2006. Measuring specialization in species interaction networks. {it:BMC Ecology} 6: 9.

{phang}
Burgos, E., H. Ceva, R. P. J. Perazzo, M. Devoto, D. Medan, M. Zimmermann, and A. M. Delbue. 2007. Why nestedness in mutualistic networks? {it:Journal of Theoretical Biology} 249: 307-313.

{phang}
Dormann, C. F., J. Fründ, N. Blüthgen, and B. Gruber. 2009. Indices, graphs and null models: analyzing bipartite ecological networks. {it:The Open Ecology Journal} 2: 7-24.

{phang}
Opsahl, T. 2013. Triadic closure in two-mode networks: redefining the global and local clustering coefficients. {it:Social Networks} 35: 159-167.

{phang}
Stone, L., and A. Roberts. 1990. The checkerboard score and species distributions. {it:Oecologia} 85: 74-79.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

{psee}
{help nw2nested}, {help nw2set}, {help nw2degree}, {help nw2clustering}, {help nw2motifs}, {help nw2project}, {help nwnetworktypes}

{hline}
{pstd}{it:nwcommands version 3.53.1, 10 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
