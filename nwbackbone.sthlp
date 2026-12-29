{smcl}
{* *! version 1.0.0  19nov2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##manipulation:[NW-2.5] Manipulation}


{title:Title}

{p2colset 9 22 24 2}{...}
{p2col :nwbackbone {hline 2}}Backbone extraction for valued networks and two-mode projections{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmd:nwbackbone} [{it:{help netname}}] {cmd:,} {opt m:ethod(method)} [{it:options}]

{synoptset 28 tabbed}{...}
{synopthdr}
{synoptline}
{p2coldent:* {opt m:ethod(method)}}one of the {help nwbackbone##methods:methods} below{p_end}
{synopt:{opt al:pha(#)}}significance level of the methods that test ties; default {cmd:0.05}{p_end}
{synopt:{opt mtc(adjustment)}}multiple-testing correction: {cmd:none} (default), {cmd:bonferroni}, {cmd:holm}, {cmd:hochberg}, {cmd:hommel}, {cmd:BH} (= {cmd:fdr}), {cmd:BY}{p_end}
{synopt:{opt thr:eshold(# [#])}}{cmd:global}: keep ties with a value above #; {cmd:salience} and {cmd:doublystochastic}: keep ties with a score above #{p_end}
{synopt:{opt a(#)}}{cmd:method(polya)}: reinforcement of the urn; default {cmd:1}{p_end}
{synopt:{opt top(#)}}{cmd:method(strongest)}: number of strongest ties kept per node; default {cmd:1}{p_end}
{synopt:{opt sc:ores}}{cmd:salience} and {cmd:doublystochastic}: give the kept ties their score instead of 1{p_end}
{synopt:{opt sign:ed}}keep significantly weak ties as well, with the value -1{p_end}
{synopt:{opt keep:values}}give the kept ties their tie values (the counts of the projection) instead of 1{p_end}
{synopt:{opt miss:ingaszero}}also test the dyads without a tie{p_end}
{synopt:{opt p:roject(1|2)}}two-mode network: the mode whose projection is filtered; default {cmd:1}{p_end}
{synopt:{opt tri:als(#)}}{cmd:method(fdsm)}: number of random networks{p_end}
{synopt:{opt seed(#)}}random-number seed ({cmd:method(fdsm)}){p_end}
{synopt:{opt name(newname)}}name of the backbone network; default {cmd:backbone}, or the next free name when that is taken. {opt gen:erate()} is the older spelling and still works; see
{help nwoptions##name:nwoptions}{p_end}
{synopt:{opt replace}}overwrite the network named in {opt name()}, or the default {cmd:backbone}{p_end}
{synopt:{opt silent}}do not show the summary{p_end}
{synoptline}
{p 4 6 2}* {opt method()} is required.{p_end}


{title:Description}

{pstd}
{cmd:nwbackbone} reduces a dense, valued network to its backbone: the ties that are significantly strong
(or, with {opt signed}, significantly weak) against a stated null model, or those that a stated rule about
the structure of the network selects. The result is a new network that is
binary (1 for a kept tie) or, with {opt keepvalues}, keeps the values of the kept ties.

{pstd}
Two kinds of input are handled.

{phang2}{bf:A valued one-mode network} (tie values other than 0 and 1; directed or undirected). The methods
{cmd:disparity}, {cmd:lans}, {cmd:mlf}, {cmd:noisecorrected}, {cmd:polya}, {cmd:gloss} and {cmd:ecm} test every tie
against a null model; {cmd:global}, {cmd:mst}, {cmd:strongest}, {cmd:metric}, {cmd:ultrametric}, {cmd:salience},
{cmd:doublystochastic} and {cmd:hbackbone} keep ties by a rule, without a test.{p_end}
{phang2}{bf:A binary two-mode network}, say persons by events. The weighted projection onto one mode counts the
shared affiliations of every pair of nodes; the methods {cmd:sdsm}, {cmd:fdsm}, {cmd:fixedrow},
{cmd:fixedcol} and {cmd:fixedfill} test each count against a null model of random two-mode networks.
The backbone is a one-mode network of the nodes of the mode chosen with {opt project()}.{p_end}


{marker methods}{...}
{title:Methods}

{pstd}Valued one-mode networks. The tie value is read as the strength of the tie: a larger value is a
stronger, closer tie. Methods that need path lengths take the length of a tie to be 1/value.{p_end}

{synoptset 18}{...}
{synopt:{cmd:global}}Keeps every tie whose value is greater than {opt threshold()}. With two numbers, ties above the larger one are
kept as +1 and ties below the smaller one as -1. No test is made, so {opt alpha()}, {opt mtc()} and {opt signed} do not apply.{p_end}
{synopt:{cmd:disparity}}Disparity filter (Serrano, Boguna and Vespignani 2009). The null model spreads the strength of a node
uniformly at random over its ties; a tie is tested from the point of view of both end nodes (for a directed network, the
sender and the receiver) and the smaller p-value counts.{p_end}
{synopt:{cmd:lans}}Locally adaptive network sparsification (Foti, Hughes and Rockmore 2011): a tie is kept if it ranks high among the
ties of its node (nonparametric; ranks of the shares of the node's strength).{p_end}
{synopt:{cmd:mlf}}Marginal likelihood filter (Dianati 2016): tie values are counts whose total is distributed over the dyads in proportion to the
strengths of the nodes; each tie is tested with a binomial distribution. Needs integer tie values.{p_end}
{synopt:{cmd:noisecorrected}}Noise-corrected filter (Coscia and Neffke 2017): the ratio of a tie value to the value expected from the strengths
of its two nodes is transformed to the range -1 to 1 and divided by its standard deviation, estimated with a Bayesian
step. The p-value is the upper tail of the standard normal distribution at this score, so that {cmd:alpha(.05)}
corresponds to a threshold of 1.645 standard deviations (delta in the paper). For an undirected network the smaller
p-value of the two directions counts. Needs integer tie values. A tie whose sender holds all the tie value of the network,
or whose receiver gets all of it (a directed star, for example), has no score; a note says so and the tie is not kept.{p_end}
{synopt:{cmd:polya}}Polya urn filter (Marcaccioli and Livan 2019): the tie values of a node are compared with an urn that reinforces
the colour drawn by {opt a()}. The number of units on a tie is beta-binomial with n the strength of the node,
alpha = 1/a and beta = (k-1)/a, k being its number of ties. A larger {opt a()} expects more unequal tie values and keeps
fewer ties; {cmd:a(0)} is the binomial with probability 1/k. A tie is tested at both of its nodes (in a directed network
among the outgoing ties of the sender and the incoming ties of the receiver) and the smaller p-value counts. A node with
one tie gives a p-value of 1. Needs integer tie values.{p_end}
{synopt:{cmd:gloss}}GloSS filter (Radicchi, Ramasco and Fortunato 2011): in the null model the network keeps its ties, and their
values are drawn from the distribution of all tie values, given the strengths of the two nodes of the tie. A tie whose
node has only one tie has a p-value of 1. Undirected networks with integer values only.{p_end}
{synopt:{cmd:ecm}}Enhanced configuration model (Gemmetto, Cardillo and Garlaschelli 2017): the maximum-entropy random network with
the observed degree and strength of every node in expectation; the p-value is the probability of a tie with at least the
observed value. The model is fitted by maximum likelihood, so that expected degrees and strengths equal the observed ones
(to a relative difference of 1e-6 or better). Undirected networks with integer values only.{p_end}
{synopt:{cmd:mst}}Maximum spanning tree (one tree in every connected part of the network), so that all connected nodes stay
connected with the largest possible total tie value. Undirected networks only. Among ties of equal value the choice
follows the order of the nodes.{p_end}
{synopt:{cmd:strongest}}Every node keeps its {opt top()} strongest outgoing ties, and all ties equal to the weakest of these. In an
undirected network a tie is kept if either of its two nodes keeps it.{p_end}
{synopt:{cmd:metric}}Metric backbone (Simas, Correia and Rocha 2021): a tie is kept if no path between its two nodes is shorter
than the tie itself, the length of a path being the sum of 1/value over its ties.{p_end}
{synopt:{cmd:ultrametric}}Ultrametric backbone (Simas, Correia and Rocha 2021): the same rule, the length of a path being that of its
longest tie (its weakest link).{p_end}
{synopt:{cmd:salience}}High salience skeleton (Grady, Thiemann and Brockmann 2012): the score of a tie is the share of nodes whose tree of
shortest paths to all other nodes uses the tie. When several shortest paths lead to a node, the ties that enter it
share the credit equally. Ties with a score above {cmd:.5} (or {opt threshold()}) are kept. In an undirected network the
score adds both directions of the tie.{p_end}
{synopt:{cmd:doublystochastic}}Doubly stochastic filter (Slater 2009): rows and columns of the matrix of tie values are rescaled in turn until
all of them sum to 1 (for an undirected network the score is the geometric mean of the two directions). With
{opt threshold()}, ties with a rescaled value above it are kept. Without, ties are added from the largest rescaled value
down until every connected part of the network is connected again. Some patterns of ties (a star, or a directed
network with a node that only sends or only receives) allow no such rescaling; the command then stops with an error.{p_end}
{synopt:{cmd:hbackbone}}h-backbone (Zhang, Stanley and Ye 2018): the h-strength is the largest h such that at least h ties have a value of h
or more. The bridge value of a tie is its betweenness (shortest paths counted in ties, over all ordered pairs of nodes)
divided by the number of nodes, and the h-bridge is the same index of these values. The backbone holds the ties that
reach the h-strength and those that reach the h-bridge; an index of 0 selects no tie.{p_end}

{pstd}Projections of two-mode networks.{p_end}

{synoptset 18}{...}
{synopt:{cmd:sdsm}}Stochastic degree sequence model (Neal 2014; compared with the other models by Neal, Domagalski and Sagan 2021): the probability of a tie of the two-mode network is modelled from
the degrees of
both nodes (the bipartite configuration model, maximum likelihood); the number of shared affiliations of two nodes is then a
Poisson-binomial variable. Its tail is computed with the refined normal approximation of the R package, not exactly.{p_end}
{synopt:{cmd:fdsm}}Fixed degree sequence model (Zweig and Kaufmann 2011; Neal, Domagalski and Sagan 2021): the p-value is the share of random two-mode networks with the
same degrees (Monte Carlo with curveball trades, Strona et al. 2014; the number of networks is {opt trials()}) in which the pair shares at least as many affiliations. Slow for large networks.{p_end}
{synopt:{cmd:fixedrow}}Fixed row model (Neal, Domagalski and Sagan 2021): the row degrees are fixed; the shared affiliations follow a hypergeometric distribution.{p_end}
{synopt:{cmd:fixedcol}}Fixed column model: the column degrees are fixed; refined normal approximation.{p_end}
{synopt:{cmd:fixedfill}}Fixed fill model: only the total number of ties is fixed; exact distribution.{p_end}


{title:Options}

{phang}
{opt alpha(#)}: a tie is kept if its p-value is smaller than {it:#} (after the correction of {opt mtc()}). With {opt signed} a tie is kept as strong, or as weak (-1),
if the p-value of that tail is smaller than {it:#}/2. {opt alpha()} has no effect on the methods
that test nothing.

{phang}
{opt mtc(adjustment)} corrects the p-values for the number of tests made, with the formulas of R's {cmd:p.adjust}. For an
undirected network (and always for a projection) each pair is counted once. Without the option every tie is tested at {opt alpha()}, which
over-states the evidence when thousands of ties are tested.

{phang}
{opt threshold(# [#])} is required for {cmd:method(global)}. {cmd:salience} and {cmd:doublystochastic} take one number:
ties with a score above it are kept.

{phang}
{opt a(#)} (with {cmd:method(polya)}), a number of 0 or more.

{phang}
{opt top(#)} (with {cmd:method(strongest)}) sets how many of its strongest ties each node keeps.

{phang}
{opt scores} (with {cmd:salience} and {cmd:doublystochastic}) stores the score of each kept tie as its value. With
{cmd:threshold(0)} this gives the scores of all ties that have a positive score. It cannot be combined with
{opt keepvalues}.

{phang}
{opt signed} also records the ties that are significantly weaker than the null model expects: the backbone then has the values +1
and -1. It applies to the methods that test ties, except {cmd:polya} and {cmd:gloss}.
With {cmd:ecm} the lower tail is the probability of a value as small as the observed one or smaller. For {cmd:method(global)} give two thresholds instead.

{phang}
{opt keepvalues} gives each kept tie its original value (for a projection: the number of shared affiliations); the
{opt signed} sign is then lost. Without the option kept ties have the value 1 (-1). A kept tie with the value 0 (a dyad without a tie, with {opt missingaszero}) cannot be stored in a network: it is left out, is not counted in {cmd:r(ties)}, and a note says how many there are. The same holds for a score of 0 with {opt scores}.

{phang}
{opt missingaszero} also tests dyads that have no tie (value 0 or, for a projection, no shared affiliation). Dyads without a tie are
otherwise never in the backbone. The number of tests for {opt mtc()} grows accordingly. With {cmd:signed} this
is how significantly weak, absent ties are found. Like {opt signed} and {opt mtc()}, it is not allowed with the methods
that test nothing.

{phang}
{opt project(1|2)} (two-mode networks) chooses the mode whose nodes become the nodes of the backbone; mode 1 is the first level shown by {help nwsummarize}.
The result is a one-mode network with the node names of that mode.

{phang}
{opt trials(#)} sets the number of random networks of {cmd:fdsm}. By default it is chosen as in the R package from {opt alpha()} so that
the test can tell a p-value just below {opt alpha()} from one just above it, which needs about 80,000 networks at {cmd:alpha(0.05)}; with a
multiple-testing correction the default is much larger. For exploratory work set {opt trials()} to a few thousand
(the p-values then have a standard error of up to {cmd:0.5/sqrt(}trials{cmd:)}). {cmd:set seed} or {opt seed()} makes the result reproducible.

{phang}
{opt name(newname)} and {opt replace}: name of the network created; an existing network is only overwritten with {opt replace}.


{title:Remarks}

{pstd}
{bf:What a backbone is.} The ties of a valued network are not all equally informative: a weight can be large only because
both nodes are active. Each method asks, for every tie, whether its weight is larger than a particular random model of the same
network would produce, and keeps the ties for which the answer is yes. The methods differ in the null model (and so in what
counts as a surprise), not in the final step. A tie that is kept is a statement about that null model, not a statement that
other ties do not matter. The rule-based methods answer a different question (which ties hold the network together,
which lie on its shortest paths) and make no statement about chance.

{pstd}
{bf:Checked against R.} The methods {cmd:global}, {cmd:disparity}, {cmd:lans}, {cmd:mlf} and those for
projections, and their names, follow the R package {it:backbone} (Neal; version 3.0.4). For one-mode networks and for {cmd:sdsm}, {cmd:fixedrow}, {cmd:fixedcol} and {cmd:fixedfill} the p-values equal those of
the R package {it:backbone} 3.0.4 (to better than 1e-8 absolute, 1e-6 relative) and the kept ties are identical, with and without the
corrections and with {opt signed}, on the networks of the test suite. A p-value that is exactly equal to {opt alpha()} in exact arithmetic
can fall on either side of it through rounding, in R as well as here. {cmd:fdsm} cannot reproduce R's random numbers; its p-values agree with a 40,000-draw
reference within the Monte Carlo error. Not implemented: the SDSM variant with edge constraints, the extraction from unweighted networks
(sparsification: {cmd:backbone_from_unweighted} in R), and bipartite networks with tie values.

{pstd}
The methods {cmd:noisecorrected}, {cmd:polya}, {cmd:gloss}, {cmd:ecm}, {cmd:mst}, {cmd:strongest}, {cmd:metric},
{cmd:ultrametric}, {cmd:salience}, {cmd:doublystochastic} and {cmd:hbackbone} follow the conventions of the Python
package {it:nx-backbone} 1.0.0. Their results agree with independent computations in R on the networks of the test suite
(for {cmd:mst}: the number of ties and their total value).

{pstd}
{bf:Limits.} The p-values are computed for all pairs of nodes at once and held in memory as {it:n} x {it:n} matrices. Beyond a few thousand nodes of the projected mode
memory runs out first. At 3,000 nodes and 15,000 ties the methods for one-mode networks other than {cmd:ecm} take a few seconds each. {cmd:fdsm} needs one projection per random network and
becomes slow beyond a few hundred nodes at the default number of networks. {cmd:metric}, {cmd:ultrametric} and
{cmd:salience} search the shortest paths from every node, so their running time grows with the number of nodes times
the number of ties. {cmd:doublystochastic} stops with an error if the sums have not reached 1 after 1,000 rescaling steps.

{pstd}
{cmd:polya} is limited to nodes with a total tie value of 10 million. {cmd:mlf} and {cmd:noisecorrected} are limited to networks with a total tie value of at most 1e15. {cmd:gloss} adds up the null distribution once for
every possible degree; it stops with a message when the largest degree, the largest strength and the number of different
tie values are too large (values that share a common divisor are divided by it first). {cmd:ecm} solves a system of twice
as many equations as there are nodes with a tie; on a current computer it takes about 10 seconds with 1,000 such nodes, 1 minute with 2,000 and 4 minutes with 3,000 (about 1 GB of memory), and it is limited to 5,000. For some
networks no parameters reproduce all degrees and strengths (typically small networks in which the degrees alone fix which
ties exist); the command then stops with an error.

{pstd}
{bf:Direction.} A directed network is filtered as directed; an undirected network as undirected (a pair is tested once). The disparity filter of a directed network uses the out-strength of the sender
and the in-strength of the receiver and
keeps the smaller p-value, as in R.

{pstd}
{bf:Input.} All methods for one-mode networks need a valued network with non-negative values; a network with only the values 0 and 1 is refused, as in R. Self-loops are ignored. For a
binary one-mode network see {help nwdichotomize} for the opposite direction (valued to binary at a fixed cutoff).


{title:Examples}

{pstd}Disparity filter of a valued network, with a Holm correction{p_end}
{phang2}{cmd:. nwset, mat((0,9,1,1\9,0,1,2\1,1,0,8\1,2,8,0)) name(w) undirected}{p_end}
{phang2}{cmd:. nwbackbone w, method(disparity) alpha(0.2) mtc(holm) name(wb)}{p_end}

{pstd}Keep the ties of a valued network with a value above 3, with their values{p_end}
{phang2}{cmd:. nwbackbone w, method(global) threshold(3) keepvalues name(wg)}{p_end}

{pstd}Noise-corrected filter{p_end}
{phang2}{cmd:. nwbackbone w, method(noisecorrected) alpha(0.3) name(wn)}{p_end}

{pstd}Maximum spanning tree, and the two strongest ties of every node{p_end}
{phang2}{cmd:. nwbackbone w, method(mst) keepvalues name(wt)}{p_end}
{phang2}{cmd:. nwbackbone w, method(strongest) top(2) name(ws)}{p_end}

{pstd}Metric and ultrametric backbones{p_end}
{phang2}{cmd:. nwbackbone w, method(metric) name(wm)}{p_end}
{phang2}{cmd:. nwbackbone w, method(ultrametric) name(wu)}{p_end}

{pstd}Salience scores of all ties, and the doubly stochastic backbone{p_end}
{phang2}{cmd:. nwbackbone w, method(salience) threshold(0) scores name(wsal)}{p_end}
{phang2}{cmd:. nwbackbone w, method(doublystochastic) name(wd)}{p_end}

{pstd}Polya urn, GloSS and h-backbone{p_end}
{phang2}{cmd:. nwbackbone w, method(polya) a(.5) alpha(0.3) name(wp)}{p_end}
{phang2}{cmd:. nwbackbone w, method(gloss) alpha(0.3) name(wgl)}{p_end}
{phang2}{cmd:. nwbackbone w, method(hbackbone) name(wh)}{p_end}

{pstd}Enhanced configuration model{p_end}
{phang2}{cmd:. nwset, mat((0,5,3,2,0\5,0,4,0,1\3,4,0,6,2\2,0,6,0,3\0,1,2,3,0)) name(v) undirected}{p_end}
{phang2}{cmd:. nwbackbone v, method(ecm) alpha(0.3) name(ve)}{p_end}

{pstd}Load a two-mode network (women by social events){p_end}
{phang2}{cmd:. nwwebuse davis, nwclear}{p_end}

{pstd}Backbone of the projection of a two-mode network (persons by events) onto the persons{p_end}
{phang2}{cmd:. nwbackbone davis, method(sdsm) alpha(0.05) mtc(BH) project(1) name(persons)}{p_end}

{pstd}Fixed degree sequence model with 2,000 random networks{p_end}
{phang2}{cmd:. nwbackbone davis, method(fdsm) trials(2000) seed(1) name(persons_fdsm)}{p_end}


{title:Stored results}

{pstd}
{cmd:nwbackbone} stores the following in {cmd:r()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:r(nodes)}}number of nodes of the backbone network{p_end}
{synopt:{cmd:r(ties_in)}}number of ties tested (pairs for an undirected network){p_end}
{synopt:{cmd:r(ties)}}number of ties in the backbone{p_end}
{synopt:{cmd:r(removed)}}percentage of the ties removed{p_end}
{synopt:{cmd:r(alpha)}}the level{p_end}
{synopt:{cmd:r(weight_kept)}}percentage of the total tie value that the kept ties carry; missing when there are negative values{p_end}
{synopt:{cmd:r(nodes_kept)}}percentage of the nodes with a tie that still have one{p_end}
{synopt:{cmd:r(trials)}}number of random networks ({cmd:fdsm}){p_end}
{synopt:{cmd:r(a)}}the value of {opt a()} ({cmd:polya}){p_end}
{synopt:{cmd:r(h_strength)}, {cmd:r(h_bridge)}}the two h indices ({cmd:hbackbone}){p_end}
{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:r(network)}}name of the input network{p_end}
{synopt:{cmd:r(backbone)}}name of the backbone network{p_end}
{synopt:{cmd:r(method)}, {cmd:r(mtc)}}options as used{p_end}


{title:References}

{phang}
Gemmetto, V., A. Cardillo and D. Garlaschelli. 2017. Irreducible network backbones: unbiased graph filtering via maximum entropy. arXiv:1706.00230.

{phang}
Marcaccioli, R. and G. Livan. 2019. A Polya urn approach to information filtering in complex networks. {it:Nature Communications} 10: 745.

{phang}
Radicchi, F., J. J. Ramasco and S. Fortunato. 2011. Information filtering in complex weighted networks. {it:Physical Review E} 83: 046101.

{phang}
Zhang, R. J., H. E. Stanley and F. Y. Ye. 2018. Extracting h-backbone as a core structure in weighted networks. {it:Scientific Reports} 8: 14356.

{phang}
Coscia, M. and F. Neffke. 2017. Network backboning with noisy data. {it:Proceedings of the IEEE International Conference on Data Engineering}, 425-436.

{phang}
Dianati, N. 2016. Unwinding the hairball graph: pruning algorithms for weighted complex networks. {it:Physical Review E} 93: 012304.

{phang}
Foti, N. J., J. M. Hughes and D. N. Rockmore. 2011. Nonparametric sparsification of complex multiscale networks. {it:PLOS ONE} 6: e16431.

{phang}
Grady, D., C. Thiemann and D. Brockmann. 2012. Robust classification of salient links in complex networks. {it:Nature Communications} 3: 864.

{phang}
Neal, Z. P. 2014. The backbone of bipartite projections: inferring relationships from co-authorship, co-sponsorship, co-attendance and other co-behaviors. {it:Social Networks} 39: 84-97.

{phang}
Neal, Z. P., R. Domagalski and B. Sagan. 2021. Comparing alternatives to the fixed degree sequence model for extracting the backbone of bipartite projections. {it:Scientific Reports} 11: 23929.

{phang}
Neal, Z. P. 2026. backbone: an R package to extract network backbones. {it:PLOS ONE} 21: e0349258.

{phang}
Serrano, M. A., M. Boguna and A. Vespignani. 2009. Extracting the multiscale backbone of complex weighted networks. {it:Proceedings of the National Academy of Sciences} 106: 6483-6488.

{phang}
Simas, T., R. B. Correia and L. M. Rocha. 2021. The distance backbone of complex networks. {it:Journal of Complex Networks} 9: cnab021.

{phang}
Slater, P. B. 2009. A two-stage algorithm for extracting the multiscale backbone of complex weighted networks. {it:Proceedings of the National Academy of Sciences} 106: E66.

{phang}
Strona, G., D. Nappo, F. Boccacci, S. Fattorini and J. San-Miguel-Ayanz. 2014. A fast and unbiased procedure to randomize ecological binary matrices with fixed row and column
totals. {it:Nature Communications} 5: 4114.

{phang}
Zweig, K. A. and M. Kaufmann. 2011. A systematic approach to the one-mode projection of bipartite graphs. {it:Social Network Analysis and Mining} 1: 187-218.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

{psee}
{help nwdichotomize}, {help nwproject}, {help nwrecode}, {help nwkeep}
{p_end}

{hline}
{pstd}{it:nwcommands version 3.64.2, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
