cscript

do unw_core.do

* Edge cases of nwtpath and nwmultiplex (found by edge testing of core 3.48): regression tests of every bug fixed, and a
* fuzz comparison of nwtpath with an independent reference (cscripts/edge_fixture/make_tpath_oracle.py).
* Every difference stops the test.

set type double
local fx "cscripts/edge_fixture"

* ======================================================================== nwtpath
* ---- a time that is not a short decimal (2/3) is the start of the window: the event at the first time is used
clear
set obs 1
gen str3 a = "A"
gen str3 b = "B"
gen double t = 2/3
nwset a b, eventtime(t) name(f1) undirected
nwtpath f1, generate(x) matrix(M)
assert r(start) == 2/3
assert x_reach[1] == 2 & x_reach[2] == 2
assert M[1, 2] == 0
nwtpath f1, generate(x) replace start(0.66666666666666663) end(1)
assert r(start) == 2/3
assert x_reach[1] == 2
nwclear

* ---- one tie with an open end (no end time at all in the data): no conformability error
foreach d in directed undirected {
	clear
	set obs 1
	gen str3 a = "n4"
	gen str3 b = "n1"
	gen double s = 5
	gen double e = .
	nwset a b, interval(s e) name(g) `d' dropvars
	nwtpath g, generate(z) duration matrix(M) from(n4) replace
	assert r(contacts) == 1 & r(start) == 5 & r(end) == 5
	assert z_reach[1] == 2 | z_reach[2] == 2
	nwdrop g
}

* ---- steps of the earliest path: the fewest steps among all paths that arrive first, also when a node is reached
*      earlier by a longer path (A reaches U at 1 by five steps and at 3 by one step; U-V at 4)
clear
input str3 a str3 b double t
A X1 1
X1 X2 1
X2 X3 1
X3 X4 1
X4 U 1
A U 3
U V 4
end
nwset a b, eventtime(t) name(g) undirected
nwtpath g, generate(x) from(A) replace
sort _nwnode
assert x_steps[2] == 5 & x_tdist[2] == 0
assert x_steps[3] == 2 & x_tdist[3] == 3
nwdrop g
clear
input str3 a str3 b double s double e
A X1 1 2
X1 X2 1 2
X2 X3 1 2
X3 X4 1 2
X4 U 1 2
A U 3 3.5
U V 4 5
end
nwset a b, interval(s e) name(g) undirected
nwtpath g, generate(x) from(A) replace
sort _nwnode
assert x_steps[2] == 5 & x_steps[3] == 2 & x_tdist[3] == 3
nwdrop g

* ---- a tie that ends before it starts has no duration and is no spell
clear
input str3 a str3 b double s double e
A B 1 5
B C 7 2
C D 3 4
end
nwset a b, interval(s e) name(g) directed dropvars
nwtpath g, generate(z) duration end(10)
assert r(duration) == 5
assert r(spells) == 2
nwdrop g

* ---- fuzz: 160 random temporal networks against the independent reference (reach sets, closeness, all elapsed times, steps of
*      the path from one node, tie durations, betweenness)
import delimited "`fx'/tpath_exp.csv", clear case(preserve)
mata: EXP = st_data(., ("case", "node", "reach", "reachback", "close", "closeback", "betw", "tdist", "steps", "tied", "spells", "tiedin", "spellsin"))
import delimited "`fx'/tpath_expm.csv", clear case(preserve)
mata: EXPM = st_data(., ("case", "i", "j", "val"))
mata:
/* number of differing values: EXP columns 3..13 against the variables (R = results of the nodes ids), M against EXPM */
real scalar tp_fuzzcmp(real matrix EXP, real matrix EXPM, real scalar cs, real colvector ids, real matrix R, real matrix M, real scalar dirn)
{
	real matrix e, em
	real colvector r
	real scalar i, j, c, nbad, a, b
	nbad = 0
	e = select(EXP, EXP[., 1] :== cs)
	em = select(EXPM, EXPM[., 1] :== cs)
	if (rows(e) != rows(ids)) {
		printf("case %g: %g nodes, expected %g\n", cs, rows(ids), rows(e))
		return(1000)
	}
	for (i = 1; i <= rows(ids); i++) {
		r = selectindex(e[., 2] :== ids[i])
		if (rows(r) != 1) {
			nbad++
			continue
		}
		for (c = 1; c <= 11; c++) {
			if (!dirn & c >= 10) continue
			a = R[i, c]
			b = e[r, c + 2]
			if ((a >= .) != (b >= .)) {
				nbad++
				printf("case %g node %g column %g: %g, expected %g\n", cs, ids[i], c, a, b)
			}
			else if (a < . & abs(a - b) > 1e-7 * max((1, abs(b)))) {
				nbad++
				printf("case %g node %g column %g: %g, expected %g\n", cs, ids[i], c, a, b)
			}
		}
		for (j = 1; j <= rows(ids); j++) {
			r = selectindex((em[., 2] :== ids[i]) :& (em[., 3] :== ids[j]))
			a = M[i, j]
			b = em[r, 4]
			if ((a >= .) != (b >= .)) {
				nbad++
				printf("case %g matrix %g,%g: %g, expected %g\n", cs, ids[i], ids[j], a, b)
			}
			else if (a < . & abs(a - b) > 1e-7 * max((1, abs(b)))) {
				nbad++
				printf("case %g matrix %g,%g: %g, expected %g\n", cs, ids[i], ids[j], a, b)
			}
		}
	}
	return(nbad)
}
end
import delimited "`fx'/tpath_cases.csv", clear case(preserve) stringcols(8)
tempfile cases
save `cases'
levelsof case, local(cl)
local ncases 0
local nskip 0
foreach c of local cl {
	nwclear
	use `cases', clear
	keep if case == `c'
	local kind = kind[1]
	local dir = directed[1]
	local dl = strofreal(delta[1], "%21.17g")
	local t0 = strofreal(t0[1], "%21.17g")
	local t1 = strofreal(t1[1], "%21.17g")
	local src = src[1]
	gen str8 ego = "n" + string(a)
	gen str8 alter = "n" + string(b)
	local dopt = cond(`dir', "directed", "undirected")
	* networks made only of self-loops cannot be declared
	if "`kind'" == "ev" capture nwset ego alter, eventtime(s) name(g) dropvars `dopt'
	else if "`kind'" == "snap" capture nwset ego alter, time(s) name(g) dropvars `dopt'
	else capture nwset ego alter, interval(s e) name(g) dropvars `dopt'
	if _rc {
		local ++nskip
		continue
	}
	local opts "generate(z) steptime(`dl') from(n`src') duration matrix(M) replace"
	if "`t0'" != "." local opts "`opts' start(`t0')"
	if "`t1'" != "." local opts "`opts' end(`t1')"
	if "`kind'" != "int" & `dl' > 0 local opts "`opts' betweenness"
	nwtpath g, `opts'
	local nn = r(nodes)
	if "`kind'" == "int" | `dl' <= 0 gen double z_betw = .
	if `dir' == 0 {
		gen double z_tiedout = z_tied
		gen double z_spellsout = z_spells
		gen double z_tiedin = .
		gen double z_spellsin = .
	}
	mata: nm = st_sdata((1, `nn'), "_nwnode")
	mata: R = st_data((1, `nn'), ("z_reach", "z_reachback", "z_close", "z_closeback", "z_betw", "z_tdist", "z_steps", "z_tiedout", "z_spellsout", "z_tiedin", "z_spellsin"))
	mata: st_numscalar("bad", tp_fuzzcmp(EXP, EXPM, `c', strtoreal(substr(nm, 2, .)), R, st_matrix("M"), `dir'))
	if scalar(bad) > 0 di "case `c' (`kind', directed `dir'): " scalar(bad) " differences"
	assert scalar(bad) == 0
	local ++ncases
	nwdrop g
}
di "nwtpath: `ncases' random temporal networks agree with the reference (`nskip' made only of self-loops skipped)"
assert `ncases' > 120

* ---- repeated calls give identical results; the order of the events and of the node names does not matter
clear
set seed 77
set obs 300
gen str5 ego = "n" + string(ceil(runiform() * 40))
gen str5 alter = "n" + string(ceil(runiform() * 40))
drop if ego == alter
gen double t = ceil(runiform() * 50)
gen long order0 = _n
tempfile base
save `base'
nwset ego alter, eventtime(t) name(g1) undirected dropvars
nwtpath g1, generate(p) steptime(0.5) betweenness matrix(M1)
mata: nmA = st_sdata((1, st_nobs()), "_nwnode"); nmA = nmA[selectindex(nmA :!= "")]
mata: RA = st_data((1, rows(nmA)), ("p_reach", "p_reachback", "p_close", "p_closeback", "p_betw"))
mata: MA = st_matrix("M1")
nwtpath g1, generate(p) steptime(0.5) betweenness matrix(M2) replace
mata: RB = st_data((1, rows(nmA)), ("p_reach", "p_reachback", "p_close", "p_closeback", "p_betw"))
mata: assert(all(RA :== RB) | all((RA :== RB) :| (RA :>= . :& RB :>= .)))
assert mreldif(M1, M2) == 0
nwclear
use `base', clear
gen double u = runiform()
sort u
nwset ego alter, eventtime(t) name(g2) undirected dropvars
nwtpath g2, generate(p) steptime(0.5) betweenness matrix(M3)
mata: nmC = st_sdata((1, st_nobs()), "_nwnode"); nmC = nmC[selectindex(nmC :!= "")]
mata: RC = st_data((1, rows(nmC)), ("p_reach", "p_reachback", "p_close", "p_closeback", "p_betw"))
mata: pa = order(nmA, 1); pc = order(nmC, 1)
mata: assert(nmA[pa] == nmC[pc])
mata: A2 = RA[pa, .]; C2 = RC[pc, .]
mata: assert(all((abs(A2 - C2) :< 1e-9) :| (A2 :>= . :& C2 :>= .)))
di "nwtpath: repeated calls and a permutation of the events and nodes give the same numbers"
nwclear

* ---- errors
clear
set obs 3
gen str3 a = word("A B C", _n)
gen str3 b = word("B C D", _n)
gen double t = _n
nwset a b, eventtime(t) name(g) undirected dropvars
capture nwtpath g, generate(q) from(ZZ)
assert _rc == 198
capture nwtpath g, generate(q) start(5) end(2)
assert _rc == 198
capture nwtpath g, generate(q) steptime(-1)
assert _rc == 198
capture nwtpath g, generate(q) betweenness
assert _rc == 198
nwtpath g, generate(q)
capture nwtpath g, generate(q)
assert _rc == 110
nwtpath g, generate(q) replace
* a window before and after all events: nobody reaches anybody, closeness missing
nwtpath g, generate(w) start(10) end(20)
assert w_reach[1] == 1 & missing(w_close[1])
nwtpath g, generate(w2) start(-10) end(0)
assert w2_reach[1] == 1
nwclear
clear
set obs 2
gen str3 a = word("A B", _n)
gen str3 b = "X"
gen double t = _n
nwset a b, twomode eventtime(t) name(tm)
capture nwtpath tm, generate(zz)
assert _rc == 6088
nwclear

* ======================================================================== nwmultiplex
* ---- fuzz: 64 random layer sets (2 to 12 nodes, 2 to 12 layers, directed and undirected, empty, complete and identical layers)
*      against multinet (cscripts/edge_fixture/make_mx_fixture.R)
nwclear
import delimited "`fx'/mx_layers.csv", clear case(preserve)
mata: LAY = st_data(., ("case", "layer", "i", "j"))
import delimited "`fx'/mx_cases.csv", clear case(preserve)
mata: CS = st_data(., ("case", "n", "K", "directed"))
local ncase = _N
tempfile got
tempname pf
postfile `pf' int case str10 kind int(i j) double val using `got', replace
forvalues c = 1/`ncase' {
	mata: st_local("n", strofreal(CS[`c', 2]))
	mata: st_local("K", strofreal(CS[`c', 3]))
	mata: st_local("dir", strofreal(CS[`c', 4]))
	capture nwclear
	local nets ""
	forvalues k = 1/`K' {
		mata: A = J(`n', `n', 0); L = select(LAY, LAY[., 1] :== `c' :& LAY[., 2] :== `k'); for (r = 1; r <= rows(L); r++) A[L[r, 3], L[r, 4]] = 1
		mata: st_matrix("__A", A)
		nwset, mat(__A) name(l`k') `=cond(`dir', "directed", "undirected")'
		local nets "`nets' l`k'"
	}
	qui nwmultiplex overlap `nets'
	matrix Jm = r(jaccard)
	matrix Sm = r(matching)
	post `pf' (`c') ("union") (0) (0) (r(union))
	post `pf' (`c') ("inter") (0) (0) (r(intersection))
	qui nwmultiplex correlate `nets', binary
	matrix Rm = r(corr)
	forvalues a = 1/`K' {
		forvalues b = 1/`K' {
			post `pf' (`c') ("jac") (`a') (`b') (Jm[`a', `b'])
			post `pf' (`c') ("sm") (`a') (`b') (Sm[`a', `b'])
			post `pf' (`c') ("cor") (`a') (`b') (Rm[`a', `b'])
		}
	}
	local modes "all"
	if `dir' local modes "all out in"
	foreach md of local modes {
		qui nwmultiplex degree `nets', generate(m`md') mode(`md')
		qui nwmultiplex neighbors `nets', generate(q`md') mode(`md')
		local sfx = cond("`md'" == "all", "", "`md'")
		forvalues v = 1/`n' {
			post `pf' (`c') ("degall`sfx'") (`v') (0) (m`md'_degall[`v'])
			post `pf' (`c') ("nbrs`sfx'") (`v') (0) (q`md'_nbrs[`v'])
			post `pf' (`c') ("redund`sfx'") (`v') (0) (q`md'_redund[`v'])
			if "`md'" == "all" {
				post `pf' (`c') ("part") (`v') (0) (m`md'_part[`v'])
			}
			forvalues k = 1/`K' {
				post `pf' (`c') ("deg`sfx'") (`v') (`k') (m`md'_deg`k'[`v'])
				post `pf' (`c') ("x`sfx'") (`v') (`k') (q`md'_x`k'[`v'])
				if "`md'" == "all" {
					post `pf' (`c') ("rel") (`v') (`k') (q`md'_rel`k'[`v'])
					post `pf' (`c') ("xrel") (`v') (`k') (q`md'_xrel`k'[`v'])
				}
			}
		}
	}
	qui nwmultiplex flatten `nets', name(flc) rule(count)
	nwtomata flc, mat(F)
	mata: st_numscalar("cs", (`dir' ? sum(F) - sum(diagonal(F)) : (sum(F) - sum(diagonal(F))) / 2))
	post `pf' (`c') ("countsum") (0) (0) (cs)
	qui nwmultiplex flatten `nets', name(flu)
	post `pf' (`c') ("flatties") (0) (0) (r(ties))
	capture nwclear
	capture drop m* q*
}
postclose `pf'
use `got', clear
rename val gotval
rename case casen
tempfile got2
save `got2'
import delimited "`fx'/mx_exp.csv", clear case(preserve) stringcols(2)
rename case casen
merge 1:1 casen kind i j using `got2'
* the multinet values that are in the reference only (power: pairs never posted) and the posted values that are not in it
assert _merge == 3
* a node without ties: multinet gives 0 for redundancy, relevance and exclusive relevance, nwmultiplex a missing value (documented)
gen byte nodeok = inlist(kind, "redund", "rel", "xrel", "redundout", "redundin") & val == 0 & gotval >= .
gen double dd = abs(gotval - val)
count if (gotval >= .) != (val >= .) & !nodeok
assert r(N) == 0
count if dd > 1e-9 * max(1, abs(val)) & dd < .
assert r(N) == 0
count if nodeok
assert r(N) > 0
di "nwmultiplex: " _N " values of 64 random layer sets agree with multinet (" r(N) " values of nodes without ties are missing instead of 0)"

* ---- a single node: no pairs of nodes, no correlation (was error 3301)
nwclear
matrix U1 = (0)
matrix U2 = (0)
nwset, mat(U1) name(u1) undirected
nwset, mat(U2) name(u2) undirected
nwmultiplex correlate u1 u2
assert missing(r(corr)[1, 2]) & r(dyads) == 0
nwmultiplex overlap u1 u2
assert missing(r(jaccard)[1, 2])

* ---- atleast(): an integer from 1 to the number of layers; 0 and 1.5 are errors (0 used to mean union)
matrix A = (0,1,0\1,0,1\0,1,0)
matrix B = (0,0,1\0,0,1\1,1,0)
nwset, mat(A) name(la) undirected
nwset, mat(B) name(lb) undirected
capture nwmultiplex flatten la lb, name(fl) atleast(0)
assert _rc == 198
capture nwmultiplex flatten la lb, name(fl) atleast(3)
assert _rc == 198
capture nwmultiplex flatten la lb, name(fl) atleast(1.5)
assert _rc == 198
capture nwmultiplex flatten la lb, name(fl) atleast(x)
assert _rc == 198
nwmultiplex flatten la lb, name(fl) atleast(2)
assert r(ties) == 1
nwmultiplex flatten la lb, name(fl) atleast(1) replace
assert r(ties) == 3

* ---- errors, collisions, a larger layer set
capture nwmultiplex overlap la
assert _rc != 0
capture nwmultiplex flatten la lb, name(la)
assert _rc == 483
capture nwmultiplex flatten la lb, name(fl)
assert _rc == 483
matrix D = (0,1,0\0,0,1\0,0,0)
nwset, mat(D) name(ld) directed
capture nwmultiplex overlap la ld
assert _rc == 198
matrix C4 = (0,1,0,0\1,0,0,0\0,0,0,1\0,0,1,0)
nwset, mat(C4) name(lc4) undirected
capture nwmultiplex overlap la lc4
assert _rc == 198
nwmultiplex degree la lb, generate(m)
capture nwmultiplex degree la lb, generate(m)
assert _rc == 110
nwmultiplex degree la lb, generate(m) replace
capture nwmultiplex degree la lb, generate(m) mode(sideways)
assert _rc == 6556
* two-mode layers: overlap, correlate and flatten work; degree and neighbors stop with 6088
matrix T1m = (1,1,0,0\1,0,1,0\0,1,0,1)
matrix T2m = (1,0,0,0\1,1,0,0\0,1,0,1)
nwset, mat(T1m) bipartite name(t1)
nwset, mat(T2m) bipartite name(t2)
nwmultiplex overlap t1 t2
assert r(dyads) == 12
nwmultiplex flatten t1 t2, name(tf) rule(count)
capture nwmultiplex degree t1 t2, generate(q)
assert _rc == 6088
capture nwmultiplex neighbors t1 t2, generate(q)
assert _rc == 6088
* 30 layers
nwclear
mata:
A = J(8, 8, 0)
for (i = 1; i < 8; i++) {
	A[i, i + 1] = 1
	A[i + 1, i] = 1
}
end
forvalues k = 1/30 {
	mata: B = A; j = 2 + mod(`k', 6); B[1, j] = 1; B[j, 1] = 1; st_matrix("__B", B)
	nwset, mat(__B) name(w`k') undirected
}
nwmultiplex overlap w1-w30
assert r(nlayers) == 30
nwmultiplex degree w1-w30, generate(wd)
nwmultiplex neighbors w1-w30, generate(wn)
nwmultiplex flatten w1-w30, name(wf) rule(count)
nwmultiplex flatten w1-w30, name(wi) rule(intersection)
assert r(ties) == 7
di "test_edge_tpath_multiplex: all tests passed"
