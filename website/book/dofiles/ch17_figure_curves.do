* --------------------------------------------------------------------------
* Network Analysis with Stata (Stata Press)
* Chapter 17: the figure with the diffusion curves (Figure "Share of the
* nodes that had adopted after each step")
*
* The chapter's do-file stores one row for each run. This do-file repeats the
* same 500 runs and also stores the share adopted after every step, for three
* of the five networks (the ring, a quarter of the ties rewired, all ties
* rewired), and draws the figure. The programs diffuse and experiment are
* those printed in the chapter; experiment only gains the two calls of
* postcurve, which draws no random numbers, so the runs are the same.
* Requires nwcommands (see Getting started). Runs for about a minute.
* --------------------------------------------------------------------------
capture program drop diffuse
program diffuse, rclass
    syntax name(name=net), start(varname) [threshold(integer 1) prob(real 1)]
    if `prob' <= 0 | `prob' > 1 error 198
    capture drop adopted step exposed
    generate byte adopted = `start'
    quietly generate step = 0 if adopted
    local t = 0
    local half = .
    quietly count if adopted
    if r(N) >= _N / 2 local half = 0
    while 1 {
        quietly nwcontext `net', attribute(adopted) stat(sum) generate(exposed) replace
        quietly count if !adopted & exposed >= `threshold'
        if r(N) == 0 continue, break
        local ++t
        quietly replace step = `t' if !adopted & exposed >= `threshold' & runiform() < `prob'
        quietly replace adopted = 1 if step == `t'
        quietly count if adopted
        if r(N) >= _N / 2 & `half' == . local half = `t'
    }
    summarize adopted, meanonly
    return scalar share = r(mean)
    return scalar half = `half'
    return scalar steps = `t'
end
* postcurve is called after the first two runs of diffuse; it draws no random numbers,
* so the runs are those of the table
capture program drop postcurve
program postcurve
    args j k
    summarize step, meanonly
    local T = r(max)
    forvalues t = 0/`=max(`T', 200)' {
        quietly count if step <= `t'
        frame post curves (`j') (`k') ($RUN) (`t') (r(N) / _N)
    }
end
capture program drop experiment
program experiment, rclass
    nwclear
    quietly `0' name(g)
    local i = runiformint(1, _N)
    quietly generate byte first = _n == `i'
    quietly nwcontext g, attribute(first) stat(max) generate(near)
    quietly generate double u = runiform() if near == 1
    quietly egen pick = rank(u), unique
    quietly generate byte group = first | pick == 1
    diffuse g, start(group) threshold(1) prob(.5)
    return scalar simple = r(half)
    if $NET postcurve $NET 1
    diffuse g, start(group) threshold(2) prob(.5)
    return scalar complex = r(half)
    return scalar reached = r(share) >= .5
    if $NET postcurve $NET 2
end
frame change default
capture frame drop curves
capture frame drop results
frame create curves net rule run t share
frame create results rewire simple reached complex
set seed 12345
foreach p in 0 .01 .05 .25 1 {
    global NET = cond(`p' == 0, 1, cond(`p' == .25, 2, cond(`p' == 1, 3, 0)))
    forvalues r = 1/100 {
        global RUN `r'
        experiment nwsmall 200, k(3) prob(`p') undirected
        frame post results (`p') (r(simple)) (r(reached)) (r(complex))
    }
}
* check against the table of Chapter 17 (rows nwsmall)
frame results {
    collapse (mean) simple reached complex, by(rewire)
    list, noobs
}
frame change curves
* log scale: steps 1 to 200 (step 0 is the starting group)
keep if t >= 1 & t <= 200
* a run "took off" when it reached half the network
bysort net rule run (t): generate byte ok = share[_N] >= .5
preserve
keep if t == 200
tabulate net ok if rule == 2
restore
collapse (p10) lo = share (p50) md = share (p90) hi = share, by(net rule ok t)
local xax xscale(log range(1 200)) xlabel(1 2 5 10 20 50 100 200) xtitle("step (logarithmic scale)")
local c1 navy
local c2 orange
local c3 green
forvalues k = 1/2 {
    local areas
    local lines
    local n = 0
    local leg
    forvalues j = 1/3 {
        forvalues o = 1(-1)0 {
            quietly count if net == `j' & rule == `k' & ok == `o'
            if r(N) == 0 continue
            local ++n
            local areas `areas' (rarea lo hi t if net == `j' & rule == `k' & ok == `o', color(`c`j''%25) lwidth(none))
            local pat = cond(`o', "solid", "dash")
            local lines `lines' (line md t if net == `j' & rule == `k' & ok == `o', lcolor(`c`j'') lwidth(medthick) lpattern(`pat'))
            local lab`n' = word("ring 25%_rewired all_rewired", `j')
            local lab`n' = subinstr("`lab`n''", "_", " ", .)
        }
    }
    forvalues m = 1/`n' {
        local leg `leg' `=`n' + `m'' "`lab`m''"
    }
    * right panel: the colors are those of the left; its legend explains the line patterns,
    * with two one-point series that draw nothing
    if `k' == 2 {
        local lines `lines' (line md t in 1, lcolor(gs6) lwidth(medthick)) ///
            (line md t in 1, lcolor(gs6) lwidth(medthick) lpattern(dash))
        local leg `=2*`n' + 1' "runs that reached half" `=2*`n' + 2' "runs that stopped"
    }
    local pos = cond(`k' == 1, "pos(4)", "pos(11)")
    local ttl = cond(`k' == 1, "One adopting neighbor (simple contagion)", "Two adopting neighbors (complex contagion)")
    twoway `areas' `lines', `xax' title("`ttl'", color(black)) ytitle("share adopted") ///
           ylabel(0(.25)1) legend(order(`leg') cols(1) ring(0) `pos') ///
           scheme(s1network) name(p`k', replace)
}
graph combine p1 p2, cols(2) iscale(1) scheme(s1network) xsize(9) ysize(4)
* to save the figure, remove the asterisk in the next line
* graph export "fig17_curves.pdf", replace
frame change default
