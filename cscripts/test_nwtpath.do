cscript

do unw_core.do

* nwtpath: hand-computed examples, error paths, temporal betweenness against a brute-force enumeration of the paths
* (cscripts/tsna_fixture/make_betw_fixture.py), closeness against the elapsed times of tsna. The comparison of the
* times, steps, reachable sets and durations with tsna is in test_nwtpath_tsna.do. Every difference stops the test.

mata:
/* nodes (labels n#) whose betweenness differs from column 3 of the expected values of the network cs */
real scalar tp_betwcmp(real matrix EXP, real scalar cs, string colvector nm, real colvector bb)
{
	real matrix e
	real scalar i, nbad
	nbad = 0
	for (i = 1; i <= rows(nm); i++) {
		e = select(EXP, (EXP[., 1] :== cs) :& (EXP[., 2] :== strtoreal(substr(nm[i], 2, .))))
		if (abs(e[1, 3] - bb[i]) > 1e-9) {
			nbad++
			printf("node %s: enumeration %g, nwtpath %g\n", nm[i], e[1, 3], bb[i])
		}
	}
	return(nbad)
}
end

* ---- a chain of contacts (undirected events): A-B at 1, B-C at 2, C-D at 2, D-E at 4
clear
input str5 a str5 b t
"A" "B" 1
"B" "C" 2
"C" "D" 2
"D" "E" 4
end
nwset a b, eventtime(t) name(ev) undirected

* no step time: B-C and C-D at the same time form a chain
nwtpath ev, generate(p0) matrix(M0)
assert r(contacts) == 4
assert r(start) == 1
assert r(end) == 4
assert r(steptime) == 0
* A reaches B at 1 and C and D at 2, E at 4
assert M0[1, 2] == 0 & M0[1, 3] == 1 & M0[1, 4] == 1 & M0[1, 5] == 3
assert p0_reach[1] == 5
* nobody comes back in time: E reaches D only
assert p0_reach[5] == 2
sort _nwnode
assert p0_reach[5] == 2

* step time 0.5, window 0 to 10
nwtpath ev, generate(p1) start(0) end(10) steptime(0.5) betweenness matrix(M1)
sort _nwnode
assert reldif(M1[1, 2], 1.5) < 1e-12 & reldif(M1[1, 3], 2.5) < 1e-12
assert missing(M1[1, 4]) & missing(M1[1, 5])
assert reldif(M1[3, 5], 4.5) < 1e-12
assert p1_reach[1] == 3 & p1_reach[2] == 3 & p1_reach[3] == 4 & p1_reach[4] == 3 & p1_reach[5] == 2
assert p1_reachback[1] == 2 & p1_reachback[2] == 3 & p1_reachback[3] == 4 & p1_reachback[4] == 3 & p1_reachback[5] == 3
* closeness: (r-1)/(n-1) * (r-1)/sum of the elapsed times
assert reldif(p1_close[1], (2/4) * (2/4)) < 1e-12
assert reldif(p1_close[3], (3/4) * (3/9.5)) < 1e-12
* betweenness: A to C goes through B; C to E goes through D (each ordered pair, halved in an undirected network)
assert reldif(p1_betw[2], 0.5) < 1e-12 & reldif(p1_betw[4], 0.5) < 1e-12
assert p1_betw[1] == 0 & p1_betw[3] == 0 & p1_betw[5] == 0

* a single source: elapsed time and steps of the earliest path
nwtpath ev, generate(p2) start(0) end(10) steptime(0.5) from(A)
sort _nwnode
assert p2_tdist[1] == 0 & p2_steps[1] == 0
assert reldif(p2_tdist[2], 1.5) < 1e-12 & p2_steps[2] == 1
assert reldif(p2_tdist[3], 2.5) < 1e-12 & p2_steps[3] == 2
assert missing(p2_tdist[4]) & missing(p2_steps[5])
nwtpath ev, generate(p2) start(0) end(10) steptime(0.5) from(A) replace
* a window that ends before the contacts: nobody is reached
nwtpath ev, generate(p3) start(0) end(1)
assert p3_reach[1] == 1 & p3_reach[2] == 1
* start after the first contact
nwtpath ev, generate(p3) start(2) replace
sort _nwnode
assert p3_reach[1] == 1 & p3_reach[2] == 4

* durations of events are zero, the spells are counted
nwtpath ev, generate(p4) duration
sort _nwnode
assert p4_tied[2] == 0 & p4_spells[1] == 1 & p4_spells[2] == 2 & p4_spells[3] == 2
assert r(spells) == 4 & r(duration) == 0

* ---- intervals, open end, directed
clear
input str5 a str5 b s e
"A" "B" 1 3
"B" "C" 2 2.5
"C" "D" 6 .
"D" "A" 0 1
end
nwset a b, interval(s e) name(iv)
nwtpath iv, generate(q) duration matrix(Q)
sort _nwnode
* A reaches B at 1, C at 2, D at 6; D reaches A at 0 (the start)
assert q_reach[1] == 4 & q_reach[4] == 4
assert Q[1, 3] == 2 & Q[1, 4] == 6
* tied: A sends a tie of length 2, C sends one that is open and counts up to the last time (6)
assert q_tiedout[1] == 2 & q_tiedout[2] == 0.5 & q_tiedout[3] == 0 & q_tiedout[4] == 1
assert q_tiedin[2] == 2 & q_spellsout[1] == 1
assert r(spells) == 4

* a departure must precede the end of an interval
nwtpath iv, generate(q2) start(2.5) end(7) replace
sort _nwnode
assert q2_reach[1] == 2 & q2_reach[2] == 1

* ---- snapshots
clear
input str5 ego str5 alter wave
"A" "B" 1
"B" "C" 2
"A" "C" 3
end
nwset ego alter wave, time(wave) name(sn) undirected
nwtpath sn, generate(r) 
sort _nwnode
assert r_reach[1] == 3 & r_reach[2] == 3 & r_reach[3] == 3
nwtpath sn, generate(r) start(2) replace
sort _nwnode
assert r_reach[1] == 2 & r_reach[2] == 3 & r_reach[3] == 3

* ---- error paths
capture nwtpath sn
assert _rc == 198
capture nwtpath sn, generate(r)
assert _rc == 110
capture nwtpath sn, generate(r) replace steptime(-1)
assert _rc == 198
capture nwtpath sn, generate(r) replace betweenness
assert _rc == 198
capture nwtpath iv, generate(r2) betweenness steptime(1)
assert _rc == 198
capture nwtpath ev, generate(r2) from(Z)
assert _rc == 198
capture nwtpath ev, generate(r2) start(5) end(3)
assert _rc == 198
capture nwtpath ev, from(A)
assert _rc == 198
capture nwtpath ev, generate(r2 r3)
assert _rc == 198

clear
input str5 a str5 b
"A" "B"
"B" "C"
end
nwset a b, edgelist name(st)
capture nwtpath st, generate(z)
assert _rc == 198
nwclear
clear
input str5 a str5 b t
"A" "B" 1
end
nwset a b, eventtime(t) name(one)
nwtpath one, generate(z)
assert z_reach[1] == 2
* all reached at once: no elapsed time, closeness is missing; with a step time it is 1
assert missing(z_close[1])
nwtpath one, generate(z) replace steptime(1)
assert reldif(z_close[1], 1) < 1e-12 & missing(z_close[2])

* ---- temporal betweenness against the brute-force enumeration of the paths
local fx "cscripts/tsna_fixture"
set type double
import delimited "`fx'/betw_expected.csv", clear case(preserve)
mata: EXP = st_data(., ("case", "node", "betw"))
local ncomp 0
forvalues cs = 1/6 {
	nwclear
	import delimited "`fx'/betw_contacts.csv", clear case(preserve)
	keep if case == `cs'
	local dir = directed[1]
	local dl = delta[1]
	local t0 = t0[1]
	local t1 = t1[1]
	gen str6 ego = "n" + string(tail)
	gen str6 alter = "n" + string(head)
	local und = cond(`dir', "", "undirected")
	nwset ego alter, eventtime(t) name(g) dropvars `und'
	nwtpath g, generate(b) betweenness start(`t0') end(`t1') steptime(`dl')
	mata: nm = st_sdata((1, st_nobs()), "_nwnode")
	mata: nm = nm[selectindex(nm :!= "")]
	mata: bb = st_data((1, rows(nm)), "b_betw")
	mata: st_numscalar("bad", 0)
	mata: st_numscalar("bad", tp_betwcmp(EXP, `cs', nm, bb))
	mata: st_numscalar("tot", sum(bb))
	di "network `cs' (steptime `dl', directed `dir'): nodes with a betweenness that differs from the enumeration: " scalar(bad) ", sum of betweenness " scalar(tot)
	assert scalar(bad) == 0
	assert scalar(tot) > 0
	local ++ncomp
}
di "temporal betweenness equals the enumeration of the paths in `ncomp' networks"

* ---- a medium network: runs, and the reachable sets are consistent
nwclear
clear
set seed 4711
set obs 6000
gen int i = ceil(runiform() * 800)
gen int j = ceil(runiform() * 800)
drop if i == j
gen double t = ceil(runiform() * 50)
gen str6 ego = "n" + string(i)
gen str6 alter = "n" + string(j)
nwset ego alter, eventtime(t) name(big) dropvars
timer clear 1
timer on 1
nwtpath big, generate(bb) steptime(1) betweenness
timer off 1
qui timer list 1
di "800 nodes, 5900 events, betweenness included: " r(t1) " seconds"
* the sum of the sizes of the forward sets equals the sum of the sizes of the backward sets
qui su bb_reach
local s1 = r(sum)
qui su bb_reachback
assert r(sum) == `s1'
assert bb_reach >= 1 & bb_reach <= 800 if bb_reach < .
qui su bb_betw
assert r(min) >= 0

* ---- a two-mode network is refused with error 6088
clear
set obs 6
gen pp = ceil(_n/2)
gen oo = mod(_n,3)+1
gen tt = _n
nwset pp oo, twomode name(tpm) eventtime(tt)
capture nwtpath tpm, generate(zz)
assert _rc == 6088

di "test_nwtpath passed"
