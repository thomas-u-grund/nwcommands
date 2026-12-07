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
di "test_edge_tpath_multiplex: all tests passed"
