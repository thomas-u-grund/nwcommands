* nwdiffuse simulate, model(sir) and model(sis)
* 1. deterministic cases (infection probability 1, recovery probability 0 or 1), worked out by hand;
* 2. invariants over random runs (S + I + R = n, R never decreases, SIS has no R, recovery after infection, errors);
* 3. mean epidemic curves against the exact expected curves of the discrete-time chain on a 5-node network (all 3^5 states,
*    cscripts/ref/epidemic_ref.R), within 4.5 Monte Carlo standard errors;
* 4. final size and peak of an SIR epidemic on a 30-node network against igraph::sir (continuous time) for a small time step
*    (probabilities 1 - exp(-rate * 0.02)), within 4.5 standard errors of the difference.
clear all
set more off
nwclear
local ref "cscripts/ref/epi"

* ---- 1. deterministic cases
mata: P = (0,1,0,0,0 \ 1,0,1,0,0 \ 0,1,0,1,0 \ 0,0,1,0,1 \ 0,0,0,1,0)
mata: D = (0,1,0,0 \ 0,0,1,0 \ 0,0,0,1 \ 0,0,0,0)
mata: T = (0,1 \ 1,0)
nwset, mat(P) name(path)
nwset, mat(D) name(dpath) directed
nwset, mat(T) name(two)
set obs 5
gen byte s1 = (_n == 1)
gen byte s4 = (_n == 4)
* SI on a path: everybody is infected one step after the neighbour
nwdiffuse simulate path, model(sir) beta(1) gamma(0) seedvar(s1) steps(10) generate(toa) state(st)
assert toa[1] == 1 & toa[2] == 2 & toa[3] == 3 & toa[4] == 4 & toa[5] == 5
assert st[1] == 1 & st[5] == 1
assert r(adopters) == 5 & r(lastperiod) == 5 & r(peak) == 5 & r(peakperiod) == 5 & "`r(model)'" == "sir"
assert r(beta) == 1 & r(gamma) == 0
matrix C = r(curve)
assert rowsof(C) == 11 & colsof(C) == 4
assert C[1, 2] == 4 & C[1, 3] == 1 & C[1, 4] == 0
assert C[3, 2] == 2 & C[3, 3] == 3
assert C[11, 2] == 0 & C[11, 3] == 5 & C[11, 4] == 0
* recovery in the step after infection: a travelling wave of infectious nodes
nwdiffuse simulate path, model(sir) beta(1) gamma(1) seedvar(s1) steps(8) generate(toa) recovery(trec) state(st) replace
assert toa[3] == 3 & toa[5] == 5
assert trec[1] == 2 & trec[2] == 3 & trec[5] == 6
assert st[1] == 2 & st[5] == 2
matrix C = r(curve)
forvalues t = 1/5 {
	assert C[`t', 3] == 1 & C[`t', 4] == `t' - 1
}
assert C[6, 3] == 0 & C[6, 4] == 5 & C[9, 4] == 5
assert r(peak) == 1 & r(peakperiod) == 1
* SIS with both probabilities 1 on two nodes: the infection goes back and forth, nobody is ever recovered
set obs 5
nwdiffuse simulate two, model(sis) beta(1) gamma(1) seedvar(s1) steps(6) generate(toa) recovery(trec) state(st) replace
assert toa[1] == 1 & toa[2] == 2
assert trec[1] == 6 & trec[2] == 7
matrix C = r(curve)
forvalues t = 1/7 {
	assert C[`t', 3] == 1 & C[`t', 4] == 0 & C[`t', 2] == 1
}
* the direction of the ties: a node is exposed to the nodes it has a tie to; incoming reverses it
nwdiffuse simulate dpath, model(sir) beta(1) gamma(0) seedvar(s4) steps(6) generate(toa) replace
assert toa[4] == 1 & toa[3] == 2 & toa[2] == 3 & toa[1] == 4
nwdiffuse simulate dpath, model(sir) beta(1) gamma(0) seedvar(s4) steps(6) generate(toa) replace incoming
assert toa[4] == 1 & toa[1] == .  & toa[2] == . & toa[3] == .
nwdiffuse simulate dpath, model(sir) beta(1) gamma(0) seedvar(s1) steps(6) generate(toa) replace incoming
assert toa[1] == 1 & toa[2] == 2 & toa[3] == 3 & toa[4] == 4
* spontaneous infection without seeds
nwdiffuse simulate path, model(sis) beta(.5) gamma(.5) spont(1) steps(2) generate(toa) replace
assert toa[1] == 2 & toa[5] == 2
* a seed variable and a random seed
nwdiffuse simulate path, model(sir) beta(.3) gamma(.2) nseeds(2) steps(3) seed(4) generate(toa) replace
quietly count if toa == 1
assert r(N) == 2

* ---- 2. invariants and errors
mata: EL = (1,2 \ 2,3 \ 3,4 \ 4,5 \ 5,6 \ 6,7 \ 7,8 \ 8,1 \ 1,5 \ 2,6 \ 3,7 \ 4,8)
mata:
M8 = J(8, 8, 0)
for (k = 1; k <= rows(EL); k++) {
	M8[EL[k,1], EL[k,2]] = 1
	M8[EL[k,2], EL[k,1]] = 1
}
end
nwset, mat(M8) name(ring8)
set obs 8
forvalues r = 1/60 {
	local mod = cond(mod(`r', 2), "sir", "sis")
	quietly nwdiffuse simulate ring8, model(`mod') beta(.25) gamma(.15) nseeds(2) steps(40) seed(`r') generate(toa) recovery(trec) state(st) replace
	matrix C = r(curve)
	mata: C = st_matrix("C"); st_local("bad", strofreal(any(C[., 2] + C[., 3] + C[., 4] :!= 8) | any(C[., 1] :!= (1::41))))
	assert `bad' == 0
	mata: st_local("bad", strofreal(any(C[2::41, 4] :< C[1::40, 4])))
	if "`mod'" == "sir" assert `bad' == 0
	if "`mod'" == "sis" assert sum(C[., 4]) == 0
	assert r(share) == r(adopters) / 8
	quietly count if trec <= toa & !missing(trec)
	assert r(N) == 0
	if "`mod'" == "sir" {
		quietly count if st == 2 & missing(trec)
		assert r(N) == 0
		quietly count if st == 0 & !missing(toa)
		assert r(N) == 0
	}
}
* the same seed gives the same epidemic
quietly nwdiffuse simulate ring8, model(sir) beta(.25) gamma(.15) nseeds(2) steps(40) seed(7) generate(a)
quietly nwdiffuse simulate ring8, model(sir) beta(.25) gamma(.15) nseeds(2) steps(40) seed(7) generate(b)
assert a == b | (missing(a) & missing(b))
* errors
capture nwdiffuse simulate ring8, model(sir) gamma(.2) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(1.5) gamma(.2) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(.2) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(.2) gamma(.2) prob(.2) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(.2) gamma(.2) threshold(1) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(cascade) prob(.2) beta(.2) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(threshold) threshold(1) state(zz) nseeds(1) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(.2) gamma(.2) nseeds(1) generate(q) recovery(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(.2) gamma(.2) generate(q)
assert _rc == 198
capture nwdiffuse simulate ring8, model(sir) beta(.2) gamma(.2) nseeds(1) generate(a)
assert _rc == 110
capture nwdiffuse simulate ring8, model(sir) beta(.2) gamma(.2) nseeds(1) generate(q2) recovery(a)
assert _rc == 110
capture nwdiffuse simulate ring8, model(sirs) beta(.2) gamma(.2) nseeds(1) generate(q)
assert _rc == 198

* ---- 3. exact expected curves
mata:
real scalar nwt_zmax(real matrix Mn, real matrix SE, real matrix Ex)
{
	real scalar a, b, z, d
	z = 0
	for (a = 1; a <= rows(Ex); a++) {
		for (b = 1; b <= 3; b++) {
			d = abs(Mn[a, b + 1] - Ex[a, b])
			z = max((z, (SE[a, b + 1] > 0 ? d / SE[a, b + 1] : d * 1e9)))
		}
	}
	return(z)
}
end
insheet using "`ref'/epidemic_small_edges.csv", comma names clear
mata: ES = st_data(., ("row", "col"))
mata:
M5 = J(5, 5, 0)
for (k = 1; k <= rows(ES); k++) {
	M5[ES[k,1], ES[k,2]] = 1
	M5[ES[k,2], ES[k,1]] = 1
}
end
insheet using "`ref'/epidemic_exact.csv", comma names clear
mata: EXm = st_sdata(., "model"); EXn = st_data(., ("beta", "gamma", "seed", "period", "s", "i", "r"))
clear
set obs 5
nwset, mat(M5) name(small)
local nrun 1500
local maxz 0
foreach cfg in sir sis sir2 {
	mata: ix = selectindex(EXm :== "`cfg'")
	mata: st_local("beta", strofreal(EXn[ix[1], 1], "%9.4f")); st_local("gamma", strofreal(EXn[ix[1], 2], "%9.4f"))
	mata: st_local("seed", strofreal(EXn[ix[1], 3])); st_local("steps", strofreal(rows(ix) - 1))
	local model = cond("`cfg'" == "sis", "sis", "sir")
	capture drop sd
	gen byte sd = (_n == `seed')
	mata: S1 = J(`steps' + 1, 4, 0); S2 = S1
	set seed 20261205
	forvalues r = 1/`nrun' {
		quietly nwdiffuse simulate small, model(`model') beta(`beta') gamma(`gamma') seedvar(sd) steps(`steps') generate(toa) replace
		matrix C = r(curve)
		mata: Cr = st_matrix("C"); S1 = S1 + Cr; S2 = S2 + Cr:^2
	}
	mata: Mn = S1 / `nrun'; V = S2 / `nrun' - Mn:^2; SE = sqrt(V :* (V :> 0) / `nrun')
	mata: Ex = EXn[ix, 5..7]
	mata: st_local("z", strofreal(nwt_zmax(Mn, SE, Ex)))
		di as txt "`cfg': largest deviation from the exact expectation: " as res %5.2f `z' as txt " standard errors"
	assert `z' < 4.5
	if "`cfg'" == "sis" mata: assert(all(Ex[., 3] :== 0))
	if `z' > `maxz' local maxz = `z'
}

* ---- 4. igraph::sir
insheet using "`ref'/epidemic_gnp_edges.csv", comma names clear
mata: EG = st_data(., ("i", "j"))
mata:
MG = J(30, 30, 0)
for (k = 1; k <= rows(EG); k++) {
	MG[EG[k,1], EG[k,2]] = 1
	MG[EG[k,2], EG[k,1]] = 1
}
end
insheet using "`ref'/epidemic_igraph.csv", comma names clear
foreach v in beta_step gamma_step finalsize_mean finalsize_se peak_mean peak_se {
	local `v' = `v'[1]
}
clear
set obs 30
nwset, mat(MG) name(gnp)
local nrun 1500
mata: FS = J(`nrun', 1, .); PK = FS
set seed 4711
forvalues r = 1/`nrun' {
	quietly nwdiffuse simulate gnp, model(sir) beta(`beta_step') gamma(`gamma_step') nseeds(1) steps(4000) generate(toa) replace
	local ad = r(adopters)
	local pk = r(peak)
	matrix C = r(curve)
	assert C[4001, 3] == 0
	mata: FS[`r'] = `ad'; PK[`r'] = `pk'
}
mata: st_local("fm", strofreal(mean(FS))); st_local("fse", strofreal(sqrt(variance(FS) / `nrun')))
mata: st_local("pm", strofreal(mean(PK))); st_local("pse", strofreal(sqrt(variance(PK) / `nrun')))
local zf = (`fm' - `finalsize_mean') / sqrt(`fse'^2 + `finalsize_se'^2)
local zp = (`pm' - `peak_mean') / sqrt(`pse'^2 + `peak_se'^2)
di as txt "final size: nwdiffuse " as res %6.2f `fm' as txt " (se " %5.3f `fse' "), igraph " %6.2f `finalsize_mean' " (se " %5.3f `finalsize_se' ")"
di as txt "peak:       nwdiffuse " as res %6.2f `pm' as txt " (se " %5.3f `pse' "), igraph " %6.2f `peak_mean' " (se " %5.3f `peak_se' ")"
assert abs(`fm' - `finalsize_mean') < 4.5 * sqrt(`fse'^2 + `finalsize_se'^2)
assert abs(`pm' - `peak_mean') < 4.5 * sqrt(`pse'^2 + `peak_se'^2)

* ---- 5. replications and the plot
clear
set obs 30
set graphics off
* replications: the mean curve, its band, the means of the final size and of the peak
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) reps(40) generate(toa) replace
assert r(reps) == 40
matrix C = r(curve)
matrix LO = r(curve_lo)
matrix HI = r(curve_hi)
assert rowsof(C) == 61 & colsof(C) == 4 & rowsof(LO) == 61 & rowsof(HI) == 61
mata: C = st_matrix("C"); LO = st_matrix("LO"); HI = st_matrix("HI")
mata: assert(all(LO :<= HI))
mata: assert(all(abs(C[., 2] + C[., 3] + C[., 4] :- 30) :< 1e-9))
mata: assert(C[1, 3] == 2 & C[1, 2] == 28 & LO[1, 3] == 2 & HI[1, 3] == 2)
assert r(mean_adopters) >= 2 & r(mean_adopters) <= 30 & r(mean_peak) >= 2
* one replication is what it was without reps()
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(a) replace
local ad1 = r(adopters)
matrix C1 = r(curve)
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) reps(1) generate(b) replace
assert a == b | (missing(a) & missing(b))
assert r(adopters) == `ad1'
assert mreldif(C1, r(curve)) == 0
* plotting changes nothing
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace plot
assert a == c | (missing(a) & missing(c))
assert r(adopters) == `ad1'
assert mreldif(C1, r(curve)) == 0
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace reps(5) plot
local rs = r(reps)
assert `rs' == 5
* the graph: unnamed without name(), saving() and export(); name() is replaced; saving() and export() write files
capture graph drop _all
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace plot
quietly graph dir
assert strtrim("`r(list)'") == "Graph"
graph drop _all
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace plot name(epig)
quietly graph dir
assert strtrim("`r(list)'") == "epig"
graph drop _all
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace plot name(epig)
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace plot(proportion) name(epig, replace) title("Replaced")
quietly graph dir
assert strtrim("`r(list)'") == "epig"
quietly nwdiffuse simulate gnp, model(sis) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) reps(8) generate(c) replace plot name(epis)
quietly graph dir
assert wordcount("`r(list)'") == 2
local gph "epi_test_graph"
local png "epi_test_graph"
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) generate(c) replace plot saving("`gph'.gph") export("`png'.png", width(700))
confirm file "`gph'.gph"
confirm file "`png'.png"
quietly nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) steps(60) seed(5) reps(6) generate(c) replace plot(counts) saving("`gph'2.gph", replace)
confirm file "`gph'2.gph"
* errors: the graph options need plot; plot belongs to sir and sis; unknown plot type; unknown options
capture nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) generate(c) replace name(zz)
assert _rc == 198
capture nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) generate(c) replace saving("`gph'3.gph")
assert _rc == 198
capture nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) generate(c) replace ytitle(x)
assert _rc == 198
capture nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) generate(c) replace plot(cumulative)
assert _rc == 198
capture nwdiffuse simulate gnp, model(cascade) prob(.1) nseeds(2) generate(c) replace plot
assert _rc == 198
capture nwdiffuse simulate gnp, model(cascade) prob(.1) nseeds(2) generate(c) replace reps(3)
assert _rc == 198
capture nwdiffuse simulate gnp, model(sir) beta(.1) gamma(.2) nseeds(2) generate(c) replace reps(0)
assert _rc == 198
graph drop _all
foreach x in epi_test_graph.gph epi_test_graph2.gph epi_test_graph.png {
	capture erase `x'
}
di as res "test_nwdiffuse_epidemic: PASS"
