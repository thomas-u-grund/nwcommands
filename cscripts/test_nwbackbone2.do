* nwbackbone: noisecorrected, mst, strongest, metric, ultrametric, salience, doublystochastic
* reference values: cscripts/nwbackbone2_fixture (make_fixture.R, independent R code)
clear all
set more off
nwclear
local fx "cscripts/nwbackbone2_fixture"
global nfail = 0

mata:
real matrix t_csv(string scalar f)
{
	real scalar fh
	string scalar line
	real matrix X
	fh = fopen(f, "r")
	X = J(0, 0, .)
	while ((line = fget(fh)) != J(0, 0, "")) {
		line = subinstr(subinstr(line, ",", " "), "NA", ".")
		if (rows(X) == 0) X = strtoreal(tokens(line))
		else X = X \ strtoreal(tokens(line))
	}
	fclose(fh)
	return(X)
}
end

* compares the network bb with a reference matrix; scale = 1: values, 0: 0/1
capture program drop t_cmp
program t_cmp
	args ref label
	nwtomatafast bb
	mata: B = editmissing(`r(mata)', 0)
	mata: R = editmissing(t_csv("`ref'"), 0)
	mata: st_local("d", strofreal(sum(abs(B :- R) :> 1e-8)))
	if `d' != 0 {
		di as err "FAIL `label': `d' cells"
		global nfail = $nfail + 1
	}
end

foreach nm in u d two {
	mata: A = t_csv("`fx'/`nm'.csv")
	mata: st_matrix("Am", A)
	nwclear
	if "`nm'" == "d" nwset, mat(Am) name(net) directed
	else nwset, mat(Am) name(net) undirected
	local mt = 1
	foreach m in metric ultrametric {
		qui nwbackbone net, method(`m') name(bb) replace
		t_cmp "`fx'/b_`nm'_`m'.csv" "`nm' `m'"
	}
	* salience: the scores of all ties with a positive score, and the default threshold .5
	qui nwbackbone net, method(salience) threshold(0) scores name(bb) replace
	t_cmp "`fx'/s_`nm'_salience.csv" "`nm' salience scores"
	qui nwbackbone net, method(salience) name(bb) replace
	nwtomatafast bb
	mata: B = editmissing(`r(mata)', 0)
	mata: st_local("d", strofreal(sum(B :!= (t_csv("`fx'/s_`nm'_salience.csv") :> 0.5))))
	assert `d' == 0
	foreach k in 1 3 {
		qui nwbackbone net, method(strongest) top(`k') name(bb) replace
		t_cmp "`fx'/b_`nm'_top`k'.csv" "`nm' top`k'"
	}
	if "`nm'" == "d" {
		capture nwbackbone net, method(doublystochastic) name(bb) replace
		assert _rc == 430
	}
	else {
		qui nwbackbone net, method(doublystochastic) name(bb) replace
		t_cmp "`fx'/b_`nm'_ds.csv" "`nm' doublystochastic"
		qui nwbackbone net, method(doublystochastic) threshold(0) scores name(bb) replace
		nwtomatafast bb
		mata: B = editmissing(`r(mata)', 0)
		mata: st_local("d", strofreal(sum(abs(B :- t_csv("`fx'/s_`nm'_ds.csv") :* (A :> 0)) :> 1e-7)))
		if `d' != 0 {
			di as err "FAIL `nm' ds scores: `d'"
			global nfail = $nfail + 1
		}
	}
	* noise-corrected: p-values, then the backbone at two levels
	foreach a in .05 .3 {
		qui nwbackbone net, method(noisecorrected) alpha(`a') name(bb) replace
		nwtomatafast bb
		mata: B = editmissing(`r(mata)', 0)
		mata: P = t_csv("`fx'/p_`nm'_nc.csv")
		mata: if ("`nm'" != "d") P = (P :< P') :* P + (P :>= P') :* P';;
		mata: st_local("d", strofreal(sum(B :!= (P :< `a'))))
		if `d' != 0 {
			di as err "FAIL `nm' noisecorrected `a': `d'"
			global nfail = $nfail + 1
		}
	}
	if "`nm'" != "d" {
		mata: m = t_csv("`fx'/mst_`nm'.csv")
		qui nwbackbone net, method(mst) keepvalues name(bb) replace
		nwtomatafast bb
		mata: B = editmissing(`r(mata)', 0)
		mata: st_local("d", strofreal(sum(B :> 0) / 2 != m[1] | sum(B) / 2 != m[2]))
		if `d' != 0 {
			di as err "FAIL `nm' mst"
			global nfail = $nfail + 1
		}
	}
}

* doubly stochastic, directed
mata: A = t_csv("`fx'/d2.csv")
mata: st_matrix("Am", A)
nwclear
nwset, mat(Am) name(net) directed
qui nwbackbone net, method(doublystochastic) name(bb)
t_cmp "`fx'/b_d2_ds.csv" "d2 doublystochastic"
qui nwbackbone net, method(doublystochastic) threshold(0) scores name(bb) replace
nwtomatafast bb
mata: B = editmissing(`r(mata)', 0)
mata: st_local("d", strofreal(sum(abs(B :- t_csv("`fx'/s_d2_ds.csv") :* (A :> 0)) :> 1e-7)))
assert `d' == 0

* ---- stored results and errors ----
nwclear
nwset, mat((0,9,1,0\9,0,1,0\1,1,0,8\0,0,8,0)) name(w) undirected
nwbackbone w, method(mst) name(bb)
assert "`r(network)'" == "w" & "`r(backbone)'" == "bb"
assert r(ties) == 3 & r(ties_in) == 4
assert reldif(r(weight_kept), 100 * 18 / 19) < 1e-10 & r(nodes_kept) == 100
nwbackbone w, method(global) threshold(5) name(g) silent
assert reldif(r(weight_kept), 100 * 17 / 19) < 1e-10 & r(nodes_kept) == 100
foreach bad in "method(mst) signed" "method(metric) mtc(holm)" "method(metric) missingaszero" "method(mst) alpha(.1) top(2)" ///
	"method(metric) threshold(1)" "method(salience) threshold(1 2)" "method(mst) scores" "method(salience) scores keepvalues" "method(strongest) top(0)" {
	capture nwbackbone w, `bad' name(x) replace
	if _rc != 198 {
		di as err "FAIL no error 198: `bad' (rc `=_rc')"
		global nfail = $nfail + 1
	}
}
nwclear
nwset, mat((0,9,1\0,0,1\1,1,0)) name(dw) directed
capture nwbackbone dw, method(mst)
assert _rc == 198

* ---- regression tests ----
* doubly stochastic: tiny scaled values are not one level with each other (the tie 1-8 is not needed)
nwclear
mata: A = J(8, 8, 0)
mata: E = (1,2,1000 \ 2,3,1000 \ 1,3,1000 \ 4,5,1000 \ 5,6,1000 \ 4,6,1000 \ 3,4,1e-7 \ 1,7,1000 \ 7,8,1000 \ 2,8,1000 \ 1,8,1e-9)
mata: for (i = 1; i <= rows(E); i++) A[E[i,1], E[i,2]] = A[E[i,2], E[i,1]] = E[i,3]
mata: st_matrix("Am", A)
nwset, mat(Am) name(net) undirected
qui nwbackbone net, method(doublystochastic) name(bb)
nwtomatafast bb
mata: st_local("d", strofreal(editmissing(`r(mata)', 0)[1, 8]))
assert `d' == 0
* no solution: a star stops with an error
nwclear
nwset, mat((0,1,2,3\1,0,0,0\2,0,0,0\3,0,0,0)) name(st) undirected
capture nwbackbone st, method(doublystochastic)
assert _rc == 430
* noise-corrected needs integers; a star without scores runs and keeps nothing
nwclear
nwset, mat((0,1.5,2\1.5,0,1\2,1,0)) name(fr) undirected
capture nwbackbone fr, method(noisecorrected)
assert _rc != 0
nwclear
nwset, mat((0,2,3\0,0,0\0,0,0)) name(ds) directed
nwbackbone ds, method(noisecorrected) alpha(1) name(bb)
assert r(ties) == 0
* shares with negative values; all pairs tested with missingaszero
nwclear
nwset, mat((0,5,-3,0\5,0,1,0\-3,1,0,0\0,0,0,0)) name(ng) undirected
nwbackbone ng, method(global) threshold(0) name(bb)
assert missing(r(weight_kept)) & r(nodes_kept) == 100
nwbackbone ng, method(global) threshold(-1) missingaszero name(bb2)
assert r(ties_in) == 6 & r(ties) == 5 & r(removed) >= 0 & r(nodes_kept) == 100
* salience when an arc length vanishes in a sum of lengths
nwclear
nwset, mat((0,1e-10,0\1e-10,0,1e10\0,1e10,0)) name(vn) undirected
qui nwbackbone vn, method(salience) threshold(0) scores name(bb)
nwtomatafast bb
mata: st_local("d", strofreal(sum(abs(editmissing(`r(mata)', 0) :- (0,1,0\1,0,1\0,1,0)) :> 1e-6)))
assert `d' == 0
* top()
capture nwbackbone vn, method(strongest) top(-1)
assert _rc == 198
capture nwbackbone vn, method(mst) top(-1)
assert _rc == 198
* speed: the tie lists of mst and doublystochastic on a dense network
nwclear
mata: A = 1 :+ floor(100 * runiform(800, 800))
mata: A = lowertriangle(A, 0) + lowertriangle(A, 0)'
mata: st_matrix("Am", A)
nwset, mat(Am) name(big) undirected
timer clear 1
timer on 1
qui nwbackbone big, method(mst) name(bb)
qui nwbackbone big, method(doublystochastic) name(bb2)
timer off 1
qui timer list 1
di "seconds: " r(t1)
assert r(t1) < 30

di "nwbackbone2: $nfail failures"
assert $nfail == 0
di "PASS test_nwbackbone2"
