{smcl}
{* *! version 1.0.0  3sept2014}{...}
{marker topic}
{helpb nwtopical##analysis_statmodels:[NW-2.6.7] Statistical tests}


{title:Title}

{p2colset 9 15 22 2}{...}
{p2col :nwqap  {hline 2}}Multivariate QAP regression{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmdab: nwqap} 
{it:{help netname:depnet}}
[{it:{help nwqap##independentvariables:indepvars}}]
[{cmd:,}
{opt perm:utations(#)}
{opt mode}({it:{help nwexpand##expand_mode:mode}})
{opt type(regcmd)}
{opt typeoptions(regoptions)}
{opt detail}
{opt save}({it:{help filename}})
{opth predict(newnetname)}
{opt replace}
{opt plot}
{opt name(string)}
{opt gsaving(filename)}
{opt export(filename[, options])}
{it:twoway_options}
{opt qapspp}
{opt force}]



{synoptset 30 tabbed}{...}
{synopthdr}
{synoptline}
{synopt:{opt perm:utations(#)}}number of QAP permutations; default = 500{p_end}
{synopt:{opt mode}({it:{help nwexpand##expand_mode:mode}})}modes for expanding variables to networks{p_end}
{synopt:{opt type}({it:{help nwqap##regcmd:regcmd}})}regression command to be used for dyad dataset; default = {it:logit}{p_end}
{synopt:{opt typeoptions(regoptions)}}options to be passed on to the regression command; the model must keep its constant{p_end}
{synopt:{opt detail}}display details of regression results and the permutation progress lines{p_end}
{synopt:{opt save}({it:{help filename}})}save coefficients from permutations in file{p_end}
{synopt:{opth predict(newnetname)}}store the fitted dyad-level values (from {bf:type()}'s own default prediction, e.g. Pr(y=1) for {bf:logit}/{bf:probit}, the fitted mean for {bf:regress}) as a new
valued network{p_end}
{synopt:{opt replace}}with {opt predict()}: overwrite a network of that name if it exists; see {help nwoptions##replace:nwoptions}{p_end}
{synopt:{opt plot}}Draw one histogram panel per coefficient (including the constant), each with a dashed reference line at the observed coefficient against its own {opt permutations()} null draws -
the same comparison R's {bf:sna::plot.qaptest()} draws, generalized to every coefficient in the regression{p_end}
{synopt:{opt name(string)}}Name for the combined graph created by {opt plot}; default = {bf:qap}{p_end}
{synopt:{opt gsav:ing(filename)}}Save the graph (not {opt save()}, which saves the permutation data) to a {cmd:.gph} file; an existing file is replaced{p_end}
{synopt:{opt exp:ort(filename[, options])}}Write the graph with {helpb graph export}; the file extension sets the format{p_end}
{synopt:{it:twoway_options}}Other options of {helpb twoway}, applied last; without {opt plot}, {opt saving()}, {opt export()} and these options give an error{p_end}
{synopt:{opt qapspp}}Use double semi-partialling (Dekker, Krackhardt & Snijders 2007) instead of the plain permutation p-value for every independent variable's own coefficient - see
{help nwqap##qapspp:qapspp} below{p_end}
{synopt:{opt force}}Run the command although its matrices would not fit in memory (it stops with r(484) above 10,000 nodes otherwise){p_end}


{title:Description}

{pstd}
MR-QAP is a multiple regression procedure used to assess the impact of independent variables 
upon a dependent variable. In standard regression techniques, the typical "unit of analysis" 
is an individual observation. In MR-QAP analysis, the unit of analysis is a dyad, a pair of individuals 
who may or may not have some sort of relation connecting them to one another.

{pstd}
{cmd:nwqap} reshapes a network to a dataset of edges/arcs. For example, a directed network with 10 nodes is 
transformed in a dataset with 90 dyads (selfloops are not permitted).

{pstd}
The dependent variable is {it:y_ij}, indicating the network relationship between nodes
{it:i} and {it:j}.{p_end} 
{marker independentvariables}{...}
{pstd}Independent variables can be other {help netname:networks} or normal {help varname:variables}.  
Normal variables are expanded to networks of the same size as the dependent network using 
{help nwexpand}. The default {bf:mode} is {bf:"same"} (see {help nwexpand##expand_mode:here} for other modes.
When more than one {help varname} is specified as independent variable, different modes can be 
selected for each variable, e.g. {bf:mode(same dist invdist)} chooses mode {bf:"dist"} for the 
second {help varname} that appears as independent variable.{p_end}   
{marker regcmd}{...}
{pstd}
{cmd:nwqap} performs the regression specified in {bf:type()}, by default {help logit} regression
is choosen. But notice that any other type of regression can be used (e.g. {help probit}, {help xtmixed}).
Furthermore, options are passed on to the selected regression command with {bf:typeoptions()}.
This gives a lot of flexibility to perform dyad-level regression. For example instead of logistic 
regression one can use probit regression with option {it:asis}:

	{bf:nwqap glasgow2 glasgow1, type(probit) typeoptions(asis)} 

{pstd}
The raw output of this dyad-level regression is displayed with option {bf:detail}.

{pstd}
{opth predict(newnetname)} stores {bf:type()}'s own fitted dyad-level values - whatever statistic
that regression command's own default {help predict} reports (predicted probability for
{bf:logit}/{bf:probit}/{bf:cloglog}, the fitted linear mean for {bf:regress}, etc.) - as a new
valued network, e.g. for comparing predicted tie probabilities against the observed network as a
goodness-of-fit check. Captured from the one real (non-permuted), observed-data regression this
command already runs internally to obtain {bf:type()}'s own coefficients - not from any of the
{opth permutations(int)} null-model draws. The diagonal (excluded from estimation, like every
self-tie in this command's dyadic reshaping) is set to 0 in the resulting network. A name collision
with an existing network is handled the same non-destructive way every other network-creating
command in this package handles it (auto-renamed with a warning, unless {it:newnetname} is free).

{pstd}
Once a dataset is assembled and a regression is carried out, the resulting coefficients indicate 
the direction of the effect of independent variables upon the dependent variable. However, calculating 
the standard error of these coefficients has been shown to lead to biased results when autocorrelation 
exists - which occurs, for instance, when interpersonal relations determine individual behavior 
(Krackhardt 1988). 

{pstd}
Since this method is employed to test hypotheses that suggest interpersonal relations 
matter, a different significance test is needed. The second step of QAP regression, therefore, is to repeatedly permute rows and columns of the matrix representing the dependent variable and after
each permutation to re-compute
regression coefficients. Indicators of statistical significance report the proportion of results from randomly altered matrices with 
regression coefficients as high as those from the unaltered dependent variable matrix (Krackhardt 1987).

{pstd}
In this second step, {cmd:nwqap} randomly permutes rows and columns (together) of the dependent 
matrix (dependent network) and recomputes the regression, storing all coefficients. By default this step 
is repeated 500 times. The number of permutations can be changed with the option {bf:permutations}.
The coefficients of all these permutations are saved with {opth save(filename)}. Based one the distribution
of coefficients, {cmd:nwqap} calculates adjusted p-values and saves them in {it:e(pvalues)}.

{pstd}
{opt plot} draws this same permutation distribution visually: one histogram panel per coefficient
(the constant included), each with a dashed vertical line at that coefficient's real, unpermuted
value against a histogram of its own {opt permutations()} null draws - the standard visual check
for a QAP test (is the real coefficient out in the tail of what pure permutation produces, or
comfortably inside it?), the same comparison R's {bf:sna} package's {bf:plot.qaptest()} draws for a
single coefficient, generalized here to every coefficient in the regression at once. Grayscale by
design, matching every other plot this package produces.

{pstd}
{it:References}

{pmore}
Grund, T. and Densley, J. (2012). "Ethnic Heterogeneity in the Activity and Structure of a Black Street Gang." European Journal of Criminology, Vol. 9, Issue 3, pp. 388-406.

{pmore}
Krackhardt, David. (1987). "QAP Partialling as a Test of Spuriousness." Social Networks 9: 171-186.

{pmore}
Krackhardt, David. (1988). "Predicting with Networks: Nonparametric Multiple Regression Analysis of Dyadic Data." Social Networks 10: 359-381.


{marker qapspp}{...}
{title:qapspp - double semi-partialling}

{pstd}
Plain MR-QAP's own standard permutation test (the default, no {opt qapspp}) permutes the WHOLE
dependent network at once and refits the FULL model on every permuted draw - a valid test that a
variable has SOME association with the outcome, but not a valid test that it has an association
{it:net of the other independent variables}, since permuting the whole network scrambles every
variable's own relationship to it simultaneously, not just the one being tested. This is exactly
the "QAP partialling" problem Krackhardt (1987) originally identified.

{pstd}
{opt qapspp} instead uses the double semi-partialling (DSP) of Dekker, Krackhardt and Snijders
(2007, "Sensitivity of MRQAP Tests to Collinearity and Autocorrelation Conditions",
{it:Psychometrika} 72(4)). For each independent variable {it:x_k} in turn, {it:x_k} is regressed by
ordinary least squares on the other independent variables and a constant, and the rows and columns
of the matrix of residuals are permuted together. The unchanged dependent network is then regressed
on the other independent variables, the constant and the permuted residuals, and the {it:t}
statistic of the permuted residuals is kept. The observed {it:t} statistic comes from the same
regression with the residuals not permuted; it is the {it:t} statistic of {it:x_k} in the linear
regression on all independent variables. The p-value is two-sided: the share of permutation
statistics at least as large in absolute value, with the observed one counted as one more draw.
The {it:t} statistic is used because it is asymptotically pivotal; Dekker et al. found that
permutation tests of this kind behave better with it than with the coefficient itself. This is the
procedure of {cmd:netlm(..., nullhyp = "qapspp")} in the R package {cmd:sna}.

{pstd}
The observed {it:t} statistics are stored in {cmd:e(dsp_t)}. They are not to be compared with a
{it:t} table, and the printed table does not show them. {cmd:e(V)} holds, on its diagonal, the
variance of the permutation distribution of each linear coefficient. The constant keeps the
p-value of the plain permutation, because semi-partialling is not defined for it. The test is
always a linear one, whatever {opt type()} is: for a logit or probit model the printed
coefficients are those of the model, and the p-values come from the linear regression.

{pstd}
Up to nwcommands 3.39.0, {opt qapspp} also residualized the dependent network and compared
coefficients instead of {it:t} statistics. Its p-values differ from those of the present version.


{marker missing}{...}
{title:Missing values}

{pstd}
A pair of nodes with a missing value in the dependent network or in any independent variable is left out of the
regression. An attribute that is missing for a node makes every pair that needs it missing (in the default
{opt mode(same)} too: two unknown values are not "different"). A note gives the number of nodes without a value and
of pairs left out; {bf:e(N)} counts the pairs used and {bf:e(nmissing)} those left out. Each permutation moves the
missing values of the permuted matrix with it and leaves out the pairs that are then missing, so the number of pairs
differs a little between permutations. With {opt qapspp}, the observed {it:t} statistic is that of the linear
regression on the pairs where everything is observed. Leaving pairs out is justified only if which values are missing
does not depend on the unobserved values themselves; the command cannot tell.


{title:Network types}

{pstd}
{bf:Directed:} (i,j) and (j,i) both enter, also when undirected. {bf:Valued:} with {opt type(logit)} (default),
{opt probit}, {opt cloglog}, {opt scobit} a nonzero value of the dependent network is a tie (a note says so);
{opt type(regress)} uses the values; independent networks enter with values. {bf:Two-mode:} not supported (error 6088;
use {help nwproject} first). {bf:Signed:} not checked. See {help nwnetworktypes}.{p_end}


{title:Limits}

{pstd}
The regression runs on one observation for every dyad, in Stata memory. With {cmd:type(regress)}, 5,000 nodes need about 3 GB and 10,000 nodes about 11.6 GB.
Memory is about 120 bytes per dyad, so networks above 10,000 nodes need more than 12 GB.

{pstd}
QAP regresses the dyads of the networks, one observation per pair of nodes, and holds about 15 matrices of {it:n}-by-{it:n}
(10,000 nodes: 11.6 GB). Above 10,000 nodes the command stops at once with r(484) and a
message with the memory needed (48 GB at 20,000 nodes); option {opt force} runs it anyway.


{title:Examples}

	{cmd:. nwwebuse glasgow, nwclear}
	{cmd:. nwqap glasgow2 glasgow1 smoke1 sport1}
	{cmd:. nwqap glasgow2 glasgow1 smoke1 sport1, predict(glasgow2_fitted)}


	{txt}Multiple Regression Quadratic Assignment Procedure

	{txt}  Estimation{col 25}={res}  QAP
	{txt}  Regression{col 25}={res}  logit
	{txt}  Permutations{col 25}={res}  500
	{txt}  Number of vertices{col 25}=  {res}50
	{txt}  Number of arcs{col 25}=  {res}116

{txt}{hline 23}{c TT}{hline 25}
{col 2}{ralign 21:glasgow2}{col 24}{c |}{col 31}Coef.{col 40}P-value
{hline 23}{c +}{hline 25}
{txt}{col 2}{ralign 21:glasgow1}{col 24}{c |}{col 25}{ralign 11:{res}3.652579}{col 40}{ralign 5:0}
{txt}{txt}{col 2}{ralign 21:same_smoke1}{col 24}{c |}{col 25}{ralign 11:{res}.514058}{col 40}{ralign 5:.018}
{txt}{txt}{col 2}{ralign 21:same_sport1}{col 24}{c |}{col 25}{ralign 11:{res}.217359}{col 40}{ralign 5:.394}
{txt}{col 2}{ralign 21:_cons}{col 24}{c |}{col 25}{ralign 11:{res}-4.125208}
{txt}{hline 23}{c BT}{hline 25}
	
{pstd}
This example shows that two individuals are more likely to be friends at time2 (glasgow2) 
when they already were friends at time1 (glasgow1). Furthermore two individuals {it:i} and
{it:j} are more likely to be friends at time2 when they both scored the same on smoking at
time1 (smoke1). There is no effect for both having scored the same on sport1. 


{title:Saving and exporting the graph}

{pstd}
{opt name()} names the graph in memory, {opt gsaving()} writes it to a {cmd:.gph} file and {opt export()} writes it with {helpb graph export}: the file extension sets the format, and {cmd:width()} and
the
other {cmd:graph export} options follow a comma. A graph or file of the same name is replaced; a trailing {cmd:, replace} is accepted and ignored. Other options go to {helpb twoway} and come last, so
they
replace the defaults. 

{phang2}{cmd:. nwwebuse glasgow, nwclear}{p_end}
{phang2}{cmd:. nwqap glasgow2 glasgow1 smoke1 sport1, plot export(qap.png, width(1200))}{p_end}


{title:Stored results}

{pstd}
{cmd:nwqap} is an {bf:eclass} command: results are posted with {help ereturn:ereturn}, so
{help estimates store}, {help estimates table}, and other standard postestimation commands
that only need {it:e(b)}/{it:e(V)} (e.g. {help test}, {help lincom}) work as usual. {it:e(V)}
is a diagonal matrix built from each coefficient's own QAP-permutation variance, not a
classical OLS/logit covariance matrix - dyadic network data violates the independent-
observations assumption those classical formulas require, which is the entire reason QAP
permutation testing exists in the first place. The data set holds one row per node, not per dyad,
so fitted values cannot be stored in a variable: after {cmd:nwqap}, {cmd:predict} {it:newnetname}
stores the dyad-level fitted values of the last model as a new valued network (the same as
{opth predict(newnetname)} at estimation time; the values are kept in memory until the next
{cmd:nwqap}, and {cmd:predict} takes no variable name, {cmd:if} or {cmd:in}; its only option is {opt replace}, to overwrite a network
of that name).

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{bf:e(N)}}number of dyad-level observations{p_end}
{synopt:{bf:e(permutations)}}number of QAP permutations{p_end}
{synopt:{bf:e(nmissing)}}pairs of nodes left out because of a missing value{p_end}

{p2col 5 20 24 2: Macros}{p_end}
{synopt:{bf:e(cmd)}}{bf:nwqap}{p_end}
{synopt:{bf:e(title)}}title of estimation{p_end}
{synopt:{bf:e(depvar)}}name of dependent network{p_end}
{synopt:{bf:e(qap_regcmd)}}regression command used ({bf:type()}){p_end}
{synopt:{bf:e(predict)}}{bf:nwqap_p}, program used by {cmd:predict} (only when {bf:type()} has a default prediction){p_end}
{synopt:{bf:e(fit_directed)}}{bf:true} or {bf:false}, direction of the network {cmd:predict} creates (as {bf:e(predict)}){p_end}
{synopt:{bf:e(fit_labs)}}node labels of the network {cmd:predict} creates (as {bf:e(predict)}){p_end}

{p2col 5 20 24 2: Matrices}{p_end}
{synopt:{bf:e(b)}}coefficient vector{p_end}
{synopt:{bf:e(V)}}diagonal matrix of QAP-permutation coefficient variances (0 with {bf:permutations(1)}){p_end}
{synopt:{bf:e(pvalues)}}matrix with QAP p-values, in the same column order as {bf:e(b)}{p_end}
{synopt:{bf:e(dsp_t)}}with {opt qapspp}: the observed t statistics of the independent variables{p_end}


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{title:Also see}

	{help nwergm}, {help nwpermute}

{hline}
{pstd}{it:nwcommands version 3.64.0, 26 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
