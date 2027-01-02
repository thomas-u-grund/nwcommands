* nwcommands tutorial 24: events and time windows
* Requires the core nwcommands.

* 1. An event network: e-mails in a company, first two weeks
* (Nurek and Michalski 2020, CC0; time = days since 1 January 2010)
nwwebuse manufacturing, nwclear
keep if t < 14
summarize t
local t0 = r(min)
nwset sender receiver, directed eventtime(t) name(mail)
nwsummarize mail

* 2. Looking at the events
nwplotevents mail, top(25) from(3) to(5) scheme(s1mono) ///
    xtitle("Days since 1 January 2010") export(plot_events_timeline.svg)
nwplotevents mail, arc top(25) from(4) to(5) scheme(s1mono) ///
    export(plot_events_arc.svg)
return list

* 3. Slicing time: a moment, a window, an aggregate
display %9.6f `t0'
nwattime mail, at(`t0') name(moment)
nwattime mail, from(7) to(8) name(friday)
nwsummarize friday
nwattime mail, from(7) to(8) aggregate(count) name(friday_n)
nwsummarize friday_n
nwattime mail, from(8) to(10) name(weekend)
nwattime mail, from(10) to(14) name(week2)
nwsummarize week2

* a window of a network with durations: rule(any) and rule(all)
preserve
clear
input str1 a str1 b start end
"A" "B" 1 4
"B" "C" 3 6
"A" "C" 5 9
"C" "D" 6 8
end
nwset a b, interval(start end) name(spells) undirected
nwattime spells, from(3) to(6) rule(any) name(w_any)
nwattime spells, from(3) to(6) rule(all) name(w_all)
restore

* 4. A series of windows: nwtseries
nwtseries mail, width(1) from(3) to(14) stats(ties density meandegree lcc components) clear
list tfrom ties density meandegree lcc components, noobs sep(7)
generate day = tfrom
twoway (bar ties day, barwidth(.8) color(navy%60)) (line lcc day, lcolor(maroon)), ///
    scheme(s1mono) xlabel(3(1)13) xtitle("Days since 1 January 2010 (3 = Monday 4 January)") ///
    ytitle("Number") legend(order(1 "Distinct sender-receiver pairs" 2 "Largest component (nodes)") rows(1))
graph export "plot_tseries_ties.svg", replace

* a moving window: two days wide, moved by one day
nwtseries mail, width(2) step(1) from(3) to(14) stats(ties density) clear
list tfrom tto ties density in 1/6, noobs

* 5. Node level: who is active when?
nwtseries mail, width(1) from(3) to(14) nstats(degree betweenness) clear
describe
summarize degree betweenness
preserve
collapse (sum) degree, by(label)
gsort -degree
list label degree in 1/5, noobs
local a1 = label[1]
local a2 = label[2]
local a3 = label[3]
restore
twoway (line degree tfrom if label == "`a1'", lpattern(solid)) ///
    (line degree tfrom if label == "`a2'", lpattern(dash)) ///
    (line degree tfrom if label == "`a3'", lpattern(shortdash)), scheme(s1mono) xlabel(3(1)13) ///
    xtitle("Days since 1 January 2010 (3 = Monday 4 January)") ytitle("Degree in the day") ///
    legend(order(1 "`a1'" 2 "`a2'" 3 "`a3'") rows(1))
graph export "plot_tseries_nodes.svg", replace
list tfrom degree betweenness if label == "`a1'" & tfrom >= 3 & tfrom < 8, noobs
list tfrom degree if label == "`a2'", noobs

* 6. From one window to the next
nwtseries mail, width(1) from(3) to(8) stats(ties stable formed jaccard persistence) clear
list tfrom ties stable formed jaccard persistence, noobs

* 7. More statistics, and growing windows
nwtseries mail, width(1) from(3) to(8) stats(reciprocity transitivity avgpath) clear
list tfrom reciprocity transitivity avgpath, noobs

nwtseries mail, width(1) from(3) to(8) cumulative stats(ties density lcc) clear
list tto ties density lcc, noobs
