* nwcommands tutorial 18: networks over time
* Requires the core nwcommands.
nwwebuse glasgow, nwclear

* 1. Three waves of the same friendship network
nwsummarize glasgow1
nwsummarize glasgow2
nwsummarize glasgow3

* 2. How much did the ties change between waves?
nwturnover glasgow1 glasgow2, generate(stab12)
return list
nwturnover glasgow2 glasgow3, generate(stab23)
summarize stab12 stab23

* 3. Is the change in the same direction as the correlation?
nwcorrelate glasgow1 glasgow2
nwcorrelate glasgow2 glasgow3

* 4. A temporal edge list: one network, tie times as data
clear
input ego alter wave
1 2 1
2 3 1
1 3 2
2 3 2
3 4 3
end
nwset ego alter, time(wave) name(mynet)
nwattime mynet, at(1) name(t1)
nwattime mynet, at(2) name(t2)
nwsummarize t2
nwattime mynet, at(3) name(t3)
nwturnover t1 t2, generate(stab_t12)

* ===== Part 2: time-respecting paths with nwtpath =====
* 1. A path that does not follow time
clear
input str1 a str1 b t
"A" "B" 2
"B" "C" 1
end
nwset a b, eventtime(t) name(toy) directed
nwtpath toy, generate(tp) from(A) matrix(M)
matrix list M
list _nwnode tp_reach tp_reachback tp_tdist tp_steps in 1/3

* the same events, the order of the two events reversed
clear
input str1 a str1 b t
"A" "B" 1
"B" "C" 2
end
nwset a b, eventtime(t) name(toy2) directed
nwtpath toy2, generate(tq) from(A) matrix(M2)
matrix list M2

* ties at the same time, and the step time
clear
input str1 a str1 b t
"A" "B" 2
"B" "C" 2
end
nwset a b, eventtime(t) name(toy3) directed
nwtpath toy3, generate(t0) from(A)
nwtpath toy3, generate(t1) from(A) steptime(1)
list _nwnode t0_tdist t1_tdist in 1/3

* 2. Reachable sets in the three waves of the Glasgow study
nwwebuse glasgow, nwclear
tempfile nodes all
quietly save `nodes'
quietly forvalues w = 1/3 {
    nwtoedge glasgow`w', ego(from) alter(to) compress
    keep if glasgow`w' == 1 & from != to
    keep from to
    gen wave = `w'
    if `w' > 1 append using `all'
    save `all', replace
    use `nodes', clear
}
use `all', clear
nwset from to, time(wave) name(gl) directed
merge 1:1 _nwnode using `nodes', nogenerate
nwsummarize gl

nwtpath gl, generate(free)
nwtpath gl, generate(tp) steptime(1) betweenness
summarize free_reach free_reachback tp_reach tp_reachback

forvalues s = 1/3 {
    quietly nwtpath gl, generate(s`s') start(`s') steptime(1)
    display "start at wave `s': mean reach = " %5.2f r(mean_reach)
}

nwtpath gl, generate(fr) from(n1) steptime(1)
list _nwnode fr_tdist fr_steps if fr_tdist < ., noobs

* 3. Closeness and betweenness
quietly nwdegree glasgow1, generate(od1 id1)
correlate tp_reach tp_close od1 id1 tp_betw
nwplot glasgow1, size(tp_reach) color(smoke1) scheme(s1network) export("plot_tpath_reach.svg") replace
twoway (scatter tp_reach od1, jitter(2) mcolor(navy%60)) (lfit tp_reach od1, lcolor(maroon)), ///
    scheme(s1mono) xtitle("Friends named in wave 1 (outdegree)") ///
    ytitle("Pupils reached (temporal path)") legend(off)
graph export "plot_tpath_scatter.svg", replace
gsort -tp_betw
list _nwnode tp_betw tp_close tp_reach od1 id1 in 1/5, noobs

* 4. Tie duration and spells: a small made-up network with intervals
clear
input str1 a str1 b start end
"A" "B" 1 4
"B" "C" 3 6
"A" "B" 5 7
"C" "D" 6 8
end
nwset a b, interval(start end) name(spells) undirected
nwtpath spells, generate(sp) duration
return list
list _nwnode sp_tied sp_spells sp_reach in 1/4, noobs
nwtpath spells, generate(sq) duration end(5)
list _nwnode sq_tied sq_spells sq_reach in 1/4, noobs
