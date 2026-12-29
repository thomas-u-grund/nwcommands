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

* ---- stored results and errors ----
nwclear
nwset, mat((0,9,1,0\9,0,1,0\1,1,0,8\0,0,8,0)) name(w) undirected
nwbackbone w, method(mst) name(bb)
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

di "nwbackbone2: $nfail failures"
assert $nfail == 0
di "PASS test_nwbackbone2"
