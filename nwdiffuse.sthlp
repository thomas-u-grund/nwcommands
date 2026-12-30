{smcl}
{* *! version 1.0.0  19nov2026 author: Thomas Grund}{...}
{marker topic}
{helpb nwtopical##analysis_other:[NW-2.6.8] Other analysis tools}


{title:Title}

{p2colset 9 23 25 2}{...}
{p2col :nwdiffuse {hline 2}}Diffusion and contagion on a network: exposure, thresholds, adoption curve, hazard data, simulation of diffusion and SIR/SIS epidemics{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 17 2}
{cmd:nwdiffuse exposure} [{it:{help netlist}}]{cmd:,} {it:when} {c -(}{opth gen:erate(stub)} | {opth cou:nt(stub)}{c )-} [{it:options}]

{p 8 17 2}
{cmd:nwdiffuse threshold} [{it:{help netlist}}]{cmd:,} {it:when} {c -(}{opth gen:erate(newvar)} | {opth cou:nt(newvar)}{c )-} [{it:options}]

{p 8 17 2}
{cmd:nwdiffuse curve} [{it:{help netname}}]{cmd:,} {it:when} [{opt graph} {opt plot}[{opt (cumulative|new|both)}] {opt mat:rix(name)} {opt silent} {opt name(string)} {opt saving(filename)}
{opt export(filename[, options])} {it:twoway_options}]

{p 8 17 2}
{cmd:nwdiffuse long} [{it:{help netlist}}]{cmd:,} {it:when} {opt clear} [{opth keep(varlist)} {opt lag(#)} {it:options}]

{p 8 17 2}
{cmd:nwdiffuse simulate} [{it:{help netlist}}]{cmd:,} {opt model(cascade|threshold|fraction|sir|sis)} {opth gen:erate(newvar)} [{it:simulation options}]

{pstd}
where {it:when} says who adopts when, either

{phang2}{opth toa(varname)} the period of adoption of each node, a whole number; missing if the node never adopts, or{p_end}
{phang2}{opth adopt(varlist)} one 0/1 variable for each period (in the order of the periods): 1 once the node has adopted.{p_end}

{synoptset 24 tabbed}{...}
{synopthdr:options}
{synoptline}
{synopt:{opt t0(#)}}first period; default: the first period in {opt toa()}, or 1 with {opt adopt()}{p_end}
{synopt:{opt t1(#)}}last period; default: the last period in {opt toa()}{p_end}
{synopt:{opt lag(#)}}use adoption {it:#} periods earlier; default 0 ({cmd:long}: 1){p_end}
{synopt:{opt valued}}weight neighbours by tie values; default: ties count 0/1{p_end}
{synopt:{opt inc:oming}}neighbours are the nodes with a tie {it:to} the node; default: the nodes the node has a tie {it:to}{p_end}
{synopt:{opt self}}count a node's own adoption as exposure (the network must allow self-loops){p_end}
{synopt:{opt replace}}overwrite existing variables{p_end}
{synoptline}

{synoptset 26 tabbed}{...}
{synopthdr:simulation options}
{synoptline}
{synopt:{opt model(cascade)}}independent cascade; needs {opt prob(#)}{p_end}
{synopt:{opt model(threshold)}}adopt when at least {opt threshold(#)} neighbours have adopted (or at least the value of {opt thresholdvar()}){p_end}
{synopt:{opt model(fraction)}}adopt when the share of adopting neighbours is at least {opt threshold(#)}, a number in (0,1] (or {opt thresholdvar()}){p_end}
{synopt:{opt model(sir)}}epidemic with recovery (susceptible, infectious, recovered); needs {opt beta()} and {opt gamma()}{p_end}
{synopt:{opt model(sis)}}epidemic in which a recovered node is susceptible again; needs {opt beta()} and {opt gamma()}{p_end}
{synopt:{opt prob(#)}}probability that an adopter passes the behaviour on along one tie, per step{p_end}
{synopt:{opt thr:eshold(#)}}threshold of all nodes{p_end}
{synopt:{opth thresholdv:ar(varname)}}threshold of each node{p_end}
{synopt:{opt ns:eeds(#)}}number of initial adopters, drawn at random{p_end}
{synopt:{opth seedv:ar(varname)}}0/1 variable that marks the initial adopters{p_end}
{synopt:{opt beta(#)}}{cmd:sir}, {cmd:sis}: probability that one infectious neighbour infects a susceptible node in a step; in (0,1]{p_end}
{synopt:{opt gamma(#)}}{cmd:sir}, {cmd:sis}: probability that an infectious node recovers in a step; in [0,1]{p_end}
{synopt:{opth rec:overy(newvar)}}{cmd:sir}, {cmd:sis}: period of recovery (of the last recovery with {cmd:sis}){p_end}
{synopt:{opt reps(#)}}{cmd:sir}, {cmd:sis}: number of replications; default 1{p_end}
{synopt:{opt plot}[{opt (counts|proportion)}]}{cmd:sir}, {cmd:sis}: draw the epidemic curve{p_end}
{synopt:{opt name(string)}, {opt sav:ing(filename)}, {opt exp:ort(filename[, options])}}name, save or export the graph; need {opt plot}{p_end}
{synopt:{opth state(newvar)}}{cmd:sir}, {cmd:sis}: state at the end: 0 susceptible, 1 infectious, 2 recovered{p_end}
{synopt:{opt sp:ont(#)}}probability that a node adopts spontaneously in a step, independent of the network; default 0{p_end}
{synopt:{opt steps(#)}}number of steps; default 20{p_end}
{synopt:{opt seed(#)}}random-number seed{p_end}
{synopt:{opt valued}, {opt incoming}, {opt self}, {opt replace}}as above; {opt valued} has no effect with {cmd:sir} and {cmd:sis}{p_end}
{synoptline}


{title:Description}

{pstd}
{cmd:nwdiffuse} prepares and simulates the diffusion of a behaviour, an innovation or an infection through
a network. It follows the definitions of the R package netdiffuseR (Vega Yon and Valente), see below.
In {cmd:simulate}, by default a node is influenced by the nodes it sends ties to (the nodes it has ties to), which is the reverse of the usual
independent-cascade convention that a node passes the behaviour on along its outgoing ties; specify {opt incoming} for that direction.
In {cmd:curve}, the {it:Rate} column is the growth of the cumulative number of adopters from the previous period to this one (new adopters divided by
the cumulative number of adopters before them), not a hazard rate; it is 0 in the first period (there is no earlier period to compare with), and missing ({cmd:.}) in a later period with new adopters
when nobody had adopted before.
Observation {it:i} of the data set must hold node {it:i}, as everywhere in nwcommands. Periods are whole numbers.
The network may be the same in all periods (give one network) or change (give one network for each period,
in the order of the periods). Directed and undirected, binary and valued networks are allowed; two-mode networks are not.
Self-loops are ignored unless {opt self} is given. Every call of {cmd:exposure}, {cmd:threshold}, {cmd:long} and {cmd:simulate} says how the network was read: directed (exposure from the nodes a node
sends ties to, or from those it
receives ties from with {opt incoming}) or undirected; for a valued network that the tie values are ignored (or weighted with {opt valued}); that self-loops were ignored when the network has some; and
how many missing ties were treated as
0.

{pstd}
{cmd:nwdiffuse exposure} creates, for each period {it:t} from {opt t0()} to {opt t1()}, the variable {it:stub}{it:t}
(for example {cmd:expo1990}): with {opt generate()} the {it:share} of a node's neighbours that have adopted by
period {it:t}; with {opt count()} their {it:number} (with {opt valued} the sum of the tie values to them).
A node without neighbours has exposure 0. The node's own adoption does not count unless {opt self} is given. With
{opt lag(#)}, period {it:t} holds the exposure of period {it:t}-{it:#} (network and adopters of that period); the first
{it:#} periods are missing.

{pstd}
{cmd:nwdiffuse threshold} creates, for each adopter, its threshold: its exposure in the period it adopts
(with {opt generate()} the share of adopting neighbours, with {opt count()} their number). The
exposure of the adoption period includes neighbours that adopt in that same period; use {opt lag(1)} to
count only neighbours that adopted earlier. Non-adopters, and adopters whose period lies before the
first period that the lag allows, are missing.

{pstd}
{cmd:nwdiffuse curve} shows the adoption curve (cumulative number and proportion of adopters, growth rate and
number of new adopters in each period); no network is needed. With {opt graph} it also draws the cumulative
proportion; other {cmd:twoway} options may be added. The matrix {cmd:r(curve)} has one row per period.

{pstd}
{cmd:nwdiffuse long} replaces the data in memory by a person-period (discrete-time event-history) data set
for hazard models: for each node one row for each period at risk, from {opt t0()}+{opt lag()} to the period of adoption
(or {opt t1()} if the node never adopts). Variables: {cmd:node}, {cmd:period}, {cmd:adopt} (1 in the period of adoption,
else 0), {cmd:exposure} (share of adopting neighbours, lagged by {opt lag()}, default 1) and {cmd:nexposed} (their number),
plus the numeric variables of {opt keep()}. Nodes that have adopted by the first period at risk have no rows. Fit
the hazard model with {help logit} or {help cloglog} on {cmd:adopt}; use {cmd:preserve} and {cmd:restore} to
keep your data. Exposure is lagged by default because exposure in the period of adoption already includes
that period's adopters.

{pstd}
{cmd:nwdiffuse simulate} runs a simple contagion in discrete steps and stores the period in which each node adopts
(missing if it never does). The initial adopters ({opt nseeds()} random nodes or the nodes marked by {opt seedvar()})
adopt in period 1. In each step all decisions are taken at the same time from the state of the previous
period. A step uses the network given for it (the single network, or the {it:s}th of the networks for step {it:s}).

{phang2}{cmd:cascade}: independent cascade. A node that adopted in the previous period passes the behaviour on to each of its
(not yet adopted) neighbours with probability {opt prob()}, once; it never tries again. A node influenced by {it:c} such
neighbours adopts with probability 1-(1-{opt prob()})^{it:c}. Tie values are ignored.{p_end}
{phang2}{cmd:threshold}: a node adopts when the number of its adopting neighbours (the sum of tie values with {opt valued}) reaches its threshold.{p_end}
{phang2}{cmd:fraction}: a node adopts when the share of its adopting neighbours reaches its threshold. A node without neighbours never adopts this way.{p_end}

{phang2}{cmd:sir}, {cmd:sis}: epidemic. The nodes marked as initial adopters are infectious in period 1. In each step every
susceptible node is infected by each infectious neighbour independently with probability {opt beta()}, so by {it:c} infectious neighbours
with probability 1-(1-{opt beta()})^{it:c}, and every node that was infectious in the previous period recovers with probability
{opt gamma()}. The two happen at the same time, so a node infected in a step cannot recover in it and a node that recovers in a step
infects nobody in it. With {cmd:sir} a recovered node is immune; with {cmd:sis} it is susceptible again and can be infected again
from the next step on. Tie values are ignored. {opt generate()} holds the period of the (first) infection, seeds 1;
{opt recovery()} the period of recovery (with {cmd:sis} of the last one; missing if the node never recovered) and {opt state()} the state
after the last step. The counts of susceptible, infectious and recovered nodes in every period are in {cmd:r(curve)}; after the epidemic has
died out the last row is repeated up to {opt steps()}. An epidemic of {cmd:sir} ends when nobody is infectious; set {opt steps()} large enough.
With the default direction a node is infected by the nodes it has ties to; give {opt incoming} for infection along the direction of the ties,
from the sender of a tie to its receiver, as {cmd:igraph::sir()} does for a directed graph.{p_end}

{pstd}
{opt reps(#)} (with {cmd:sir} and {cmd:sis}) runs the epidemic {it:#} times, with new random seed nodes in every run when {opt nseeds()} is given; the
variables and the single-run results ({cmd:r(adopters)}, {cmd:r(peak)} and so on) are those of the last run, {cmd:r(curve)} is the {it:mean} of the counts over the runs
and {cmd:r(curve_lo)} and {cmd:r(curve_hi)} are their 10th and 90th percentiles (nearest rank) in every period; {cmd:r(mean_adopters)} and {cmd:r(mean_peak)}
are the means of the final size and of the peak.

{pstd}
With one network, {cmd:sir} and {cmd:sis} read the ties from the stored tie list and need no matrix of all pairs: an epidemic of 30 steps in a network of 10,000 nodes and 100,000 ties takes about
0.07 seconds a run (1,000 runs: about a minute), and 100,000 nodes with 500,000 ties about half a second a run. Give one network for each step and the matrices of all pairs are used. The other models
always use the matrix.

{pstd}
With {opt spont()}, every node that has not adopted also adopts with that probability in each step, apart from the
network (with {cmd:sir} and {cmd:sis} every susceptible node becomes infected). The simulation stops early when nobody can adopt any more (no new adopters and {opt spont()} = 0 on a
single network). The default direction is that a node is influenced by the nodes it has ties to, as in
{cmd:exposure}; {opt incoming} reverses it.


{title:Graph of the curve}

{pstd}
{opt plot(cumulative)}, {opt plot(new)} and {opt plot(both)} choose the picture: {opt cumulative} (the default of {opt graph} and plain {opt plot}) is the cumulative proportion of adopters as a line,
{opt new} is a bar chart of the new adopters in each period (whole numbers on the y axis) and {opt both} draws the two side by side in one graph (the options then go to {helpb graph combine}).

{pstd}
{cmd:nwdiffuse curve} {opt graph} (or its synonym {opt plot}) draws the cumulative proportion of adopters. {opt name()} names the graph in memory (it stays unnamed when {opt name()}, {opt saving()}
and
{opt export()} are all absent), {opt saving()} writes a {cmd:.gph} file and {opt export()} writes the graph with {helpb graph export}; the file extension sets the format and {cmd:width()} and the
other
{cmd:graph export} options follow a comma. A graph or file of the same name is replaced. Other options go to {helpb twoway} and come last. {opt saving()} and {opt export()} need {opt graph} or
{opt plot}.

{phang2}{cmd:. nwwebuse glasgow, nwclear}{p_end}
{phang2}{cmd:. generate toa = cond(smoke1 > 1, 1, cond(smoke2 > 1, 2, cond(smoke3 > 1, 3, .)))}{p_end}
{phang2}{cmd:. nwdiffuse curve, toa(toa) plot export(curve.png, width(1200))}{p_end}

{pstd}
{cmd:nwdiffuse simulate} with {cmd:model(sir)} or {cmd:model(sis)} and {opt plot} draws the epidemic curve: the numbers of susceptible, infectious and
recovered nodes (with {cmd:sis} susceptible and infectious nodes) in every period as lines, with {opt plot(proportion)} their shares of all nodes; the infectious share of a
{cmd:sis} epidemic is its prevalence. With {opt reps()} larger than 1 the lines are the means over the runs and each line has a band from the 10th to the 90th percentile.
{opt name()}, {opt saving()}, {opt export()} and the other graph options work as for {cmd:curve}: the graph stays unnamed when {opt name()}, {opt saving()} and {opt export()} are all absent,
a graph of the same name is replaced, other {helpb twoway} options come last, and they all need {opt plot}.
Plotting changes no result, variable or stored value.


{title:Remarks}

{pstd}
{bf:Agreement with netdiffuseR.} Exposure (share and count, binary and valued, outgoing and incoming, with and without
self, static and changing networks, with lags) and thresholds equal the results of {cmd:exposure()} and {cmd:threshold()} of
netdiffuseR 1.25.1 to 9 digits on the test networks. Deviations: netdiffuseR takes the adoption times from a {cmd:diffnet}
object and can weight exposure by node attributes, use structural-equivalence weights or group-wise exposure; {cmd:nwdiffuse} does not.
With a lag, netdiffuseR (and so {cmd:nwdiffuse}) uses the network of the lagged period as well.
The simulations are not a port of {cmd:rdiffnet()}; they implement the textbook models stated above.

{pstd}
{bf:Agreement with R for {cmd:sir} and {cmd:sis}.} The mean numbers of susceptible, infectious and recovered nodes in every period equal the exact expectations of the
discrete-time model on a small network (computed over all states of the chain) within Monte Carlo error. Final size and peak of an {cmd:sir} epidemic equal those of
{cmd:sir()} of the R package igraph (continuous time, rates {it:b} and {it:g}) on the same 30-node network within Monte Carlo error when the step is small:
{opt beta()} = 1-exp(-{it:b}h) and {opt gamma()} = 1-exp(-{it:g}h) with h = 0.02. The model is in discrete time, so a step is not a unit of time; for larger probabilities final size and peak differ
from the
continuous-time model, and the infection and recovery of one node in the same step are independent.

{pstd}
{bf:Limits.} The network is held as a dense matrix, so the commands are meant for networks up to a few thousand nodes
(memory grows with the square of the number of nodes, and with
one matrix for each period when the network changes). Exposure variables use one variable for each period. The time of adoption must be known
exactly (no interval censoring); adoption cannot be undone except in {cmd:model(sir)} and {cmd:model(sis)}; a node must not adopt before {opt t0()}.


{title:Examples}

{pstd}Exposure and thresholds from adoption times{p_end}
{phang2}{cmd:. nwclear}{p_end}
{phang2}{cmd:. nwwebuse glasgow, nwclear}{p_end}
{phang2}{cmd:. generate toa = cond(smoke1 > 1, 1, cond(smoke2 > 1, 2, cond(smoke3 > 1, 3, .)))}{p_end}
{phang2}{cmd:. nwdiffuse exposure glasgow1, toa(toa) generate(expo) count(nexp) lag(1)}{p_end}
{phang2}{cmd:. nwdiffuse threshold glasgow1, toa(toa) generate(thresh) lag(1)}{p_end}
{phang2}{cmd:. nwdiffuse curve, toa(toa) graph}{p_end}
{phang2}{cmd:. nwdiffuse curve, toa(toa) plot(both) export(curve.png, width(1000))}{p_end}

{pstd}Hazard model of adoption with lagged exposure{p_end}
{phang2}{cmd:. preserve}{p_end}
{phang2}{cmd:. nwdiffuse long glasgow1, toa(toa) clear}{p_end}
{phang2}{cmd:. logit adopt exposure i.period}{p_end}
{phang2}{cmd:. restore}{p_end}

{pstd}Simulate an epidemic with recovery{p_end}
{phang2}{cmd:. nwrandom 200, prob(0.03) name(rnd) undirected}{p_end}
{phang2}{cmd:. nwdiffuse simulate rnd, model(sir) beta(0.2) gamma(0.1) nseeds(3) seed(1) steps(200) generate(t_inf) recovery(t_rec) state(st)}{p_end}
{phang2}{cmd:. matrix list r(curve)}{p_end}
{phang2}{cmd:. nwdiffuse simulate rnd, model(sir) beta(0.2) gamma(0.1) nseeds(3) seed(1) steps(150) reps(100) generate(t_inf) replace plot export(sir.png, width(1000))}{p_end}
{phang2}{cmd:. nwdiffuse simulate rnd, model(sis) beta(0.2) gamma(0.4) nseeds(5) seed(1) steps(100) generate(t_inf) replace plot(proportion) title(SIS epidemic)}{p_end}

{pstd}Simulate an independent cascade and a threshold model on a random network{p_end}
{phang2}{cmd:. nwrandom 200, prob(0.03) name(rnd2) directed}{p_end}
{phang2}{cmd:. nwdiffuse simulate rnd2, model(cascade) prob(0.2) nseeds(5) seed(1) generate(t_ic) steps(30)}{p_end}
{phang2}{cmd:. nwdiffuse simulate rnd2, model(fraction) threshold(0.3) nseeds(20) seed(1) generate(t_fr) steps(30)}{p_end}
{phang2}{cmd:. nwdiffuse curve rnd2, toa(t_ic) graph}{p_end}


{title:Stored results}

{pstd}
All subcommands store the scalars {cmd:r(n)} (nodes) where applicable. {cmd:exposure}: {cmd:r(t0)}, {cmd:r(t1)}, {cmd:r(periods)},
{cmd:r(lag)}. {cmd:threshold}: {cmd:r(N)} (adopters with a threshold), {cmd:r(mean)}, {cmd:r(lag)}. {cmd:curve}: {cmd:r(t0)}, {cmd:r(t1)}, {cmd:r(adopters)},
matrix {cmd:r(curve)} (columns period, adopters, proportion, rate, new). {cmd:long}: {cmd:r(rows)}, {cmd:r(events)}, {cmd:r(lag)}.
{cmd:simulate}: {cmd:r(adopters)}, {cmd:r(share)}, {cmd:r(lastperiod)}, {cmd:r(model)}; with {cmd:sir} and {cmd:sis} also {cmd:r(beta)}, {cmd:r(gamma)}, {cmd:r(peak)} (largest number of infectious
nodes),
{cmd:r(peakperiod)} (the first period with it) and the matrix {cmd:r(curve)} (columns period, S, I, R; one row for each period up to {opt steps()}+1). {cmd:r(adopters)} is the number of nodes ever
infected.
With {opt reps()} larger than 1: {cmd:r(reps)}, {cmd:r(mean_adopters)}, {cmd:r(mean_peak)}, and the matrices
{cmd:r(curve_lo)} and {cmd:r(curve_hi)} (same layout); {cmd:r(curve)} is then the mean over the runs and the single-run scalars
are those of the last run.


{title:References}

{phang}
Valente, T. W. 1995. {it:Network Models of the Diffusion of Innovations}. Cresskill, NJ: Hampton Press.

{phang}
Vega Yon, G. G., and T. W. Valente. 2021. netdiffuseR: Analysis of diffusion and contagion processes on networks.
R package. {browse "https://CRAN.R-project.org/package=netdiffuseR"}

{phang}
Granovetter, M. 1978. Threshold models of collective behavior. {it:American Journal of Sociology} 83: 1420-1443.

{phang}
Csardi, G., and T. Nepusz. 2006. The igraph software package for complex network research. {it:InterJournal Complex Systems} 1695.

{phang}
Keeling, M. J., and P. Rohani. 2008. {it:Modeling Infectious Diseases in Humans and Animals}. Princeton, NJ: Princeton University Press.

{phang}
Kempe, D., J. Kleinberg, and E. Tardos. 2003. Maximizing the spread of influence through a social network.
{it:Proceedings of the 9th ACM SIGKDD}: 137-146.


{title:Compiled plugin, manual and version}

{pstd}
See {help nwcommands##plugin:compiled plugin and Mata library}, {help nwcommands##manual:manual} and {help nwcommands##version:version} in {help nwcommands}.


{* try-it-first: begin}{...}
{title:Try it first}

{pstd}
A short exercise in the browser introduces the idea before the command
(about five minutes, no Stata needed). The last step of the exercise runs the same network in Stata:{p_end}
{p 8 10 2}{browse "https://nwcommands.org/play/contagion/":Two friends needed}:
News spreads from one friend. Habits often need two. Does that change who should start?
Then read {browse "https://nwcommands.org/tutorials/23-diffusion/":Tutorial 23: Diffusion and Contagion}.{p_end}

{* try-it-first: end}{...}

{title:Also see}

{psee}
{help nwspmatrix}, {help nwrandom}, {help nwnode}, {help nwturnover}
{p_end}

{hline}
{pstd}{it:nwcommands version 3.66.0, 30 December 2026} ({help nwversion:check your installed version}){p_end}{* nwversion}
