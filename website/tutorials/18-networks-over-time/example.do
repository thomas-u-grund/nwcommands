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

* 2. Reachable sets in a real event network: emails in a company, first two weeks
* (Nurek and Michalski 2020, CC0; time = days since 1 January 2010)
nwwebuse manufacturing, nwclear
keep if t < 14
nwset sender receiver, directed eventtime(t) name(mail)
nwsummarize mail

* the static network: who can reach whom if the order of time is ignored
nwreach mail
quietly nwdegree _reach, generate(sreach_out sreach_in)
summarize sreach_out

* the reporting hierarchy of the company: level = steps below the CEO
rename _nwnode label
merge 1:1 label using "https://nwcommands.org/examples/manufacturing_nodes.dta", keep(master match) nogenerate
rename label _nwnode

* paths that follow time, over the two weeks (start at day 0)
nwtpath mail, generate(all) start(0)
summarize all_reach all_reachback
return list

* how far does an email sent at day 7 get within one day, and within a week?
nwtpath mail, generate(day) start(7) end(8)
nwtpath mail, generate(wk2) start(7) end(14)
nwtpath mail, generate(wk1) start(0) end(7)
summarize day_reach wk1_reach wk2_reach

* the earliest path from one employee
local who = _nwnode[1]
nwtpath mail, generate(fr) start(0) from(`who')
display "Earliest paths from employee `who'"
summarize fr_tdist fr_steps

* 3. Closeness and betweenness: reading and passing on an email takes an hour (0.04 days)
nwtpath mail, generate(tp) start(0) steptime(0.04) betweenness
summarize tp_reach tp_reachback tp_close tp_closeback tp_betw
tabstat tp_reach tp_close tp_betw, by(level) statistics(n mean max)
quietly nwdegree mail, generate(od id)
correlate tp_reach tp_close tp_betw od id
graph hbox tp_betw, over(level) scheme(s1mono) ///
    ytitle("Temporal betweenness") b1title("Level in the reporting hierarchy (0 = CEO)")
graph export "plot_tpath_betweenness.svg", replace
twoway (scatter tp_close od, mcolor(navy%60)) (lfit tp_close od, lcolor(maroon)), ///
    scheme(s1mono) xtitle("Number of different colleagues emailed") ///
    ytitle("Temporal closeness") legend(off)
graph export "plot_tpath_scatter.svg", replace
gsort -tp_betw
list _nwnode level division tp_betw tp_close tp_reach od id in 1/5, noobs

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
